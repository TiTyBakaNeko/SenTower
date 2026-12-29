extends Control

const T = preload("res://scripts/core/ThemeFactory.gd")
const FORMS := ["masu", "te", "nai", "ta", "potential", "passive", "causative"]
var uid: String
var deck: Array[Dictionary] = []
var step: int
var body: VBoxContainer
var foot: VBoxContainer
var bar: ProgressBar
var heading: Label
var scroll: ScrollContainer
var verbs: Array[Dictionary] = []
var verb_index := 0
var revealed := false
var topic := false
var answer := ""
var kana := {}
var pitch := {}


static func groups(count: int) -> Array[int]:
	var n := maxi(1, ceili(count / 8.0))
	var ends: Array[int] = []
	for i in n:
		ends.append(ceili(float(count * (i + 1)) / n))
	return ends


func open(unit: Dictionary) -> void:
	uid = unit.id
	for k in DataManager.get_basic_kana() + DataManager.get_dakuten_kana() + DataManager.get_yoon_kana():
		var key := "kana-" + str(k.romaji)
		if not kana.has(key):
			kana[key] = k
	for p in DataManager.get_pitch_pairs():
		pitch[p.id] = p
	var seen := {}
	for id in unit.vocab_ids + unit.grammar_ids:
		if seen.has(id):
			continue
		seen[id] = true
		var entry := DataManager.get_vocab_by_id(id)
		if entry.is_empty():
			entry = DataManager.get_grammar_by_id(id)
		if entry.is_empty():
			entry = RoguelikeRun.find_entry_by_id(id)
		if not entry.is_empty():
			deck.append(entry)
	for v in DataManager.verbs_core:
		if not str(v.group).contains("adj"):
			verbs.append(v)
	step = clampi(SaveManager.lesson_step(uid), -1, deck.size())
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = T.PAPER_IVORY
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stack.offset_left = 48
	stack.offset_right = -48
	stack.offset_top = 60 + MobileShell.get_safe_insets().top
	stack.offset_bottom = -64 - MobileShell.get_safe_insets().bottom
	stack.add_theme_constant_override("separation", 26)
	add_child(stack)
	var top := row(stack)
	button(top, "← 返回", queue_free)
	button(top, "动词活用", toggle_topic)
	button(top, "直接战斗", battle)
	heading = label(stack, unit.title, 34)
	bar = ProgressBar.new()
	bar.max_value = maxi(1, deck.size())
	bar.show_percentage = false
	bar.custom_minimum_size.y = 14
	bar.add_theme_stylebox_override("background", T.make_flat_badge(T.CARD_BORDER, Color.TRANSPARENT, 8, 0, 0, 0))
	bar.add_theme_stylebox_override("fill", T.make_flat_badge(T.SAGE, Color.TRANSPARENT, 8, 0, 0, 0))
	stack.add_child(bar)
	var card := T.make_paper_card(40, 44, 36, T.CARD_WHITE, T.CARD_BORDER, 16)
	card.size_flags_vertical = SIZE_EXPAND_FILL
	stack.add_child(card)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	T.setup_touch_scroll(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 32)
	scroll.add_child(body)
	foot = VBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	stack.add_child(foot)
	render()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if topic:
			toggle_topic()
		else:
			queue_free()


func row(parent: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	parent.add_child(h)
	return h


func label(parent: Control, txt: String, px := 32, color := T.INK_PRIMARY, jp := false) -> Label:
	var l := T.make_label(txt, px, color, px >= 34, HORIZONTAL_ALIGNMENT_CENTER)
	if jp:
		l.add_theme_font_override("font", T.get_jp_font(true))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(l)
	return l


func button(parent: Control, txt: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = txt
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 104
	T.style_tactical_btn(b, "primary" if primary else "secondary", 32, 24, 0, 14, 14)
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


func listen(parent: Control, id: String, jp: String, title := "") -> void:
	var voice := VoicePlayer.get_voice_label(id)
	var b := button(parent, title if title != "" else "听读  ·  " + (voice if voice != "" else "系统日语"), Callable())
	b.disabled = not VoicePlayer.is_voice_enabled()
	if b.disabled and title == "":
		b.text = "语音已关闭"
	elif title == "":
		var sp_ic := LineIcon.create("speaker", Vector2(28, 28), T.INK_PRIMARY, 2.4, false)
		sp_ic.position = Vector2(28, 38)
		sp_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sp_ic)
	b.pressed.connect(func():
		if not VoicePlayer.play_jp(id, jp):
			b.disabled = true
			b.tooltip_text = "需安装日语语音包"
			b.text = "暂无日语语音" if title == "" else title + "（无语音）"
	)


func render() -> void:
	for parent in [body, foot]:
		for child in parent.get_children():
			parent.remove_child(child)
			child.queue_free()
	scroll.scroll_vertical = 0
	bar.value = deck.size() if step < 0 else step
	if topic:
		show_verb()
		return
	if deck.is_empty():
		heading.text = "本课暂无微课"
		return
	if step == -1:
		heading.text = "本课预习完成"
		body.add_child(LineIcon.create("star", Vector2(114, 114), T.AMBER, 4, true))
		body.get_child(-1).size_flags_horizontal = SIZE_SHRINK_CENTER
		label(body, "预习破晓", 68, T.CORAL)
		label(body, "本课下一战，前 3 次答对伤害 +8%\n进入本课即消耗，不能叠加。")
		button(foot, "带着破晓出战", battle, true)
		return
	if step == deck.size():
		heading.text = "最后一问  ·  答对获得预习破晓"
		var item := deck[0]
		label(body, item.surface, 82, T.INK_PRIMARY, true)
		quiz(item, "meaning_zh" if item.has("meaning_zh") else "meaning")
		return
	var ends := groups(deck.size())
	var group := 0
	while step >= ends[group]:
		group += 1
	var start := ends[group - 1] if group else 0
	heading.text = "%s   ·   第 %d / %d 组    %d / %d" % [DataManager.get_unit(uid).short_title, group + 1, ends.size(), step - start + 1, ends[group] - start]
	var item := deck[step]
	if item.has("pattern"):
		grammar(item)
	else:
		word(item)


func word(item: Dictionary) -> void:
	var id: String = item.id
	var k: Dictionary = kana.get(id, {})
	var rd := str(item.reading)
	label(body, "五十音" if not k.is_empty() else str(item.level) + "   /   词汇", 30, T.DUSK_BLUE)
	label(body, item.surface, 100 if item.surface.length() <= 7 else 66, T.INK_PRIMARY, true)
	if k.is_empty():
		label(body, rd, 52, T.DUSK_BLUE, true)
		var p: Dictionary = pitch.get(id, {})
		if p.is_empty() and DataManager.lesson_pitch.has(id):
			var nucleus := int(DataManager.lesson_pitch[id])
			var mora: Array[String] = []
			for c in rd:
				if c in "ゃゅょぁぃぅぇぉャュョァィゥェォ" and not mora.is_empty():
					mora[-1] += c
				else:
					mora.append(c)
			var pattern: Array[String] = []
			for i in mora.size():
				var high := (i == 0) if nucleus == 1 else (i > 0 and (nucleus == 0 or i < nucleus))
				pattern.append("H" if high else "L")
			p = {"pitch_nucleus": nucleus, "mora": mora, "pitch_pattern": pattern}
		if not p.is_empty():
			draw_pitch(p)
		else:
			label(body, "音调核未收录", 26, T.INK_SECONDARY)
	var spoken := str(k.get("hira", rd))
	if VoicePlayer.is_voice_enabled() and VoicePlayer.has_clip(id) and VoicePlayer.has_japanese_tts():
		var voices := row(body)
		listen(voices, id, spoken)
		button(voices, "听读  ·  系统日语", func():
			VoicePlayer.play_jp(id, spoken, false, true)
		)
	else:
		listen(body, id, spoken)
	if revealed:
		if k.is_empty():
			label(body, str(item.get("meaning_zh", item.meaning)).replace("\\n", " "), 40)
		else:
			label(body, rd + "   ·   " + str(k.get("mnemonic", str(k.get("base", "")) + " + " + str(k.get("small", k.get("mark", ""))))), 38)
			var cmp_keys: Array = compare_keys(k)
			if not cmp_keys.is_empty():
				label(body, "清音   /   浊音   /   拗音     ·     " + ("点按对比" if VoicePlayer.is_voice_enabled() else "语音已关闭"), 28, T.INK_SECONDARY)
				var h := row(body)
				for key in cmp_keys:
					var ref: Dictionary = kana[key]
					listen(h, key, ref.hira, ref.hira + "  " + ref.romaji)
		label(foot, "按第一印象选择  ·  已学卡保留原复习进度", 26, T.INK_SECONDARY)
		var ratings := row(foot)
		for n in [1, 2, 3]:
			button(ratings, ["陌生", "模糊", "认识"][n - 1], advance.bind(n, step), n == 3)
	else:
		button(foot, "翻面看释义" if k.is_empty() else "翻面看助记", reveal, true)


func draw_pitch(p: Dictionary) -> void:
	var chart := HFlowContainer.new()
	chart.alignment = FlowContainer.ALIGNMENT_CENTER
	chart.add_theme_constant_override("h_separation", 10)
	chart.add_theme_constant_override("v_separation", 12)
	body.add_child(chart)
	for i in p.mora.size():
		var high: bool = p.pitch_pattern[i] == "H"
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(92, 76)
		cell.add_theme_stylebox_override("panel", T.make_flat_badge(T.DUSK_SOFT if high else T.PAPER_SAND, Color.TRANSPARENT, 18, 14, 8, 0))
		chart.add_child(cell)
		var l := label(cell, str(p.mora[i]) + (" 高" if high else " 低"), 32, T.DUSK_BLUE if high else T.INK_SECONDARY, true)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var n := int(p.pitch_nucleus)
	label(body, "平板型  ·  无下降核" if n == 0 else "音调核 %d  ·  第 %d 拍后下降" % [n, n], 28, T.DUSK_BLUE)


func compare_keys(k: Dictionary) -> Array:
	var root := str(k.get("base", k.hira))
	for keys in [["ki", "gi", "kya"], ["shi", "ji", "sha"], ["hi", "bi", "hya"], ["ka", "ga", "kya"], ["ku", "gu", "kyu"], ["ko", "go", "kyo"]]:
		if kana["kana-" + keys[0]].hira == root or kana["kana-" + keys[1]].hira == root:
			var combo := str(k.romaji) if k.group == "yoon" else str(keys[2])
			return ["kana-" + keys[0], "kana-" + keys[1], "kana-" + combo]
	# Do not display unrelated consonant groups for vowels / non-dakuten kana.
	return []


func reveal() -> void:
	revealed = true
	render()


func grammar(g: Dictionary) -> void:
	var style := str({"neutral":"通用", "casual":"口语", "written":"书面", "formal":"正式"}.get(g.register, g.register))
	var quiz_field := "connection" if g.connection != "" else "meaning"
	label(body, g.level + "   /   语法   ·   " + style, 30, T.DUSK_BLUE)
	label(body, g.pattern, 60, T.INK_PRIMARY, true)
	if quiz_field == "connection":
		label(body, "接续    ？（请在下题选出正确接续）", 32, T.DUSK_BLUE)
	else:
		label(body, "指示代词  ·  可独立使用", 34, T.DUSK_BLUE)
	label(body, g.meaning, 34)
	var example: String = g.example_jp
	for part in str(g.pattern).replace("・", "～").split("～", false):
		if example.contains(part) and not example.contains("「" + part + "」"):
			example = example.replace(part, "「" + part + "」")
	label(body, example, 38, T.INK_PRIMARY, true)
	label(body, g.example_zh, 28, T.INK_SECONDARY)
	listen(body, g.id, g.example_jp)
	quiz(g, quiz_field)


func quiz(item: Dictionary, field: String) -> void:
	answer = item[field]
	var options := [answer]
	var pool: Array = DataManager.all_grammar if item.has("pattern") else deck
	for other in pool:
		if other.has(field) and other[field] != answer and other[field] != "":
			options.append(other[field])
			break
	options.shuffle()
	var hint := label(foot, "热身  ·  选出本卡接续" if field == "connection" else "热身  ·  选出对应释义", 30, T.DUSK_BLUE)
	for option in options:
		button(foot, option, check.bind(option, step, hint))


func check(choice: String, index: int, hint: Label) -> void:
	if index != step:
		return
	if choice != answer:
		hint.text = "再试一次  ·  不扣分"
		hint.add_theme_color_override("font_color", T.CORAL)
	elif step == deck.size():
		if SaveManager.finish_lesson(uid, step):
			step = -1
			render()
	else:
		advance(3, index)


func advance(rating: int, index: int) -> void:
	if index == step and SaveManager.advance_lesson(uid, index, deck[index], rating):
		revealed = false
		step += 1
		render()


func toggle_topic() -> void:
	topic = not topic
	if topic and step >= 0 and step < deck.size():
		for i in verbs.size():
			if verbs[i].surface == deck[step].get("surface"):
				verb_index = i
				break
	render()


func shift_verb(delta: int) -> void:
	verb_index = posmod(verb_index + delta, verbs.size())
	render()


func show_verb() -> void:
	var v := verbs[verb_index]
	heading.text = "动词活用    %d / %d" % [verb_index + 1, verbs.size()]
	label(body, v.surface + "   ·   " + v.reading, 52, T.INK_PRIMARY, true)
	label(body, Morphology.get_group_label(v.group) + "   /   " + v.meaning, 32, T.DUSK_BLUE)
	for form in FORMS:
		var f := Morphology.conjugate_parts(v, form)
		listen(body, f.reading, f.reading, "%s     %s ＋ %s   →   %s" % [Morphology.get_form_short(form), f.stem, f.ending, f.surface])
	var h := row(foot)
	button(h, "上一个", shift_verb.bind(-1))
	button(h, "回到微课", toggle_topic, true)
	button(h, "下一个", shift_verb.bind(1))


func battle() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	RoguelikeRun.start_unit_run(uid)
	SceneTransition.go_to("res://scenes/RunMapScene.tscn")
