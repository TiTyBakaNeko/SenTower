extends Control

## WorldMapScene: Vertical scrollable 6-region Japanese pixel world map (00 Starter Island -> 05 Kyoto N1) with stage drawer.

var _drawer_overlay: Control = null
var _drawer_title: Label = null
var _drawer_sub: Label = null
var _drawer_list: VBoxContainer = null
var _drawer_ow_btn: Button = null
var _active_chapter: Dictionary = {}
var _notebook_instance: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Bright layered sea-to-sky sunlit vertical background (100% opaque, crisp palette)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#CBEAF7")
	add_child(bg)

	# Subtle decorative pixel grid waves behind the map
	var deco := Control.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(func() -> void:
		for y in range(140, 1920, 64):
			for x in range(0, 1080, 96):
				var off: int = 48 if (y / 64) % 2 == 1 else 0
				deco.draw_rect(Rect2(x + off, y, 28, 6), Color(1, 1, 1, 0.35))
		# Soft island silhouette ellipses
		deco.draw_circle(Vector2(210, 420), 220, Color("#B4E0EC"))
		deco.draw_circle(Vector2(880, 900), 260, Color("#B4E0EC"))
		deco.draw_circle(Vector2(260, 1460), 250, Color("#B4E0EC"))
	)
	add_child(deco)

	# Drifting sakura particles
	add_child(PixelWidgets.make_sakura_particles(16, 1080.0, 1920.0))

	# Top HUD
	PixelWidgets.make_top_hud(
		self,
		"日本列岛 · 六大章节",
		func() -> void: SceneTransition.go_to("res://scenes/TitleScene.tscn"),
		func() -> void: _open_notebook()
	)

	# Scrollable map column (compactly fits all 6 worlds cleanly above bottom dock with ample padding!)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 132
	scroll.offset_bottom = -168
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	add_child(scroll)

	var map_canvas := Control.new()
	map_canvas.custom_minimum_size = Vector2(1080, 1590)
	map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(map_canvas)

	# Compute node positions for the 6 worlds (all 6 fully visible inside scroll viewport with bottom margin!)
	var node_positions: Array[Vector2] = [
		Vector2(540, 1410), # 00 Starter Island (south, clear above dock!)
		Vector2(490, 1158), # 01 N5 Asatsuyu Town
		Vector2(590, 906),  # 02 N4 Sakura Academy
		Vector2(490, 654),  # 03 N3 Ginza Rail
		Vector2(590, 402),  # 04 N2 Moririn Press
		Vector2(540, 150),  # 05 N1 Kyoto Palace (north)
	]

	# Draw connecting railway/stone trail between chapters
	var trail := Control.new()
	trail.custom_minimum_size = Vector2(1080, 1590)
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trail.draw.connect(func() -> void:
		for i in range(node_positions.size() - 1):
			var a: Vector2 = node_positions[i]
			var b: Vector2 = node_positions[i + 1]
			var unlocked: bool = SaveManager.is_chapter_unlocked(i + 1)
			var rail_col: Color = Color("#D94B43") if unlocked else Color("#8CA3B5")
			trail.draw_line(a, b, Color("#3B2820"), 20.0)
			trail.draw_line(a, b, rail_col, 12.0)
			# Railroad ties / stepping stones
			for s in range(1, 7):
				var p: Vector2 = a.lerp(b, float(s) / 7.0)
				trail.draw_circle(p, 7.0, Color("#FAF5E8") if unlocked else Color("#D0DCE6"))
	)
	map_canvas.add_child(trail)

	# Place chapter island cards
	var chapters: Array[Dictionary] = DataManager.chapters
	for ch in chapters:
		var idx: int = int(ch.get("index", 0))
		if idx >= node_positions.size():
			continue
		var pos: Vector2 = node_positions[idx]
		var unlocked: bool = SaveManager.is_chapter_unlocked(idx)
		var card := _build_chapter_node(ch, unlocked)
		card.position = pos - Vector2(430, 102)
		map_canvas.add_child(card)

	# Bottom quick dock bar (direct entry to playable 2D overworld maps)
	var dock := PanelContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 24
	dock.offset_right = -24
	dock.offset_top = -148
	dock.offset_bottom = -24
	dock.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 20, 14))
	add_child(dock)

	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 18)
	dock.add_child(dh)

	var btn_island := Button.new()
	btn_island.text = "探索 00 启程岛"
	btn_island.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_island.custom_minimum_size = Vector2(0, 86)
	ThemeFactory.style_button(btn_island, "secondary", 29, false)
	btn_island.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		SaveManager.current_overworld = "starter_island"
		SceneTransition.go_to("res://scenes/OverworldScene.tscn")
	)
	dh.add_child(btn_island)

	var btn_town := Button.new()
	btn_town.text = "探索 01 朝露镇"
	btn_town.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_town.custom_minimum_size = Vector2(0, 86)
	ThemeFactory.style_button(btn_town, "primary", 29, false)
	btn_town.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		SaveManager.current_overworld = "asatsuyu_town"
		SceneTransition.go_to("res://scenes/OverworldScene.tscn")
	)
	dh.add_child(btn_town)

	_build_drawer()


func _build_chapter_node(ch: Dictionary, unlocked: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 196)
	panel.size = Vector2(860, 196)
	var style_name: String = "washi" if unlocked else "header"
	panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(style_name, 22, 14))
	panel.modulate = Color.WHITE if unlocked else Color(0.92, 0.92, 0.94, 0.96)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	panel.add_child(hbox)

	# Level emblem badge with crisp pixel roof/icon tint
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(148, 148)
	var tcol := Color(str(ch.get("theme_color", "#79C2E6")))
	if not unlocked:
		tcol = Color("#8C96A0")
	badge.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(tcol, ThemeFactory.INK, 20, 12, 10))
	hbox.add_child(badge)

	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", 4)
	badge.add_child(bv)
	bv.add_child(ThemeFactory.make_label(str(ch.get("code", "00")), 26, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	bv.add_child(ThemeFactory.make_label(str(ch.get("level", "PRE")), 42, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	bv.add_child(ThemeFactory.make_label("已解锁" if unlocked else "未解锁", 20, Color("#FFF8E8"), true, HORIZONTAL_ALIGNMENT_CENTER))

	# Chapter text info & star summary
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	hbox.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_row.add_child(ThemeFactory.make_label(str(ch.get("title", "")), 34, ThemeFactory.INK, true))
	top_row.add_child(ThemeFactory.make_label(str(ch.get("jp_title", "")), 24, ThemeFactory.CEDAR, true))
	vb.add_child(top_row)

	var sub_lb := ThemeFactory.make_label(str(ch.get("subtitle", "")), 25, ThemeFactory.INK, false)
	sub_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub_lb)

	var stars_earned: int = 0
	var stages: Array = ch.get("stages", [])
	for st in stages:
		stars_earned += SaveManager.get_stage_stars(str(st.get("id", "")))
	var max_stars: int = stages.size() * 3

	var prog_row := HBoxContainer.new()
	prog_row.add_theme_constant_override("separation", 8)
	prog_row.add_child(PixelWidgets.make_icon("star_full", 28))
	prog_row.add_child(ThemeFactory.make_label("星级进度 %d / %d · 共 %d 关" % [stars_earned, max_stars, stages.size()], 23, ThemeFactory.CEDAR, true))
	vb.add_child(prog_row)

	var open_btn := Button.new()
	open_btn.text = "进入" if unlocked else "定级"
	open_btn.custom_minimum_size = Vector2(138, 92)
	open_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_button(open_btn, "primary" if unlocked else "secondary", 28, not unlocked)
	open_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_open_drawer(ch, unlocked)
	)
	hbox.add_child(open_btn)

	return panel


func _build_drawer() -> void:
	_drawer_overlay = Control.new()
	_drawer_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_overlay.visible = false
	add_child(_drawer_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.14, 0.09, 0.07, 0.65)
	_drawer_overlay.add_child(dim)

	var sheet := PanelContainer.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.offset_left = 24
	sheet.offset_right = -24
	sheet.offset_top = -1260
	sheet.offset_bottom = -24
	sheet.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 28, 24))
	_drawer_overlay.add_child(sheet)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	sheet.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_title = ThemeFactory.make_label("", 38, ThemeFactory.INK, true)
	_drawer_sub = ThemeFactory.make_label("", 24, ThemeFactory.INK_SOFT)
	title_box.add_child(_drawer_title)
	title_box.add_child(_drawer_sub)
	head.add_child(title_box)

	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(130, 72)
	ThemeFactory.style_button(close_btn, "secondary", 28, true)
	close_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_drawer_overlay.visible = false
	)
	head.add_child(close_btn)

	_drawer_ow_btn = Button.new()
	_drawer_ow_btn.text = "进入箱庭探索地图"
	_drawer_ow_btn.custom_minimum_size = Vector2(0, 82)
	ThemeFactory.style_button(_drawer_ow_btn, "secondary", 30, false)
	_drawer_ow_btn.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		SaveManager.current_overworld = str(_active_chapter.get("overworld_id", "asatsuyu_town"))
		SceneTransition.go_to("res://scenes/OverworldScene.tscn")
	)
	vb.add_child(_drawer_ow_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	vb.add_child(scroll)

	_drawer_list = VBoxContainer.new()
	_drawer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_list.add_theme_constant_override("separation", 14)
	scroll.add_child(_drawer_list)


func _open_drawer(ch: Dictionary, unlocked: bool) -> void:
	_active_chapter = ch
	_drawer_title.text = str(ch.get("title", "")) + " · " + str(ch.get("jp_title", ""))
	_drawer_sub.text = str(ch.get("subtitle", ""))
	for child in _drawer_list.get_children():
		child.queue_free()

	if not unlocked:
		var unlock_btn := Button.new()
		unlock_btn.text = "直接定级解锁本章节（%s）" % str(ch.get("level", "N5"))
		unlock_btn.custom_minimum_size = Vector2(0, 90)
		ThemeFactory.style_button(unlock_btn, "primary", 30, true)
		unlock_btn.pressed.connect(func() -> void:
			SaveManager.apply_placement_level(str(ch.get("level", "N5")))
			SynthAudio.play_ok()
			SceneTransition.go_to("res://scenes/WorldMapScene.tscn")
		)
		_drawer_list.add_child(unlock_btn)

	var stages: Array = ch.get("stages", [])
	for i in range(stages.size()):
		var st: Dictionary = stages[i]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 14, 18, 12))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 14)
		row.add_child(rh)

		var kind_tag: String = str(st.get("kind", "kana"))
		var kind_label: String = "音调" if kind_tag == "kana" else ("锻造" if kind_tag == "morph" else ("斩切" if str(st.get("mode", "")) == "surgery" else "接续"))
		var tag_col: Color = ThemeFactory.SAKURA if kind_tag == "kana" else (Color("#E67E22") if kind_tag == "morph" else ThemeFactory.SKY)
		var tag_p := PanelContainer.new()
		tag_p.custom_minimum_size = Vector2(106, 62)
		tag_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(tag_col, ThemeFactory.INK, 10, 8, 6))
		tag_p.add_child(ThemeFactory.make_label(kind_label, 24, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
		rh.add_child(tag_p)

		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st_title: String = str(st.get("title", ""))
		if bool(st.get("is_boss", false)):
			st_title = "★ " + st_title
		rv.add_child(ThemeFactory.make_label(st_title, 28, ThemeFactory.INK, true))
		var stars: int = SaveManager.get_stage_stars(str(st.get("id", "")))
		var star_text: String = "已通关 %d★" % stars if stars > 0 else "未挑战 · %d 题" % int(st.get("target_count", 5))
		rv.add_child(ThemeFactory.make_label(star_text, 22, ThemeFactory.INK_SOFT))
		rh.add_child(rv)

		var go_btn := Button.new()
		go_btn.text = "挑战"
		go_btn.custom_minimum_size = Vector2(142, 74)
		ThemeFactory.style_button(go_btn, "primary" if bool(st.get("is_boss", false)) else "secondary", 26, false)
		var captured_st: Dictionary = st
		go_btn.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			SaveManager.launch_stage(captured_st)
		)
		rh.add_child(go_btn)
		_drawer_list.add_child(row)

	_drawer_overlay.visible = true


func _open_notebook() -> void:
	if _notebook_instance != null and is_instance_valid(_notebook_instance):
		_notebook_instance.visible = true
		return
	var packed: PackedScene = load("res://scenes/NotebookModal.tscn") as PackedScene
	if packed != null:
		_notebook_instance = packed.instantiate() as Control
		add_child(_notebook_instance)
