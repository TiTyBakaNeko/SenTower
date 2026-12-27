extends Node

## Autoload V1.1.2: Pre-synthesized AudioStreamWAV SFX cache + 6-voice player pool.
## Replaces per-click real-time AudioStreamGenerator sin() synthesis to eliminate
## main-thread frame spikes on Android phones (< 0.05ms cache-hit playback).

const COMBO_SCALE_HZ: Array[float] = [
	523.25, # C5 (Do)
	587.33, # D5 (Re)
	659.25, # E5 (Mi)
	698.46, # F5 (Fa)
	783.99, # G5 (Sol)
	880.00, # A5 (La)
	987.77, # B5 (Si)
	1046.50, # C6 (High Do)
]

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 6

var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _wav_cache: Dictionary = {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPool%d" % i
		p.volume_db = -8.0
		add_child(p)
		_pool.append(p)
	# Pre-warm high-frequency UI/combat sounds once during startup (zero first-hit hitch)
	for k in ["tap", "ok", "wrong", "shield_break", "slash", "thunder", "sakura_wave", "parry_clash", "tick_danger"]:
		get_or_build_wav(k)
	for idx in range(COMBO_SCALE_HZ.size()):
		get_or_build_wav("combo_%d_n" % idx)
		get_or_build_wav("combo_%d_f" % idx)


func _append_tone_pcm(buf: PackedByteArray, freq: float, dur: float, amp: float = 0.28, slide_to: float = -1.0, bright: float = 0.16) -> void:
	var frames: int = maxi(1, int(float(SAMPLE_RATE) * dur))
	var old_size: int = buf.size()
	buf.resize(old_size + frames * 2)
	var phase: float = 0.0
	var inv_frames: float = 1.0 / maxf(1.0, float(frames))
	var inv_sr: float = 1.0 / float(SAMPLE_RATE)
	var pos: int = old_size
	for i in range(frames):
		var t: float = float(i) * inv_frames
		var cur_freq: float = freq if slide_to < 0.0 else lerpf(freq, slide_to, t)
		var env: float = minf(1.0, t * 18.0) * minf(1.0, (1.0 - t) * 7.5)
		var val: float = sin(phase * TAU) * amp * env
		val += sin(phase * TAU * 2.0) * amp * bright * env
		var s: int = clampi(int(round(val * 32767.0)), -32768, 32767)
		buf.encode_s16(pos, s)
		pos += 2
		phase += cur_freq * inv_sr


func _append_silence_pcm(buf: PackedByteArray, dur: float) -> void:
	var frames: int = maxi(1, int(float(SAMPLE_RATE) * dur))
	var old_size: int = buf.size()
	buf.resize(old_size + frames * 2)
	for pos in range(old_size, buf.size(), 2):
		buf.encode_s16(pos, 0)


func _build_wav_from_pcm(buf: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav


func _synthesize_spec(key: String) -> AudioStreamWAV:
	var buf := PackedByteArray()
	if key.begins_with("combo_"):
		# combo_<idx>_<f|n>
		var parts: PackedStringArray = key.split("_")
		var idx: int = clampi(int(parts[1]) if parts.size() > 1 else 0, 0, COMBO_SCALE_HZ.size() - 1)
		var is_flash: bool = parts.size() > 2 and parts[2] == "f"
		var base_hz: float = COMBO_SCALE_HZ[idx]
		if is_flash:
			_append_tone_pcm(buf, 1850.0, 0.045, 0.22, 1280.0, 0.48)
			_append_tone_pcm(buf, base_hz, 0.08, 0.26, -1.0, 0.28)
			_append_tone_pcm(buf, base_hz * 1.498, 0.15, 0.24, -1.0, 0.32)
		else:
			_append_tone_pcm(buf, base_hz, 0.075, 0.22, -1.0, 0.18)
			_append_tone_pcm(buf, base_hz * 1.25, 0.12, 0.24, -1.0, 0.20)
	elif key.begins_with("pitch_"):
		var pat: String = key.substr(6)
		for i in range(pat.length()):
			var is_high: bool = pat[i] == "H"
			_append_tone_pcm(buf, 523.25 if is_high else 329.63, 0.21, 0.28)
			_append_silence_pcm(buf, 0.06)
	else:
		match key:
			"ok":
				_append_tone_pcm(buf, 587.33, 0.08, 0.24)
				_append_tone_pcm(buf, 880.0, 0.16, 0.26)
			"wrong":
				_append_tone_pcm(buf, 220.0, 0.14, 0.28, 155.0)
			"shield_break":
				_append_tone_pcm(buf, 1480.0, 0.055, 0.22, 620.0, 0.42)
				_append_tone_pcm(buf, 920.0, 0.09, 0.18, 340.0, 0.36)
			"thunder":
				_append_tone_pcm(buf, 1260.0, 0.04, 0.20, 280.0, 0.55)
				_append_tone_pcm(buf, 180.0, 0.12, 0.24, 95.0, 0.30)
			"sakura_wave":
				_append_tone_pcm(buf, 783.99, 0.07, 0.20, 1174.66, 0.26)
				_append_tone_pcm(buf, 1046.50, 0.11, 0.20, 1567.98, 0.22)
			"revenge_kill":
				_append_tone_pcm(buf, 440.0, 0.06, 0.24, 880.0, 0.34)
				_append_tone_pcm(buf, 1318.51, 0.16, 0.28, -1.0, 0.32)
			"tick_danger":
				_append_tone_pcm(buf, 135.0, 0.045, 0.16, 95.0, 0.08)
				_append_silence_pcm(buf, 0.03)
				_append_tone_pcm(buf, 110.0, 0.035, 0.11, 80.0, 0.06)
			"slash":
				_append_tone_pcm(buf, 920.0, 0.10, 0.20, 260.0)
			"tap":
				_append_tone_pcm(buf, 460.0, 0.045, 0.16)
			"parry_clash":
				_append_tone_pcm(buf, 2420.0, 0.035, 0.24, 1560.0, 0.55)
				_append_tone_pcm(buf, 1318.51, 0.09, 0.24, 1975.53, 0.38)
				_append_tone_pcm(buf, 880.0, 0.14, 0.22, -1.0, 0.28)
			"ult_frost":
				_append_tone_pcm(buf, 1567.98, 0.09, 0.24, 1046.50, 0.42)
				_append_tone_pcm(buf, 2093.00, 0.16, 0.26, 1318.51, 0.45)
				_append_tone_pcm(buf, 523.25, 0.22, 0.20, 392.00, 0.25)
			"ult_revenge":
				_append_tone_pcm(buf, 185.0, 0.10, 0.28, 370.0, 0.52)
				_append_tone_pcm(buf, 440.0, 0.14, 0.26, 880.0, 0.44)
				_append_tone_pcm(buf, 1174.66, 0.20, 0.26, -1.0, 0.36)
			"ult_sakura":
				_append_tone_pcm(buf, 659.25, 0.06, 0.22, 987.77, 0.30)
				_append_tone_pcm(buf, 987.77, 0.08, 0.24, 1318.51, 0.32)
				_append_tone_pcm(buf, 1567.98, 0.18, 0.26, 2093.00, 0.34)
			"ult_flash":
				_append_tone_pcm(buf, 1680.0, 0.05, 0.25, 320.0, 0.60)
				_append_tone_pcm(buf, 220.0, 0.11, 0.28, 110.0, 0.40)
				_append_tone_pcm(buf, 1318.51, 0.18, 0.26, 1760.0, 0.45)
			_:
				_append_tone_pcm(buf, 460.0, 0.045, 0.16)
	return _build_wav_from_pcm(buf)


func get_or_build_wav(key: String) -> AudioStreamWAV:
	if _wav_cache.has(key):
		return _wav_cache[key] as AudioStreamWAV
	var wav: AudioStreamWAV = _synthesize_spec(key)
	_wav_cache[key] = wav
	return wav


func _play_cached(key: String) -> void:
	if _pool.is_empty() or not SaveManager.is_sfx_enabled():
		return
	var wav: AudioStreamWAV = get_or_build_wav(key)
	if wav == null:
		return
	var player: AudioStreamPlayer = null
	for i in range(_pool.size()):
		var cand: AudioStreamPlayer = _pool[(_pool_idx + i) % _pool.size()]
		if not cand.playing:
			player = cand
			_pool_idx = (_pool_idx + i + 1) % _pool.size()
			break
	if player == null:
		player = _pool[_pool_idx]
		_pool_idx = (_pool_idx + 1) % _pool.size()
	player.stream = wav
	player.play()


func play_pitch_pattern(pattern: Array) -> void:
	if _pool.is_empty() or pattern.is_empty():
		return
	var pat_key: String = "pitch_"
	for step in pattern:
		pat_key += "H" if str(step) == "H" else "L"
	_play_cached(pat_key)


func play_ok() -> void:
	_play_cached("ok")


func play_combo_ok(combo_count: int, is_flash: bool = false) -> void:
	var idx: int = clampi(maxi(0, combo_count - 1), 0, COMBO_SCALE_HZ.size() - 1)
	var key: String = "combo_%d_%s" % [idx, "f" if is_flash else "n"]
	_play_cached(key)


func play_wrong() -> void:
	_play_cached("wrong")


func play_shield_break() -> void:
	_play_cached("shield_break")


func play_thunder() -> void:
	_play_cached("thunder")


func play_sakura_wave() -> void:
	_play_cached("sakura_wave")


func play_revenge_kill() -> void:
	_play_cached("revenge_kill")


func play_tick_danger() -> void:
	_play_cached("tick_danger")


func play_slash() -> void:
	_play_cached("slash")


func play_tap() -> void:
	_play_cached("tap")


func play_parry_clash() -> void:
	_play_cached("parry_clash")


func play_ultimate_burst(archetype: String = "flash") -> void:
	match archetype:
		"frost":
			_play_cached("ult_frost")
		"revenge":
			_play_cached("ult_revenge")
		"sakura":
			_play_cached("ult_sakura")
		_:
			_play_cached("ult_flash")
