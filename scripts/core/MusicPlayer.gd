extends Node

## Autoload V4.0: Dynamic Japanese BGM Player with seamless looping,
## dual-player 0.55s crossfade, automatic -6 dB voice ducking, boss/danger tension pitch
## & persistent bgm_enabled / bgm_volume integration with SaveManager.

const TRACKS: Dictionary = {
	"title_map": "res://assets/audio/bgm/bgm_title_map.ogg",
	"battle_normal": "res://assets/audio/bgm/bgm_battle_normal.ogg",
	"battle_boss": "res://assets/audio/bgm/bgm_battle_boss.ogg",
	"campfire_shop": "res://assets/audio/bgm/bgm_campfire_shop.ogg",
}

const DEFAULT_BASE_DB: float = -10.0
const DUCK_DROP_DB: float = -6.0
const SILENT_DB: float = -52.0
const DUCK_RELEASE_DELAY: float = 0.25

var _player_a: AudioStreamPlayer = null
var _player_b: AudioStreamPlayer = null
var _active_slot: int = 0 # 0 -> a, 1 -> b
var _current_track: String = ""
var _stream_cache: Dictionary = {}

var _high_tension: bool = false
var _is_ducked: bool = false
var _duck_db_offset: float = 0.0
var _duck_release_timer: float = 0.0
var _crossfade_tween: Tween = null
var _duck_tween: Tween = null
var _fade_a_gain: float = 1.0
var _fade_b_gain: float = 0.0
var _tension_pitch: float = 1.0


func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_player_a = AudioStreamPlayer.new()
	_player_a.name = "BgmA"
	_player_a.volume_db = SILENT_DB
	add_child(_player_a)

	_player_b = AudioStreamPlayer.new()
	_player_b.name = "BgmB"
	_player_b.volume_db = SILENT_DB
	add_child(_player_b)


func _process(delta: float) -> void:
	if not _is_ducked or _duck_release_timer <= 0.0:
		set_process(false)
		return
	var voice_node: Node = get_node_or_null("/root/VoicePlayer")
	var still_speaking: bool = (voice_node != null and bool(voice_node.call("is_playing")))
	if not still_speaking:
		_duck_release_timer -= delta
		if _duck_release_timer <= 0.0:
			unduck_for_voice()


func is_bgm_enabled() -> bool:
	return bool(SaveManager.data.get("bgm_enabled", true))


func get_base_volume_db() -> float:
	var v = SaveManager.data.get("bgm_volume_db", DEFAULT_BASE_DB)
	return clampf(float(v), -30.0, 0.0)


func set_bgm_enabled(enabled: bool) -> void:
	SaveManager.data["bgm_enabled"] = enabled
	SaveManager.save()
	if not enabled:
		if _player_a != null:
			_player_a.volume_db = SILENT_DB
		if _player_b != null:
			_player_b.volume_db = SILENT_DB
	else:
		_apply_mix_volumes()
		if _current_track != "":
			var act: AudioStreamPlayer = _get_active_player()
			if act != null and not act.playing:
				act.play()


func toggle_bgm() -> bool:
	var nxt: bool = not is_bgm_enabled()
	set_bgm_enabled(nxt)
	return nxt


func set_bgm_volume_db(db: float) -> void:
	SaveManager.data["bgm_volume_db"] = clampf(db, -30.0, 0.0)
	SaveManager.save()
	_apply_mix_volumes()


func get_current_track() -> String:
	return _current_track


func is_ducked() -> bool:
	return _is_ducked


func get_duck_db_offset() -> float:
	return _duck_db_offset


func get_tension() -> bool:
	return _high_tension


func get_pitch_scale() -> float:
	return _tension_pitch


func get_effective_target_db() -> float:
	if not is_bgm_enabled():
		return SILENT_DB
	return get_base_volume_db() + _duck_db_offset


func load_ogg_stream(res_path: String) -> AudioStreamOggVorbis:
	if _stream_cache.has(res_path):
		return _stream_cache[res_path] as AudioStreamOggVorbis
	var stream: AudioStreamOggVorbis = null
	if ResourceLoader.exists(res_path):
		var loaded = load(res_path)
		if loaded is AudioStreamOggVorbis:
			stream = loaded
	if stream == null and FileAccess.file_exists(res_path):
		stream = AudioStreamOggVorbis.load_from_file(res_path)
	if stream != null:
		stream.loop = true
		_stream_cache[res_path] = stream
	return stream


func has_track(track_id: String) -> bool:
	if not TRACKS.has(track_id):
		return false
	var rp: String = str(TRACKS[track_id])
	return FileAccess.file_exists(rp) or ResourceLoader.exists(rp)


func play_track(track_id: String, crossfade_sec: float = 0.55) -> bool:
	if not TRACKS.has(track_id):
		return false
	# Do not restart if already playing the exact same track
	if _current_track == track_id:
		if is_bgm_enabled() and _get_active_player() != null and not _get_active_player().playing:
			_get_active_player().play()
		return true

	var rp: String = str(TRACKS[track_id])
	_current_track = track_id
	if DisplayServer.get_name() == "headless":
		return has_track(track_id)

	var stream: AudioStreamOggVorbis = load_ogg_stream(rp)
	if stream == null:
		return false

	var old_slot: int = _active_slot
	_active_slot = 1 - _active_slot
	var new_p: AudioStreamPlayer = _get_active_player()
	var old_p: AudioStreamPlayer = _player_a if old_slot == 0 else _player_b
	if new_p == null:
		return false

	new_p.stream = stream
	new_p.pitch_scale = _tension_pitch
	if is_bgm_enabled():
		new_p.play()

	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
		if old_p != null and old_p != new_p:
			_fade_a_gain = 1.0 if _active_slot == 1 else 0.0
			_fade_b_gain = 1.0 if _active_slot == 0 else 0.0

	var dur: float = maxf(0.05, crossfade_sec)
	if _active_slot == 0:
		_fade_a_gain = 0.0
		_fade_b_gain = 1.0 if (old_p != null and old_p.playing) else 0.0
	else:
		_fade_b_gain = 0.0
		_fade_a_gain = 1.0 if (old_p != null and old_p.playing) else 0.0
	_apply_mix_volumes()

	_crossfade_tween = create_tween().set_parallel(true)
	_crossfade_tween.set_ignore_time_scale(true)
	if _active_slot == 0:
		_crossfade_tween.tween_method(func(v: float) -> void:
			_fade_a_gain = v
			_apply_mix_volumes()
		, 0.0, 1.0, dur)
		_crossfade_tween.tween_method(func(v: float) -> void:
			_fade_b_gain = v
			_apply_mix_volumes()
		, _fade_b_gain, 0.0, dur)
	else:
		_crossfade_tween.tween_method(func(v: float) -> void:
			_fade_b_gain = v
			_apply_mix_volumes()
		, 0.0, 1.0, dur)
		_crossfade_tween.tween_method(func(v: float) -> void:
			_fade_a_gain = v
			_apply_mix_volumes()
		, _fade_a_gain, 0.0, dur)
	_crossfade_tween.chain().tween_callback(func() -> void:
		if old_p != null and old_p != _get_active_player():
			old_p.stop()
	)
	return true


func stop(fade_sec: float = 0.35) -> void:
	_current_track = ""
	if DisplayServer.get_name() == "headless":
		return
	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	if fade_sec <= 0.01:
		if _player_a != null:
			_player_a.stop()
		if _player_b != null:
			_player_b.stop()
		return
	var tw := create_tween().set_parallel(true)
	tw.set_ignore_time_scale(true)
	tw.tween_method(func(v: float) -> void:
		_fade_a_gain = v
		_fade_b_gain = v
		_apply_mix_volumes()
	, 1.0, 0.0, fade_sec)
	tw.chain().tween_callback(func() -> void:
		if _player_a != null:
			_player_a.stop()
		if _player_b != null:
			_player_b.stop()
	)


func set_tension(high_tension: bool) -> void:
	if _high_tension == high_tension:
		return
	_high_tension = high_tension
	var target_pitch: float = 1.04 if high_tension else 1.0
	if DisplayServer.get_name() == "headless":
		_tension_pitch = target_pitch
		return
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_method(func(p: float) -> void:
		_tension_pitch = p
		if _player_a != null:
			_player_a.pitch_scale = p
		if _player_b != null:
			_player_b.pitch_scale = p
	, _tension_pitch, target_pitch, 0.28)


func duck_for_voice(hold_sec: float = DUCK_RELEASE_DELAY) -> void:
	_is_ducked = true
	_duck_release_timer = maxf(DUCK_RELEASE_DELAY, hold_sec)
	set_process(true)
	if DisplayServer.get_name() == "headless":
		_duck_db_offset = DUCK_DROP_DB
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.set_ignore_time_scale(true)
	_duck_tween.tween_method(func(v: float) -> void:
		_duck_db_offset = v
		_apply_mix_volumes()
	, _duck_db_offset, DUCK_DROP_DB, 0.08)


func unduck_for_voice(fade_sec: float = 0.25) -> void:
	_is_ducked = false
	_duck_release_timer = 0.0
	set_process(false)
	if DisplayServer.get_name() == "headless":
		_duck_db_offset = 0.0
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.set_ignore_time_scale(true)
	_duck_tween.tween_method(func(v: float) -> void:
		_duck_db_offset = v
		_apply_mix_volumes()
	, _duck_db_offset, 0.0, maxf(0.05, fade_sec))


func _get_active_player() -> AudioStreamPlayer:
	return _player_a if _active_slot == 0 else _player_b


func _apply_mix_volumes() -> void:
	if _player_a == null or _player_b == null:
		return
	if not is_bgm_enabled():
		_player_a.volume_db = SILENT_DB
		_player_b.volume_db = SILENT_DB
		return
	var target_db: float = get_base_volume_db() + _duck_db_offset
	var db_a: float = SILENT_DB if _fade_a_gain <= 0.005 else maxf(SILENT_DB, target_db + linear_to_db(_fade_a_gain))
	var db_b: float = SILENT_DB if _fade_b_gain <= 0.005 else maxf(SILENT_DB, target_db + linear_to_db(_fade_b_gain))
	_player_a.volume_db = db_a
	_player_b.volume_db = db_b
