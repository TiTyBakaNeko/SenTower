extends Control

## SyntaxStage: Dual-mode stage — (1) Grammar Context Slot Assembly, (2) N3-N1 Long-Sentence Modifier Slash Surgery.

var _stage: Dictionary = {}
var _mode: String = "surgery" # surgery | grammar
var _items: Array[Dictionary] = []
var _q_idx: int = 0
var _slashed_ids: Dictionary = {}
var _total_mods: int = 0
var _core_phase: bool = false
var _answered: bool = false
var _correct_count: int = 0

var _prog_lb: Label = null
var _title_lb: Label = null
var _stage_box: VBoxContainer = null
const Review = preload("res://scripts/ui/MistakeCard.gd")
var _feedback_panel: PanelContainer = null
var _feedback_lb: Label = null
var _op_bg: PanelContainer = null
var _op_box: VBoxContainer = null
var _card: PanelContainer = null
var _slash_fx: ColorRect = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_stage = SaveManager.current_stage
	if _stage.is_empty():
		_stage = DataManager.find_stage("st-5-4")
	_mode = str(_stage.get("mode", "surgery"))

	# 100% opaque dedicated Japanese library / tatami interior backdrop
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#ECE4F0") if _mode == "surgery" else Color("#E6F0EA")
	bg.z_index = -10
	add_child(bg)

	var deco := Control.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.z_index = -9
	deco.draw.connect(func() -> void:
		var wall_c: Color = Color("#DDD3E6") if _mode == "surgery" else Color("#D5E6DC")
		var trim_c: Color = Color("#B7A5C7") if _mode == "surgery" else Color("#9BBFA9")
		deco.draw_rect(Rect2(0, 0, 1080, 1200), wall_c)
		deco.draw_rect(Rect2(0, 1196, 1080, 10), trim_c)
		# Subtle shoji lattice window motif
		for x in range(120, 1080, 260):
			deco.draw_line(Vector2(x, 0), Vector2(x, 1196), Color(1, 1, 1, 0.25), 3.0)
	)
	add_child(deco)

	PixelWidgets.make_top_hud(
		self,
		str(_stage.get("title", "长难句斩切关")),
		func() -> void: SceneTransition.go_to("res://scenes/WorldMapScene.tscn")
	)

	var stat_h := HBoxContainer.new()
	stat_h.position = Vector2(36, 130)
	stat_h.size = Vector2(1008, 48)
	add_child(stat_h)
	_prog_lb = ThemeFactory.make_label("第 1 / 3 句", 28, ThemeFactory.INK, true)
	_prog_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_h.add_child(_prog_lb)
	var badge_txt: String = "斩切修饰语 → 提取主干" if _mode == "surgery" else "语域匹配 · 接续装配"
	stat_h.add_child(ThemeFactory.make_label(badge_txt, 25, ThemeFactory.VERMILION, true))

	# UPPER STAGE: Generous tall Scroll Manuscript Card (fits all 4 sentence blocks comfortably!)
	_card = PanelContainer.new()
	_card.position = Vector2(28, 190)
	_card.size = Vector2(1024, 1090)
	_card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 26, 22))
	add_child(_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 18)
	_card.add_child(sv)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var por := TextureRect.new()
	por.texture = ThemeFactory.get_portrait_tex("scholar" if _mode == "surgery" else "tea_lady")
	por.custom_minimum_size = Vector2(88, 88)
	por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	por.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(por)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", 4)
	_title_lb = ThemeFactory.make_label("", 32, ThemeFactory.CEDAR, true)
	_title_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(_title_lb)
	var sub_hint: String = "点击下方带剑标词块即可尝试斩切修饰成分" if _mode == "surgery" else "结合句意与接续规则，选择正确语法填入空位"
	hv.add_child(ThemeFactory.make_label(sub_hint, 22, ThemeFactory.INK_MUTE, false))
	head.add_child(hv)
	sv.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	sv.add_child(scroll)

	_stage_box = VBoxContainer.new()
	_stage_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_box.add_theme_constant_override("separation", 16)
	scroll.add_child(_stage_box)

	# Sword slash flash overlay
	_slash_fx = ColorRect.new()
	_slash_fx.color = Color(1.0, 0.92, 0.58, 0.0)
	_slash_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slash_fx.position = Vector2(60, 480)
	_slash_fx.size = Vector2(960, 16)
	add_child(_slash_fx)

	# Feedback bar (sits cleanly between stage card & bottom deck)
	_feedback_panel = PanelContainer.new()
	_feedback_panel.position = Vector2(28, 1296)
	_feedback_panel.size = Vector2(1024, 108)
	_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 14, 22, 12))
	add_child(_feedback_panel)
	_feedback_lb = ThemeFactory.make_label("", 25, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_feedback_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_panel.add_child(_feedback_lb)

	# LOWER AREA: Tightened compact guide / choice deck (NO huge empty void!)
	_op_bg = PanelContainer.new()
	_op_bg.position = Vector2(28, 1420)
	_op_bg.size = Vector2(1024, 470)
	_op_bg.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 26, 20))
	add_child(_op_bg)

	_op_box = VBoxContainer.new()
	_op_box.add_theme_constant_override("separation", 14)
	_op_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_op_bg.add_child(_op_box)

	_build_items()
	_render_item()


func _build_items() -> void:
	_items.clear()
	var lv: String = str(_stage.get("level", "N1"))
	var count: int = maxi(2, int(_stage.get("target_count", 3)))
	if _mode == "surgery":
		var pool: Array[Dictionary] = DataManager.get_sentences_for_level(lv)
		for i in range(mini(count, pool.size())):
			_items.append(pool[i])
	else:
		var pool: Array[Dictionary] = DataManager.get_grammar_for_level(lv).duplicate()
		pool.shuffle()
		for i in range(mini(count, pool.size())):
			_items.append(pool[i])


func _render_item() -> void:
	Review.clear(_feedback_lb)
	_slashed_ids.clear()
	_core_phase = false
	_answered = false
	for c in _stage_box.get_children():
		c.queue_free()
	for c in _op_box.get_children():
		c.queue_free()

	if _q_idx >= _items.size():
		_show_victory()
		return

	var it: Dictionary = _items[_q_idx]
	if _mode == "surgery":
		_render_surgery(it)
	else:
		_render_grammar(it)


func _render_surgery(it: Dictionary) -> void:
	_prog_lb.text = "第 %d / %d 句 · [%s]" % [_q_idx + 1, _items.size(), str(it.get("level", "N3"))]
	_title_lb.text = str(it.get("title", "长难句解剖"))
	_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 14, 22, 12))
	_feedback_lb.text = str(it.get("hint", "点击修饰从句词块将其斩切收起，留下真正的主语与谓语！"))

	var segs: Array = it.get("segments", [])
	_total_mods = 0
	for sg in segs:
		if str(sg.get("role", "")) == "modifier":
			_total_mods += 1

	_rebuild_surgery_segments(it)
	_render_surgery_guide()


func _render_surgery_guide() -> void:
	for c in _op_box.get_children():
		c.queue_free()
	var head_row := HBoxContainer.new()
	head_row.alignment = BoxContainer.ALIGNMENT_CENTER
	head_row.add_theme_constant_override("separation", 10)
	head_row.add_child(PixelWidgets.make_icon("sword", 32))
	head_row.add_child(ThemeFactory.make_label("长难句斩切三步要诀", 30, ThemeFactory.VERMILION, true))
	_op_box.add_child(head_row)

	var tip_card := PanelContainer.new()
	tip_card.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 14, 22, 14))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 10)
	tip_card.add_child(tv)
	tv.add_child(ThemeFactory.make_label("① 找出修饰从句（定语・原因・让步・条件），逐一点切折叠", 24, ThemeFactory.INK, false))
	tv.add_child(ThemeFactory.make_label("② 保留句中「は / が / こそが」核心主语与句尾最终谓语", 24, ThemeFactory.INK, false))
	tv.add_child(ThemeFactory.make_label("③ 全部斩切后，此处将解锁核心语义确认试炼！", 24, ThemeFactory.MATCHA, true))
	_op_box.add_child(tip_card)

	var status_pill := PanelContainer.new()
	status_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	status_pill.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FFE8C8"), ThemeFactory.VERMILION, 18, 28, 8))
	status_pill.add_child(ThemeFactory.make_label("当前待斩切修饰段：%d / %d 段" % [_total_mods - _slashed_ids.size(), _total_mods], 26, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER))
	_op_box.add_child(status_pill)


func _rebuild_surgery_segments(it: Dictionary) -> void:
	for c in _stage_box.get_children():
		c.queue_free()

	var segs: Array = it.get("segments", [])
	var show_furi: bool = SaveManager.is_furigana_on()
	for i in range(segs.size()):
		var sg: Dictionary = segs[i]
		var sid: String = str(sg.get("id", ""))
		var role: String = str(sg.get("role", "core"))
		var is_slashed: bool = _slashed_ids.has(sid)
		var txt: String = str(sg.get("text", ""))
		var rd: String = str(sg.get("reading", ""))

		if is_slashed:
			var folded := PanelContainer.new()
			folded.custom_minimum_size = Vector2(0, 74)
			folded.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3DCD0"), Color("#9B8E7A"), 12, 20, 12))
			folded.add_child(ThemeFactory.make_label("✂ 已折叠斩切 · %s" % str(sg.get("label", "修饰语")), 25, ThemeFactory.INK_MUTE, true, HORIZONTAL_ALIGNMENT_CENTER))
			_stage_box.add_child(folded)
			continue

		# Interactive raised pixel button card with clear clickable cue!
		var card_panel := PanelContainer.new()
		card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_core_hi: bool = (_core_phase and role == "core")
		if is_core_hi:
			card_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("primary", 20, 16))
		else:
			card_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("secondary", 20, 16))

		var inner_h := HBoxContainer.new()
		inner_h.add_theme_constant_override("separation", 16)
		inner_h.alignment = BoxContainer.ALIGNMENT_CENTER
		card_panel.add_child(inner_h)

		# Left index / sword badge
		var tag_col: Color = ThemeFactory.VERMILION if is_core_hi else Color("#537994")
		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(72, 72)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(tag_col, ThemeFactory.INK, 12, 8, 8))
		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_child(PixelWidgets.make_icon("star_full" if is_core_hi else "sword", 30))
		bv.add_child(ThemeFactory.make_label("主干" if is_core_hi else ("块%d" % (i + 1)), 16, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
		badge.add_child(bv)
		inner_h.add_child(badge)

		# Center Japanese clause + crisp compact reading (prevents lonely orphan wraps!)
		var text_v := VBoxContainer.new()
		text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_v.alignment = BoxContainer.ALIGNMENT_CENTER
		text_v.add_theme_constant_override("separation", 6)
		var main_lb := ThemeFactory.make_label(txt, 28, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		main_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_v.add_child(main_lb)
		if show_furi and rd != "" and not is_core_hi:
			var furi_lb := ThemeFactory.make_label(rd, 19, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_LEFT)
			furi_lb.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			text_v.add_child(furi_lb)
		elif is_core_hi:
			text_v.add_child(ThemeFactory.make_label("核心角色：%s" % str(sg.get("label", "主干")), 21, Color("#6E1E19"), true))
		inner_h.add_child(text_v)

		# Right action chip making interactivity unmistakable!
		if not is_core_hi:
			var act_chip := PanelContainer.new()
			act_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			act_chip.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 10, 14, 10))
			act_chip.add_child(ThemeFactory.make_label("斩切", 22, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER))
			inner_h.add_child(act_chip)

		# Transparent full-card hit button overlay
		if not is_core_hi:
			var hit := Button.new()
			hit.flat = true
			hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var c_sg: Dictionary = sg
			var c_panel: PanelContainer = card_panel
			hit.pressed.connect(func() -> void:
				_on_tap_segment(c_panel, c_sg, it)
			)
			card_panel.add_child(hit)

		_stage_box.add_child(card_panel)

	if _core_phase:
		var summary_card := PanelContainer.new()
		summary_card.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FFF8E1"), ThemeFactory.GOLD, 14, 20, 14))
		summary_card.add_child(ThemeFactory.make_label("主干提炼：%s" % str(it.get("coreSummary", "")), 27, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER))
		_stage_box.add_child(summary_card)

	# Bottom safety padding spacer so last block's border & shadow are never clipped
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 18)
	_stage_box.add_child(sp)


func _on_tap_segment(panel: PanelContainer, sg: Dictionary, it: Dictionary) -> void:
	var role: String = str(sg.get("role", "core"))
	var sid: String = str(sg.get("id", ""))
	Review.clear(_feedback_lb)
	if role == "modifier":
		_slashed_ids[sid] = true
		SynthAudio.play_slash()
		_play_slash_fx()
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 14, 22, 12))
		_feedback_lb.text = "一刀精准斩切！「%s」属于修饰语，已折叠收起。" % str(sg.get("label", "修饰从句"))
		if _slashed_ids.size() >= _total_mods:
			_core_phase = true
			_rebuild_surgery_segments(it)
			_show_core_question(it)
		else:
			_rebuild_surgery_segments(it)
			_render_surgery_guide()
	else:
		SynthAudio.play_wrong()
		Review.offer(self, _feedback_lb, it.id, sg.text, "保留主干，只切修饰语", it.hint, sg.text)
		var ox: float = panel.position.x
		var tw := create_tween()
		tw.tween_property(panel, "position:x", ox - 16.0, 0.05)
		tw.tween_property(panel, "position:x", ox + 16.0, 0.05)
		tw.tween_property(panel, "position:x", ox, 0.05)
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 14, 22, 12))
		_feedback_lb.text = "手下留情！这是核心主干「%s」，请保留它，只斩切修饰从句！" % str(sg.get("label", "主干"))


func _play_slash_fx() -> void:
	_slash_fx.color.a = 0.95
	var tw := create_tween()
	tw.tween_property(_slash_fx, "color:a", 0.0, 0.25)


func _show_core_question(it: Dictionary) -> void:
	for c in _op_box.get_children():
		c.queue_free()
	_op_box.add_child(ThemeFactory.make_label("主干已显露！%s" % str(it.get("question", "")), 27, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	var opts: Array = it.get("options", [])
	for op in opts:
		var b := Button.new()
		b.text = str(op.get("text", ""))
		b.custom_minimum_size = Vector2(0, 86)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeFactory.style_button(b, "secondary", 25, true)
		var cop: Dictionary = op
		b.pressed.connect(func() -> void:
			if _answered:
				return
			Review.clear(_feedback_lb)
			var ok: bool = bool(cop.get("correct", false))
			if ok:
				_answered = true
				_correct_count += 1
				SynthAudio.play_ok()
				_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 14, 22, 12))
				_feedback_lb.text = "%s\n全句译文：%s" % [str(cop.get("feedback", "")), str(it.get("translation", ""))]
				SaveManager.record_answer(str(it.get("id", "surg")), str(it.get("ruleTag", "syntax")), str(it.get("level", "N3")), str(it.get("title", "")), true)
				_add_next_btn()
			else:
				SynthAudio.play_wrong()
				_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 14, 22, 12))
				_feedback_lb.text = str(cop.get("feedback", "再对照主干看看！"))
				var sentence := ""
				for segment in it.segments:
					sentence += str(segment.text)
				for option in opts:
					if option.correct:
						Review.offer(self, _feedback_lb, it.id, cop.text, option.text, _feedback_lb.text, sentence)
						break
				SaveManager.record_answer(str(it.get("id", "surg")), str(it.get("ruleTag", "syntax")), str(it.get("level", "N3")), str(it.get("title", "")), false)
		)
		_op_box.add_child(b)


func _render_grammar(it: Dictionary) -> void:
	_prog_lb.text = "第 %d / %d 题 · [%s]" % [_q_idx + 1, _items.size(), str(it.get("level", "N5"))]
	var reg_raw: String = str(it.get("register", "neutral")).to_lower()
	var reg_zh: String = str({"neutral": "通用", "casual": "口语", "written": "书面", "formal": "正式"}.get(reg_raw, reg_raw))
	_title_lb.text = "语域：%s · 接续装配" % reg_zh
	var pat: String = str(it.get("pattern", ""))
	var core_tok: String = pat.replace("～", "").replace("~", "").strip_edges()
	var ex_jp: String = str(it.get("example_jp", ""))
	var masked: String = ex_jp.replace(core_tok, " 【  ＿＿＿  】 ") if (core_tok != "" and ex_jp.contains(core_tok)) else (ex_jp + "  ← 【  ＿＿＿  】")

	var sent_card := PanelContainer.new()
	sent_card.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FFFDF5"), ThemeFactory.MATCHA, 16, 24, 26))
	var slb := ThemeFactory.make_label(masked, 36, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	slb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sent_card.add_child(slb)
	_stage_box.add_child(sent_card)

	var zh_lb := ThemeFactory.make_label("语义目标：%s" % str(it.get("example_zh", "")), 29, ThemeFactory.CEDAR, true, HORIZONTAL_ALIGNMENT_CENTER)
	zh_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stage_box.add_child(zh_lb)

	var conn_badge := PanelContainer.new()
	conn_badge.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 12, 18, 12))
	conn_badge.add_child(ThemeFactory.make_label("请结合句意与接续规则选择正确语法", 24, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	_stage_box.add_child(conn_badge)

	_feedback_lb.text = "点击下方最符合语境与接续规则的语法砖块装入空槽！"

	var choices: Array[String] = [pat]
	for d in it.get("distractors", []):
		var ds: String = str(d)
		if ds != "" and not choices.has(ds):
			choices.append(ds)
	choices.shuffle()

	_op_box.add_child(ThemeFactory.make_label("选择语法砖块装入【＿＿＿】：", 26, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	for ch in choices:
		var b := Button.new()
		b.text = ch
		b.custom_minimum_size = Vector2(0, 78)
		ThemeFactory.style_button(b, "secondary", 30, true)
		var cc: String = ch
		b.pressed.connect(func() -> void:
			if _answered:
				return
			Review.clear(_feedback_lb)
			var ok: bool = (cc == pat)
			if ok:
				_answered = true
				_correct_count += 1
				slb.text = ex_jp
				SynthAudio.play_ok()
				_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 14, 22, 12))
				_feedback_lb.text = "装配成功！%s —— %s" % [pat, str(it.get("meaning", ""))]
				SaveManager.record_answer(str(it.get("id", "g")), "grammar_" + str(it.get("level", "N5")), str(it.get("level", "N5")), pat, true)
				_add_next_btn()
			else:
				SynthAudio.play_wrong()
				_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 14, 22, 12))
				_feedback_lb.text = "弹回！接续或语义不符。本题需要接续「%s」表达「%s」。" % [str(it.get("connection", "")), str(it.get("meaning", ""))]
				Review.offer(self, _feedback_lb, it.id, cc, pat, _feedback_lb.text, ex_jp)
				SaveManager.record_answer(str(it.get("id", "g")), "grammar_" + str(it.get("level", "N5")), str(it.get("level", "N5")), pat, false)
		)
		_op_box.add_child(b)


func _add_next_btn() -> void:
	var nb := Button.new()
	nb.text = "下一题 →"
	nb.custom_minimum_size = Vector2(0, 82)
	ThemeFactory.style_button(nb, "secondary", 32, false)
	nb.pressed.connect(func() -> void:
		_q_idx += 1
		_render_item()
	)
	_op_box.add_child(nb)


func _show_victory() -> void:
	var stars: int = 3 if _correct_count >= _items.size() else 2
	SaveManager.record_stage_clear(str(_stage.get("id", "st-5-4")), stars)

	var done := PanelContainer.new()
	done.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	done.offset_left = -430
	done.offset_right = 430
	done.offset_top = -310
	done.offset_bottom = 310
	done.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 34, 30))
	add_child(done)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 22)
	done.add_child(vb)
	vb.add_child(ThemeFactory.make_label("析句成章 · 试炼通关！", 44, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(ThemeFactory.make_label("完成 %d / %d  ·  获得 %d★" % [_correct_count, _items.size(), stars], 32, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(ThemeFactory.make_label("奖励：+40 金币  +60 XP", 24, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))

	var b := Button.new()
	b.text = "返回世界地图"
	b.custom_minimum_size = Vector2(0, 96)
	ThemeFactory.style_button(b, "secondary", 34, false)
	b.pressed.connect(func() -> void:
		SceneTransition.go_to("res://scenes/WorldMapScene.tscn")
	)
	vb.add_child(b)
