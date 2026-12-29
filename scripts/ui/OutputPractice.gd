extends Control

const T = preload("res://scripts/core/ThemeFactory.gd")
const Kana = preload("res://scripts/core/KanaComposer.gd")
const Drills = preload("res://scripts/core/OutputDrills.gd")
const MODES := ["词语", "活用", "短句", "长句"]
const KANA_ROWS := ["あかさたなはまやらわ", "いきしちにひみ りを", "うくすつぬふむゆるん",
	"えけせてねへめ れー", "おこそとのほもよろっ", "゛゜小ゃゅょ"]
const ROMAN_ROWS := ["qwertyuiop", "asdfghjkl", "zxcvbnm'-"]
const KEY_LABELS := {"゛":"浊音 ゛", "゜":"半浊音 ゜", "小":"小字"}
const KINSOKU_HEAD := "、。，．・！？；：）」』】〉》〕］｝ーぁぃぅぇぉゃゅょっゎァィゥェォャュョッヮヵヶ"
const KINSOKU_TAIL := "（「『【〈《〔［｛"
const SOFT_BREAK_AFTER := "、，。；：！？がをにでとはもの"
const COLOR_OK := Color("#2E5C56")

var mode := 0
var roman := false
var sessions := {}
var session: Dictionary
var card: Dictionary
var body := VBoxContainer.new()
var scroll := ScrollContainer.new()
var foot := VBoxContainer.new()
var field: Label
var picked_flow: HFlowContainer
var status: Label
var count: Label
var submit: Button
var keys: Array[Button] = []
var wrap_targets: Array[Dictionary] = []


func _ready() -> void:
	name = "OutputPractice"
	VoicePlayer.stop()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = T.PAPER_IVORY
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stack.offset_left = 40
	stack.offset_right = -40
	stack.offset_top = 48 + MobileShell.get_safe_insets().top
	stack.offset_bottom = -60 - MobileShell.get_safe_insets().bottom
	stack.add_theme_constant_override("separation", 24)
	add_child(stack)
	var top := _row(stack)
	_button(top, "返回", queue_free)
	_label(top, "拼写造句", 40)
	count = _label(top, "", 28)
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.resized.connect(_rewrap_labels)
	stack.add_child(scroll)
	T.setup_touch_scroll(scroll)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 26)
	scroll.add_child(body)
	foot.add_theme_constant_override("separation", 16)
	stack.add_child(foot)
	select(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row


func _label(parent: Control, caption: String, px: int, jp := false) -> Label:
	var label := T.make_label(caption, px, T.INK_PRIMARY, px >= 40, HORIZONTAL_ALIGNMENT_CENTER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	if jp:
		label.add_theme_font_override("font", T.get_jp_font())
	parent.add_child(label)
	return label


func _button(parent: Control, caption: String, action: Callable, active := false, jp := false) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 96
	b.text = caption
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = FOCUS_NONE
	T.style_tactical_btn(b, "primary" if active else "secondary", 32, 22, 0, 6, 8)
	if jp:
		b.add_theme_font_override("font", T.get_jp_font())
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func select(index: int) -> void:
	mode = index
	if not sessions.has(mode):
		var deck := Drills.deck(mode)
		deck.shuffle()
		sessions[mode] = {"deck":deck, "cursor":0, "score":0, "locked":false, "correct":false,
			"tiles":[], "picked":[], "raw":"", "feedback":"", "missed":[]}
	session = sessions[mode]
	_render()


static func wrap_cjk(text: String, font: Font, font_size: int, max_width: float) -> String:
	if max_width <= 60.0 or text.is_empty():
		return text
	var paragraphs := text.split("\n", true)
	var wrapped_all: Array[String] = []
	for para in paragraphs:
		if para.is_empty():
			wrapped_all.append("")
			continue
		var lines: Array[String] = []
		var cur := ""
		var i := 0
		while i < para.length():
			var ch := para[i]
			var cand := cur + ch
			if cur != "" and font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
				var next_line_prefix := ""
				# Kinsoku head: pull trailing char from previous line onto the next line instead of starting with punctuation/small kana.
				if KINSOKU_HEAD.contains(ch):
					var push_cnt := 1
					if cur.length() >= 2 and KINSOKU_TAIL.contains(cur[-2]):
						push_cnt = 2
					if cur.length() > push_cnt:
						next_line_prefix = cur.right(push_cnt)
						cur = cur.left(-push_cnt)
					else:
						cur += ch
						i += 1
						lines.append(cur)
						cur = ""
						continue
				# Kinsoku tail: do not leave opening bracket at end of line.
				elif KINSOKU_TAIL.contains(cur[-1]) and cur.length() > 1:
					next_line_prefix = cur[-1]
					cur = cur.left(-1)
				# Prefer breaking after punctuation or common Japanese particles when line is reasonably full.
				else:
					var best := -1
					var min_cut := maxi(1, int(floor(cur.length() * 0.62)))
					for k in range(cur.length() - 1, min_cut - 1, -1):
						if SOFT_BREAK_AFTER.contains(cur[k - 1]) and not KINSOKU_HEAD.contains(cur[k]):
							best = k
							break
					if best > 0 and best < cur.length():
						next_line_prefix = cur.substr(best)
						cur = cur.left(best)
				lines.append(cur)
				cur = next_line_prefix + ch
			else:
				cur = cand
			i += 1
		if cur != "":
			lines.append(cur)
		# Avoid leaving a 1-2 character orphan tail (e.g. "惕。" alone on the last line).
		if lines.size() >= 2 and lines[-1].length() <= 2:
			var prev := lines[-2]
			var need := mini(2, prev.length() - 3)
			if need >= 1:
				var cut := prev.length() - need
				while cut > 2 and KINSOKU_HEAD.contains(prev[cut]):
					cut -= 1
				if cut > 2 and prev.length() - cut <= 4:
					lines[-1] = prev.substr(cut) + lines[-1]
					lines[-2] = prev.left(cut)
		wrapped_all.append("\n".join(lines))
	return "\n".join(wrapped_all)


func _register_wrap(label: Label, raw_text: String, px: int, jp: bool, pad: float = 120.0) -> void:
	wrap_targets.append({"label": label, "text": raw_text, "px": px, "font": T.get_jp_font() if jp else T.get_font(px >= 40), "pad": pad})
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var base_w: float = scroll.size.x if scroll.size.x > 160.0 else 1000.0
	label.text = wrap_cjk(raw_text, wrap_targets[-1].font, px, maxf(240.0, base_w - pad))


func _rewrap_labels() -> void:
	var base_w: float = scroll.size.x if scroll.size.x > 160.0 else 1000.0
	for item in wrap_targets:
		var lbl: Label = item.label
		if is_instance_valid(lbl):
			lbl.text = wrap_cjk(str(item.text), item.font, int(item.px), maxf(240.0, base_w - float(item.pad)))


func _render() -> void:
	keys.clear()
	wrap_targets.clear()
	picked_flow = null
	for parent in [body, foot]:
		for child in parent.get_children():
			parent.remove_child(child)
			child.queue_free()
	scroll.scroll_vertical = 0
	var tabs := _row(body)
	for i in MODES.size():
		_button(tabs, MODES[i], select.bind(i), mode == i)
	count.text = "答对 %d / %d" % [session.score, session.cursor + int(session.locked)]
	if session.cursor >= session.deck.size():
		_label(body, "%s练习完成" % MODES[mode], 52)
		_label(body, "答对 %d 题，共 %d 题" % [session.score, session.deck.size()], 38)
		if session.missed.is_empty():
			_label(body, "全部答对！可以试试其他题型。", 32)
		else:
			_label(body, "错题回顾", 34)
			for mistake in session.missed:
				var review := T.make_paper_card(28, 28, 28, T.CARD_WHITE)
				body.add_child(review)
				var details := VBoxContainer.new()
				details.add_theme_constant_override("separation", 16)
				review.add_child(details)
				_label(details, mistake.hint, 26)
				var mp := _label(details, mistake.prompt, 32)
				if mode >= 2:
					_register_wrap(mp, mistake.prompt, 32, false, 80.0)
				var ma := _label(details, mistake.answer, 36, true)
				if mode >= 2:
					_register_wrap(ma, mistake.answer, 36, true, 80.0)
		_button(foot, "再练一轮", _restart, true)
		return
	card = session.deck[session.cursor]
	_label(body, "%02d / %02d     %s" % [session.cursor + 1, session.deck.size(), card.hint], 30)
	var paper_border := T.CARD_BORDER
	if session.locked:
		paper_border = T.SAGE if session.get("correct", false) else T.CORAL
	var paper := T.make_paper_card(32, 36, 36, T.CARD_WHITE, paper_border)
	body.add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 28)
	paper.add_child(box)
	var prompt_lbl := _label(box, card.prompt, 68 if mode < 2 else 36, mode < 2)
	if mode >= 2:
		_register_wrap(prompt_lbl, card.prompt, 36, false, 96.0)
	var line := ColorRect.new()
	line.color = (T.SAGE if session.get("correct", false) else T.CORAL) if session.locked else T.SAGE
	line.custom_minimum_size.y = 3 if session.locked else 2
	box.add_child(line)
	if mode >= 2:
		picked_flow = HFlowContainer.new()
		picked_flow.add_theme_constant_override("h_separation", 10)
		picked_flow.add_theme_constant_override("v_separation", 12)
		picked_flow.size_flags_horizontal = SIZE_EXPAND_FILL
		picked_flow.alignment = FlowContainer.ALIGNMENT_CENTER
		box.add_child(picked_flow)
	field = _label(box, "", 50 if mode < 2 else 32, true)
	field.custom_minimum_size.y = 118 if mode < 2 else 72
	field.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status = _label(body, "", 30)
	if session.locked:
		var ok: bool = bool(session.get("correct", false))
		status.text = session.feedback
		status.add_theme_color_override("font_color", COLOR_OK if ok else T.CORAL_DARK)
		_label(body, "参考答案", 28)
		var ans_lbl := _label(body, card.answer, 42, true)
		if mode >= 2:
			_register_wrap(ans_lbl, card.answer, 42, true, 56.0)
		if card.has("note"):
			_label(body, card.note, 30)
		_button(foot, "查看成绩" if session.cursor + 1 == session.deck.size() else "下一题", advance, true)
	else:
		if mode < 2:
			_keyboard()
		else:
			if session.tiles.is_empty():
				session.tiles = Drills.shuffled(card)
			status.text = "依次点选语块；点按已选语块可单独移除"
			for i in session.tiles.size():
				keys.append(_button(body, session.tiles[i], pick.bind(i), false, true))
		var actions := _row(foot)
		_button(actions, "清空", clear)
		_button(actions, "撤销", undo)
		submit = _button(actions, "核对", grade, true)
	_sync()


func _keyboard() -> void:
	var bar := _row(foot)
	_button(bar, "假名", change_keys.bind(false), not roman)
	_button(bar, "罗马音", change_keys.bind(true), roman)
	status.text = "双写辅音输入促音，n' 输入拨音，- 输入长音符" if roman else "点假名后，用下方的浊音、半浊音或小字键"
	for letters: String in (ROMAN_ROWS if roman else KANA_ROWS):
		var row := _row(foot)
		for c in letters:
			if c == " ":
				var spacer := Control.new()
				spacer.size_flags_horizontal = SIZE_EXPAND_FILL
				spacer.mouse_filter = MOUSE_FILTER_IGNORE
				row.add_child(spacer)
				continue
			var btn := _button(row, KEY_LABELS.get(c, c), type_key.bind(c), false, (not KEY_LABELS.has(c)) or c in ["゛", "゜"])
			if c in ["ゃ", "ゅ", "ょ"]:
				btn.add_theme_font_size_override("font_size", 32)
			elif c in ["゛", "゜"]:
				btn.autowrap_mode = TextServer.AUTOWRAP_OFF
				btn.add_theme_font_size_override("font_size", 24)
				btn.size_flags_stretch_ratio = 1.55 if c == "゜" else 1.25
			elif not roman and letters.length() == 6:
				btn.autowrap_mode = TextServer.AUTOWRAP_OFF
				btn.add_theme_font_size_override("font_size", 26)
				btn.size_flags_stretch_ratio = 1.15


func change_keys(use_roman: bool) -> void:
	if roman == use_roman or session.locked:
		return
	roman = use_roman
	_render()


func type_key(c: String) -> void:
	if session.locked or mode >= 2:
		return
	var updated := Kana.edit(session.raw, c)
	if updated.length() <= 32:
		session.raw = updated
		_sync()


func pick(i: int) -> void:
	if session.locked or mode < 2 or i in session.picked or i < 0 or i >= keys.size():
		return
	session.picked.append(i)
	_sync()


func unpick(pos: int) -> void:
	if session.locked or mode < 2 or pos < 0 or pos >= session.picked.size():
		return
	session.picked.remove_at(pos)
	_sync()


func clear() -> void:
	if not session.locked:
		session.raw = ""
		session.picked.clear()
		_sync()


func undo() -> void:
	if not session.locked:
		session.raw = session.raw.left(-1)
		session.picked.pop_back()
		_sync()


func answer(finish := false) -> String:
	if mode < 2:
		return Kana.convert(session.raw, finish)
	var result := ""
	for i in session.picked:
		result += session.tiles[i]
	return result


func _render_picked_chips() -> void:
	if not is_instance_valid(picked_flow):
		return
	for ch in picked_flow.get_children():
		picked_flow.remove_child(ch)
		ch.queue_free()
	var is_empty: bool = session.picked.is_empty()
	picked_flow.visible = not is_empty
	field.visible = is_empty
	if is_empty:
		field.text = "在这里拼成句子"
		return
	var chip_bg := T.SAGE_SOFT if not session.locked else (T.SAGE_SOFT if session.get("correct", false) else T.CORAL_SOFT)
	var chip_bd := T.SAGE if not session.locked else (T.SAGE if session.get("correct", false) else T.CORAL)
	var chip_fg := T.INK_PRIMARY
	for pos in session.picked.size():
		var tile_idx: int = int(session.picked[pos])
		if tile_idx < 0 or tile_idx >= session.tiles.size():
			continue
		var chip := Button.new()
		chip.text = str(session.tiles[tile_idx])
		chip.focus_mode = FOCUS_NONE
		chip.disabled = session.locked
		chip.tooltip_text = "" if session.locked else "点按移除此语块"
		chip.add_theme_font_override("font", T.get_jp_font())
		chip.add_theme_font_size_override("font_size", 28)
		chip.add_theme_color_override("font_color", chip_fg)
		chip.add_theme_color_override("font_hover_color", chip_fg)
		chip.add_theme_color_override("font_pressed_color", chip_fg)
		chip.add_theme_color_override("font_disabled_color", chip_fg)
		var sb := T.make_paper_card_style(chip_bg, chip_bd, 18, 16, 10, 2, 0, 0.0)
		chip.add_theme_stylebox_override("normal", sb)
		chip.add_theme_stylebox_override("hover", sb)
		chip.add_theme_stylebox_override("pressed", sb)
		chip.add_theme_stylebox_override("disabled", sb)
		chip.pressed.connect(unpick.bind(pos))
		picked_flow.add_child(chip)


func _sync() -> void:
	var value := answer(session.locked)
	if mode >= 2:
		_render_picked_chips()
	else:
		field.visible = true
		field.text = value if value != "" else "点下方键盘输入"
	if session.locked:
		return
	for i in keys.size():
		keys[i].disabled = i in session.picked
	submit.disabled = value == "" or (mode >= 2 and session.picked.size() != keys.size())
	if mode < 2:
		for c in answer(true):
			if c != "ー" and (c < "ぁ" or c > "ゔ"):
				submit.disabled = true
				break


func grade() -> void:
	if session.locked or session.cursor >= session.deck.size() or submit.disabled:
		return
	session.locked = true
	var value := answer(true)
	var correct: bool = value == card.answer if mode < 2 else value in card.valid
	session.correct = correct
	session.score += int(correct)
	if not correct:
		session.missed.append(card)
	session.feedback = "✓ 回答正确" if correct else ("× 再留意一下拼写" if mode < 2 else "× 与收录的语序不同，请对照原句")
	_render()


func advance() -> void:
	if not session.locked:
		return
	session.cursor += 1
	session.locked = false
	session.raw = ""
	session.tiles = []
	session.picked = []
	_render()


func _restart() -> void:
	sessions.erase(mode)
	select(mode)
