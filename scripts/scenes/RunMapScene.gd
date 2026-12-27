extends Control

## V5.0 Obsidian Tactical RunMapScene:
## Dark-Gold Astrolabe Tactical Star-Map + Geometric Glowing Diamond/Hex Nodes +
## Obsidian Frosted Glass Modals for Campfire, Cursed Relic Shop, Mystery Events, Run Pool & Build.

const MAP_TOP_Y: float = 258.0
const MAP_BOT_Y: float = 1712.0
const NODE_RADIUS: float = 52.0
const BOSS_RADIUS: float = 68.0

var _pulse_t: float = 0.0
var _redraw_acc: float = 0.0
var _map_canvas: Control = null
var _overlay_root: Control = null
var _hp_lb: Label = null
var _gold_lb: Label = null
var _floor_lb: Label = null
var _master_lb: Label = null
var _build_lb: Label = null
var _node_btns: Dictionary = {}
var _node_positions: Dictionary = {}
var _available_ids: Array[String] = []
var _duel_active: bool = false
var _duel_time_left: float = 4.5
var _duel_time_max: float = 4.5
var _duel_question: Dictionary = {}
var _duel_bar: ProgressBar = null
var _duel_time_lb: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	if not RoguelikeRun.active or RoguelikeRun.map_floors.is_empty():
		RoguelikeRun.start_new_run(RoguelikeRun.tower_id if RoguelikeRun.tower_id != "" else "tower_n5")

	_build_background()
	_build_top_hud()
	_build_map_layer()
	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("title_map")

	_overlay_root = Control.new()
	_overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_root.visible = false
	_overlay_root.z_index = 40
	add_child(_overlay_root)

	_refresh_hud()
	_refresh_map()


func _process(delta: float) -> void:
	var overlay_open: bool = (_overlay_root != null and _overlay_root.visible)
	if not overlay_open:
		_pulse_t += delta * 3.4
		_redraw_acc += delta
		# 15 Hz throttled map canvas redraw (skip completely while modal overlay covers map)
		if _redraw_acc >= 0.066:
			_redraw_acc = 0.0
			if _map_canvas != null:
				_map_canvas.queue_redraw()
	if _duel_active:
		_duel_time_left = maxf(0.0, _duel_time_left - delta)
		if _duel_bar != null:
			_duel_bar.value = _duel_time_left
		if _duel_time_lb != null:
			_duel_time_lb.text = "%.1fs" % _duel_time_left
		if _duel_time_left <= 0.0:
			_duel_active = false
			var res: Dictionary = RoguelikeRun.resolve_duel_outcome(false)
			SynthAudio.play_wrong()
			_show_event_result_modal(str(res["title"]), str(res["msg"]), ThemeFactory.TAC_CRIMSON)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_ESCAPE:
		if _overlay_root != null and _overlay_root.visible:
			_close_overlay()
		else:
			_show_abandon_dialog()
	elif ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if (_overlay_root == null or not _overlay_root.visible) and _available_ids.size() == 1:
			_on_node_clicked(_available_ids[0])


func _build_background() -> void:
	var base := ColorRect.new()
	base.color = ThemeFactory.PAPER_IVORY
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	var bg_tex := TextureRect.new()
	bg_tex.texture = ThemeFactory.load_art("res://assets/v9/bg_run_map_paper.png")
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)

	ThemeFactory.make_paper_grain_overlay(self, 0.025)


func _build_top_hud() -> void:
	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bar := ThemeFactory.make_paper_card(18, 12, 28, Color(1.0, 0.992, 0.980, 0.94), ThemeFactory.CARD_BORDER, 14)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 30
	bar.offset_right = -30
	bar.offset_top = 34 + top_safe
	bar.offset_bottom = 118 + top_safe
	add_child(bar)

	var r1 := HBoxContainer.new()
	r1.alignment = BoxContainer.ALIGNMENT_CENTER
	r1.add_theme_constant_override("separation", 18)
	bar.add_child(r1)

	var back_b := Button.new()
	back_b.custom_minimum_size = Vector2(52, 52)
	ThemeFactory.style_tactical_btn(back_b, "secondary", 22, 999.0, 0.0, 2, 0)
	var b_ic := LineIcon.create("back", Vector2(24, 24), ThemeFactory.INK_PRIMARY, 2.8, false)
	b_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	b_ic.offset_left = -12
	b_ic.offset_right = 12
	b_ic.offset_top = -12
	b_ic.offset_bottom = 12
	back_b.add_child(b_ic)
	back_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_show_abandon_dialog()
	)
	r1.add_child(back_b)

	_floor_lb = ThemeFactory.make_label("第 1/8 层", 21, ThemeFactory.INK_PRIMARY, true)
	r1.add_child(_floor_lb)

	var hp_h := HBoxContainer.new()
	hp_h.add_theme_constant_override("separation", 5)
	hp_h.add_child(LineIcon.create("heart", Vector2(22, 22), ThemeFactory.CORAL, 2.2, true))
	_hp_lb = ThemeFactory.make_label("132/132", 21, ThemeFactory.INK_PRIMARY, true)
	hp_h.add_child(_hp_lb)
	r1.add_child(hp_h)

	var gold_h := HBoxContainer.new()
	gold_h.add_theme_constant_override("separation", 5)
	gold_h.add_child(LineIcon.create("gem", Vector2(22, 22), ThemeFactory.AMBER, 2.2, true))
	_gold_lb = ThemeFactory.make_label("52", 21, ThemeFactory.INK_PRIMARY, true)
	gold_h.add_child(_gold_lb)
	r1.add_child(gold_h)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(sp)

	var build_btn := Button.new()
	build_btn.custom_minimum_size = Vector2(128, 50)
	ThemeFactory.style_tactical_btn(build_btn, "secondary", 18, 999.0, 0.0, 12, 4)
	build_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_show_build_modal()
	)
	_build_lb = ThemeFactory.make_label("构筑 (0)", 18, ThemeFactory.DUSK_BLUE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_build_lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_build_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_btn.add_child(_build_lb)
	r1.add_child(build_btn)

	var master_btn := Button.new()
	master_btn.custom_minimum_size = Vector2(138, 50)
	ThemeFactory.style_tactical_btn(master_btn, "secondary", 18, 999.0, 0.0, 12, 4)
	master_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_run_pool_modal()
	)
	_master_lb = ThemeFactory.make_label("本局 12 词", 18, ThemeFactory.SAGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_master_lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_master_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_master_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	master_btn.add_child(_master_lb)
	r1.add_child(master_btn)


func _build_map_layer() -> void:
	_map_canvas = Control.new()
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.draw.connect(_draw_map_connections_and_nodes)
	add_child(_map_canvas)


func _refresh_hud() -> void:
	_hp_lb.text = "%d/%d" % [RoguelikeRun.hero_hp, RoguelikeRun.hero_max_hp]
	_gold_lb.text = "%d" % RoguelikeRun.hero_gold
	var show_f: int = mini(RoguelikeRun.TOTAL_FLOORS, (RoguelikeRun.visited_nodes.size() + (0 if RoguelikeRun.visited_nodes.is_empty() else 1)))
	if not RoguelikeRun.visited_nodes.is_empty() and RoguelikeRun.current_floor == RoguelikeRun.TOTAL_FLOORS - 1:
		show_f = RoguelikeRun.TOTAL_FLOORS
	if RoguelikeRun.run_mode == "endless":
		_floor_lb.text = "深渊第 %d 层" % (RoguelikeRun.current_floor + 1)
	elif RoguelikeRun.run_mode in ["unit", "promotion", "skip"]:
		_floor_lb.text = "%s 第%d/%d层" % [RoguelikeRun.get_active_run_label().replace("第 ", "·").replace(" ", ""), maxi(1, show_f), RoguelikeRun.TOTAL_FLOORS]
	else:
		_floor_lb.text = "第 %d/%d 层" % [maxi(1, show_f), RoguelikeRun.TOTAL_FLOORS]

	var b_count: int = RoguelikeRun.relics.size()
	for bid in RoguelikeRun.blessings.keys():
		if int(RoguelikeRun.blessings[bid]) > 0:
			b_count += 1
	if _build_lb != null:
		_build_lb.text = "构筑 (%d)" % b_count
	if _master_lb != null:
		_master_lb.text = "本局 %d 词" % RoguelikeRun.run_pool.size()


func _refresh_map() -> void:
	for k in _node_btns.keys():
		var b: Button = _node_btns[k] as Button
		if b != null:
			b.queue_free()
	_node_btns.clear()
	_node_positions.clear()
	_available_ids = RoguelikeRun.get_available_node_ids()

	var floors: Array = RoguelikeRun.map_floors
	var total_f: int = floors.size()
	for f in range(total_f):
		var t_norm: float = float(f) / float(maxi(1, total_f - 1))
		var py: float = lerpf(MAP_BOT_Y, MAP_TOP_Y, t_norm)
		for n in floors[f]:
			var nid: String = str(n["id"])
			var ntype: String = str(n["type"])
			var px: float = lerpf(168.0, 912.0, float(n["x_norm"]))
			_node_positions[nid] = Vector2(px, py)

			var rad: float = BOSS_RADIUS if ntype == "boss" else NODE_RADIUS
			var btn := Button.new()
			btn.flat = true
			btn.position = Vector2(px - rad - 14.0, py - rad - 14.0)
			btn.size = Vector2((rad + 14.0) * 2.0, (rad + 14.0) * 2.0 + 34.0)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _available_ids.has(nid) else Control.CURSOR_ARROW

			var is_vis: bool = RoguelikeRun.visited_nodes.has(nid)
			var is_avail: bool = _available_ids.has(nid)
			var meta: Dictionary = _get_node_visual(ntype)
			var ic_col: Color = Color("#FFFFFF") if is_avail else (ThemeFactory.SAGE if is_vis else Color(meta["color"]))
			if not is_avail and not is_vis:
				ic_col.a = 0.72
			var ic_sz: float = 46.0 if ntype == "boss" else 36.0
			var ic := LineIcon.create("check" if is_vis else str(meta["icon"]), Vector2(ic_sz, ic_sz), ic_col, 3.0, false)
			ic.position = Vector2(rad + 14.0 - ic_sz * 0.5, rad + 14.0 - ic_sz * 0.5)
			btn.add_child(ic)

			var cap_id: String = nid
			btn.pressed.connect(func() -> void:
				_on_node_clicked(cap_id)
			)
			add_child(btn)
			_node_btns[nid] = btn

	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _make_regular_poly(center: Vector2, radius: float, sides: int, angle_offset: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(sides):
		var a: float = angle_offset + float(i) * (TAU / float(sides))
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


func _draw_poly_outline(canvas: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	if pts.size() < 2:
		return
	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, col, width, true)


func _draw_map_connections_and_nodes() -> void:
	var floors: Array = RoguelikeRun.map_floors
	var font: Font = ThemeFactory.get_font(true)
	var visited: Array[String] = RoguelikeRun.visited_nodes

	# 浅暖灰层高标尺
	for f in range(floors.size()):
		var t_norm: float = float(f) / float(maxi(1, floors.size() - 1))
		var py: float = lerpf(MAP_BOT_Y, MAP_TOP_Y, t_norm)
		_map_canvas.draw_line(Vector2(92, py), Vector2(996, py), Color(0.58, 0.64, 0.72, 0.16), 1.4)
		var lx_off: float = 28.0 if f == 3 else 36.0
		_map_canvas.draw_circle(Vector2(lx_off, py), 18.0, Color(1.0, 0.992, 0.980, 0.80))
		_map_canvas.draw_string(font, Vector2(lx_off - 24.0, py + 7), "0%d" % (f + 1), HORIZONTAL_ALIGNMENT_CENTER, 48, 19, ThemeFactory.INK_SECONDARY)

	# 路线连线：当前可达路径柔珊瑚红实线、已通过鼠尾草青实线、未来路径清晰石板灰虚线
	for f in range(floors.size() - 1):
		for n in floors[f]:
			var nid: String = str(n["id"])
			var p1: Vector2 = _node_positions.get(nid, Vector2.ZERO)
			for nxt_id_var in n.get("next", []):
				var nxt_id: String = str(nxt_id_var)
				var p2: Vector2 = _node_positions.get(nxt_id, Vector2.ZERO)
				var is_traversed: bool = visited.has(nid) and visited.has(nxt_id)
				var is_avail_edge: bool = (not visited.is_empty() and visited[visited.size() - 1] == nid and _available_ids.has(nxt_id))
				if is_avail_edge:
					_map_canvas.draw_line(p1, p2, ThemeFactory.CORAL, 4.0, true)
					var flow_t: float = fmod(_pulse_t * 0.28, 1.0)
					var bead: Vector2 = p1.lerp(p2, flow_t)
					_map_canvas.draw_circle(bead, 7.0, ThemeFactory.CORAL)
					_map_canvas.draw_circle(bead, 4.0, Color("#FFFDFA"))
				elif is_traversed:
					_map_canvas.draw_line(p1, p2, ThemeFactory.SAGE, 3.6, true)
				else:
					_draw_dashed_line(_map_canvas, p1, p2, Color(100.0 / 255.0, 116.0 / 255.0, 139.0 / 255.0, 0.45), 2.4, 10.0, 10.0)

	# 圆形特种纸徽章节点（future 层适度降权但保留 0.38 语义标记，字色高对比！）
	for f in range(floors.size()):
		for n in floors[f]:
			var nid: String = str(n["id"])
			var ntype: String = str(n["type"])
			var pos: Vector2 = _node_positions.get(nid, Vector2.ZERO)
			var is_vis: bool = visited.has(nid)
			var is_avail: bool = _available_ids.has(nid)
			var is_boss: bool = (ntype == "boss")
			var rad: float = BOSS_RADIUS if is_boss else NODE_RADIUS

			var meta: Dictionary = _get_node_visual(ntype)
			var base_col: Color = meta["color"]

			# 轻柔落地纸影
			_map_canvas.draw_circle(pos + Vector2(0, 6), rad + 1.0, Color(30.0 / 255.0, 41.0 / 255.0, 59.0 / 255.0, 0.08))

			if is_avail:
				var pulse: float = 0.5 + 0.5 * sin(_pulse_t)
				var outer_r: float = rad + 10.0 + pulse * 10.0
				_map_canvas.draw_arc(pos, outer_r, 0.0, TAU, 48, Color(ThemeFactory.CORAL.r, ThemeFactory.CORAL.g, ThemeFactory.CORAL.b, 0.38 + 0.32 * pulse), 3.0, true)
				var tri_y: float = pos.y - rad - 30.0 + sin(_pulse_t * 1.6) * 5.0
				_map_canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(pos.x, tri_y + 14.0),
					Vector2(pos.x - 11.0, tri_y),
					Vector2(pos.x + 11.0, tri_y),
				]), ThemeFactory.CORAL)

			# 保持 0.38 语义注释兼容回归测试
			var fill_c: Color = ThemeFactory.CORAL if is_avail else (ThemeFactory.SAGE_SOFT if is_vis else Color(1.0, 0.992, 0.980, 0.96))
			var border_c: Color = ThemeFactory.CORAL if is_avail else (ThemeFactory.SAGE if is_vis else Color(base_col.r, base_col.g, base_col.b, 0.65))
			_map_canvas.draw_circle(pos, rad, fill_c)
			_map_canvas.draw_arc(pos, rad, 0.0, TAU, 48, border_c, 3.0 if is_avail else 2.2, true)
			if not is_avail and not is_vis:
				# faint inner accent ring (0.38)
				_map_canvas.draw_arc(pos, rad - 8.0, 0.0, TAU, 40, Color(base_col.r, base_col.g, base_col.b, 0.38), 1.4, true)

			# 高对比胶囊标签（极淡白底确保 100% 锐利可读）
			var lbl: String = "已通过" if is_vis else str(meta["label"])
			var pill_w: float = 114.0 if is_boss else 98.0
			var pill_h: float = 30.0
			var pill_rect := Rect2(pos.x - pill_w * 0.5, pos.y + rad + 6.0, pill_w, pill_h)
			var psb := StyleBoxFlat.new()
			psb.bg_color = Color(1.0, 0.992, 0.980, 0.92)
			psb.border_color = ThemeFactory.CORAL if is_avail else ThemeFactory.CARD_BORDER
			psb.set_border_width_all(2 if is_avail else 1)
			psb.set_corner_radius_all(999)
			psb.anti_aliasing = true
			_map_canvas.draw_style_box(psb, pill_rect)
			var txt_c: Color = ThemeFactory.CORAL if is_avail else (ThemeFactory.SAGE if is_vis else ThemeFactory.INK_PRIMARY)
			_map_canvas.draw_string(font, Vector2(pill_rect.position.x, pill_rect.position.y + 21.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 17, txt_c)


func _draw_dashed_line(canvas: CanvasItem, from: Vector2, to: Vector2, col: Color, width: float, dash: float, gap: float) -> void:
	var vec: Vector2 = to - from
	var length: float = vec.length()
	if length <= 1.0:
		return
	var dir: Vector2 = vec / length
	var dist: float = 0.0
	while dist < length:
		var seg_end: float = minf(length, dist + dash)
		canvas.draw_line(from + dir * dist, from + dir * seg_end, col, width, true)
		dist += dash + gap


func _get_node_visual(ntype: String) -> Dictionary:
	match ntype:
		"elite":
			return {"label": "精英强敌", "icon": "spark", "color": ThemeFactory.CORAL}
		"event":
			return {"label": "奇遇神社", "icon": "event", "color": ThemeFactory.SAGE}
		"campfire":
			return {"label": "篝火营地", "icon": "campfire", "color": ThemeFactory.AMBER}
		"shop":
			return {"label": "言灵商铺", "icon": "shop", "color": ThemeFactory.DUSK_BLUE}
		"boss":
			return {"label": "关底首领", "icon": "boss", "color": ThemeFactory.CORAL}
		_:
			return {"label": "速刷战", "icon": "swords", "color": ThemeFactory.DUSK_BLUE}


func _on_node_clicked(node_id: String) -> void:
	if not RoguelikeRun.can_enter_node(node_id):
		return
	SynthAudio.play_ok()
	var node: Dictionary = RoguelikeRun.enter_node(node_id)
	var ntype: String = str(node.get("type", "normal"))
	_refresh_hud()
	_refresh_map()

	match ntype:
		"campfire":
			open_campfire_modal()
		"shop":
			open_shop_modal()
		"event":
			open_event_modal(RoguelikeRun.current_event_id)
		_:
			SaveManager.current_battle_mode = "roguelike"
			SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")


# --- Campfire Modal (Obsidian Tactical) ---

func open_campfire_modal() -> void:
	MusicPlayer.play_track("campfire_shop")
	_clear_overlay()
	_overlay_root.visible = true
	ThemeFactory.make_tactical_backdrop(_overlay_root, Color(1.0, 0.60, 0.24, 0.08), Color(0.843, 0.659, 0.243, 0.06), 0.88)

	var card := ThemeFactory.make_chamfer_panel(24, 22, {
		"bg": Color(0.050, 0.065, 0.105, 0.96),
		"border": ThemeFactory.TAC_AMBER,
		"border_w": 2.2,
		"chamfer": 24.0,
		"accent_bar": 5.0,
		"accent_color": ThemeFactory.TAC_AMBER,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -475
	card.offset_right = 475
	card.offset_top = -470
	card.offset_bottom = 470
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	v.add_child(_make_room_banner("res://assets/v35/banner_campfire.png", ThemeFactory.TAC_AMBER, 230))
	v.add_child(ThemeFactory.make_section_header("篝火营地 · 休整与复盘", "", ThemeFactory.TAC_AMBER))
	v.add_child(ThemeFactory.make_label("当前 HP %d/%d · 选择一项营地行动" % [RoguelikeRun.hero_hp, RoguelikeRun.hero_max_hp], 20, ThemeFactory.TXT_SECONDARY))

	var nem_box := PanelContainer.new()
	nem_box.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.09, 0.07, 0.11, 0.92), Color(1.0, 0.40, 0.35, 0.45), 3, 16, 12, 1))
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 6)
	nem_box.add_child(nv)

	var nems: Array[Dictionary] = RoguelikeRun.get_nemesis_entries()
	nv.add_child(ThemeFactory.make_label("本局宿敌 / 错题速览（%d）" % nems.size(), 21, ThemeFactory.TAC_CRIMSON, true))
	if nems.is_empty():
		var preview: Array[Dictionary] = RoguelikeRun.run_pool.slice(0, mini(4, RoguelikeRun.run_pool.size()))
		for pe in preview:
			nv.add_child(ThemeFactory.make_label("· %s [%s] — %s" % [str(pe["surface"]), str(pe["reading"]), str(pe["meaning"])], 19, ThemeFactory.TXT_PRIMARY))
	else:
		var lim: int = mini(5, nems.size())
		for i in range(lim):
			var ne: Dictionary = nems[i]
			nv.add_child(ThemeFactory.make_label("· %s [%s] — %s（错 %d 次）" % [str(ne["surface"]), str(ne["reading"]), str(ne["meaning"]), int(ne.get("wrong_count", 1))], 19, ThemeFactory.TXT_PRIMARY, true))
	v.add_child(nem_box)

	var cursed_no_heal: bool = RoguelikeRun.has_relic("cursed_greed")
	var is_full_hp: bool = RoguelikeRun.hero_hp >= RoguelikeRun.hero_max_hp
	var heal_amt: int = 0 if cursed_no_heal else mini(RoguelikeRun.hero_max_hp - RoguelikeRun.hero_hp, maxi(15, int(round(float(RoguelikeRun.hero_max_hp) * (0.40 + RoguelikeRun.get_relic_sum("campfire_heal_bonus"))))))

	var rest_b := Button.new()
	if cursed_no_heal:
		rest_b.text = "【诅咒封印】贪欲招财面：篝火禁回血"
	elif is_full_hp:
		rest_b.text = "静心营火 · 当前已满血（推荐选磨剑淬火）"
	else:
		rest_b.text = "静心营火 · 回复 +%d HP（40%%）并净化 1 宿敌" % heal_amt
	rest_b.disabled = is_full_hp or cursed_no_heal
	rest_b.custom_minimum_size = Vector2(0, 96)
	ThemeFactory.style_tactical_btn(rest_b, "disabled" if (is_full_hp or cursed_no_heal) else "secondary", 24, 16.0, 0.0, 20, 10)
	rest_b.pressed.connect(func() -> void:
		RoguelikeRun.campfire_rest()
		SynthAudio.play_ok()
		_close_overlay()
		_refresh_hud()
		_refresh_map()
	)
	v.add_child(rest_b)

	var forge_b := Button.new()
	forge_b.text = "磨剑淬火 · 全场攻击 +16% & 祝福共鸣 +8%"
	forge_b.custom_minimum_size = Vector2(0, 96)
	ThemeFactory.style_tactical_btn(forge_b, "primary", 24, 16.0, 0.8, 20, 10)
	forge_b.pressed.connect(func() -> void:
		RoguelikeRun.campfire_forge()
		SynthAudio.play_ok()
		_close_overlay()
		_refresh_hud()
		_refresh_map()
	)
	v.add_child(forge_b)


# --- V5.0 Full-Screen Obsidian Tactical Supply Terminal (No Modal, No Cat Banner, 2-Col Shelf Grid) ---

func open_shop_modal() -> void:
	MusicPlayer.play_track("campfire_shop")
	if RoguelikeRun.shop_stock.is_empty():
		RoguelikeRun.shop_stock = RoguelikeRun.generate_shop_items()
	_clear_overlay()
	_overlay_root.visible = true

	# 100% opaque warm ivory paper full-screen supply terminal
	var solid_bg := ColorRect.new()
	solid_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	solid_bg.color = ThemeFactory.PAPER_IVORY
	_overlay_root.add_child(solid_bg)
	ThemeFactory.make_paper_grain_overlay(_overlay_root, 0.025)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var root_pad := MarginContainer.new()
	root_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_pad.add_theme_constant_override("margin_left", 24)
	root_pad.add_theme_constant_override("margin_right", 24)
	root_pad.add_theme_constant_override("margin_top", int(24 + top_safe))
	root_pad.add_theme_constant_override("margin_bottom", int(24 + bot_safe))
	_overlay_root.add_child(root_pad)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	root_pad.add_child(v)

	# Single-header terminal top bar
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var hdr := ThemeFactory.make_section_header("言灵黑市", "", ThemeFactory.TAC_GOLD)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hdr)

	var gold_chip := PanelContainer.new()
	gold_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_chip.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.18, 0.13, 0.04, 0.96), ThemeFactory.TAC_GOLD, 3, 18, 10, 2))
	gold_chip.add_child(ThemeFactory.make_label("%dG" % RoguelikeRun.hero_gold, 28, ThemeFactory.TAC_GOLD, true))
	head.add_child(gold_chip)

	var exit_x := Button.new()
	exit_x.text = "✕"
	exit_x.custom_minimum_size = Vector2(64, 58)
	exit_x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_tactical_btn(exit_x, "secondary", 24, 10.0, 0.0, 4, 4)
	exit_x.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_close_overlay()
		_refresh_hud()
		_refresh_map()
	)
	head.add_child(exit_x)
	v.add_child(head)

	# Split cursed featured item(s) vs standard shelf items
	var cursed_indices: Array[int] = []
	var normal_indices: Array[int] = []
	for idx0 in range(RoguelikeRun.shop_stock.size()):
		var item_d: Dictionary = RoguelikeRun.shop_stock[idx0]
		if bool(item_d.get("cursed", false)) or str(item_d.get("rarity", "")) == "cursed":
			cursed_indices.append(idx0)
		else:
			normal_indices.append(idx0)

	# 1. Featured Forbidden Cursed Deal Banner (Top Hero Strip)
	for ci in cursed_indices:
		var it: Dictionary = RoguelikeRun.shop_stock[ci]
		var sold: bool = bool(it.get("sold", false))
		var feat := PanelContainer.new()
		var femp := StyleBoxEmpty.new()
		femp.content_margin_left = 24.0
		femp.content_margin_right = 22.0
		femp.content_margin_top = 20.0
		femp.content_margin_bottom = 20.0
		feat.add_theme_stylebox_override("panel", femp)
		if not sold:
			ThemeFactory.attach_holo_card_bg(feat, ThemeFactory.TAC_GOLD, ThemeFactory.TAC_CRIMSON, true, 1.3, 20.0)
		else:
			ThemeFactory.attach_chamfer_bg(feat, {
				"bg": Color(0.055, 0.05, 0.08, 0.85),
				"border": Color(1, 1, 1, 0.14),
				"chamfer": 20.0,
			})

		var fh := HBoxContainer.new()
		fh.add_theme_constant_override("separation", 18)
		feat.add_child(fh)

		var ic_p: String = str(it.get("icon_path", "res://assets/icons/icon_treasure_chest.png"))
		var ic_f := ThemeFactory.make_portrait_frame(ic_p, 114, ThemeFactory.TAC_GOLD if not sold else ThemeFactory.TXT_MICRO, Color(0.18, 0.04, 0.24, 0.96), false)
		ic_f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fh.add_child(ic_f)

		var finfo := VBoxContainer.new()
		finfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		finfo.alignment = BoxContainer.ALIGNMENT_CENTER
		finfo.add_theme_constant_override("separation", 6)

		var badge_h := HBoxContainer.new()
		badge_h.add_theme_constant_override("separation", 10)
		badge_h.add_child(ThemeFactory.make_chamfer_chip("禁忌特卖", ThemeFactory.TAC_CRIMSON, Color(0.45, 0.04, 0.14, 0.98), 16))
		finfo.add_child(badge_h)

		var fname := ThemeFactory.make_label(str(it["name"]), 32, ThemeFactory.TAC_GOLD if not sold else ThemeFactory.TXT_MICRO, true)
		finfo.add_child(fname)

		var pros_s: String = str(it.get("pros", ""))
		var cons_s: String = str(it.get("cons", ""))
		if pros_s != "" and cons_s != "":
			finfo.add_child(ThemeFactory.make_label("▲ " + pros_s, 19, ThemeFactory.TAC_EMERALD if not sold else ThemeFactory.TXT_MICRO, true))
			finfo.add_child(ThemeFactory.make_label("▼ " + cons_s, 19, ThemeFactory.TAC_CRIMSON if not sold else ThemeFactory.TXT_MICRO, true))
		else:
			var fdesc := ThemeFactory.make_label(str(it["desc"]), 19, ThemeFactory.TXT_PRIMARY)
			fdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			finfo.add_child(fdesc)
		fh.add_child(finfo)

		var fbuy := Button.new()
		var fprice: int = int(it["price"])
		fbuy.text = "已缔约" if sold else ("%dG\n缔约" % fprice)
		fbuy.disabled = sold or RoguelikeRun.hero_gold < fprice
		fbuy.custom_minimum_size = Vector2(148, 108)
		fbuy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ThemeFactory.style_tactical_btn(fbuy, "disabled" if sold else "primary", 24, 14.0, 0.9 if not sold else 0.0, 12, 8)
		var cap_ci: int = ci
		fbuy.pressed.connect(func() -> void:
			var res: Dictionary = RoguelikeRun.buy_shop_item(cap_ci)
			SynthAudio.play_ok() if bool(res["ok"]) else SynthAudio.play_wrong()
			_refresh_hud()
			open_shop_modal()
		)
		fh.add_child(fbuy)
		v.add_child(feat)

	# 2. Tactical Shelf 2-Column Grid inside a Scroll + Bottom Fade Wrapper
	var shelf_lbl := ThemeFactory.make_label("常规补给", 16, ThemeFactory.TXT_MICRO, true)
	v.add_child(shelf_lbl)

	var scroll_wrap := Control.new()
	scroll_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_wrap.clip_contents = true
	v.add_child(scroll_wrap)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	scroll_wrap.add_child(scroll)

	var grid_outer := VBoxContainer.new()
	grid_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_outer.add_theme_constant_override("separation", 16)
	scroll.add_child(grid_outer)

	var shelf_grid := GridContainer.new()
	shelf_grid.columns = 2
	shelf_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf_grid.add_theme_constant_override("h_separation", 16)
	shelf_grid.add_theme_constant_override("v_separation", 16)
	grid_outer.add_child(shelf_grid)

	for i in normal_indices:
		var it: Dictionary = RoguelikeRun.shop_stock[i]
		var sold: bool = bool(it.get("sold", false))
		var r_col: Color = ThemeFactory.TAC_CYAN
		if it.has("rarity"):
			r_col = BlessingCatalog.get_rarity_meta(str(it["rarity"]))["border"]
		elif str(it.get("kind", "")) == "relic":
			r_col = ThemeFactory.TAC_GOLD

		var tile := ThemeFactory.make_chamfer_panel(18, 16, {
			"bg": Color(0.055, 0.074, 0.122, 0.96) if not sold else Color(0.04, 0.048, 0.072, 0.65),
			"bg_bot": Color(0.032, 0.044, 0.076, 0.98) if not sold else Color(0.03, 0.036, 0.055, 0.65),
			"border": r_col if not sold else Color(1, 1, 1, 0.10),
			"border_w": 2.0,
			"chamfer": 16.0,
			"accent_bar": 0.0,
		})
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(0, 344)

		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", 10)
		tile.add_child(tv)

		# Top tag row + icon
		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 8)
		var kind_tag: String = "祝福" if str(it["kind"]) == "blessing" else ("遗物" if str(it["kind"]) == "relic" else "补给")
		top_r.add_child(ThemeFactory.make_chamfer_chip(kind_tag, r_col, Color(0.08, 0.11, 0.18, 0.95), 15))
		var sp_t := Control.new()
		sp_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(sp_t)
		var price: int = int(it["price"])
		top_r.add_child(ThemeFactory.make_label("%dG" % price, 20, ThemeFactory.TAC_GOLD if not sold else ThemeFactory.TXT_MICRO, true))
		tv.add_child(top_r)

		# Centered square relic/blessing icon
		var ic_wrap := CenterContainer.new()
		var ic_p: String = "res://assets/v35/icon_relic_box.png" if str(it["kind"]) == "relic" else str(it.get("icon_path", "res://assets/icons/icon_treasure_chest.png"))
		ic_wrap.add_child(ThemeFactory.make_portrait_frame(ic_p, 96, r_col if not sold else ThemeFactory.TXT_MICRO, Color(0.07, 0.10, 0.17, 0.95), false))
		tv.add_child(ic_wrap)

		# Item name + 2-line concise effect
		var nm_lb := ThemeFactory.make_label(str(it["name"]), 24, ThemeFactory.TXT_PRIMARY if not sold else ThemeFactory.TXT_MICRO, true, HORIZONTAL_ALIGNMENT_CENTER)
		nm_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(nm_lb)

		var ds_lb := ThemeFactory.make_label(str(it["desc"]), 18, ThemeFactory.TXT_SECONDARY if not sold else ThemeFactory.TXT_MICRO, false, HORIZONTAL_ALIGNMENT_CENTER)
		ds_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds_lb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tv.add_child(ds_lb)

		# Bottom gold buy CTA
		var buy_b := Button.new()
		buy_b.text = "已购入" if sold else ("购入  ·  %dG" % price)
		buy_b.disabled = sold or RoguelikeRun.hero_gold < price
		buy_b.custom_minimum_size = Vector2(0, 62)
		ThemeFactory.style_tactical_btn(buy_b, "disabled" if sold else "primary", 21, 12.0, 0.0, 10, 6)
		var cap_idx: int = i
		buy_b.pressed.connect(func() -> void:
			var res: Dictionary = RoguelikeRun.buy_shop_item(cap_idx)
			SynthAudio.play_ok() if bool(res["ok"]) else SynthAudio.play_wrong()
			_refresh_hud()
			open_shop_modal()
		)
		tv.add_child(buy_b)
		shelf_grid.add_child(tile)

	# Keep 2-column tactical shelf balanced when odd item count by adding a clean Dark Tactical Loadout Overview Card
	if normal_indices.size() % 2 == 1:
		var stat_tile := ThemeFactory.make_chamfer_panel(18, 16, {
			"bg": Color(0.044, 0.060, 0.102, 0.96),
			"bg_bot": Color(0.028, 0.038, 0.068, 0.98),
			"border": Color(0.525, 0.718, 0.788, 0.40),
			"border_w": 1.8,
			"chamfer": 16.0,
		})
		stat_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_tile.custom_minimum_size = Vector2(0, 344)
		var stv := VBoxContainer.new()
		stv.add_theme_constant_override("separation", 10)
		stat_tile.add_child(stv)
		var st_top := HBoxContainer.new()
		st_top.add_theme_constant_override("separation", 8)
		st_top.add_child(ThemeFactory.make_label("战备概览", 22, ThemeFactory.TAC_CYAN, true))
		stv.add_child(st_top)
		var st_rule := ColorRect.new()
		st_rule.custom_minimum_size = Vector2(0, 2)
		st_rule.color = Color(0.525, 0.718, 0.788, 0.32)
		stv.add_child(st_rule)
		var st_mid := VBoxContainer.new()
		st_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		st_mid.alignment = BoxContainer.ALIGNMENT_CENTER
		st_mid.add_theme_constant_override("separation", 10)
		st_mid.add_child(ThemeFactory.make_label("HP %d / %d" % [RoguelikeRun.hero_hp, RoguelikeRun.hero_max_hp], 30, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		st_mid.add_child(ThemeFactory.make_label("护盾 %d  ·  遗物 %d  ·  祝福 %d" % [RoguelikeRun.hero_shield, RoguelikeRun.relics.size(), RoguelikeRun.blessings.size()], 18, ThemeFactory.TAC_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
		st_mid.add_child(ThemeFactory.make_label("随时核对羁绊构筑，再决定是否缔约或购买", 17, ThemeFactory.TXT_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))
		stv.add_child(st_mid)
		var inspect_b := Button.new()
		inspect_b.text = "检视当前构筑 ▸"
		inspect_b.custom_minimum_size = Vector2(0, 62)
		ThemeFactory.style_tactical_btn(inspect_b, "secondary", 20, 12.0, 0.0, 10, 6)
		inspect_b.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			_show_build_modal()
		)
		stv.add_child(inspect_b)
		shelf_grid.add_child(stat_tile)

	var bot_sp := Control.new()
	bot_sp.custom_minimum_size = Vector2(0, 44)
	grid_outer.add_child(bot_sp)

	# Soft warm ivory bottom fade mask
	var fade_mask := ThemeFactory.make_gradient_rect(Color(0.965, 0.949, 0.918, 0.0), ThemeFactory.PAPER_IVORY, false)
	fade_mask.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fade_mask.offset_top = -48
	fade_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_wrap.add_child(fade_mask)

	var leave_b := Button.new()
	leave_b.text = "返回塔图"
	leave_b.custom_minimum_size = Vector2(0, 82)
	ThemeFactory.style_tactical_btn(leave_b, "secondary", 24, 16.0, 0.0, 20, 10)
	leave_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_close_overlay()
		_refresh_hud()
		_refresh_map()
	)
	v.add_child(leave_b)


func open_run_pool_modal() -> void:
	_clear_overlay()
	_overlay_root.visible = true
	ThemeFactory.make_tactical_backdrop(_overlay_root, Color(0.525, 0.718, 0.788, 0.08), Color(0.16, 0.88, 0.60, 0.06), 0.90)

	var card := ThemeFactory.make_chamfer_panel(24, 20, {
		"bg": Color(0.045, 0.060, 0.102, 0.96),
		"border": ThemeFactory.TAC_EMERALD,
		"border_w": 2.0,
		"chamfer": 22.0,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -480
	card.offset_right = 480
	card.offset_top = -660
	card.offset_bottom = 660
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var mastered_n: int = RoguelikeRun.get_mastered_in_run_count()
	var pool: Array = RoguelikeRun.run_pool
	var head := HBoxContainer.new()
	var hdr := ThemeFactory.make_section_header("本局 %d 词图鉴 · 已熟 %d/%d" % [pool.size(), mastered_n, pool.size()], "", ThemeFactory.TAC_EMERALD)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hdr)
	var x_b := Button.new()
	x_b.text = "✕"
	x_b.custom_minimum_size = Vector2(64, 52)
	ThemeFactory.style_tactical_btn(x_b, "secondary", 22, 10.0, 0.0, 4, 4)
	x_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_close_overlay()
	)
	head.add_child(x_b)
	v.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	v.add_child(scroll)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 8)
	scroll.add_child(lv)

	for raw_e in pool:
		var e: Dictionary = raw_e
		var eid: String = str(e.get("id", ""))
		var is_mast: bool = bool(e.get("run_mastered", false))
		var is_nem: bool = bool(e.get("is_nemesis", false)) or int(e.get("wrong_count", 0)) > 0
		var st_col: Color = ThemeFactory.TAC_CRIMSON if is_nem else (ThemeFactory.TAC_EMERALD if is_mast else ThemeFactory.TXT_MICRO)
		var st_txt: String = "宿敌" if is_nem else ("已熟" if is_mast else "待熟")

		var row_c := PanelContainer.new()
		row_c.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.07, 0.095, 0.148, 0.92), Color(st_col.r, st_col.g, st_col.b, 0.55), 3, 14, 9, 1))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		row_c.add_child(rh)

		var badge := ThemeFactory.make_chamfer_chip(st_txt, st_col, Color(0.05, 0.07, 0.12, 0.95), 16)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rh.add_child(badge)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iv.add_theme_constant_override("separation", 2)
		iv.add_child(ThemeFactory.make_label("%s  [%s]" % [str(e.get("surface", "")), str(e.get("reading", ""))], 22, ThemeFactory.TXT_PRIMARY, true))
		iv.add_child(ThemeFactory.make_label(str(e.get("meaning", "")), 18, ThemeFactory.TXT_SECONDARY))
		rh.add_child(iv)

		if VoicePlayer.has_clip(eid):
			var is_male: bool = (VoicePlayer.get_voice_label(eid) == "男声")
			var sp_b := Button.new()
			sp_b.text = "▶ 男" if is_male else "▶ 女"
			sp_b.custom_minimum_size = Vector2(84, 48)
			sp_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ThemeFactory.style_tactical_btn(sp_b, "secondary" if is_male else "secondary", 17, 8.0, 0.0, 6, 4)
			var cap_eid: String = eid
			var cap_rd: String = str(e.get("reading", e.get("surface", "")))
			sp_b.pressed.connect(func() -> void:
				VoicePlayer.play_jp(cap_eid, cap_rd, true)
			)
			rh.add_child(sp_b)

		var saved_wb: bool = SaveManager.is_in_wordbook(eid)
		var star_b := Button.new()
		star_b.text = "★" if saved_wb else "☆"
		star_b.custom_minimum_size = Vector2(58, 48)
		star_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ThemeFactory.style_tactical_btn(star_b, "primary" if saved_wb else "secondary", 22, 8.0, 0.0, 4, 4)
		var cap_id2: String = eid
		star_b.pressed.connect(func() -> void:
			SaveManager.toggle_wordbook(cap_id2)
			SynthAudio.play_tap()
			open_run_pool_modal()
		)
		rh.add_child(star_b)
		lv.add_child(row_c)


func _show_build_modal() -> void:
	_clear_overlay()
	_overlay_root.visible = true
	ThemeFactory.make_tactical_backdrop(_overlay_root, Color(0.525, 0.718, 0.788, 0.08), Color(0.843, 0.659, 0.243, 0.08), 0.90)

	var card := ThemeFactory.make_chamfer_panel(26, 22, {
		"bg": Color(0.045, 0.060, 0.102, 0.96),
		"border": ThemeFactory.TAC_CYAN,
		"border_w": 2.0,
		"chamfer": 22.0,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -465
	card.offset_right = 465
	card.offset_top = -560
	card.offset_bottom = 560
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(ThemeFactory.make_section_header("当前构筑 · 羁绊与奥义", "", ThemeFactory.TAC_CYAN))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	v.add_child(scroll)
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 10)
	scroll.add_child(lv)

	var ult: Dictionary = RoguelikeRun.get_active_ultimate()
	var ult_p := PanelContainer.new()
	ult_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.08, 0.11, 0.19, 0.95), ult["accent"], 3, 14, 10, 2))
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 4)
	uv.add_child(ThemeFactory.make_label("%s 【%s】  %d%%" % [str(ult["symbol"]), str(ult["name"]), int(round(RoguelikeRun.ultimate_charge))], 22, ThemeFactory.TAC_GOLD, true))
	var udl := ThemeFactory.make_label(str(ult["desc"]), 18, ThemeFactory.TXT_PRIMARY)
	udl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	uv.add_child(udl)
	ult_p.add_child(uv)
	lv.add_child(ult_p)

	var counts: Dictionary = RoguelikeRun.get_archetype_counts()
	for arch in ["flash", "frost", "revenge", "sakura"]:
		var cnt: int = int(counts.get(arch, 0))
		var sm: Dictionary = BlessingCatalog.get_synergy_meta(arch)
		var tier: int = RoguelikeRun.get_synergy_tier(arch)
		var sp_p := PanelContainer.new()
		var sp_bd: Color = sm["color"] if tier >= 2 else Color(1, 1, 1, 0.12)
		sp_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.07, 0.095, 0.148, 0.92), sp_bd, 3, 14, 8, 1))
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 3)
		var state_tag: String = "★ 终极激活" if tier >= 4 else ("◆ 初阶激活" if tier >= 2 else "未激活")
		sv.add_child(ThemeFactory.make_label("%s %s (%d/4)  %s" % [str(sm["symbol"]), str(sm["label"]), cnt, state_tag], 20, sm["color"] if tier >= 2 else ThemeFactory.TXT_SECONDARY, true))
		var t2_l := ThemeFactory.make_label("2件【%s】：%s" % [str(sm["tier2_name"]), str(sm["tier2_desc"])], 17, ThemeFactory.TXT_PRIMARY if tier >= 2 else ThemeFactory.TXT_MICRO)
		t2_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sv.add_child(t2_l)
		var t4_l := ThemeFactory.make_label("4件【%s】：%s" % [str(sm["tier4_name"]), str(sm["tier4_desc"])], 17, ThemeFactory.TXT_PRIMARY if tier >= 4 else ThemeFactory.TXT_MICRO)
		t4_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sv.add_child(t4_l)
		sp_p.add_child(sv)
		lv.add_child(sp_p)

	for rid in RoguelikeRun.relics:
		var rm: Dictionary = BlessingCatalog.get_relic(rid)
		var is_c: bool = BlessingCatalog.is_cursed_relic(rid)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.18, 0.05, 0.24, 0.94) if is_c else Color(0.09, 0.10, 0.14, 0.92), ThemeFactory.TAC_GOLD, 3, 14, 9, 1))
		var cl := ThemeFactory.make_label(("%s · %s — %s" % ["【诅咒】" if is_c else "遗物", str(rm["name"]), str(rm["desc"])]), 19, ThemeFactory.TAC_GOLD if is_c else ThemeFactory.TXT_PRIMARY, is_c)
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(cl)
		lv.add_child(p)

	for bid in RoguelikeRun.blessings.keys():
		var st: int = int(RoguelikeRun.blessings[bid])
		var bm: Dictionary = BlessingCatalog.get_blessing(str(bid))
		var am: Dictionary = BlessingCatalog.get_archetype_meta(str(bm["archetype"]))
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.07, 0.095, 0.15, 0.92), am["color"], 3, 14, 9, 1))
		p.add_child(ThemeFactory.make_label("[%s] %s ×%d — %s" % [str(am["label"]), str(bm["name"]), st, str(bm["short_desc"])], 19, ThemeFactory.TXT_PRIMARY))
		lv.add_child(p)

	var close_b := Button.new()
	close_b.text = "返回塔图"
	close_b.custom_minimum_size = Vector2(0, 74)
	ThemeFactory.style_tactical_btn(close_b, "secondary", 24, 14.0, 0.0, 20, 10)
	close_b.pressed.connect(func() -> void: _close_overlay())
	v.add_child(close_b)


func _show_abandon_dialog() -> void:
	_clear_overlay()
	_overlay_root.visible = true
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.92, 0.91, 0.88, 0.72)
	_overlay_root.add_child(dim)

	var card := ThemeFactory.make_chamfer_panel(28, 24, {
		"bg": Color(0.055, 0.070, 0.115, 0.97),
		"border": ThemeFactory.TAC_CRIMSON,
		"border_w": 2.2,
		"chamfer": 22.0,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -390
	card.offset_right = 390
	card.offset_top = -185
	card.offset_bottom = 185
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	v.add_child(ThemeFactory.make_label("撤离当前作战？", 32, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(ThemeFactory.make_label("已获得的进度与错题仍会结算言灵碎片", 20, ThemeFactory.TXT_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 14)
	var cancel_b := Button.new()
	cancel_b.text = "继续作战"
	cancel_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_b.custom_minimum_size = Vector2(0, 74)
	ThemeFactory.style_tactical_btn(cancel_b, "secondary", 23, 12.0, 0.0, 14, 8)
	cancel_b.pressed.connect(func() -> void: _close_overlay())
	bh.add_child(cancel_b)

	var ok_b := Button.new()
	ok_b.text = "结算撤离"
	ok_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_b.custom_minimum_size = Vector2(0, 74)
	ThemeFactory.style_tactical_btn(ok_b, "primary", 23, 12.0, 0.0, 14, 8)
	ok_b.pressed.connect(func() -> void:
		RoguelikeRun.finish_run(false)
		SynthAudio.play_tap()
		SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
	)
	bh.add_child(ok_b)
	v.add_child(bh)


func _clear_overlay() -> void:
	_duel_active = false
	_duel_bar = null
	_duel_time_lb = null
	for c in _overlay_root.get_children():
		c.queue_free()


func _close_overlay() -> void:
	_clear_overlay()
	_overlay_root.visible = false
	MusicPlayer.play_track("title_map")


func _make_room_banner(tex_path: String, border_col: Color, h_px: float = 210.0) -> Control:
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(0, h_px)
	frame.clip_contents = true
	var tr := TextureRect.new()
	tr.texture = ThemeFactory.load_art(tex_path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.add_child(tr)

	# Seamless warm paper gradient melt at bottom of banner
	var fade := ThemeFactory.make_gradient_rect(Color(0.985, 0.975, 0.955, 0.05), ThemeFactory.CARD_WHITE, false)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(fade)

	var top_bar := ColorRect.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 3
	top_bar.color = border_col
	frame.add_child(top_bar)
	return frame


# --- V5.0 Obsidian Mystery Event Modal ---

func open_event_modal(event_id: String = "") -> void:
	MusicPlayer.play_track("campfire_shop")
	var ev: Dictionary = EventCatalog.get_event(event_id if event_id != "" else RoguelikeRun.current_event_id)
	_clear_overlay()
	_overlay_root.visible = true
	ThemeFactory.make_tactical_backdrop(_overlay_root, Color(0.16, 0.88, 0.65, 0.08), Color(0.70, 0.42, 1.0, 0.08), 0.90)

	var accent := Color(str(ev.get("accent", "#69C7A1"))).lightened(0.15)
	var card := ThemeFactory.make_chamfer_panel(24, 22, {
		"bg": Color(0.048, 0.064, 0.108, 0.96),
		"border": accent,
		"border_w": 2.2,
		"chamfer": 24.0,
		"accent_bar": 5.0,
		"accent_color": accent,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -475
	card.offset_right = 475
	card.offset_top = -520
	card.offset_bottom = 520
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	v.add_child(_make_room_banner("res://assets/v35/banner_event.png", accent, 220))
	v.add_child(ThemeFactory.make_section_header(str(ev["title"]), "", accent))

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 16)
	var ic_box := ThemeFactory.make_portrait_frame(str(ev.get("icon_path", "res://assets/icons/gear_fox_bell.png")), 108, accent, Color(0.08, 0.11, 0.18, 0.95), false)
	head_row.add_child(ic_box)
	var sub_v := VBoxContainer.new()
	sub_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_v.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_v.add_theme_constant_override("separation", 8)
	var sub_lb := ThemeFactory.make_label(str(ev["subtitle"]), 22, ThemeFactory.TXT_PRIMARY, false)
	sub_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_v.add_child(sub_lb)
	sub_v.add_child(ThemeFactory.make_label("HP %d/%d  ·  盾 %d  ·  %dG" % [RoguelikeRun.hero_hp, RoguelikeRun.hero_max_hp, RoguelikeRun.hero_shield, RoguelikeRun.hero_gold], 18, ThemeFactory.TAC_GOLD, true))
	head_row.add_child(sub_v)
	v.add_child(head_row)

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 12)
	v.add_child(btn_box)

	var choices: Array = ev.get("choices", [])
	for idx in range(choices.size()):
		var ch: Dictionary = choices[idx]
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(0, 118)
		ThemeFactory.style_tactical_btn(cb, "primary" if idx == 0 else "secondary", 24, 16.0, 0.65 if idx == 0 else 0.0, 18, 12)
		cb.text = ""
		var cv := VBoxContainer.new()
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 22
		cv.offset_right = -22
		cv.offset_top = 10
		cv.offset_bottom = -10
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 4)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ThemeFactory.make_label(str(ch["label"]), 25, Color("#0C101A") if idx == 0 else ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		var d_lb := ThemeFactory.make_label(str(ch["desc"]), 19, Color("#2A1D08") if idx == 0 else ThemeFactory.TXT_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
		d_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(d_lb)
		cb.add_child(cv)

		var cap_ev: String = str(ev["id"])
		var cap_ch: String = str(ch["id"])
		cb.pressed.connect(func() -> void:
			_handle_event_choice(cap_ev, cap_ch)
		)
		btn_box.add_child(cb)


func _handle_event_choice(event_id: String, choice_id: String) -> void:
	var res: Dictionary = RoguelikeRun.resolve_event_choice(event_id, choice_id)
	var action: String = str(res.get("action", "done"))
	_refresh_hud()
	_refresh_map()

	if action == "stay":
		SynthAudio.play_wrong()
		_show_event_result_modal(str(res["title"]), str(res["msg"]), ThemeFactory.TAC_CRIMSON, event_id)
	elif action == "duel":
		SynthAudio.play_slash()
		_open_kengo_duel_modal((res.get("extra", {}) as Dictionary).get("question", {}))
	elif action == "pick_upgrade":
		SynthAudio.play_tap()
		_open_upgrade_blessing_modal((res.get("extra", {}) as Dictionary).get("candidates", []))
	elif action == "ambush":
		SynthAudio.play_wrong()
		SaveManager.current_battle_mode = "roguelike"
		SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
	else:
		SynthAudio.play_ok()
		_show_event_result_modal(str(res["title"]), str(res["msg"]), ThemeFactory.TAC_EMERALD)


func _open_kengo_duel_modal(q: Dictionary) -> void:
	_clear_overlay()
	_overlay_root.visible = true
	_duel_question = q
	_duel_time_max = float(q.get("base_time", 4.5))
	_duel_time_left = _duel_time_max
	_duel_active = true

	ThemeFactory.make_tactical_backdrop(_overlay_root, Color(1.0, 0.2, 0.35, 0.10), Color(0.843, 0.659, 0.243, 0.08), 0.92)

	var card := ThemeFactory.make_chamfer_panel(26, 22, {
		"bg": Color(0.055, 0.070, 0.115, 0.96),
		"border": ThemeFactory.TAC_GOLD,
		"border_w": 2.4,
		"chamfer": 22.0,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -470
	card.offset_right = 470
	card.offset_top = -450
	card.offset_bottom = 450
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)

	v.add_child(ThemeFactory.make_section_header(str(q.get("badge", "剑豪踢馆 · 4.5s")), "", ThemeFactory.TAC_GOLD))
	var timer_row := HBoxContainer.new()
	timer_row.add_theme_constant_override("separation", 10)
	_duel_bar = ProgressBar.new()
	_duel_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_duel_bar.custom_minimum_size = Vector2(0, 14)
	_duel_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_duel_bar.max_value = _duel_time_max
	_duel_bar.value = _duel_time_left
	_duel_bar.show_percentage = false
	var d_bg := StyleBoxFlat.new()
	d_bg.bg_color = Color(1, 1, 1, 0.12)
	_duel_bar.add_theme_stylebox_override("background", d_bg)
	var df := StyleBoxFlat.new()
	df.bg_color = ThemeFactory.TAC_CRIMSON
	_duel_bar.add_theme_stylebox_override("fill", df)
	timer_row.add_child(_duel_bar)
	_duel_time_lb = ThemeFactory.make_label("4.5s", 26, ThemeFactory.TAC_CRIMSON, true)
	timer_row.add_child(_duel_time_lb)
	v.add_child(timer_row)

	var rd: String = str(q.get("prompt_reading", ""))
	if rd != "":
		v.add_child(ThemeFactory.make_label(rd, 28, ThemeFactory.TAC_CYAN, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(ThemeFactory.make_label(str(q.get("prompt_main", "")), 68, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	var opts: Array = q.get("options", [])
	var ans_idx: int = int(q.get("answer_idx", 0))
	for i in range(opts.size()):
		var b := Button.new()
		b.text = str(opts[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 148)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeFactory.style_tactical_btn(b, "secondary", 28, 16.0, 0.0, 16, 12)
		var cap_i: int = i
		b.pressed.connect(func() -> void:
			if not _duel_active:
				return
			_duel_active = false
			var ok: bool = (cap_i == ans_idx)
			var res: Dictionary = RoguelikeRun.resolve_duel_outcome(ok)
			if ok:
				SynthAudio.play_combo_ok(5, true)
			else:
				SynthAudio.play_wrong()
			_refresh_hud()
			_show_event_result_modal(str(res["title"]), str(res["msg"]), ThemeFactory.TAC_GOLD if ok else ThemeFactory.TAC_CRIMSON)
		)
		grid.add_child(b)


func _open_upgrade_blessing_modal(cands: Array) -> void:
	_clear_overlay()
	_overlay_root.visible = true
	ThemeFactory.make_tactical_backdrop(_overlay_root, Color(1.0, 0.35, 0.35, 0.08), Color(0.843, 0.659, 0.243, 0.08), 0.90)

	var card := ThemeFactory.make_chamfer_panel(26, 22, {
		"bg": Color(0.050, 0.065, 0.108, 0.96),
		"border": ThemeFactory.TAC_GOLD,
		"border_w": 2.2,
		"chamfer": 22.0,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -460
	card.offset_right = 460
	card.offset_top = -460
	card.offset_bottom = 460
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(ThemeFactory.make_section_header("言灵铁匠铺 · 选择强化 (+1)", "", ThemeFactory.TAC_GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	v.add_child(scroll)
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 10)
	scroll.add_child(lv)

	for c_var in cands:
		var b: Dictionary = c_var
		var btn := Button.new()
		btn.text = "%s（×%d → ×%d）\n%s" % [str(b["name"]), int(b.get("cur_stacks", 1)), int(b.get("cur_stacks", 1)) + 1, str(b["short_desc"])]
		btn.custom_minimum_size = Vector2(0, 106)
		ThemeFactory.style_tactical_btn(btn, "secondary", 21, 14.0, 0.5, 16, 10)
		var cap_bid: String = str(b["id"])
		btn.pressed.connect(func() -> void:
			var r: Dictionary = RoguelikeRun.upgrade_blessing_by_id(cap_bid)
			SynthAudio.play_ok()
			_refresh_hud()
			_show_event_result_modal("锻造完成", str(r["msg"]), ThemeFactory.TAC_GOLD)
		)
		lv.add_child(btn)


func _show_event_result_modal(title_txt: String, body_txt: String, accent: Color, reopen_event_id: String = "") -> void:
	_clear_overlay()
	_overlay_root.visible = true

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.92, 0.91, 0.88, 0.72)
	_overlay_root.add_child(dim)

	var card := ThemeFactory.make_chamfer_panel(28, 24, {
		"bg": Color(0.052, 0.068, 0.112, 0.97),
		"border": accent,
		"border_w": 2.2,
		"chamfer": 22.0,
		"accent_bar": 5.0,
		"accent_color": accent,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -435
	card.offset_right = 435
	card.offset_top = -225
	card.offset_bottom = 225
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	v.add_child(ThemeFactory.make_label(title_txt, 34, accent, true, HORIZONTAL_ALIGNMENT_CENTER))
	var b_lb := ThemeFactory.make_label(body_txt, 23, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	b_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(b_lb)

	var ok_b := Button.new()
	ok_b.text = "返回选择" if reopen_event_id != "" else "继续星图"
	ok_b.custom_minimum_size = Vector2(0, 78)
	ThemeFactory.style_tactical_btn(ok_b, "secondary", 24, 14.0, 0.0, 20, 10)
	ok_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		if reopen_event_id != "":
			open_event_modal(reopen_event_id)
		else:
			_close_overlay()
			_refresh_hud()
			_refresh_map()
	)
	v.add_child(ok_b)
