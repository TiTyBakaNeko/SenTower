extends Control

## V9.1 清新精装「言灵手账」（NotebookModal）
## - 彻底拆掉顶部 6 层“控件墙”：合并进度条与 N5~N1 筛选为一排可点选胶囊
## - 底栏主 Tab 进入时隐藏二级弹窗式「关闭」按钮（保留「统计存档」，支持 Esc / 返回键）
## - 收敛杂色与硬黑框：深靛墨主选 + 单一柔珊瑚朱红 CTA（复仇出击）
## - 纯假名词（surface == reading）严禁重复显示；圆形线稿喇叭与 04 词汇卡统一。

const PAGE_SIZE: int = 20
const StudyHeatmapScript = preload("res://scripts/ui/StudyHeatmap.gd")
const FlashcardModalScript = preload("res://scripts/ui/FlashcardModal.gd")

var _tab_idx: int = 2
var _page_idx: int = 0
var _heatmap_days: int = 28
var _content_box: VBoxContainer = null
var _tab_buttons: Array[Button] = []
var _level_buttons: Array[Button] = []
var _level_row_wrap: HBoxContainer = null
var _search_row: HBoxContainer = null
var _mode_row: HBoxContainer = null
var _search_text: String = ""
var _level_filter: String = "ALL"
var _codex_mode: String = "vocab"
var _io_status: Label = null
var _search_edit: LineEdit = null
var _vocab_btn: Button = null
var _grammar_btn: Button = null
var _vocab_line: ColorRect = null
var _grammar_line: ColorRect = null
var _furi_btn: Button = null
var _stats_btn: Button = null
var _built: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	MobileShell.bind_safe_area_responsive(self, _on_safe_area_changed)
	_on_safe_area_changed()


func _open_study(audio: bool) -> void:
	if has_node("ReadingRoom") or has_node("OutputPractice"):
		return
	var modal := preload("res://scripts/ui/ReadingRoom.gd").new()
	modal.audio_mode = audio
	modal.z_index = 80
	add_child(modal)
	modal.tree_exited.connect(func():
		if is_inside_tree() and not is_queued_for_deletion() and _tab_idx == 0:
			select_tab(0)
	)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE):
		queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not has_node("ReadingRoom") and not has_node("OutputPractice"):
			queue_free()
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.flush_save()


func _on_safe_area_changed() -> void:
	if _built:
		return
	_built = true

	if not SaveManager.get_wordbook_ids().is_empty():
		_tab_idx = 0

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = ThemeFactory.PAPER_IVORY
	add_child(bg)
	ThemeFactory.make_paper_grain_overlay(self, 0.025)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = 40
	root_v.offset_right = -40
	root_v.offset_top = 44 + top_safe
	root_v.offset_bottom = -196 - bot_safe
	root_v.add_theme_constant_override("separation", 16)
	add_child(root_v)

	# 头部：两行布局避免窄屏/大字号下学习入口挤压标题
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_v.add_child(head)
	var hdr := ThemeFactory.make_section_header("言灵手账", "", ThemeFactory.SAGE)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hdr)

	_stats_btn = Button.new()
	_stats_btn.text = "统计存档"
	_stats_btn.custom_minimum_size = Vector2(138, 52)
	ThemeFactory.style_tactical_btn(_stats_btn, "secondary", 19, 999.0, 0.0, 14, 4)
	_stats_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		select_tab(3)
	)
	head.add_child(_stats_btn)

	var study_row := HBoxContainer.new()
	study_row.add_theme_constant_override("separation", 12)
	root_v.add_child(study_row)
	for mode in ["分级阅读", "磨耳朵", "拼写造句"]:
		var entry := Button.new()
		entry.text = mode
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.custom_minimum_size = Vector2(0, 62)
		ThemeFactory.style_tactical_btn(entry, "secondary", 22, 999, 0, 12, 6)
		if mode == "拼写造句":
			entry.pressed.connect(func():
				if not has_node("OutputPractice") and not has_node("ReadingRoom"):
					var practice := preload("res://scripts/ui/OutputPractice.gd").new()
					practice.z_index = 80
					add_child(practice)
			)
		else:
			entry.pressed.connect(_open_study.bind(mode == "磨耳朵"))
		study_row.add_child(entry)

	# LAYER 1: 合并 N5~N1 进度仪表与等级筛选为一排可点选精简胶囊
	_level_row_wrap = HBoxContainer.new()
	_level_row_wrap.add_theme_constant_override("separation", 8)
	root_v.add_child(_level_row_wrap)
	_refresh_mastery_filter_row()

	# LAYER 2: 搜索框 + 全部 / 生词 / 宿敌（收敛为深靛墨主选 + 素白未选）
	_search_row = HBoxContainer.new()
	var search_row: HBoxContainer = _search_row
	search_row.add_theme_constant_override("separation", 10)
	root_v.add_child(search_row)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "搜索汉字、假名或释义…"
	_search_edit.text = _search_text
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.custom_minimum_size = Vector2(0, 56)
	_search_edit.add_theme_font_override("font", ThemeFactory.get_font(false))
	_search_edit.add_theme_font_size_override("font_size", 20)
	_search_edit.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
	_search_edit.add_theme_color_override("font_placeholder_color", ThemeFactory.INK_MUTED)
	_search_edit.add_theme_stylebox_override("normal", ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 18, 18, 8, 2, 0, 0.0))
	_search_edit.add_theme_stylebox_override("focus", ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, ThemeFactory.INK_PRIMARY, 18, 18, 8, 2, 0, 0.0))
	_search_edit.text_submitted.connect(func(txt: String) -> void:
		_search_text = txt
		select_tab(2)
	)
	_search_edit.text_changed.connect(func(txt: String) -> void:
		_search_text = txt
	)
	search_row.add_child(_search_edit)

	for qd in [["全部", 2], ["生词", 0], ["宿敌", 1]]:
		var qb := Button.new()
		qb.text = str(qd[0])
		qb.custom_minimum_size = Vector2(92, 56)
		var qidx: int = int(qd[1])
		qb.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			select_tab(qidx)
		)
		search_row.add_child(qb)
		_tab_buttons.append(qb)

	# LAYER 3: 轻量下划线「词汇 / 语法」切换 + 收敛式「假名」开关
	_mode_row = HBoxContainer.new()
	var mode_row: HBoxContainer = _mode_row
	mode_row.add_theme_constant_override("separation", 26)
	root_v.add_child(mode_row)

	var v_wrap := VBoxContainer.new()
	v_wrap.add_theme_constant_override("separation", 2)
	_vocab_btn = Button.new()
	_vocab_btn.flat = true
	_vocab_btn.text = "词汇"
	_vocab_btn.custom_minimum_size = Vector2(78, 42)
	_vocab_btn.add_theme_font_size_override("font_size", 22)
	_vocab_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_vocab_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_codex_mode = "vocab"
		select_tab(2)
	)
	v_wrap.add_child(_vocab_btn)
	_vocab_line = ColorRect.new()
	_vocab_line.custom_minimum_size = Vector2(56, 3)
	_vocab_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v_wrap.add_child(_vocab_line)
	mode_row.add_child(v_wrap)

	var g_wrap := VBoxContainer.new()
	g_wrap.add_theme_constant_override("separation", 2)
	_grammar_btn = Button.new()
	_grammar_btn.flat = true
	_grammar_btn.text = "语法"
	_grammar_btn.custom_minimum_size = Vector2(78, 42)
	_grammar_btn.add_theme_font_size_override("font_size", 22)
	_grammar_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_grammar_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_codex_mode = "grammar"
		select_tab(2)
	)
	g_wrap.add_child(_grammar_btn)
	_grammar_line = ColorRect.new()
	_grammar_line.custom_minimum_size = Vector2(56, 3)
	_grammar_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g_wrap.add_child(_grammar_line)
	mode_row.add_child(g_wrap)

	var sp_m := Control.new()
	sp_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(sp_m)

	_furi_btn = Button.new()
	_furi_btn.custom_minimum_size = Vector2(138, 42)
	_furi_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_furi_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		SaveManager.set_furigana(not SaveManager.is_furigana_on())
		select_tab(2)
	)
	mode_row.add_child(_furi_btn)

	# 列表区 + 底部 48px 象牙白柔和渐融
	var scroll_wrap := Control.new()
	scroll_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_wrap.clip_contents = true
	root_v.add_child(scroll_wrap)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	scroll_wrap.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 12)
	scroll.add_child(_content_box)

	var fade_mask := ThemeFactory.make_gradient_rect(Color(0.965, 0.949, 0.918, 0.0), ThemeFactory.PAPER_IVORY, false)
	fade_mask.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fade_mask.offset_top = -48
	fade_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_wrap.add_child(fade_mask)

	# 连贯悬浮底栏（当前点亮「手账」）
	MobileShell.build_bottom_nav(self, "codex", func() -> void: pass)

	select_tab(_tab_idx)


func _refresh_header_states() -> void:
	var filters_visible: bool = _tab_idx != 3
	if _level_row_wrap != null:
		_level_row_wrap.visible = filters_visible
	if _search_row != null:
		_search_row.visible = filters_visible
	if _mode_row != null:
		_mode_row.visible = (_tab_idx == 2)
	var quick_active: Array[int] = [2, 0, 1]
	for i in range(_tab_buttons.size()):
		var is_on: bool = (_tab_idx == quick_active[i])
		var b: Button = _tab_buttons[i]
		var sb := ThemeFactory.make_paper_card_style(
			ThemeFactory.INK_PRIMARY if is_on else ThemeFactory.CARD_WHITE,
			ThemeFactory.INK_PRIMARY if is_on else ThemeFactory.CARD_BORDER,
			16, 8, 4, 0 if is_on else 2, 0, 0.0
		)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("focus", sb)
		b.add_theme_font_override("font", ThemeFactory.get_font(is_on))
		b.add_theme_font_size_override("font_size", 19)
		b.add_theme_color_override("font_color", Color("#FFFFFF") if is_on else ThemeFactory.INK_SECONDARY)
		b.add_theme_color_override("font_hover_color", Color("#FFFFFF") if is_on else ThemeFactory.INK_PRIMARY)
		b.add_theme_color_override("font_pressed_color", Color("#FFFFFF") if is_on else ThemeFactory.INK_PRIMARY)

	if _stats_btn != null:
		ThemeFactory.style_tactical_btn(_stats_btn, "dusk" if _tab_idx == 3 else "secondary", 19, 999.0, 0.0, 14, 4)

	if _vocab_btn != null:
		var v_on: bool = (_codex_mode == "vocab")
		_vocab_btn.add_theme_font_override("font", ThemeFactory.get_font(v_on))
		_vocab_btn.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY if v_on else ThemeFactory.INK_MUTED)
		_vocab_btn.add_theme_color_override("font_hover_color", ThemeFactory.INK_PRIMARY)
		_vocab_line.color = ThemeFactory.INK_PRIMARY if v_on else Color(0, 0, 0, 0)
	if _grammar_btn != null:
		var g_on: bool = (_codex_mode == "grammar")
		_grammar_btn.add_theme_font_override("font", ThemeFactory.get_font(g_on))
		_grammar_btn.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY if g_on else ThemeFactory.INK_MUTED)
		_grammar_btn.add_theme_color_override("font_hover_color", ThemeFactory.INK_PRIMARY)
		_grammar_line.color = ThemeFactory.INK_PRIMARY if g_on else Color(0, 0, 0, 0)
	if _furi_btn != null:
		_furi_btn.visible = _codex_mode == "vocab"
		var f_on: bool = SaveManager.is_furigana_on()
		_furi_btn.text = "注音：开" if f_on else "注音：关"
		var fsb := ThemeFactory.make_paper_card_style(
			ThemeFactory.PAPER_SAND if f_on else ThemeFactory.CARD_WHITE,
			ThemeFactory.CARD_BORDER, 999, 12, 4, 2, 0, 0.0
		)
		_furi_btn.add_theme_stylebox_override("normal", fsb)
		_furi_btn.add_theme_stylebox_override("hover", fsb)
		_furi_btn.add_theme_stylebox_override("pressed", fsb)
		_furi_btn.add_theme_stylebox_override("focus", fsb)
		_furi_btn.add_theme_font_override("font", ThemeFactory.get_font(false))
		_furi_btn.add_theme_font_size_override("font_size", 18)
		_furi_btn.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY if f_on else ThemeFactory.INK_SECONDARY)
		_furi_btn.add_theme_color_override("font_hover_color", ThemeFactory.INK_PRIMARY if f_on else ThemeFactory.INK_SECONDARY)
		_furi_btn.add_theme_color_override("font_pressed_color", ThemeFactory.INK_PRIMARY if f_on else ThemeFactory.INK_SECONDARY)


func select_tab(idx: int, reset_page: bool = true) -> void:
	if reset_page or idx != _tab_idx:
		_page_idx = 0
	_tab_idx = idx
	_refresh_header_states()
	_refresh_mastery_filter_row()
	for c in _content_box.get_children():
		c.queue_free()

	match idx:
		0: _build_wordbook_tab()
		1: _build_nemesis_tab()
		2: _build_codex_tab()
		3: _build_stats_and_save_tab()

	var bot_sp := Control.new()
	bot_sp.custom_minimum_size = Vector2(0, 44)
	_content_box.add_child(bot_sp)


func _append_pager(total_items: int, on_page_tab: int) -> void:
	var total_pages: int = maxi(1, int(ceil(float(total_items) / float(PAGE_SIZE))))
	if total_pages <= 1:
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	var prev_b := Button.new()
	prev_b.text = "上一页"
	prev_b.custom_minimum_size = Vector2(142, 56)
	prev_b.disabled = _page_idx <= 0
	ThemeFactory.style_tactical_btn(prev_b, "disabled" if prev_b.disabled else "secondary", 20, 999.0, 0.0, 14, 6)
	prev_b.pressed.connect(func() -> void:
		if _page_idx > 0:
			_page_idx -= 1
			SynthAudio.play_tap()
			select_tab(on_page_tab, false)
	)
	row.add_child(prev_b)

	var page_lb := ThemeFactory.make_label("第 %d / %d 页（共 %d 条）" % [_page_idx + 1, total_pages, total_items], 19, ThemeFactory.INK_SECONDARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	page_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(page_lb)

	var next_b := Button.new()
	next_b.text = "下一页"
	next_b.custom_minimum_size = Vector2(142, 56)
	next_b.disabled = _page_idx >= total_pages - 1
	ThemeFactory.style_tactical_btn(next_b, "disabled" if next_b.disabled else "secondary", 20, 999.0, 0.0, 14, 6)
	next_b.pressed.connect(func() -> void:
		if _page_idx < total_pages - 1:
			_page_idx += 1
			SynthAudio.play_tap()
			select_tab(on_page_tab, false)
	)
	row.add_child(next_b)
	_content_box.add_child(row)


func _refresh_mastery_filter_row() -> void:
	if _level_row_wrap == null:
		return
	for ch in _level_row_wrap.get_children():
		_level_row_wrap.remove_child(ch)
		ch.queue_free()
	_level_buttons.clear()

	# 全部筛选胶囊
	var all_on: bool = (_level_filter == "ALL")
	var all_b := Button.new()
	all_b.text = "全部"
	all_b.custom_minimum_size = Vector2(104, 62)
	var all_sb := ThemeFactory.make_paper_card_style(
		ThemeFactory.INK_PRIMARY if all_on else ThemeFactory.CARD_WHITE,
		ThemeFactory.INK_PRIMARY if all_on else ThemeFactory.CARD_BORDER,
		18, 10, 6, 0 if all_on else 2, 0, 0.0
	)
	all_b.add_theme_stylebox_override("normal", all_sb)
	all_b.add_theme_stylebox_override("hover", all_sb)
	all_b.add_theme_stylebox_override("pressed", all_sb)
	all_b.add_theme_stylebox_override("focus", all_sb)
	all_b.add_theme_font_override("font", ThemeFactory.get_font(all_on))
	all_b.add_theme_font_size_override("font_size", 19)
	all_b.add_theme_color_override("font_color", Color("#FFFFFF") if all_on else ThemeFactory.INK_SECONDARY)
	all_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_level_filter = "ALL"
		select_tab(2)
	)
	_level_row_wrap.add_child(all_b)
	_level_buttons.append(all_b)

	# 5 个可点击的 N5~N1 掌握度进度筛选胶囊
	var stats: Array[Dictionary] = SaveManager.get_jlpt_mastery_stats()
	for row in stats:
		var lv: String = str(row["level"])
		var mastered: int = int(row["mastered"])
		var total: int = int(row["total"])
		var pct: float = float(row["pct"])
		var is_on: bool = (_level_filter == lv)
		var pct_str: String = ("%d%%" % int(round(pct))) if (pct == 0.0 or pct >= 10.0) else ("%.1f%%" % pct)

		var blk := Button.new()
		blk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blk.custom_minimum_size = Vector2(0, 62)
		var b_sb := ThemeFactory.make_paper_card_style(
			ThemeFactory.INK_PRIMARY if is_on else ThemeFactory.CARD_WHITE,
			ThemeFactory.INK_PRIMARY if is_on else ThemeFactory.CARD_BORDER,
			18, 0, 0, 0 if is_on else 2, 0, 0.0
		)
		blk.add_theme_stylebox_override("normal", b_sb)
		blk.add_theme_stylebox_override("hover", b_sb)
		blk.add_theme_stylebox_override("pressed", b_sb)
		blk.add_theme_stylebox_override("focus", b_sb)
		ThemeFactory.add_press_feedback(blk)

		var bv := VBoxContainer.new()
		bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 10
		bv.offset_right = -10
		bv.offset_top = 8
		bv.offset_bottom = -8
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 5)
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blk.add_child(bv)

		var top_r := HBoxContainer.new()
		top_r.alignment = BoxContainer.ALIGNMENT_CENTER
		top_r.add_theme_constant_override("separation", 4)
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lv_lb := ThemeFactory.make_label(lv, 16, Color("#FFFFFF") if is_on else ThemeFactory.INK_SECONDARY, true)
		lv_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(lv_lb)
		var sp_b := Control.new()
		sp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(sp_b)
		var pct_lb := ThemeFactory.make_label(pct_str, 17, Color("#FFFFFF") if is_on else ThemeFactory.INK_PRIMARY, true)
		pct_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(pct_lb)
		bv.add_child(top_r)

		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(0, 5)
		pb.max_value = float(maxi(1, total))
		pb.value = float(mastered)
		pb.show_percentage = false
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(1, 1, 1, 0.25) if is_on else Color("#E5DFD3")
		bg_sb.set_corner_radius_all(3)
		pb.add_theme_stylebox_override("background", bg_sb)
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = ThemeFactory.CORAL if is_on else ThemeFactory.SAGE
		fsb.set_corner_radius_all(3)
		pb.add_theme_stylebox_override("fill", fsb)
		bv.add_child(pb)

		var clv: String = lv
		blk.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			_level_filter = clv
			select_tab(2)
		)
		_level_row_wrap.add_child(blk)
		_level_buttons.append(blk)


func _make_round_voice_btn(vid: String, txt: String) -> Button:
	var sp_b := Button.new()
	sp_b.custom_minimum_size = Vector2(52, 52)
	sp_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER, 999, 0, 0, 2, 0, 0.0)
	var sb_h := ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER, 999, 0, 0, 2, 0, 0.0)
	sp_b.add_theme_stylebox_override("normal", sb)
	sp_b.add_theme_stylebox_override("hover", sb_h)
	sp_b.add_theme_stylebox_override("pressed", sb_h)
	sp_b.add_theme_stylebox_override("focus", sb)
	var ic := LineIcon.create("speaker", Vector2(22, 22), ThemeFactory.INK_PRIMARY, 2.2, false)
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ic.offset_left = -11
	ic.offset_right = 11
	ic.offset_top = -11
	ic.offset_bottom = 11
	sp_b.add_child(ic)
	sp_b.pressed.connect(func() -> void: VoicePlayer.play_jp(vid, txt, true))
	return sp_b


func _build_wordbook_tab() -> void:
	var ids: Array[String] = SaveManager.get_wordbook_ids()
	var sum := ThemeFactory.make_paper_card(22, 16, 22, ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER, 0)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 12)
	var lb := ThemeFactory.make_label("已收藏 %d 词 · 自动注入生词复仇塔" % ids.size(), 21, ThemeFactory.INK_PRIMARY, true)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(lb)
	var go_b := Button.new()
	go_b.text = "复仇出击"
	go_b.custom_minimum_size = Vector2(148, 52)
	ThemeFactory.style_tactical_btn(go_b, "primary", 19, 999.0, 0.0, 14, 4)
	go_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_new_run("tower_revenge")
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	sh.add_child(go_b)
	sum.add_child(sh)
	_content_box.add_child(sum)

	if ids.is_empty():
		var empty_c := ThemeFactory.make_paper_card(28, 38, 24, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER_SOFT, 4)
		empty_c.add_child(ThemeFactory.make_label("战斗中点右上角星标即可收藏生词至复仇池", 21, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))
		_content_box.add_child(empty_c)
		return

	var total_pages: int = maxi(1, int(ceil(float(ids.size()) / float(PAGE_SIZE))))
	_page_idx = clampi(_page_idx, 0, total_pages - 1)
	var start_i: int = _page_idx * PAGE_SIZE
	var end_i: int = mini(ids.size(), start_i + PAGE_SIZE)
	for wi in range(start_i, end_i):
		var wid: String = ids[wi]
		var e: Dictionary = RoguelikeRun.find_entry_by_id(wid)
		if e.is_empty():
			continue
		var surf_txt: String = str(e.get("surface", ""))
		var read_txt: String = str(e.get("reading", ""))
		var card := ThemeFactory.make_paper_card(24, 18, 22, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 6)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		card.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 10)
		var lv_tag := ThemeFactory.make_label(str(e["level"]), 16, ThemeFactory.INK_SECONDARY, true)
		top_line.add_child(lv_tag)
		var s_lb := Label.new()
		s_lb.text = surf_txt
		s_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
		s_lb.add_theme_font_size_override("font_size", 28)
		s_lb.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
		top_line.add_child(s_lb)
		# 纯假名词严禁重复显示读音！
		if read_txt != "" and read_txt != surf_txt:
			var r_lb := Label.new()
			r_lb.text = read_txt
			r_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(false))
			r_lb.add_theme_font_size_override("font_size", 19)
			r_lb.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
			top_line.add_child(r_lb)
		v.add_child(top_line)
		v.add_child(ThemeFactory.make_label(str(e["meaning"]), 20, ThemeFactory.INK_SECONDARY))
		h.add_child(v)
		var wb_clip: String = VoicePlayer.resolve_clip_key(wid, read_txt, surf_txt)
		if wb_clip != "":
			h.add_child(_make_round_voice_btn(wb_clip, read_txt if read_txt != "" else surf_txt))
		var rm_b := Button.new()
		rm_b.text = "移除"
		rm_b.custom_minimum_size = Vector2(88, 48)
		rm_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ThemeFactory.style_tactical_btn(rm_b, "secondary", 18, 999.0, 0.0, 10, 4)
		var cid: String = wid
		rm_b.pressed.connect(func() -> void:
			SaveManager.toggle_wordbook(cid)
			SynthAudio.play_tap()
			select_tab(0)
		)
		h.add_child(rm_b)
		_content_box.add_child(card)

	_append_pager(ids.size(), 0)

	# 温柔克制的手账留白引导语
	var foot_pad := MarginContainer.new()
	foot_pad.add_theme_constant_override("margin_top", 28)
	foot_pad.add_theme_constant_override("margin_bottom", 12)
	var fv := VBoxContainer.new()
	fv.alignment = BoxContainer.ALIGNMENT_CENTER
	fv.add_theme_constant_override("separation", 8)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(72, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.color = Color(ThemeFactory.CARD_BORDER.r, ThemeFactory.CARD_BORDER.g, ThemeFactory.CARD_BORDER.b, 0.9)
	fv.add_child(rule)
	fv.add_child(ThemeFactory.make_label("收藏词条会自动加入生词复仇塔", 19, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))
	fv.add_child(ThemeFactory.make_label("每日温故三两词，下次破盾便更笃定", 17, ThemeFactory.INK_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER))
	foot_pad.add_child(fv)
	_content_box.add_child(foot_pad)


func _build_nemesis_tab() -> void:
	var nems: Array[String] = SaveManager.get_nemesis_history()
	var sum := ThemeFactory.make_paper_card(22, 16, 22, ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER, 0)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 12)
	var lb := ThemeFactory.make_label("宿敌错题 %d 项 · 优先打包短 Boss 清算" % nems.size(), 20, ThemeFactory.INK_PRIMARY, true)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(lb)
	var boss_b := Button.new()
	boss_b.text = "宿敌清算"
	boss_b.custom_minimum_size = Vector2(126, 52)
	ThemeFactory.style_tactical_btn(boss_b, "dusk", 18, 999.0, 0.0, 10, 4)
	boss_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_nemesis_liquidation()
		SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
	)
	sh.add_child(boss_b)
	var go_b := Button.new()
	go_b.text = "复仇塔"
	go_b.custom_minimum_size = Vector2(110, 52)
	ThemeFactory.style_tactical_btn(go_b, "primary", 18, 999.0, 0.0, 10, 4)
	go_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_new_run("tower_revenge")
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	sh.add_child(go_b)
	sum.add_child(sh)
	_content_box.add_child(sum)

	if nems.is_empty():
		var empty_c := ThemeFactory.make_paper_card(28, 36, 24, ThemeFactory.SAGE_SOFT, Color(0, 0, 0, 0), 0)
		empty_c.add_child(ThemeFactory.make_label("目前零宿敌错题，保持状态！", 21, Color("#2E5C56"), true, HORIZONTAL_ALIGNMENT_CENTER))
		_content_box.add_child(empty_c)
		return

	var total_pages: int = maxi(1, int(ceil(float(nems.size()) / float(PAGE_SIZE))))
	_page_idx = clampi(_page_idx, 0, total_pages - 1)
	var start_i: int = _page_idx * PAGE_SIZE
	var end_i: int = mini(nems.size(), start_i + PAGE_SIZE)
	for ni in range(start_i, end_i):
		var nid: String = nems[ni]
		var e: Dictionary = RoguelikeRun.find_entry_by_id(nid)
		if e.is_empty():
			continue
		var surf_txt: String = str(e.get("surface", ""))
		var read_txt: String = str(e.get("reading", ""))
		var title_s: String = ("%s %s" % [str(e["level"]), surf_txt]) if (not SaveManager.is_furigana_on() or read_txt == "" or read_txt == surf_txt) else ("%s %s  %s" % [str(e["level"]), surf_txt, read_txt])
		var card := ThemeFactory.make_paper_card(22, 16, 22, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 6)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		var s_lb := Label.new()
		s_lb.text = title_s
		s_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
		s_lb.add_theme_font_size_override("font_size", 24)
		s_lb.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
		v.add_child(s_lb)
		v.add_child(ThemeFactory.make_label(str(e["meaning"]), 20, ThemeFactory.INK_SECONDARY))
		h.add_child(v)
		var nem_clip: String = VoicePlayer.resolve_clip_key(nid, read_txt, surf_txt)
		if nem_clip != "":
			h.add_child(_make_round_voice_btn(nem_clip, read_txt if read_txt != "" else surf_txt))
		var clear_b := Button.new()
		clear_b.text = "移出宿敌"
		clear_b.custom_minimum_size = Vector2(116, 48)
		clear_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ThemeFactory.style_tactical_btn(clear_b, "secondary", 18, 999.0, 0.0, 10, 4)
		var cid: String = nid
		clear_b.pressed.connect(func() -> void:
			SaveManager.remove_nemesis_history(cid)
			SynthAudio.play_ok()
			select_tab(1)
		)
		h.add_child(clear_b)
		_content_box.add_child(card)

	_append_pager(nems.size(), 1)


func _build_codex_tab() -> void:
	if _codex_mode == "vocab":
		var res: Array[Dictionary] = DataManager.search_vocab(_search_text, _level_filter, PAGE_SIZE, _page_idx * PAGE_SIZE)
		var total_v: int = DataManager.search_vocab(_search_text, _level_filter, 99999, 0).size() if _search_text.strip_edges() != "" else (DataManager.all_vocab.size() if _level_filter == "ALL" else (DataManager.vocab_by_level.get(_level_filter, []) as Array).size())
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		_content_box.add_child(grid)

		for it in res:
			var iid: String = str(it.get("id", ""))
			var saved: bool = SaveManager.is_in_wordbook(iid)
			var lv_s: String = str(it.get("level", "N5"))
			var surf_txt: String = str(it.get("surface", ""))
			var read_txt: String = str(it.get("reading", ""))

			var card := ThemeFactory.make_paper_card(18, 14, 22, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 6)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.custom_minimum_size = Vector2(0, 174)

			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 6)
			card.add_child(cv)

			var top_row := HBoxContainer.new()
			top_row.add_theme_constant_override("separation", 6)
			top_row.add_child(ThemeFactory.make_label(lv_s, 16, ThemeFactory.INK_SECONDARY, true))
			var sp_c := Control.new()
			sp_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_row.add_child(sp_c)

			var codex_clip: String = VoicePlayer.resolve_clip_key(iid, read_txt, surf_txt)
			if codex_clip != "":
				var sp_v := Button.new()
				sp_v.custom_minimum_size = Vector2(40, 40)
				var vsb := ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 999, 0, 0, 2, 0, 0.0)
				sp_v.add_theme_stylebox_override("normal", vsb)
				sp_v.add_theme_stylebox_override("hover", vsb)
				sp_v.add_theme_stylebox_override("pressed", vsb)
				var ic := LineIcon.create("speaker", Vector2(18, 18), ThemeFactory.INK_PRIMARY, 2.2, false)
				ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
				ic.offset_left = -9
				ic.offset_right = 9
				ic.offset_top = -9
				ic.offset_bottom = 9
				sp_v.add_child(ic)
				var iid_c: String = codex_clip
				var rtxt_c: String = read_txt if read_txt != "" else surf_txt
				sp_v.pressed.connect(func() -> void: VoicePlayer.play_jp(iid_c, rtxt_c, true))
				top_row.add_child(sp_v)

			var star_b := Button.new()
			star_b.custom_minimum_size = Vector2(40, 40)
			star_b.flat = true
			var sic := LineIcon.create("star", Vector2(22, 22), ThemeFactory.AMBER if saved else ThemeFactory.INK_MUTED, 2.4, saved)
			sic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			sic.offset_left = -11
			sic.offset_right = 11
			sic.offset_top = -11
			sic.offset_bottom = 11
			star_b.add_child(sic)
			var iid_s: String = iid
			star_b.pressed.connect(func() -> void:
				SaveManager.toggle_wordbook(iid_s)
				SynthAudio.play_tap()
				select_tab(2)
			)
			top_row.add_child(star_b)
			cv.add_child(top_row)

			var surf_lb := Label.new()
			surf_lb.text = surf_txt
			surf_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
			surf_lb.add_theme_font_size_override("font_size", 29)
			surf_lb.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
			surf_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			cv.add_child(surf_lb)

			if SaveManager.is_furigana_on() and read_txt != "" and read_txt != surf_txt:
				var rd_lb := Label.new()
				rd_lb.text = read_txt
				rd_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(false))
				rd_lb.add_theme_font_size_override("font_size", 17)
				rd_lb.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
				rd_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				cv.add_child(rd_lb)

			var mean_lb := ThemeFactory.make_label(str(it.get("meaning_zh", it.get("meaning", ""))), 19, ThemeFactory.INK_SECONDARY)
			mean_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			mean_lb.max_lines_visible = 2
			mean_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			cv.add_child(mean_lb)

			grid.add_child(card)
		_append_pager(total_v, 2)
	else:
		var res: Array[Dictionary] = DataManager.search_grammar(_search_text, _level_filter, PAGE_SIZE, _page_idx * PAGE_SIZE)
		var total_g: int = DataManager.search_grammar(_search_text, _level_filter, 99999, 0).size() if _search_text.strip_edges() != "" else (DataManager.all_grammar.size() if _level_filter == "ALL" else (DataManager.grammar_by_level.get(_level_filter, []) as Array).size())
		for it in res:
			var card := ThemeFactory.make_paper_card(22, 16, 22, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 6)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 6)
			card.add_child(v)
			var gp: String = str(it.get("pattern", ""))
			var gc: String = str(it.get("connection", "")).strip_edges()
			var g_head: String = "%s %s" % [str(it.get("level", "")), gp]
			if gc != "" and gc != "—":
				g_head += "  ·  " + gc
			v.add_child(ThemeFactory.make_label(g_head, 22, ThemeFactory.DUSK_BLUE, true))
			v.add_child(ThemeFactory.make_label(str(it.get("meaning", "")), 20, ThemeFactory.INK_PRIMARY, true))
			var ex_box := PanelContainer.new()
			ex_box.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color("#F3EDE2"), Color(0, 0, 0, 0), 16, 16, 10, 0, 0, 0.0))
			var ex_zh: String = str(it.get("example_zh", "")).replace("?", "？")
			var ex_lb := ThemeFactory.make_label("%s\n%s" % [str(it.get("example_jp", "")), ex_zh], 18, ThemeFactory.INK_SECONDARY)
			ex_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ex_box.add_child(ex_lb)
			v.add_child(ex_box)
			_content_box.add_child(card)
		_append_pager(total_g, 2)


func _build_stats_and_save_tab() -> void:
	var ok_n: int = int(SaveManager.data.get("total_correct", 0))
	var ng_n: int = int(SaveManager.data.get("total_wrong", 0))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_content_box.add_child(grid)
	for stat in [
		["累计一闪", "%d 次" % SaveManager.get_total_flashes(), ThemeFactory.DUSK_BLUE],
		["最高连击", "×%d" % SaveManager.get_max_flash_combo(), ThemeFactory.AMBER],
		["累计答对", "%d 题" % ok_n, ThemeFactory.SAGE],
		["累计错题", "%d 题" % ng_n, ThemeFactory.CORAL],
	]:
		var p := ThemeFactory.make_paper_card(20, 16, 22, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 6)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vb := VBoxContainer.new()
		vb.add_child(ThemeFactory.make_label(stat[0], 17, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(ThemeFactory.make_label(stat[1], 32, stat[2], true, HORIZONTAL_ALIGNMENT_CENTER))
		p.add_child(vb)
		grid.add_child(p)

	# Phase B: Learning Heatmap (28 / 90 days) + Streak + Dual Daily Goals Card
	var hm_card := ThemeFactory.make_paper_card(24, 20, 22, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 8)
	_content_box.add_child(hm_card)
	var hm_v := VBoxContainer.new()
	hm_v.add_theme_constant_override("separation", 14)
	hm_card.add_child(hm_v)

	var prog: Dictionary = SaveManager.get_today_learning_progress()
	var wsum: Dictionary = SaveManager.get_learning_window_summary(_heatmap_days)
	var hm_cells: Array[Dictionary] = SaveManager.get_learning_heatmap(_heatmap_days)
	var due_sum: Dictionary = SaveManager.get_due_review_summary()

	var hm_head := HBoxContainer.new()
	hm_head.add_theme_constant_override("separation", 10)
	hm_v.add_child(hm_head)
	hm_head.add_child(ThemeFactory.make_label("学习热力图", 24, ThemeFactory.INK_PRIMARY, true))

	var st_pill := PanelContainer.new()
	st_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	st_pill.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.AMBER_SOFT, Color.TRANSPARENT, 999, 12, 4, 0))
	st_pill.add_child(ThemeFactory.make_label("连续 %d 天" % int(prog["streak"]), 17, ThemeFactory.INK_PRIMARY, true))
	hm_head.add_child(st_pill)

	var hm_sp := Control.new()
	hm_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hm_head.add_child(hm_sp)

	for dw in [28, 90]:
		var dw_b := Button.new()
		dw_b.text = "%d天" % dw
		dw_b.custom_minimum_size = Vector2(78, 44)
		var dw_on: bool = (_heatmap_days == dw)
		ThemeFactory.style_tactical_btn(dw_b, "dusk" if dw_on else "secondary", 18, 999.0, 0.0, 10, 4)
		var cap_dw: int = dw
		dw_b.pressed.connect(func() -> void:
			if _heatmap_days != cap_dw:
				_heatmap_days = cap_dw
				SynthAudio.play_tap()
				select_tab(3)
		)
		hm_head.add_child(dw_b)

	# Dual goals inside stats card
	var goal_row := HBoxContainer.new()
	goal_row.add_theme_constant_override("separation", 14)
	hm_v.add_child(goal_row)

	for gspec in [
		["今日新学 %d / %d" % [int(prog["new"]), int(prog["new_goal"])], int(prog["new"]), int(prog["new_goal"]), ThemeFactory.SAGE],
		["今日复习 %d / %d" % [int(prog["review"]), int(prog["review_goal"])], int(prog["review"]), int(prog["review_goal"]), ThemeFactory.DUSK_BLUE],
	]:
		var gv := VBoxContainer.new()
		gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gv.add_theme_constant_override("separation", 5)
		gv.add_child(ThemeFactory.make_label(str(gspec[0]), 18, ThemeFactory.INK_SECONDARY, true))
		var gpb := ProgressBar.new()
		gpb.custom_minimum_size = Vector2(0, 10)
		gpb.max_value = float(maxi(1, int(gspec[2])))
		gpb.value = float(mini(int(gspec[1]), int(gspec[2])))
		gpb.show_percentage = false
		gpb.add_theme_stylebox_override("background", ThemeFactory.make_flat_badge(Color("#ECE6DA"), Color.TRANSPARENT, 5, 0, 0, 0))
		gpb.add_theme_stylebox_override("fill", ThemeFactory.make_flat_badge(gspec[3], Color.TRANSPARENT, 5, 0, 0, 0))
		gv.add_child(gpb)
		goal_row.add_child(gv)

	var edit_goal_b := Button.new()
	edit_goal_b.text = "目标"
	edit_goal_b.custom_minimum_size = Vector2(78, 48)
	edit_goal_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_tactical_btn(edit_goal_b, "secondary", 18, 999.0, 0.0, 10, 4)
	edit_goal_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		FlashcardModalScript.open_goals_modal(self, func() -> void:
			select_tab(3)
		)
	)
	goal_row.add_child(edit_goal_b)

	# Single-node custom-drawn heatmap
	var hm_widget := StudyHeatmapScript.new()
	hm_widget.name = "StudyHeatmap"
	hm_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hm_widget.set_data(hm_cells, _heatmap_days)
	hm_v.add_child(hm_widget)

	# Footer legend + window summary
	var leg_row := HBoxContainer.new()
	leg_row.add_theme_constant_override("separation", 8)
	hm_v.add_child(leg_row)
	var sum_lb := ThemeFactory.make_label("近 %d 天活跃 %d 天 · 新 %d / 复 %d · 最长连签 %d 天" % [_heatmap_days, int(wsum["active_days"]), int(wsum["total_new"]), int(wsum["total_review"]), int(wsum["max_streak"])], 16, ThemeFactory.INK_SECONDARY, false)
	sum_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leg_row.add_child(sum_lb)
	leg_row.add_child(ThemeFactory.make_label("少", 15, ThemeFactory.INK_MUTED, false))
	for li in range(5):
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(18, 18)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(StudyHeatmapScript.get_level_color(li), Color.TRANSPARENT, 4, 0, 0, 0))
		leg_row.add_child(sw)
	leg_row.add_child(ThemeFactory.make_label("多", 15, ThemeFactory.INK_MUTED, false))

	# Quick review shortcuts
	var rev_row := HBoxContainer.new()
	rev_row.add_theme_constant_override("separation", 12)
	hm_v.add_child(rev_row)
	var fc_b := Button.new()
	fc_b.text = ("极速闪卡（%d 到期）" % int(due_sum["total"])) if int(due_sum["total"]) > 0 else "极速闪卡 · 已清零"
	fc_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fc_b.custom_minimum_size = Vector2(0, 62)
	ThemeFactory.style_tactical_btn(fc_b, "primary" if int(due_sum["total"]) > 0 else "secondary", 20, 18.0, 0.0, 10, 6)
	fc_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		FlashcardModalScript.show_modal(self, func() -> void:
			select_tab(3)
		, func() -> void:
			RoguelikeRun.start_nemesis_liquidation()
			SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
		)
	)
	rev_row.add_child(fc_b)

	var nboss_b := Button.new()
	nboss_b.text = ("宿敌清算（%d）" % int(due_sum["nemesis_count"])) if int(due_sum["nemesis_count"]) > 0 else "宿敌清算"
	nboss_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nboss_b.custom_minimum_size = Vector2(0, 62)
	ThemeFactory.style_tactical_btn(nboss_b, "dusk", 20, 18.0, 0.0, 10, 6)
	nboss_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_nemesis_liquidation()
		SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
	)
	rev_row.add_child(nboss_b)

	_content_box.add_child(ThemeFactory.make_label("存档导入与导出", 21, ThemeFactory.INK_PRIMARY, true))
	var text_edit := TextEdit.new()
	text_edit.custom_minimum_size = Vector2(0, 260)
	text_edit.text = SaveManager.export_json()
	text_edit.add_theme_font_override("font", ThemeFactory.get_font(false))
	text_edit.add_theme_font_size_override("font_size", 17)
	text_edit.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
	text_edit.add_theme_stylebox_override("normal", ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 18, 14, 12, 2, 0, 0.0))
	_content_box.add_child(text_edit)

	var io_h := HBoxContainer.new()
	io_h.add_theme_constant_override("separation", 12)
	var exp_b := Button.new()
	exp_b.text = "导出并复制"
	exp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_b.custom_minimum_size = Vector2(0, 68)
	ThemeFactory.style_tactical_btn(exp_b, "secondary", 22, 20.0, 0.0, 12, 8)
	exp_b.pressed.connect(func() -> void:
		var raw: String = SaveManager.export_json()
		text_edit.text = raw
		DisplayServer.clipboard_set(raw)
		_io_status.text = "已导出并复制到剪贴板"
		SynthAudio.play_ok()
	)
	io_h.add_child(exp_b)

	var imp_b := Button.new()
	imp_b.text = "导入覆盖存档"
	imp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_b.custom_minimum_size = Vector2(0, 68)
	ThemeFactory.style_tactical_btn(imp_b, "primary", 22, 20.0, 0.0, 12, 8)
	imp_b.pressed.connect(func() -> void:
		var ok: bool = SaveManager.import_json(text_edit.text)
		_io_status.text = "存档导入成功" if ok else "JSON 格式有误"
		SynthAudio.play_ok() if ok else SynthAudio.play_wrong()
	)
	io_h.add_child(imp_b)
	_content_box.add_child(io_h)

	_io_status = ThemeFactory.make_label("存档已保存在本机", 18, ThemeFactory.SAGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_content_box.add_child(_io_status)
