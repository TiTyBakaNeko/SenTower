extends Node

## Autoload V4.0: Offline Japanese Dual-Voice Neural Player (ja-JP-NanamiNeural + ja-JP-KeitaNeural MP3).
## Reads data/audio_manifest.json (compatible with both String paths and {path, voice} objects)
## plus optional data/audio_voices.json metadata. Automatically ducks MusicPlayer BGM by -6 dB
## during Japanese speech and tracks played keys in the current run.
## Idle zero-poll: never calls DisplayServer.tts_is_speaking() when idle or playing MP3.

signal speech_finished
signal study_muted

const MANIFEST_PATH: String = "res://data/audio_manifest.json"
const VOICES_PATH: String = "res://data/audio_voices.json"
const TTS_POLL_INTERVAL_SEC: float = 0.15
const TTS_START_GRACE_SEC: float = 0.35

var manifest: Dictionary = {}
var voices: Dictionary = {}
var played_keys: Array[String] = []
var _player: AudioStreamPlayer = null
var _last_key: String = ""
var _last_fallback: String = ""
var _last_use_system_voice: bool = false
var _jp_tts_voice_id: String = ""
var _loaded: bool = false
const MAX_STREAM_CACHE: int = 64
var _stream_cache: Dictionary = {}
var _stream_lru: Array[String] = []
var _preview_playing: bool = false
var _mp3_active: bool = false
var _tts_active: bool = false
var _tts_utterance_seq: int = 0
var _tts_active_utterance_id: int = -1
var _tts_saw_speaking: bool = false
var _tts_start_grace: float = 0.0
var _tts_poll_accum: float = 0.0
var _tts_timeout_left: float = 0.0
var _tts_callbacks_registered: bool = false
var _tts_query_count: int = 0


func _ready() -> void:
	set_process(false)
	load_manifest()
	if DisplayServer.get_name() != "headless":
		_player = AudioStreamPlayer.new()
		_player.volume_db = 0.0
		_player.finished.connect(_on_mp3_finished)
		add_child(_player)
		_detect_jp_tts_voice()


func _process(delta: float) -> void:
	if not _tts_active:
		set_process(false)
		return
	if _tts_start_grace > 0.0:
		_tts_start_grace -= delta
	_tts_timeout_left -= delta
	if _tts_timeout_left <= 0.0:
		DisplayServer.tts_stop()
		_finish_tts_session(true)
		return
	_tts_poll_accum += delta
	if _tts_poll_accum < TTS_POLL_INTERVAL_SEC:
		return
	_tts_poll_accum = 0.0
	var speaking: bool = _query_tts_speaking()
	if speaking:
		_tts_saw_speaking = true
	elif _tts_saw_speaking or _tts_start_grace <= 0.0:
		_finish_tts_session(true)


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
		_register_tts_callbacks()


func _register_tts_callbacks() -> void:
	if _tts_callbacks_registered:
		return
	if DisplayServer.get_name() == "headless" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _on_tts_utterance_event)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _on_tts_utterance_event)
	_tts_callbacks_registered = true


func _on_tts_utterance_event(utterance_id: int) -> void:
	call_deferred("_finish_tts_for_id", utterance_id)


func _finish_tts_for_id(utterance_id: int) -> void:
	if not _tts_active or utterance_id != _tts_active_utterance_id:
		return
	_finish_tts_session(true)


func _on_mp3_finished() -> void:
	if not _mp3_active:
		return
	_mp3_active = false
	if not _preview_playing and not _tts_active:
		_notify_music_unduck(0.25)
	speech_finished.emit()


func _finish_tts_session(should_unduck: bool) -> void:
	if not _tts_active:
		set_process(false)
		return
	_tts_active = false
	_tts_active_utterance_id = -1
	_tts_saw_speaking = false
	_tts_start_grace = 0.0
	_tts_poll_accum = 0.0
	_tts_timeout_left = 0.0
	set_process(false)
	if should_unduck and not _preview_playing and not _mp3_active:
		_notify_music_unduck(0.25)
	speech_finished.emit()


func _query_tts_speaking() -> bool:
	if DisplayServer.get_name() == "headless" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return false
	_tts_query_count += 1
	return DisplayServer.tts_is_speaking()


func get_tts_query_count() -> int:
	return _tts_query_count


func reset_tts_query_count() -> void:
	_tts_query_count = 0


func is_tts_active() -> bool:
	return _tts_active


func is_mp3_active() -> bool:
	return _mp3_active


func has_clip(key: String) -> bool:
	load_manifest()
	if key == "":
		return false
	return manifest.has(key)


func resolve_clip_key(item_id: String, reading: String = "", jp: String = "") -> String:
	load_manifest()
	var id_s := item_id.strip_edges()
	if has_clip(id_s):
		return id_s
	if id_s.begins_with("reader:"):
		var surface := id_s.trim_prefix("reader:")
		# Only single hiragana particles map cleanly to kana audio clips; kanji tokens must not impersonate isolated kana.
		if surface.length() == 1 and surface >= "ぁ" and surface <= "ゖ" and has_clip(reading):
			return reading
		return ""
	if jp != "" and has_clip(jp):
		return jp
	return ""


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
		study_muted.emit()


func toggle_voice() -> bool:
	var nxt: bool = not is_voice_enabled()
	set_voice_enabled(nxt)
	return nxt


func stop() -> void:
	_stop_internal(true)


func _stop_internal(should_unduck: bool) -> void:
	var was_mp3: bool = _mp3_active
	var was_tts: bool = _tts_active
	var was_preview: bool = _preview_playing
	_preview_playing = false
	_mp3_active = false
	_tts_active = false
	_tts_active_utterance_id = -1
	_tts_saw_speaking = false
	_tts_start_grace = 0.0
	_tts_poll_accum = 0.0
	_tts_timeout_left = 0.0
	set_process(false)
	if _player != null and _player.playing:
		_player.stop()
	if was_tts and DisplayServer.get_name() != "headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()
	if should_unduck and (was_mp3 or was_tts or was_preview):
		_notify_music_unduck(0.25)


func is_playing() -> bool:
	if _preview_playing:
		return true
	if _mp3_active:
		if _player != null and _player.playing:
			return true
		_mp3_active = false
		if not _tts_active:
			_notify_music_unduck(0.25)
		return false
	if _tts_active:
		return true
	return false


func set_preview_playing(active: bool) -> void:
	var was_preview: bool = _preview_playing
	_preview_playing = active
	if was_preview and not active and not _mp3_active and not _tts_active:
		_notify_music_unduck(0.25)


func _notify_music_duck(hold_sec: float = 0.25) -> void:
	var music_node: Node = get_node_or_null("/root/MusicPlayer")
	if music_node != null:
		music_node.call("duck_for_voice", hold_sec)


func _notify_music_unduck(fade_sec: float = 0.25) -> void:
	var music_node: Node = get_node_or_null("/root/MusicPlayer")
	if music_node != null and bool(music_node.call("is_ducked")):
		music_node.call("unduck_for_voice", fade_sec)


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


func has_japanese_tts() -> bool:
	if _jp_tts_voice_id == "" and DisplayServer.get_name() != "headless":
		_detect_jp_tts_voice()
	return _jp_tts_voice_id != ""


func play_jp(audio_key_or_text: String, fallback_text: String = "", force: bool = false, use_system_voice: bool = false, speed := 1.0) -> bool:
	speed = clampf(speed, 0.75, 1.25)
	load_manifest()
	_last_key = audio_key_or_text
	_last_fallback = fallback_text if fallback_text != "" else audio_key_or_text
	_last_use_system_voice = use_system_voice
	if not force and not is_voice_enabled():
		return false

	var resolved_key: String = "" if use_system_voice else resolve_clip_key(audio_key_or_text, fallback_text, fallback_text)
	var res_path: String = str(manifest.get(resolved_key, "")) if resolved_key != "" else ""
	if res_path != "" and not played_keys.has(audio_key_or_text):
		played_keys.append(audio_key_or_text)
		if played_keys.size() > 120:
			played_keys.pop_front()

	if DisplayServer.get_name() == "headless":
		if res_path != "":
			_notify_music_duck(0.25)
			return true
		return false

	_stop_internal(false)
	if res_path != "":
		var stream: AudioStreamMP3 = load_mp3_stream(res_path)
		if stream != null and _player != null:
			_notify_music_duck(maxf(0.35, stream.get_length() / speed + 0.15))
			_player.pitch_scale = speed
			_player.stream = stream
			_player.play()
			_mp3_active = _player.playing
			if not _mp3_active:
				_notify_music_unduck(0.15)
				return false
			return true

	var speak_txt: String = fallback_text if fallback_text != "" else audio_key_or_text
	return _speak(speak_txt, _jp_tts_voice_id if has_japanese_tts() else "", speed)


func chinese_voice() -> String:
	if DisplayServer.get_name() == "headless" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var ids := DisplayServer.tts_get_voices_for_language("zh")
	return ids[0] if not ids.is_empty() else ""


func play_chinese(content: String, speed: float) -> bool:
	if not is_voice_enabled() or not SaveManager.listening_questions_enabled():
		return false
	_stop_internal(false)
	return _speak(content, chinese_voice(), speed)


func _speak(speak_txt: String, voice: String, speed: float) -> bool:
	if voice != "" and speak_txt != "":
		_register_tts_callbacks()
		_tts_utterance_seq += 1
		var uid: int = _tts_utterance_seq
		_tts_active_utterance_id = uid
		_tts_active = true
		_tts_saw_speaking = false
		_tts_start_grace = TTS_START_GRACE_SEC
		_tts_poll_accum = 0.0
		_tts_timeout_left = clampf(float(speak_txt.length()) * 0.45 / speed + 3.0, 4.0, 20.0)
		_notify_music_duck(1.2)
		set_process(true)
		DisplayServer.tts_speak(speak_txt, voice, 65, 1.0, 1.05 * speed, uid, true)
		return true
	_notify_music_unduck(0.15)
	return false


func replay_last() -> bool:
	if _last_key == "" and _last_fallback == "":
		return false
	return play_jp(_last_key, _last_fallback, true, _last_use_system_voice)
