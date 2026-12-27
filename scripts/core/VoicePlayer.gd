extends Node

## Autoload V4.0: Offline Japanese Dual-Voice Neural Player (ja-JP-NanamiNeural + ja-JP-KeitaNeural MP3).
## Reads data/audio_manifest.json (compatible with both String paths and {path, voice} objects)
## plus optional data/audio_voices.json metadata. Automatically ducks MusicPlayer BGM by -6 dB
## during Japanese speech and tracks played keys in the current run.

const MANIFEST_PATH: String = "res://data/audio_manifest.json"
const VOICES_PATH: String = "res://data/audio_voices.json"

var manifest: Dictionary = {}
var voices: Dictionary = {}
var played_keys: Array[String] = []
var _player: AudioStreamPlayer = null
var _last_key: String = ""
var _last_fallback: String = ""
var _jp_tts_voice_id: String = ""
var _loaded: bool = false
const MAX_STREAM_CACHE: int = 64
var _stream_cache: Dictionary = {}
var _stream_lru: Array[String] = []
var _preview_playing: bool = false
var _was_playing: bool = false


func _ready() -> void:
	load_manifest()
	if DisplayServer.get_name() != "headless":
		_player = AudioStreamPlayer.new()
		_player.volume_db = 0.0
		add_child(_player)
		_detect_jp_tts_voice()


func _process(_delta: float) -> void:
	var now_playing: bool = is_playing()
	if _was_playing and not now_playing:
		var music_node: Node = get_node_or_null("/root/MusicPlayer")
		if music_node != null and bool(music_node.call("is_ducked")):
			music_node.call("unduck_for_voice", 0.25)
	_was_playing = now_playing


func load_manifest() -> void:
	if _loaded:
		return
	manifest.clear()
	voices.clear()
	if FileAccess.file_exists(MANIFEST_PATH):
		var f: FileAccess = FileAccess.open(MANIFEST_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				for k in parsed.keys():
					var val = parsed[k]
					if val is Dictionary:
						manifest[str(k)] = str(val.get("path", ""))
						voices[str(k)] = str(val.get("voice", "nanami"))
					else:
						manifest[str(k)] = str(val)
	if FileAccess.file_exists(VOICES_PATH):
		var vf: FileAccess = FileAccess.open(VOICES_PATH, FileAccess.READ)
		if vf != null:
			var vparsed = JSON.parse_string(vf.get_as_text())
			vf.close()
			if vparsed is Dictionary:
				for k in vparsed.keys():
					voices[str(k)] = str(vparsed[k])
	_loaded = true


func _detect_jp_tts_voice() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	var tts_voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("ja")
	if not tts_voices.is_empty():
		_jp_tts_voice_id = tts_voices[0]


func has_clip(key: String) -> bool:
	load_manifest()
	if key == "":
		return false
	return manifest.has(key)


func get_clip_path(key: String) -> String:
	load_manifest()
	return str(manifest.get(key, ""))


func get_clip_duration(key: String, fallback: float = 1.50) -> float:
	load_manifest()
	var res_path: String = str(manifest.get(key, ""))
	if res_path == "":
		return fallback
	var stream: AudioStreamMP3 = load_mp3_stream(res_path)
	if stream != null and stream.get_length() > 0.1:
		return clampf(stream.get_length(), 0.5, 4.5)
	return fallback


func get_voice(key: String) -> String:
	load_manifest()
	if not manifest.has(key):
		return ""
	return str(voices.get(key, "nanami"))


func get_voice_label(key: String) -> String:
	var v: String = get_voice(key)
	if v == "keita":
		return "男声"
	if v == "nanami":
		return "女声"
	return ""


func get_voice_counts() -> Dictionary:
	load_manifest()
	var uniq_voice: Dictionary = {}
	for k in manifest.keys():
		var rp: String = str(manifest[k])
		if not uniq_voice.has(rp):
			uniq_voice[rp] = str(voices.get(k, "nanami"))
	var n_nanami: int = 0
	var n_keita: int = 0
	for v in uniq_voice.values():
		if str(v) == "keita":
			n_keita += 1
		else:
			n_nanami += 1
	return {"nanami": n_nanami, "keita": n_keita, "total": uniq_voice.size()}


func get_clip_count() -> int:
	load_manifest()
	var uniq: Dictionary = {}
	for v in manifest.values():
		uniq[str(v)] = true
	return uniq.size()


func get_played_keys() -> Array[String]:
	return played_keys.duplicate()


func is_voice_enabled() -> bool:
	return bool(SaveManager.data.get("voice_enabled", true))


func set_voice_enabled(enabled: bool) -> void:
	SaveManager.data["voice_enabled"] = enabled
	SaveManager.save()
	if not enabled:
		stop()


func toggle_voice() -> bool:
	var nxt: bool = not is_voice_enabled()
	set_voice_enabled(nxt)
	return nxt


func stop() -> void:
	_preview_playing = false
	if _player != null and _player.playing:
		_player.stop()
	if DisplayServer.get_name() != "headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()


func is_playing() -> bool:
	if _preview_playing:
		return true
	if _player != null and _player.playing:
		return true
	if DisplayServer.get_name() != "headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		if DisplayServer.tts_is_speaking():
			return true
	return false


func set_preview_playing(active: bool) -> void:
	_preview_playing = active


func _notify_music_duck(hold_sec: float = 0.25) -> void:
	var music_node: Node = get_node_or_null("/root/MusicPlayer")
	if music_node != null:
		music_node.call("duck_for_voice", hold_sec)


func load_mp3_stream(res_path: String) -> AudioStreamMP3:
	if _stream_cache.has(res_path):
		_touch_stream_lru(res_path)
		return _stream_cache[res_path] as AudioStreamMP3
	if FileAccess.file_exists(res_path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
		if not bytes.is_empty():
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			if mp3.get_length() > 0.0:
				_cache_stream(res_path, mp3)
				return mp3
	if ResourceLoader.exists(res_path):
		var res = load(res_path)
		if res is AudioStreamMP3:
			_cache_stream(res_path, res as AudioStreamMP3)
			return res as AudioStreamMP3
	return null


func _touch_stream_lru(res_path: String) -> void:
	_stream_lru.erase(res_path)
	_stream_lru.push_back(res_path)


func _cache_stream(res_path: String, stream: AudioStreamMP3) -> void:
	_stream_cache[res_path] = stream
	_touch_stream_lru(res_path)
	while _stream_lru.size() > MAX_STREAM_CACHE:
		var stale: String = _stream_lru.pop_front()
		_stream_cache.erase(stale)


func get_stream_cache_size() -> int:
	return _stream_cache.size()


func play_jp(audio_key_or_text: String, fallback_text: String = "", force: bool = false) -> bool:
	load_manifest()
	_last_key = audio_key_or_text
	_last_fallback = fallback_text if fallback_text != "" else audio_key_or_text
	if not force and not is_voice_enabled():
		return false

	var res_path: String = str(manifest.get(audio_key_or_text, ""))
	if res_path == "" and fallback_text != "":
		res_path = str(manifest.get(fallback_text, ""))
	if res_path != "" and not played_keys.has(audio_key_or_text):
		played_keys.append(audio_key_or_text)
		if played_keys.size() > 120:
			played_keys.pop_front()

	if DisplayServer.get_name() == "headless":
		if res_path != "":
			_notify_music_duck(0.25)
			return true
		return false

	stop()
	if res_path != "":
		var stream: AudioStreamMP3 = load_mp3_stream(res_path)
		if stream != null and _player != null:
			_notify_music_duck(maxf(0.35, stream.get_length() + 0.15))
			_player.stream = stream
			_player.play()
			_was_playing = true
			return true

	var speak_txt: String = fallback_text if fallback_text != "" else audio_key_or_text
	if _jp_tts_voice_id != "" and speak_txt != "" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		_notify_music_duck(1.2)
		DisplayServer.tts_speak(speak_txt, _jp_tts_voice_id, 65, 1.0, 1.05, 0, true)
		_was_playing = true
		return true
	return false


func replay_last() -> bool:
	if _last_key == "" and _last_fallback == "":
		return false
	return play_jp(_last_key, _last_fallback, true)
