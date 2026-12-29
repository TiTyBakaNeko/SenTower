class_name UnitPreviewModal
extends Control

## V9.0 精装日语单词本 / 语法手账风格「课前速览卡」
## 纯白大圆角浮卡 + 清晰分段 Tab + 双列深墨大字词汇 + 暖砂例句块 + 底部 32px 象牙白柔和渐融。

var _unit_id: String = ""
var _unit: Dictionary = {}
var _tab_idx: int = 0 # 0 = vocab, 1 = grammar
var _vocab_tab_btn: Button = null
var _grammar_tab_btn: Button = null
var _content_box: VBoxContainer = null
var _on_close_cb: Callable = Callable()


static func get_audio_coverage_for_unit(unit: Dictionary) -> Dictionary:
	var ids: Array = unit.get("vocab_ids", [])
	var total: int = ids.size()
	var covered: int = 0
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var voice_node: Node = tree.root.get_node_or_null("VoicePlayer") if tree != null and tree.root != null else null
	for raw_id in ids:
		if voice_node != null and bool(voice_node.call("has_clip", str(raw_id))):
			covered += 1
	return {"audio_covered": covered, "audio_total": total, "ratio": float(covered) / float(maxi(1, total))}


static func show_modal(host: Control, unit_id: String, on_close: Callable = Callable()) -> Control:
	var script_res: GDScript = load("res://scripts/ui/UnitPreviewModal.gd") as GDScript
	var m: Control = script_res.new() as Control
	m.name = "_UnitPreviewModal"
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.z_index = 60
	m.set("_unit_id", unit_id)
	m.set("_unit", DataManager.get_unit(unit_id))
	m.set("_on_close_cb", on_close)
	host.add_child(m)
	m.call("_build_ui")
	return m


func study() -> void:
	if not has_node("Lesson"):
		var page = preload("res://scripts/ui/Lesson.gd").new()
		page.name = "Lesson"
		var frame := get_node("Preview") as Control
		frame.hide()
		page.tree_exited.connect(frame.show)
		add_child(page)
		page.open(_unit)


func switch_tab(idx: int) -> void:
	_tab_idx = clampi(idx, 0, 1)
	_refresh_tab_styles()
	_render_content()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or has_node("Lesson"):
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			_close()


func _close() -> void:
	SynthAudio.play_tap()
	if _on_close_cb.is_valid():
		_on_close_cb.call()
	queue_free()


func _build_ui() -> void:
	# 柔和象牙雾面蒙层，隔绝底页按钮字影
	var seal := ColorRect.new()
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.color = Color(0.961, 0.945, 0.914, 0.95)
	add_child(seal)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var frame := ThemeFactory.make_paper_card(32, 30, 36, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 32)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 36
	frame.offset_right = -36
	frame.offset_top = 72 + top_safe
	frame.offset_bottom = -64 - bot_safe
	frame.name = "Preview"
	add_child(frame)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 18)
	frame.add_child(root_v)

	var tier_id: String = str(_unit.get("tier", "n5")).to_lower()
	var tier_label: String = "假名入门" if tier_id == "kana" else tier_id.to_upper()
	var unit_title: String = str(_unit.get("title", "课前速览"))
	var v_ids: Array = _unit.get("vocab_ids", [])
	var g_ids: Array = _unit.get("grammar_ids", [])
	var stars: int = SaveManager.get_unit_stars(_unit_id)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_v.add_child(head)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 6)
	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 18)
	meta_row.add_child(ThemeFactory.make_label("%s · 快速一览" % tier_label, 19, ThemeFactory.DUSK_BLUE, true))
	var audio_cov: Dictionary = get_audio_coverage_for_unit(_unit)
	var audio_total: int = int(audio_cov.get("audio_total", 0))
	if audio_total > 0:
		var cov_p := PanelContainer.new()
		cov_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.SAGE_SOFT, Color(0, 0, 0, 0), 999, 12, 3, 0))
		var cov_lb := ThemeFactory.make_label("语音 %d/%d" % [int(audio_cov.get("audio_covered", 0)), audio_total], 17, Color("#2E5C56"), true)
		cov_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cov_p.add_child(cov_lb)
		meta_row.add_child(cov_p)
	title_v.add_child(meta_row)
	title_v.add_child(ThemeFactory.make_label(unit_title, 34, ThemeFactory.INK_PRIMARY, true))
	head.add_child(title_v)

	if stars > 0:
		var st_h := HBoxContainer.new()
		st_h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		st_h.add_theme_constant_override("separation", 4)
		for i in range(3):
			st_h.add_child(LineIcon.create("star", Vector2(26, 26), ThemeFactory.AMBER if i < stars else Color("#CBD5E1"), 2.4, i < stars))
		head.add_child(st_h)

	var x_b := Button.new()
	x_b.custom_minimum_size = Vector2(58, 58)
	x_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var x_sb := ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 999, 0, 0, 2, 0, 0.0)
	x_b.add_theme_stylebox_override("normal", x_sb)
	x_b.add_theme_stylebox_override("hover", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER, 999, 0, 0, 2, 0, 0.0))
	x_b.add_theme_stylebox_override("pressed", x_sb)
	var x_ic := LineIcon.create("close", Vector2(24, 24), ThemeFactory.INK_PRIMARY, 2.8, false)
	x_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	x_ic.offset_left = -12
	x_ic.offset_right = 12
	x_ic.offset_top = -12
	x_ic.offset_bottom = 12
	x_b.add_child(x_ic)
	x_b.pressed.connect(_close)
	head.add_child(x_b)

	# 分段 Tab 容器（暖砂底槽，清晰选中纯白浮块）
	var tab_tray := PanelContainer.new()
	tab_tray.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, Color(0, 0, 0, 0), 22, 8, 8, 0, 0, 0.0))
	root_v.add_child(tab_tray)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	tab_tray.add_child(tab_row)

	_vocab_tab_btn = Button.new()
	_vocab_tab_btn.text = "本课词汇 (%d)" % v_ids.size()
	_vocab_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vocab_tab_btn.custom_minimum_size = Vector2(0, 62)
	_vocab_tab_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		switch_tab(0)
	)
	tab_row.add_child(_vocab_tab_btn)

	_grammar_tab_btn = Button.new()
	_grammar_tab_btn.text = "本课语法 (%d)" % g_ids.size()
	_grammar_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grammar_tab_btn.custom_minimum_size = Vector2(0, 62)
	_grammar_tab_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		switch_tab(1)
	)
	tab_row.add_child(_grammar_tab_btn)

	# 滚动区域 + 极细滚动条 + 底部 32px 纯白渐融遮罩防腰斩
	var scroll_wrap := Control.new()
	scroll_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_wrap.clip_contents = true
	root_v.add_child(scroll_wrap)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.theme = _build_thin_scrollbar_theme()
	ThemeFactory.setup_touch_scroll(scroll)
	scroll_wrap.add_child(scroll)

	var scroll_margin := MarginContainer.new()
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.add_theme_constant_override("margin_right", 10)
	scroll_margin.add_theme_constant_override("margin_bottom", 88)
	scroll.add_child(scroll_margin)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 14)
	scroll_margin.add_child(_content_box)

	var bot_fade := ThemeFactory.make_gradient_rect(Color(1.0, 0.992, 0.980, 0.0), ThemeFactory.CARD_WHITE, false)
	bot_fade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_fade.offset_top = -112
	bot_fade.offset_bottom = -24
	bot_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_wrap.add_child(bot_fade)

	var bot_seal := ColorRect.new()
	bot_seal.color = ThemeFactory.CARD_WHITE
	bot_seal.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_seal.offset_top = -24
	bot_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_wrap.add_child(bot_seal)

	var prev_count: int = DataManager.get_prev_unit_ids(_unit_id).size()
	var tip_txt: String = "本局将攻克本课新词并螺旋复习 2–3 个旧词，预计 4–6 分钟通关。" if prev_count > 0 else "本课为本阶段起点，本局 100% 聚焦核心内容与语法。"
	var tip_lb := ThemeFactory.make_label(tip_txt, 18, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
	tip_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_v.add_child(tip_lb)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	root_v.add_child(foot)

	var back_b := Button.new()
	back_b.text = "返回"
	back_b.custom_minimum_size = Vector2(156, 90)
	ThemeFactory.style_tactical_btn(back_b, "secondary", 24, 24.0, 0.0, 12, 10)
	back_b.pressed.connect(_close)
	foot.add_child(back_b)

	var learn := Button.new()
	learn.text = "先学再战"
	learn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeFactory.style_tactical_btn(learn, "primary", 28, 24.0, 0.0, 20, 12)
	learn.pressed.connect(study)
	foot.add_child(learn)

	var start_b := Button.new()
	start_b.text = "直接战斗"
	start_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_b.custom_minimum_size = Vector2(0, 90)
	ThemeFactory.style_tactical_btn(start_b, "secondary", 27, 24.0, 0.0, 20, 12)
	start_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_unit_run(_unit_id)
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	foot.add_child(start_b)

	_refresh_tab_styles()
	_render_content()


func _build_thin_scrollbar_theme() -> Theme:
	var th := Theme.new()
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(0, 0, 0, 0)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(148.0 / 255.0, 163.0 / 255.0, 184.0 / 255.0, 0.45)
	grab.set_corner_radius_all(3)
	var grab_hi := StyleBoxFlat.new()
	grab_hi.bg_color = ThemeFactory.SAGE
	grab_hi.set_corner_radius_all(3)
	th.set_stylebox("scroll", "VScrollBar", rail)
	th.set_stylebox("scroll_focus", "VScrollBar", rail)
	th.set_stylebox("grabber", "VScrollBar", grab)
	th.set_stylebox("grabber_highlight", "VScrollBar", grab_hi)
	th.set_stylebox("grabber_pressed", "VScrollBar", grab_hi)
	th.set_constant("minimum_grabber_size", "VScrollBar", 36)
	return th


func _refresh_tab_styles() -> void:
	for pair in [[_vocab_tab_btn, _tab_idx == 0], [_grammar_tab_btn, _tab_idx == 1]]:
		var b: Button = pair[0]
		var on: bool = pair[1]
		if b == null:
			continue
		if on:
			var sb := ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER_SOFT, 16, 12, 8, 1, 8, 2.0)
			b.add_theme_stylebox_override("normal", sb)
			b.add_theme_stylebox_override("hover", sb)
			b.add_theme_stylebox_override("pressed", sb)
			b.add_theme_stylebox_override("focus", sb)
			b.add_theme_font_override("font", ThemeFactory.get_font(true))
			b.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
			b.add_theme_color_override("font_hover_color", ThemeFactory.INK_PRIMARY)
			b.add_theme_color_override("font_pressed_color", ThemeFactory.INK_PRIMARY)
			b.add_theme_color_override("font_focus_color", ThemeFactory.INK_PRIMARY)
		else:
			var emp := StyleBoxEmpty.new()
			b.add_theme_stylebox_override("normal", emp)
			b.add_theme_stylebox_override("hover", emp)
			b.add_theme_stylebox_override("pressed", emp)
			b.add_theme_stylebox_override("focus", emp)
			b.add_theme_font_override("font", ThemeFactory.get_font(false))
			b.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
			b.add_theme_color_override("font_hover_color", ThemeFactory.INK_PRIMARY)
			b.add_theme_color_override("font_pressed_color", ThemeFactory.INK_PRIMARY)
			b.add_theme_color_override("font_focus_color", ThemeFactory.INK_PRIMARY)
		b.add_theme_font_size_override("font_size", 23)


func _render_content() -> void:
	if _content_box == null:
		return
	for ch in _content_box.get_children():
		ch.queue_free()
	if _tab_idx == 0:
		_render_vocab_grid()
	else:
		_render_grammar_list()


func _render_vocab_grid() -> void:
	var v_ids: Array = _unit.get("vocab_ids", [])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_content_box.add_child(grid)

	for raw_vid in v_ids:
		var vid: String = str(raw_vid)
		var entry: Dictionary = RoguelikeRun.find_entry_by_id(vid)
		if entry.is_empty():
			continue
		var surface: String = str(entry.get("surface", vid))
		var reading: String = str(entry.get("reading", ""))
		var meaning: String = str(entry.get("meaning", ""))
		var mastered: bool = SaveManager.get_entry_fsrs_tier(vid) >= 2
		var has_clip: bool = VoicePlayer.has_clip(vid)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 128)
		var bd_col: Color = ThemeFactory.SAGE if mastered else ThemeFactory.CARD_BORDER_SOFT
		var bg_col: Color = Color("#F5FAF9") if mastered else ThemeFactory.PAPER_IVORY
		card.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(bg_col, bd_col, 22, 18, 12, 2, 0, 0.0))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 4)
		row.add_child(tv)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 8)
		var s_lb := Label.new()
		s_lb.text = surface
		s_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
		s_lb.add_theme_font_size_override("font_size", 32 if surface.length() <= 4 else (26 if surface.length() <= 6 else 22))
		s_lb.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
		top_r.add_child(s_lb)
		if mastered:
			top_r.add_child(LineIcon.create("check", Vector2(22, 22), ThemeFactory.SAGE, 3.0, false))
		tv.add_child(top_r)

		if reading != "" and reading != surface:
			var r_lb := Label.new()
			r_lb.text = reading
			r_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(false))
			r_lb.add_theme_font_size_override("font_size", 18)
			r_lb.add_theme_color_override("font_color", ThemeFactory.DUSK_BLUE)
			r_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			tv.add_child(r_lb)

		var m_lb := ThemeFactory.make_label(meaning, 20, ThemeFactory.INK_SECONDARY, false)
		m_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tv.add_child(m_lb)

		if has_clip:
			var spk_btn := Button.new()
			spk_btn.custom_minimum_size = Vector2(54, 54)
			spk_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var sb := ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER_SOFT, 999, 0, 0, 2, 0, 0.0)
			spk_btn.add_theme_stylebox_override("normal", sb)
			spk_btn.add_theme_stylebox_override("hover", ThemeFactory.make_paper_card_style(ThemeFactory.SAGE_SOFT, ThemeFactory.SAGE, 999, 0, 0, 2, 0, 0.0))
			spk_btn.add_theme_stylebox_override("pressed", sb)
			var ic := LineIcon.create("speaker", Vector2(26, 26), ThemeFactory.INK_PRIMARY, 2.6, false)
			ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			ic.offset_left = -13
			ic.offset_right = 13
			ic.offset_top = -13
			ic.offset_bottom = 13
			spk_btn.add_child(ic)
			var cap_vid: String = vid
			var cap_rd: String = reading if reading != "" else surface
			spk_btn.pressed.connect(func() -> void:
				VoicePlayer.play_jp(cap_vid, cap_rd)
			)
			row.add_child(spk_btn)

		grid.add_child(card)


func _render_grammar_list() -> void:
	var g_ids: Array = _unit.get("grammar_ids", [])
	if g_ids.is_empty():
		var empty_c := ThemeFactory.make_paper_card(28, 32, 24, ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 0)
		var ev := VBoxContainer.new()
		ev.alignment = BoxContainer.ALIGNMENT_CENTER
		ev.add_theme_constant_override("separation", 10)
		ev.add_child(ThemeFactory.make_label("本课聚焦发音与假名基础", 26, ThemeFactory.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		var sub_e := ThemeFactory.make_label("无需背诵语法条目，点击「本课词汇」试听每一个发音后再开战！", 20, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
		sub_e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ev.add_child(sub_e)
		empty_c.add_child(ev)
		_content_box.add_child(empty_c)
		return

	for raw_gid in g_ids:
		var gid: String = str(raw_gid)
		var g: Dictionary = DataManager.get_grammar_by_id(gid)
		if g.is_empty():
			continue
		var pat: String = str(g.get("pattern", ""))
		var conn: String = str(g.get("connection", ""))
		var meaning: String = str(g.get("meaning", "")).replace("?", "？").replace("!", "！").replace(":", "：")
		var ex_jp: String = str(g.get("example_jp", ""))
		var ex_zh: String = str(g.get("example_zh", "")).replace("?", "？").replace("!", "！").replace(":", "：")

		var card := ThemeFactory.make_paper_card(26, 22, 26, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 10)
		_content_box.add_child(card)

		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 12)
		card.add_child(gv)

		var top_g := HBoxContainer.new()
		top_g.add_theme_constant_override("separation", 12)
		var pat_lb := Label.new()
		pat_lb.text = pat
		pat_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pat_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
		pat_lb.add_theme_font_size_override("font_size", 32)
		pat_lb.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
		top_g.add_child(pat_lb)
		var lv_p := PanelContainer.new()
		lv_p.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.DUSK_SOFT, Color(0, 0, 0, 0), 999, 16, 6, 0, 0, 0.0))
		lv_p.add_child(ThemeFactory.make_label(str(g.get("level", "N5")), 17, ThemeFactory.DUSK_BLUE, true))
		top_g.add_child(lv_p)
		gv.add_child(top_g)

		if conn != "":
			var conn_p := PanelContainer.new()
			conn_p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			conn_p.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.DUSK_SOFT, Color(0, 0, 0, 0), 14, 14, 6, 0, 0, 0.0))
			conn_p.add_child(ThemeFactory.make_label("接续：%s" % conn, 18, ThemeFactory.DUSK_BLUE, true))
			gv.add_child(conn_p)

		var m_lb := ThemeFactory.make_label(meaning, 23, ThemeFactory.INK_PRIMARY, false)
		m_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gv.add_child(m_lb)

		if ex_jp != "":
			var ex_box := PanelContainer.new()
			ex_box.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color("#F3EDE2"), Color(0, 0, 0, 0), 18, 20, 14, 0, 0, 0.0))
			var exv := VBoxContainer.new()
			exv.add_theme_constant_override("separation", 6)
			var ej_lb := Label.new()
			ej_lb.text = ex_jp
			ej_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
			ej_lb.add_theme_font_size_override("font_size", 24)
			ej_lb.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
			ej_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			exv.add_child(ej_lb)
			if ex_zh != "":
				var ez_lb := ThemeFactory.make_label(ex_zh, 20, ThemeFactory.INK_SECONDARY, false)
				ez_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				exv.add_child(ez_lb)
			ex_box.add_child(exv)
			gv.add_child(ex_box)
