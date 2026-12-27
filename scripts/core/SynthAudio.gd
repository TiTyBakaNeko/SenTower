extends Node

## Autoload V3.5: Procedural offline AudioStreamGenerator synthesizer
## with pitch-escalating combo scale (Do-Re-Mi-Fa-Sol-La-Si-HighDo), JUST PARRY blade chime,
## archetype VFX stingers & subtle ATB danger heartbeat tick.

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

var _player: AudioStreamPlayer = null
var _playback: AudioStreamGeneratorPlayback = null
var _sample_rate: float = 22050.0


func _ready() -> void:
	# Headless dummy audio server tolerates stream setup gracefully
	if DisplayServer.get_name() == "headless":
		return
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = _sample_rate
	stream.buffer_length = 1.2
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	_player.volume_db = -8.0
	add_child(_player)


func _ensure_playing() -> AudioStreamGeneratorPlayback:
	if _player == null or not SaveManager.is_sfx_enabled():
		return null
	if not _player.playing:
		_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	return _playback


func _push_tone(freq: float, dur: float, amp: float = 0.28, slide_to: float = -1.0, bright: float = 0.16) -> void:
	var pb: AudioStreamGeneratorPlayback = _ensure_playing()
	if pb == null:
		return
	var frames: int = int(_sample_rate * dur)
	var avail: int = pb.get_frames_available()
	frames = mini(frames, avail)
	var phase: float = 0.0
	for i in range(frames):
		var t: float = float(i) / maxf(1.0, float(frames))
		var cur_freq: float = freq if slide_to < 0.0 else lerpf(freq, slide_to, t)
		var env: float = minf(1.0, t * 18.0) * minf(1.0, (1.0 - t) * 7.5)
		var val: float = sin(phase * TAU) * amp * env
		val += sin(phase * TAU * 2.0) * amp * bright * env
		pb.push_frame(Vector2(val, val))
		phase += cur_freq / _sample_rate


func _push_silence(dur: float) -> void:
	var pb: AudioStreamGeneratorPlayback = _ensure_playing()
	if pb == null:
		return
	var frames: int = mini(int(_sample_rate * dur), pb.get_frames_available())
	for _i in range(frames):
		pb.push_frame(Vector2.ZERO)


func play_pitch_pattern(pattern: Array) -> void:
	if _player == null:
		return
	for step in pattern:
		var is_high: bool = str(step) == "H"
		var freq: float = 523.25 if is_high else 329.63
		_push_tone(freq, 0.21, 0.28)
		_push_silence(0.06)


func play_ok() -> void:
	if _player == null:
		return
	_push_tone(587.33, 0.08, 0.24)
	_push_tone(880.0, 0.16, 0.26)


func play_combo_ok(combo_count: int, is_flash: bool = false) -> void:
	if _player == null:
		return
	var idx: int = clampi(maxi(0, combo_count - 1), 0, COMBO_SCALE_HZ.size() - 1)
	var base_hz: float = COMBO_SCALE_HZ[idx]
	if is_flash:
		# Crisp metallic katana draw + bright harmonic fifth chord
		_push_tone(1850.0, 0.045, 0.22, 1280.0, 0.48)
		_push_tone(base_hz, 0.08, 0.26, -1.0, 0.28)
		_push_tone(base_hz * 1.498, 0.15, 0.24, -1.0, 0.32)
	else:
		_push_tone(base_hz, 0.075, 0.22, -1.0, 0.18)
		_push_tone(base_hz * 1.25, 0.12, 0.24, -1.0, 0.20)


func play_wrong() -> void:
	if _player == null:
		return
	_push_tone(220.0, 0.14, 0.28, 155.0)


func play_shield_break() -> void:
	if _player == null:
		return
	_push_tone(1480.0, 0.055, 0.22, 620.0, 0.42)
	_push_tone(920.0, 0.09, 0.18, 340.0, 0.36)


func play_thunder() -> void:
	if _player == null:
		return
	_push_tone(1260.0, 0.04, 0.20, 280.0, 0.55)
	_push_tone(180.0, 0.12, 0.24, 95.0, 0.30)


func play_sakura_wave() -> void:
	if _player == null:
		return
	_push_tone(783.99, 0.07, 0.20, 1174.66, 0.26)
	_push_tone(1046.50, 0.11, 0.20, 1567.98, 0.22)


func play_revenge_kill() -> void:
	if _player == null:
		return
	_push_tone(440.0, 0.06, 0.24, 880.0, 0.34)
	_push_tone(1318.51, 0.16, 0.28, -1.0, 0.32)


func play_tick_danger() -> void:
	if _player == null:
		return
	# Subtle low double-heartbeat / clock tick for last 20% ATB
	_push_tone(135.0, 0.045, 0.16, 95.0, 0.08)
	_push_silence(0.03)
	_push_tone(110.0, 0.035, 0.11, 80.0, 0.06)


func play_slash() -> void:
	if _player == null:
		return
	_push_tone(920.0, 0.10, 0.20, 260.0)


func play_tap() -> void:
	if _player == null:
		return
	_push_tone(460.0, 0.045, 0.16)


func play_parry_clash() -> void:
	if _player == null:
		return
	# Metallic katana parry spark + crystalline resonance ring
	_push_tone(2420.0, 0.035, 0.24, 1560.0, 0.55)
	_push_tone(1318.51, 0.09, 0.24, 1975.53, 0.38)
	_push_tone(880.0, 0.14, 0.22, -1.0, 0.28)


func play_ultimate_burst(archetype: String = "flash") -> void:
	if _player == null:
		return
	match archetype:
		"frost":
			_push_tone(1567.98, 0.09, 0.24, 1046.50, 0.42)
			_push_tone(2093.00, 0.16, 0.26, 1318.51, 0.45)
			_push_tone(523.25, 0.22, 0.20, 392.00, 0.25)
		"revenge":
			_push_tone(185.0, 0.10, 0.28, 370.0, 0.52)
			_push_tone(440.0, 0.14, 0.26, 880.0, 0.44)
			_push_tone(1174.66, 0.20, 0.26, -1.0, 0.36)
		"sakura":
			_push_tone(659.25, 0.06, 0.22, 987.77, 0.30)
			_push_tone(987.77, 0.08, 0.24, 1318.51, 0.32)
			_push_tone(1567.98, 0.18, 0.26, 2093.00, 0.34)
		_:
			# Amaterasu Thunder 5-beat crackling chord
			_push_tone(1680.0, 0.05, 0.25, 320.0, 0.60)
			_push_tone(220.0, 0.11, 0.28, 110.0, 0.40)
			_push_tone(1318.51, 0.18, 0.26, 1760.0, 0.45)
