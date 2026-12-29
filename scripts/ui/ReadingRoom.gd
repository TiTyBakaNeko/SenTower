extends Control

const T = preload("res://scripts/core/ThemeFactory.gd")
const Player = preload("res://scripts/ui/Walkman.gd")
const TIERS := ["kana", "n5", "n4", "n3", "n2", "n1"]
var audio_mode := false
var player := Player.new()
var stack := VBoxContainer.new()
var body := VBoxContainer.new()
var scroll := ScrollContainer.new()
var foot := VBoxContainer.new()
var tier := ""
var chapter := ""
var unit_id := ""
var ruby := true
var answers := {}
var quiz_orders := {}
var tab_read: Button
var tab_audio: Button
var gloss: Label
var star: Button
var selected := {}
var source := 0
var choosing := false
var status: Label
var headline: Label
var reading: Label
var meaning: Label
var progress: Label
var play: Button
var options: Array[Button] = []


func _ready() -> void:
	name = "ReadingRoom"
	VoicePlayer.stop()
	add_child(player)
	player.changed.connect(_sync)
	unit_id = SaveManager.get_current_unit_id()
	if not SaveManager.is_unit_unlocked(unit_id):
		unit_id = "n5-u01"
	tier = DataManager.get_unit(unit_id).tier
	ruby = SaveManager.is_furigana_on()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = T.PAPER_IVORY
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stack.offset_left = 42
	stack.offset_right = -42
	stack.offset_top = 46 + MobileShell.get_safe_insets().top
	stack.offset_bottom = -52 - MobileShell.get_safe_insets().bottom
	stack.add_theme_constant_override("separation", 24)
	add_child(stack)
	var nav := _row(stack)
	_button(nav, "返回", back)
	tab_read = _button(nav, "分级阅读", switch_mode.bind(false))
	tab_audio = _button(nav, "磨耳朵", switch_mode.bind(true))
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	T.setup_touch_scroll(scroll)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	scroll.add_child(body)
	stack.add_child(foot)
	foot.add_theme_constant_override("separation", 16)
	switch_mode(audio_mode)


func _exit_tree() -> void:
	VoicePlayer.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		player.stop("已停止")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func back() -> void:
	if chapter != "" or choosing:
		switch_mode(audio_mode)
	else:
		player.stop()
		queue_free()


func switch_mode(audio: bool) -> void:
	player.stop()
	audio_mode = audio
	chapter = ""
	choosing = false
	if is_instance_valid(tab_read) and is_instance_valid(tab_audio):
		T.style_tactical_btn(tab_read, "dusk" if not audio else "secondary", 30, 23, 0, 10, 10)
		T.style_tactical_btn(tab_audio, "dusk" if audio else "secondary", 30, 23, 0, 10, 10)
	if audio:
		_audio()
	else:
		_library()


func _clear() -> void:
	VoicePlayer.stop()
	for box in [body, foot]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	scroll.scroll_vertical = 0


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


func _card(parent: Control, color := T.CARD_WHITE) -> VBoxContainer:
	var card := T.make_paper_card(28, 28, 30, color)
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	card.add_child(box)
	return box


func _label(parent: Control, caption: String, px := 30, color := T.INK_PRIMARY, jp := false) -> Label:
	var l := T.make_label(caption, px, color, px >= 36, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	if jp:
		l.add_theme_font_override("font", T.get_jp_font())
	parent.add_child(l)
	return l


func _button(parent: Control, caption: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = caption
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 92
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	T.style_tactical_btn(b, "primary" if primary else "secondary", 30, 23, 0, 10, 10)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _tiers() -> void:
	var row := _row(body)
	for id in TIERS:
		_button(row, "假名" if id == "kana" else id.to_upper(), _select_tier.bind(id), tier == id)


func _select_tier(id: String) -> void:
	tier = id
	_library()


func _library() -> void:
	_clear()
	_label(body, "选择单元" if choosing else "分级阅读", 50)
	_tiers()
	_label(body, "跟随课程进度解锁" if choosing else "每卷首课开放时解锁一篇  ·  每篇 2 题", 27, T.INK_SECONDARY)
	for c in DataManager.get_tier(tier).chapters:
		if choosing:
			_label(body, c.short_title, 32, T.SAGE)
			for unit in c.units:
				var open := SaveManager.is_unit_unlocked(unit.id)
				var btn := _button(body, unit.title + ("" if open else "  ·  未解锁"), _choose.bind(unit.id))
				btn.disabled = not open
		else:
			var open := SaveManager.is_unit_unlocked(c.units[0].id)
			var book: Dictionary = DataManager.reader_data().books[c.id]
			var title := "%s    ·    %s" % [c.short_title, book.title]
			var b := _button(body, title if open else title + "   /   未解锁", read_book.bind(c))
			b.disabled = not open
			b.custom_minimum_size.y = 132


func read_book(c: Dictionary) -> void:
	if not SaveManager.is_unit_unlocked(c.units[0].id):
		return
	chapter = c.id
	answers.clear()
	_roll_quiz_orders(DataManager.reader_data().books[chapter].quiz.size())
	_render_book()


func _roll_quiz_orders(count: int) -> void:
	quiz_orders.clear()
	for i in count:
		var order := [1, 2]
		order.shuffle()
		quiz_orders[i] = order


func _render_book() -> void:
	_clear()
	var book: Dictionary = DataManager.reader_data().books[chapter]
	_label(body, "%s   /   %s" % [chapter.to_upper(), book.title], 45)
	var tools := _row(body)
	_button(tools, "注音  ·  " + ("开" if ruby else "关"), _toggle_ruby, ruby)
	_button(tools, "读后小测  ·  2 题", _jump_quiz)
	var hint := Player.blocked()
	if hint == "" and not VoicePlayer.has_japanese_tts():
		hint = "未检测到日语语音包，暂用文字跟读"
	_label(body, hint if hint != "" else "点词查义  ·  点朗读听整句", 27, T.INK_SECONDARY)
	for i in book.lines.size():
		var tokens: Array = book.lines[i]
		var line := _card(body)
		var row := _row(line)
		_label(row, "第 %d 句" % (i + 1), 27, T.SAGE)
		var listen := _button(row, "朗读" if hint == "" else "文字跟读", _speak.bind("".join(tokens)))
		listen.disabled = hint != ""
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 12)
		line.add_child(flow)
		for j in tokens.size():
			if tokens[j] in ["、", "。", "？"]:
				continue
			var suffix := ""
			if j + 1 < tokens.size() and tokens[j + 1] in ["、", "。", "？"]:
				suffix = tokens[j + 1]
			_token(flow, tokens[j], suffix, tokens[j + 1] if j + 1 < tokens.size() else "")
	var box := _card(foot, T.SAGE_SOFT)
	gloss = _label(box, "点按日语单词查看读音和释义", 31)
	star = _button(box, "收藏到生词本", _save_word)
	star.hide()
	var quiz := _card(body)
	quiz.name = "Quiz"
	_label(quiz, "读后小测", 40)
	for i in book.quiz.size():
		var q: Array = book.quiz[i]
		_label(quiz, "%d   %s？" % [i + 1, q[0]], 32)
		var row := _row(quiz)
		if not quiz_orders.has(i):
			var init_order := [1, 2]
			init_order.shuffle()
			quiz_orders[i] = init_order
		var order: Array = quiz_orders[i]
		var answered := answers.has(i)
		var picked_n: int = int(answers.get(i, -1))
		for n in order:
			var label_txt: String = str(q[n])
			var b := _button(row, label_txt, _answer.bind(i, n))
			b.disabled = answered
			if answered:
				var is_correct_opt: bool = (n == 1)
				var is_picked: bool = (picked_n == n)
				var bg_col := T.PAPER_SAND
				var bd_col := T.CARD_BORDER_SOFT
				var fg_col := T.INK_MUTED
				if is_picked and is_correct_opt:
					b.text = label_txt + "  ✓"
					bg_col = T.SAGE
					bd_col = T.SAGE
					fg_col = Color("#FFFFFF")
				elif is_picked and not is_correct_opt:
					b.text = label_txt + "  ✗"
					bg_col = T.CORAL_DARK
					bd_col = T.CORAL_DARK
					fg_col = Color("#FFFFFF")
				elif not is_picked and is_correct_opt:
					b.text = label_txt + "  ✓"
					bg_col = T.SAGE_SOFT
					bd_col = T.SAGE
					fg_col = Color("#2E5C56")
				var sb := T.make_paper_card_style(bg_col, bd_col, 23, 10, 10, 2, 0, 0.0)
				b.add_theme_stylebox_override("disabled", sb)
				b.add_theme_color_override("font_disabled_color", fg_col)
		if answered:
			var ok: bool = (picked_n == 1)
			_label(quiz, "✓ 答对了" if ok else "✗ 正确答案  ·  " + q[1], 30, Color("#2E5C56") if ok else T.CORAL_DARK)
	if answers.size() == 2:
		var hits: int = answers.values().count(1)
		_label(quiz, "答对 %d / 2 题" % hits, 36, Color("#2E5C56") if hits == 2 else T.INK_PRIMARY)
		_button(quiz, "重新答题", _retry)


func _token(flow: HFlowContainer, word: String, suffix: String, following: String) -> void:
	var e := DataManager.reader_word(word)
	if word == "何" and following == "を":
		e.reading = "なに"
	var font := T.get_jp_font()
	var width := font.get_string_size(word + suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, 39).x
	var hint := str(e.reading) if e.reading != word else ""
	if ruby:
		width = maxf(width, font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x)
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(maxf(66, width + 10), 100 if ruby else 84)
	b.pressed.connect(_lookup.bind(e))
	flow.add_child(b)
	var face := T.make_label(word + suffix, 39, T.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	face.add_theme_font_override("font", font)
	face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.offset_top = 30 if ruby else 0
	b.add_child(face)
	if ruby and hint != "":
		var kana := T.make_label(hint, 23, T.SAGE, false, HORIZONTAL_ALIGNMENT_CENTER)
		kana.add_theme_font_override("font", font)
		kana.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
		kana.offset_right = -39 if suffix != "" else 0
		b.add_child(kana)


func _lookup(e: Dictionary) -> void:
	selected = e
	gloss.text = e.surface + ("   ·   " + e.reading if e.reading != e.surface else "") + "\n" + e.meaning
	star.show()
	star.text = "移出收藏" if SaveManager.is_in_wordbook(e.id) else "收藏到生词本"


func _save_word() -> void:
	SaveManager.toggle_wordbook(selected.id)
	_lookup(selected)


func _speak(sentence: String) -> void:
	if Player.blocked() != "" or not VoicePlayer.play_jp("", sentence, false, true):
		gloss.text = Player.blocked() if Player.blocked() != "" else "没有日语语音，请按文字跟读"
		star.hide()


func _toggle_ruby() -> void:
	var offset := scroll.scroll_vertical
	ruby = not ruby
	_render_book()
	scroll.set_deferred("scroll_vertical", offset)


func _jump_quiz() -> void:
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _answer(i: int, n: int) -> void:
	if not answers.has(i):
		answers[i] = n
		_render_book()
		_jump_quiz.call_deferred()


func _retry() -> void:
	answers.clear()
	if chapter != "":
		_roll_quiz_orders(DataManager.reader_data().books[chapter].quiz.size())
	_render_book()
	_jump_quiz.call_deferred()


func _choose(id: String) -> void:
	unit_id = id
	switch_mode(true)


func _pick_source(n: int) -> void:
	source = n
	switch_mode(true)


func _units() -> void:
	player.stop()
	choosing = true
	tier = DataManager.get_unit(unit_id).tier
	_library()


func _audio() -> void:
	_clear()
	_label(body, "离线磨耳朵", 50)
	var row := _row(body)
	for i in 3:
		_button(row, ["按单元", "生词本", "待复习"][i], _pick_source.bind(i), source == i)
	if source == 0:
		_button(body, unit_id.to_upper() + "   ·   " + DataManager.get_unit(unit_id).short_title + "    ›", _units)
	player.tracks = Player.playlist(source, unit_id)
	player.index = 0
	player.phase = Player.Phase.ORIGINAL
	var panel := _card(body)
	progress = _label(panel, "", 28, T.INK_SECONDARY)
	headline = _label(panel, "", 54, T.INK_PRIMARY, true)
	headline.custom_minimum_size.y = 155
	headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reading = _label(panel, "", 32, T.SAGE, true)
	meaning = _label(panel, "", 32)
	meaning.custom_minimum_size.y = 105
	status = _label(panel, "", 30, T.CORAL_DARK)
	var settings := _card(body, T.SAGE_SOFT)
	_label(settings, "日语原声    /    留白跟读    /    中文释义    /    日语复读", 27)
	var opts := _row(settings)
	options.clear()
	for i in 3:
		options.append(_button(opts, "", _setting.bind(i)))
	_label(settings, "停止后可调整语速、整表循环和定时", 26, T.INK_SECONDARY)
	var clips := 0
	for track in player.tracks:
		if VoicePlayer.has_clip(track.key):
			clips += 1
	if not player.tracks.is_empty():
		_label(body, "离线录音 %d / %d  ·  缺音时用系统语音，无语音包时显示文字" % [clips, player.tracks.size()], 26, T.INK_SECONDARY)
	var controls := _row(foot)
	_button(controls, "上一条", player.skip.bind(-1))
	play = _button(controls, "开始", _toggle_play, true)
	_button(controls, "下一条", player.skip.bind(1))
	_sync()


func _toggle_play() -> void:
	if player.running:
		player.stop("已停止")
	else:
		player.start()


func _setting(i: int) -> void:
	match i:
		0: player.speed = (player.speed + 1) % Player.SPEEDS.size()
		1: player.rounds = (player.rounds + 1) % Player.ROUNDS.size()
		2: player.minutes = (player.minutes + 1) % Player.MINUTES.size()
	_sync()


func _sync() -> void:
	if not audio_mode or choosing or not is_instance_valid(play):
		return
	var count := player.tracks.size()
	var rounds: int = Player.ROUNDS[player.rounds]
	var mins: int = Player.MINUTES[player.minutes]
	options[0].text = "语速 %.1f×" % Player.SPEEDS[player.speed]
	options[1].text = "循环 %d 遍" % rounds if rounds else "无限循环"
	options[2].text = "定时 %d 分" % mins if mins else "定时关闭"
	for b in options:
		b.disabled = player.running
	play.text = "停止" if player.running else "开始"
	play.disabled = count == 0 or Player.blocked() != ""
	status.text = Player.blocked() if Player.blocked() != "" else player.status
	if count == 0:
		headline.text = ["单元暂无内容", "还没有生词", "暂无到期复习"][source]
		meaning.text = ["请切换单元", "在分级阅读中点词收藏", "稍后再来，或改听单元"][source]
		return
	var item := player.tracks[player.index]
	progress.text = "第 %d 遍    ·    %02d   /   %02d" % [player.lap, player.index + 1, count]
	headline.text = item.jp
	reading.text = item.reading if item.reading != item.jp else ""
	if not player.running or player.phase >= Player.Phase.CHINESE:
		meaning.text = item.zh
	elif player.phase == Player.Phase.SHADOW:
		meaning.text = "请跟读一遍"
	elif player.silent_fallback:
		meaning.text = "请先默读一遍"
	else:
		meaning.text = "先听，再跟读"
