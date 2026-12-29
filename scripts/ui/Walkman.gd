extends Node

## A timer owns each silent interval. Speech advances on VoicePlayer completion.
signal changed
enum Phase { ORIGINAL, SHADOW, CHINESE, REPLAY }
const SPEEDS := [0.8, 1.0, 1.2]
const ROUNDS := [1, 2, 3, 0]
const MINUTES := [0, 5, 10, 20, 30, 60]

var tracks: Array[Dictionary] = []
var index := 0
var lap := 1
var speed := 1
var rounds := 0
var minutes := 0
var phase := Phase.ORIGINAL
var running := false
var status := ""
var silent_fallback := false
var interval := Timer.new()
var deadline := Timer.new()
var waiting_voice := false


func _ready() -> void:
	for timer in [interval, deadline]:
		timer.one_shot = true
		timer.ignore_time_scale = true
		add_child(timer)
	interval.timeout.connect(advance)
	deadline.timeout.connect(stop.bind("定时结束"))
	VoicePlayer.speech_finished.connect(_finished)
	VoicePlayer.study_muted.connect(stop.bind("语音或听力已关闭"))


static func blocked() -> String:
	if not VoicePlayer.is_voice_enabled():
		return "语音已关闭，请在设置中开启语音"
	if not SaveManager.listening_questions_enabled():
		return "听力已关闭，请在设置中开启听力题"
	return ""


static func playlist(source: int, uid: String) -> Array[Dictionary]:
	var ids := []
	match source:
		0:
			var unit := DataManager.get_unit(uid)
			if unit.is_empty() or not SaveManager.is_unit_unlocked(uid):
				return []
			ids = unit.vocab_ids + unit.drill_ids + unit.grammar_ids
			# The last nine recorded N4 dialogues have no assigned curriculum unit.
			if unit.tier == "n4" and uid == DataManager.get_tier_unit_ids("n4").back():
				for n in range(12, 21):
					ids.append("ck-4-%02d" % n)
		1:
			ids = SaveManager.get_wordbook_ids()
		2:
			for card in SaveManager.get_due_review_summary().cards:
				ids.append(card.id)
	var seen := {}
	var result: Array[Dictionary] = []
	for id in ids:
		if seen.has(id):
			continue
		seen[id] = true
		var e := DataManager.get_vocab_by_id(id)
		if e.is_empty():
			e = DataManager.get_grammar_by_id(id)
		if e.is_empty():
			e = RoguelikeRun.find_entry_by_id(id)
		if e.is_empty():
			continue
		var jp := str(e.get("surface", ""))
		var zh := str(e.get("meaning_zh", e.get("meaning", "")))
		var reading := str(e.get("reading", ""))
		if e.has("meaning_zh"):
			zh = RoguelikeRun._clean_meaning(e)
		if e.has("pattern") or e.get("source") == "grammar":
			jp = e.get("example_jp", "")
			zh = e.get("example_zh", "")
			reading = ""
		elif e.get("source") == "cloze":
			jp = e.example_jp
			reading = ""
		elif e.get("source") == "kana":
			jp = jp.get_slice(" / ", 0)
			zh = _kana_zh(str(id), reading)
		if jp == "" or zh == "":
			continue
		var resolved: String = VoicePlayer.resolve_clip_key(str(id), reading, jp)
		var key: String = resolved if resolved != "" else str(id)
		result.append({"id": id, "key": key, "jp": jp, "zh": zh, "reading": reading})
	return result


static func _kana_zh(item_id: String, reading: String) -> String:
	var rom := item_id.trim_prefix("kana-") if item_id.begins_with("kana-") else reading
	var kana_data: Dictionary = DataManager.kana
	for row in kana_data.get("basic", []):
		if str(row.get("romaji", "")) == rom:
			var memo := str(row.get("mnemonic", "")).strip_edges()
			if memo != "":
				return "清音 · " + memo
	for row in kana_data.get("dakuten", []):
		if str(row.get("romaji", "")) == rom:
			var mark := str(row.get("mark", "゛"))
			var kind := "半浊音" if mark == "゜" else "浊音"
			return "%s · %s 加 %s" % [kind, str(row.get("base", "")), mark]
	for row in kana_data.get("yoon", []):
		if str(row.get("romaji", "")) == rom:
			return "拗音 · %s 拼 %s" % [str(row.get("base", "")), str(row.get("small", ""))]
	return "五十音假名 " + reading


func stop(reason := "") -> void:
	running = false
	waiting_voice = false
	silent_fallback = false
	interval.stop()
	deadline.stop()
	VoicePlayer.stop()
	status = reason
	changed.emit()


func start() -> void:
	if tracks.is_empty() or blocked() != "":
		stop(blocked() if blocked() != "" else "列表为空")
		return
	lap = 1
	deadline.stop()
	running = true
	if minutes > 0:
		deadline.start(MINUTES[minutes] * 60.0)
	_play(Phase.ORIGINAL)


func skip(delta: int) -> void:
	if tracks.is_empty():
		return
	index = posmod(index + delta, tracks.size())
	if running:
		_play(Phase.ORIGINAL)
	else:
		status = ""
		phase = Phase.ORIGINAL
		changed.emit()


func _finished() -> void:
	if running and waiting_voice:
		waiting_voice = false
		interval.start(0.2)


func advance() -> void:
	if not running:
		return
	if phase == Phase.REPLAY:
		index += 1
		if index == tracks.size():
			index = 0
			if ROUNDS[rounds] != 0 and lap >= ROUNDS[rounds]:
				stop("本次连播已完成")
				return
			lap += 1
		_play(Phase.ORIGINAL)
	else:
		_play(phase + 1)


func _play(next: int) -> void:
	interval.stop()
	VoicePlayer.stop()
	waiting_voice = false
	silent_fallback = false
	if blocked() != "":
		stop(blocked())
		return
	phase = next
	var item := tracks[index]
	var rate: float = SPEEDS[speed]
	var seconds := clampf(item.jp.length() * 0.32 + 1.2, 2.0, 12.0) / rate
	match phase:
		Phase.SHADOW:
			status = "留白跟读  ·  轮到你了"
		Phase.CHINESE:
			status = "中文释义"
			waiting_voice = VoicePlayer.play_chinese(item.zh, rate)
			if not waiting_voice:
				status += "  ·  无中文语音，显示文字"
			seconds = clampf(item.zh.length() * 0.22, 2.2, 10.0)
		_:
			status = "日语原声" if phase == Phase.ORIGINAL else "日语复读"
			var spoken := str(item.reading) if str(item.id).begins_with("reader:") else str(item.jp)
			var played := VoicePlayer.play_jp(item.key, spoken, false, false, rate)
			waiting_voice = played and (VoicePlayer.is_mp3_active() or VoicePlayer.is_tts_active())
			if VoicePlayer.is_tts_active():
				status += "  ·  缺录音，系统日语"
			elif played:
				status += "  ·  " + VoicePlayer.get_voice_label(item.key)
			else:
				silent_fallback = true
				status += "  ·  无录音及日语语音，默读"
	if not waiting_voice:
		interval.start(seconds)
	changed.emit()
