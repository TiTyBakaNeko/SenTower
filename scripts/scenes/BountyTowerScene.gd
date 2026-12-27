extends Control

## V9.0 清新现代手绘 / 矢量纸片风挑战页（无尽高塔 & 每日御前试炼）
## 双浅色纸艺横幅不撞图 + 左侧纯净留白承托深墨字 + 紧凑平衡纵向排版 + 顶底栏与大厅 100% 统一。


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("title_map")

	MobileShell.make_section_bg(self)
	MobileShell.build_top_hero_bar(self, true, true)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var scroll_wrap := Control.new()
	scroll_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll_wrap.offset_left = 48
	scroll_wrap.offset_right = -48
	scroll_wrap.offset_top = 156 + top_safe
	scroll_wrap.offset_bottom = -202 - bot_safe
	scroll_wrap.clip_contents = true
	add_child(scroll_wrap)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	scroll_wrap.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 24)
	scroll.add_child(vb)

	# 1. 无尽言灵高塔浅色纸艺横幅卡
	_build_endless_card(vb)

	# 2. 每日御前试炼浅色纸艺横幅卡
	_build_daily_card(vb)

	# 3. 紧凑「今日悬赏进度」摘要卡
	_build_daily_quests_summary(vb)

	# 4. 赛季总览横卡（不重复每日词缀文案）
	_build_season_record_card(vb)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 24)
	vb.add_child(sp)

	MobileShell.build_bottom_nav(self, "tower")
	MobileShell.bind_safe_area_responsive(self, _on_safe_area_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE):
		var modal: Node = get_node_or_null("_DailyQuestsModal")
		if modal != null:
			modal.queue_free()
		else:
			SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var modal: Node = get_node_or_null("_DailyQuestsModal")
		if modal != null:
			modal.queue_free()
		else:
			SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.flush_save()


func _on_safe_area_changed() -> void:
	if is_inside_tree():
		queue_redraw()


func _build_banner_shell(bg_path: String, height_px: float, border_col: Color) -> Control:
	const RADIUS: float = 34.0
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, height_px)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, border_col, int(RADIUS), 0, 0, 2, 4, 3.0))

	var inner := Control.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.clip_contents = true
	inner.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(inner)

	var bg := TextureRect.new()
	bg.texture = ThemeFactory.load_art(bg_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	inner.add_child(bg)

	# 左侧极其柔和象牙纸渐融，保证深墨大字在任何屏幕尺寸下 100% 清晰
	var shade_h := ThemeFactory.make_gradient_rect(Color(0.985, 0.975, 0.955, 0.88), Color(0.985, 0.975, 0.955, 0.0), true)
	shade_h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade_h.anchor_right = 0.72
	inner.add_child(shade_h)

	# 零离屏 Pass 圆角角盖 + 描边层（彻底消除手机端离屏 Stencil 切换）
	var corner_mask := Control.new()
	corner_mask.name = "_RoundedCornerMask"
	corner_mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	corner_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner_mask.draw.connect(func() -> void:
		var w: float = corner_mask.size.x
		var h: float = corner_mask.size.y
		if w <= 2.0 or h <= 2.0:
			return
		var r: float = minf(RADIUS, minf(w, h) * 0.5)
		var segs: int = 12
		var corners: Array = [
			[Vector2(0.0, 0.0), Vector2(r, r), PI, PI * 1.5],
			[Vector2(w, 0.0), Vector2(w - r, r), PI * 1.5, TAU],
			[Vector2(w, h), Vector2(w - r, h - r), 0.0, PI * 0.5],
			[Vector2(0.0, h), Vector2(r, h - r), PI * 0.5, PI],
		]
		for c_info in corners:
			var corner_pt: Vector2 = c_info[0]
			var center: Vector2 = c_info[1]
			var a0: float = float(c_info[2])
			var a1: float = float(c_info[3])
			var pts := PackedVector2Array()
			pts.append(corner_pt)
			for i in range(segs + 1):
				var ang: float = lerpf(a0, a1, float(i) / float(segs))
				pts.append(center + Vector2(cos(ang) * r, sin(ang) * r))
			corner_mask.draw_colored_polygon(pts, ThemeFactory.PAPER_IVORY)
		var rim := StyleBoxFlat.new()
		rim.bg_color = Color(0, 0, 0, 0)
		rim.border_color = border_col
		rim.set_border_width_all(2)
		rim.set_corner_radius_all(int(r))
		rim.anti_aliasing = true
		rim.anti_aliasing_size = 1.0
		corner_mask.draw_style_box(rim, Rect2(Vector2.ZERO, corner_mask.size))
	)
	inner.add_child(corner_mask)

	return card


func _build_endless_card(parent: VBoxContainer) -> void:
	var rec: Dictionary = SaveManager.get_endless_records()
	var card := _build_banner_shell("res://assets/v9/bg_bounty_endless_paper.png", 446.0, ThemeFactory.CARD_BORDER)
	parent.add_child(card)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 38)
	pad.add_theme_constant_override("margin_right", 34)
	pad.add_theme_constant_override("margin_top", 32)
	pad.add_theme_constant_override("margin_bottom", 32)
	card.add_child(pad)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	pad.add_child(v)

	var tag_p := PanelContainer.new()
	tag_p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.DUSK_SOFT, Color(0, 0, 0, 0), 999, 16, 6, 0))
	tag_p.add_child(ThemeFactory.make_label("每 4 层轮换强化塔主", 19, ThemeFactory.DUSK_BLUE, true))
	v.add_child(tag_p)

	v.add_child(ThemeFactory.make_label("无尽言灵高塔", 48, ThemeFactory.INK_PRIMARY, true))

	var e_sub := ThemeFactory.make_label("突破 8 层封顶 · 叠满羁绊冲击极限", 22, ThemeFactory.INK_SECONDARY, false)
	v.add_child(e_sub)

	var stat_h := HBoxContainer.new()
	stat_h.add_theme_constant_override("separation", 14)
	for st in [
		["最高层数", "F%d" % int(rec["best_floor"]), ThemeFactory.INK_PRIMARY],
		["最高单刀", "%d" % int(rec["max_hit"]), ThemeFactory.SAGE],
		["最高连击", "×%d" % int(rec["max_combo"]), ThemeFactory.CORAL],
	]:
		var block := PanelContainer.new()
		block.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.88), ThemeFactory.CARD_BORDER_SOFT, 18, 18, 10, 1, 0, 0.0))
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 2)
		pv.add_child(ThemeFactory.make_label(st[0], 16, ThemeFactory.INK_SECONDARY, false))
		pv.add_child(ThemeFactory.make_label(st[1], 30, st[2], true))
		block.add_child(pv)
		stat_h.add_child(block)
	v.add_child(stat_h)

	var go_b := Button.new()
	go_b.text = "踏入无尽高塔"
	go_b.custom_minimum_size = Vector2(286, 82)
	go_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ThemeFactory.style_tactical_btn(go_b, "primary", 25, 24.0, 0.0, 22, 10)
	go_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_endless_run("tower_n3")
		SaveManager.current_battle_mode = "roguelike"
		SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
	)
	v.add_child(go_b)


func _build_daily_card(parent: VBoxContainer) -> void:
	var today: String = Time.get_date_string_from_system()
	var affix: Dictionary = ClassCatalog.get_daily_affix(today)
	var cleared: bool = SaveManager.is_daily_cleared(today)
	var dtid: String = ClassCatalog.get_daily_tower_id(today)
	var dtower: Dictionary = RoguelikeRun.get_tower(dtid)

	var card := _build_banner_shell("res://assets/v9/bg_bounty_daily_paper.png", 422.0, ThemeFactory.CARD_BORDER)
	parent.add_child(card)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 38)
	pad.add_theme_constant_override("margin_right", 34)
	pad.add_theme_constant_override("margin_top", 30)
	pad.add_theme_constant_override("margin_bottom", 30)
	card.add_child(pad)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 15)
	pad.add_child(v)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 10)
	var t_chip := PanelContainer.new()
	t_chip.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.PAPER_SAND, Color(0, 0, 0, 0), 999, 14, 6, 0))
	t_chip.add_child(ThemeFactory.make_label("%s · %s" % [today, str(dtower["title"])], 18, ThemeFactory.INK_SECONDARY, true))
	top_r.add_child(t_chip)

	var s_chip := PanelContainer.new()
	s_chip.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.SAGE_SOFT if cleared else ThemeFactory.CORAL_SOFT, Color(0, 0, 0, 0), 999, 14, 6, 0))
	s_chip.add_child(ThemeFactory.make_label("已制霸 ×%d" % SaveManager.get_daily_seals() if cleared else "首通赠印", 18, ThemeFactory.SAGE if cleared else ThemeFactory.CORAL, true))
	top_r.add_child(s_chip)
	v.add_child(top_r)

	v.add_child(ThemeFactory.make_label("每日试炼 · %s" % str(affix["name"]), 40, ThemeFactory.INK_PRIMARY, true))

	var af_wrap := MarginContainer.new()
	af_wrap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	af_wrap.custom_minimum_size = Vector2(465, 0)
	var af_lb := ThemeFactory.make_label(str(affix["desc"]), 20, ThemeFactory.INK_SECONDARY, false)
	af_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	af_lb.custom_minimum_size = Vector2(465, 0)
	af_lb.size_flags_horizontal = Control.SIZE_FILL
	af_wrap.add_child(af_lb)
	v.add_child(af_wrap)

	var go_b := Button.new()
	go_b.text = "练习冲榜" if cleared else "出战每日试炼"
	go_b.custom_minimum_size = Vector2(286, 82)
	go_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ThemeFactory.style_tactical_btn(go_b, "sage", 25, 24.0, 0.0, 22, 10)
	go_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_daily_run(today)
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	v.add_child(go_b)


func _build_daily_quests_summary(parent: VBoxContainer) -> void:
	var dq_states: Array[Dictionary] = SaveManager.get_daily_quest_states()
	var done_n: int = 0
	var claimable_n: int = 0
	for dq in dq_states:
		if bool(dq["done"]):
			done_n += 1
			if not bool(dq["claimed"]):
				claimable_n += 1
	var total_n: int = maxi(1, dq_states.size())

	var bar := ThemeFactory.make_paper_card(28, 22, 28, ThemeFactory.CARD_WHITE, ThemeFactory.SAGE if claimable_n > 0 else ThemeFactory.CARD_BORDER, 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)

	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	row.add_child(left_v)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	top_h.add_child(ThemeFactory.make_label("今日悬赏进度", 25, ThemeFactory.INK_PRIMARY, true))
	top_h.add_child(ThemeFactory.make_label("%d / %d" % [done_n, total_n], 23, ThemeFactory.SAGE if claimable_n > 0 else ThemeFactory.AMBER, true))
	top_h.add_child(ThemeFactory.make_label("每项 +25 灵石", 19, ThemeFactory.INK_SECONDARY))
	left_v.add_child(top_h)

	if not dq_states.is_empty():
		# Feature an unfinished quest first. A completed quest must never remain
		# in the summary while another quest is still in progress.
		var feat: Dictionary = dq_states[0]
		for dq_c in dq_states:
			if not bool(dq_c["done"]):
				feat = dq_c
				break
		if bool(feat.get("done", false)):
			for dq_c2 in dq_states:
				if bool(dq_c2.get("done", false)) and not bool(dq_c2.get("claimed", false)):
					feat = dq_c2
					break
		var feat_lb := ThemeFactory.make_label("精选：%s · %s（%d/%d）" % [str(feat.get("title", "")), str(feat.get("desc", "")), int(feat.get("cur", 0)), int(feat.get("target", 1))], 18, ThemeFactory.INK_SECONDARY, false)
		feat_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		left_v.add_child(feat_lb)

	var qpb := ProgressBar.new()
	qpb.custom_minimum_size = Vector2(0, 10)
	qpb.max_value = float(total_n)
	qpb.value = float(done_n)
	qpb.show_percentage = false
	var qbg := StyleBoxFlat.new()
	qbg.bg_color = Color("#ECE6DA")
	qbg.set_corner_radius_all(5)
	qpb.add_theme_stylebox_override("background", qbg)
	var qfl := StyleBoxFlat.new()
	qfl.bg_color = ThemeFactory.SAGE
	qfl.set_corner_radius_all(5)
	qpb.add_theme_stylebox_override("fill", qfl)
	left_v.add_child(qpb)

	var open_b := Button.new()
	open_b.text = ("领取 %d 项" % claimable_n) if claimable_n > 0 else "查看"
	open_b.custom_minimum_size = Vector2(146, 66)
	open_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_tactical_btn(open_b, "sage" if claimable_n > 0 else "secondary", 21, 20.0, 0.0, 14, 6)
	open_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_open_daily_quests_modal()
	)
	row.add_child(open_b)
	parent.add_child(bar)


func _open_daily_quests_modal() -> void:
	var old: Node = get_node_or_null("_DailyQuestsModal")
	if old != null:
		old.queue_free()

	var root := Control.new()
	root.name = "_DailyQuestsModal"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.z_index = 85
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.90, 0.90, 0.87, 0.72)
	root.add_child(dim)

	var close_bg := Button.new()
	close_bg.flat = true
	close_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_bg.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		root.queue_free()
	)
	root.add_child(close_bg)

	var card := ThemeFactory.make_paper_card(32, 28, 34, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 6)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -450
	card.offset_right = 450
	card.offset_top = -280
	card.offset_bottom = 280
	root.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)
	v.add_child(ThemeFactory.make_section_header("今日悬赏", "", ThemeFactory.CORAL))

	for dq in SaveManager.get_daily_quest_states():
		var done_q: bool = bool(dq["done"])
		var cl_q: bool = bool(dq["claimed"])
		var qc := ThemeFactory.make_paper_card(20, 16, 22, ThemeFactory.PAPER_IVORY, ThemeFactory.SAGE if (done_q and not cl_q) else ThemeFactory.CARD_BORDER_SOFT, 0)
		var qh := HBoxContainer.new()
		qh.add_theme_constant_override("separation", 14)
		qc.add_child(qh)
		var qv := VBoxContainer.new()
		qv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qv.add_theme_constant_override("separation", 4)
		qv.add_child(ThemeFactory.make_label("%s  ·  %d / %d" % [str(dq["title"]), int(dq["cur"]), maxi(1, int(dq["target"]))], 23, ThemeFactory.INK_PRIMARY, true))
		qv.add_child(ThemeFactory.make_label("%s  ·  +%d 金币  ·  +25 灵石" % [str(dq["desc"]), int(dq["reward_coins"])], 18, ThemeFactory.INK_SECONDARY))
		qh.add_child(qv)
		var qb := Button.new()
		qb.text = "已领" if cl_q else ("领取" if done_q else "进行中")
		qb.disabled = cl_q or not done_q
		qb.custom_minimum_size = Vector2(124, 58)
		qb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ThemeFactory.style_tactical_btn(qb, "disabled" if cl_q else ("sage" if done_q else "secondary"), 19, 18.0, 0.0, 8, 4)
		var qid: String = str(dq["id"])
		qb.pressed.connect(func() -> void:
			SaveManager.claim_daily_quest(qid)
			SynthAudio.play_ok()
			SceneTransition.go_to("res://scenes/BountyTowerScene.tscn")
		)
		qh.add_child(qb)
		v.add_child(qc)

	var close_b := Button.new()
	close_b.text = "关闭"
	close_b.custom_minimum_size = Vector2(0, 72)
	ThemeFactory.style_tactical_btn(close_b, "secondary", 22, 22.0, 0.0, 12, 6)
	close_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		root.queue_free()
	)
	v.add_child(close_b)


func _build_season_record_card(parent: VBoxContainer) -> void:
	var rec: Dictionary = SaveManager.get_endless_records()
	var card := ThemeFactory.make_paper_card(28, 24, 30, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 4)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)

	v.add_child(ThemeFactory.make_section_header("赛季总览", "SEASON 01", ThemeFactory.AMBER))

	var stats_h := HBoxContainer.new()
	stats_h.add_theme_constant_override("separation", 12)
	for st in [
		["最高无尽层数", "F%d" % int(rec["best_floor"]), ThemeFactory.INK_PRIMARY],
		["累计一闪斩击", "%d 斩" % SaveManager.get_total_flashes(), ThemeFactory.SAGE],
		["累计制霸日", "%d 日" % SaveManager.get_daily_seals(), ThemeFactory.CORAL],
	]:
		var blk := PanelContainer.new()
		blk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blk.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 20, 14, 14, 0, 0, 0.0))
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 4)
		bv.add_child(ThemeFactory.make_label(str(st[0]), 17, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))
		bv.add_child(ThemeFactory.make_label(str(st[1]), 32, st[2], true, HORIZONTAL_ALIGNMENT_CENTER))
		blk.add_child(bv)
		stats_h.add_child(blk)
	v.add_child(stats_h)

	var note := ThemeFactory.make_label("每一次认真作答，都会让你的手账更厚重一页。", 19, ThemeFactory.INK_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(note)
	parent.add_child(card)
