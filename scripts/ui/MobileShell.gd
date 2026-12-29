class_name MobileShell
extends RefCounted

## V9.0 清新现代手绘 / 矢量纸片风公用外框（GRIS × Monument Valley）
## 柔和半透明象牙白浮顶 + 4 格统一极细矢量线稿悬浮底栏 + 纸瓣微粒 + 浅色设置弹窗。


static var _petal_tex: ImageTexture = null


static func get_petal_texture() -> ImageTexture:
	if _petal_tex != null:
		return _petal_tex
	var img := Image.create(20, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(12):
		for x in range(20):
			var dx: float = (x - 10.0) / 8.5
			var dy: float = (y - 6.0) / 5.0
			var d: float = dx * dx + dy * dy
			if d <= 1.0:
				var col := Color("#F4C4BF").lerp(Color("#FDE7E3"), clampf(x / 20.0, 0.0, 1.0))
				col.a = clampf((1.0 - d) * 1.4, 0.0, 0.65)
				img.set_pixel(x, y, col)
	_petal_tex = ImageTexture.create_from_image(img)
	return _petal_tex


static func make_soft_sakura_particles(amount: int = 8, box_w: float = 1080.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = get_petal_texture()
	p.amount = clampi(amount, 4, 12)
	p.lifetime = 10.5
	p.preprocess = 3.0
	p.position = Vector2(box_w * 0.5, -20.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(box_w * 0.56, 16.0)
	p.direction = Vector2(-0.35, 1.0)
	p.spread = 24.0
	p.gravity = Vector2(-5.0, 10.0)
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 56.0
	p.angular_velocity_min = -45.0
	p.angular_velocity_max = 45.0
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.05
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return p


static func get_safe_insets() -> Dictionary:
	var zero: Dictionary = {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	if DisplayServer.get_name() == "headless":
		return zero
	var win_sz: Vector2i = DisplayServer.window_get_size()
	if win_sz.x <= 0 or win_sz.y <= 0:
		return zero
	var os_name: String = OS.get_name()
	if os_name != "Android" and os_name != "iOS":
		return zero
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return zero
	var scr_sz: Vector2i = DisplayServer.screen_get_size()
	if scr_sz.x <= 0 or scr_sz.y <= 0:
		scr_sz = win_sz
	var scale_y: float = 1920.0 / float(scr_sz.y)
	var scale_x: float = 1080.0 / float(scr_sz.x)
	return {
		"top": clampf(float(safe.position.y) * scale_y, 0.0, 140.0),
		"bottom": clampf(float(scr_sz.y - (safe.position.y + safe.size.y)) * scale_y, 0.0, 110.0),
		"left": clampf(float(safe.position.x) * scale_x, 0.0, 64.0),
		"right": clampf(float(scr_sz.x - (safe.position.x + safe.size.x)) * scale_x, 0.0, 64.0),
	}


static func bind_safe_area_responsive(parent: Control, relayout: Callable = Callable()) -> void:
	if parent.get_viewport() != null and relayout.is_valid() and not parent.get_viewport().size_changed.is_connected(relayout):
		parent.get_viewport().size_changed.connect(relayout)


static func build_top_hero_bar(parent: Control, _floating_transparent: bool = true, _compact_lobby: bool = true) -> Dictionary:
	var stats: Dictionary = SaveManager.get_roguelike_base_stats()
	var cdef: Dictionary = ClassCatalog.get_class_def(SaveManager.get_selected_class_id())
	var insets: Dictionary = get_safe_insets()
	var top_pad: float = float(insets["top"])

	var root_wrap := Control.new()
	root_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	root_wrap.offset_top = 0
	root_wrap.offset_bottom = 148 + top_pad
	root_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(root_wrap)

	# 顶部柔和半透明象牙白雾气渐变（零厚重黑条）
	var top_fade := ThemeFactory.make_gradient_rect(
		Color(ThemeFactory.PAPER_IVORY.r, ThemeFactory.PAPER_IVORY.g, ThemeFactory.PAPER_IVORY.b, 0.80),
		Color(ThemeFactory.PAPER_IVORY.r, ThemeFactory.PAPER_IVORY.g, ThemeFactory.PAPER_IVORY.b, 0.0),
		false
	)
	top_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_wrap.add_child(top_fade)

	var top_y: float = 48.0 + top_pad

	# 左侧：极简白底细边微胶囊（头像 + 昵称 + 阶位）
	var profile_pill := PanelContainer.new()
	profile_pill.position = Vector2(54, top_y)
	profile_pill.size = Vector2(328, 86)
	var prof_sb := ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.88), ThemeFactory.CARD_BORDER_SOFT, 999, 10, 7, 2, 4, 2.0)
	profile_pill.add_theme_stylebox_override("panel", prof_sb)
	root_wrap.add_child(profile_pill)

	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 12)
	ph.alignment = BoxContainer.ALIGNMENT_BEGIN
	profile_pill.add_child(ph)

	var avatar := ThemeFactory.make_hero_avatar(68)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(avatar)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 1)
	var cls_lb := ThemeFactory.make_label(str(cdef.get("name", "雷切居合师")), 26, ThemeFactory.INK_PRIMARY, true)
	pv.add_child(cls_lb)
	var lv_txt := ThemeFactory.make_label("荣誉 %d 阶" % int(stats["lv"]), 19, ThemeFactory.INK_SECONDARY, false)
	pv.add_child(lv_txt)
	ph.add_child(pv)

	# 右侧：玉石线稿胶囊 + 齿轮设置圆钮
	var right_h := HBoxContainer.new()
	right_h.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right_h.offset_left = -290
	right_h.offset_right = -54
	right_h.offset_top = top_y + 8
	right_h.offset_bottom = top_y + 76
	right_h.alignment = BoxContainer.ALIGNMENT_END
	right_h.add_theme_constant_override("separation", 14)
	root_wrap.add_child(right_h)

	var shard_pill := PanelContainer.new()
	shard_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shard_pill.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.92), ThemeFactory.CARD_BORDER, 999, 20, 12, 2, 4, 2.0))
	var sh_h := HBoxContainer.new()
	sh_h.add_theme_constant_override("separation", 10)
	sh_h.alignment = BoxContainer.ALIGNMENT_CENTER
	sh_h.add_child(LineIcon.create("gem", Vector2(28, 28), ThemeFactory.SAGE, 2.8, true))
	var shard_lb := ThemeFactory.make_label(str(SaveManager.get_shards()), 26, ThemeFactory.INK_PRIMARY, true)
	sh_h.add_child(shard_lb)
	shard_pill.add_child(sh_h)
	right_h.add_child(shard_pill)

	var set_btn := Button.new()
	set_btn.custom_minimum_size = Vector2(66, 66)
	set_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set_btn.text = ""
	var g_sb := ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.92), ThemeFactory.CARD_BORDER, 999, 0, 0, 2, 4, 2.0)
	set_btn.add_theme_stylebox_override("normal", g_sb)
	set_btn.add_theme_stylebox_override("hover", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER, 999, 0, 0, 2, 4, 2.0))
	set_btn.add_theme_stylebox_override("pressed", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER, 999, 0, 0, 2, 2, 1.0))
	set_btn.add_theme_stylebox_override("focus", g_sb)
	var gear_ic := LineIcon.create("settings", Vector2(32, 32), ThemeFactory.INK_PRIMARY, 2.8, false)
	gear_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	gear_ic.offset_left = -16
	gear_ic.offset_right = 16
	gear_ic.offset_top = -16
	gear_ic.offset_bottom = 16
	set_btn.add_child(gear_ic)
	ThemeFactory.add_press_feedback(set_btn)
	set_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_settings_modal(parent)
	)
	right_h.add_child(set_btn)

	return {
		"bar": root_wrap,
		"gold": shard_lb,
		"shards": shard_lb,
		"atk": null,
		"exp_bar": null,
		"exp_txt": lv_txt,
		"settings_btn": set_btn,
	}


static func open_settings_modal(parent: Control) -> void:
	var old: Node = parent.get_node_or_null("_GlobalSettingsModal")
	if old != null:
		old.queue_free()

	var root := Control.new()
	root.name = "_GlobalSettingsModal"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.z_index = 95
	parent.add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.16, 0.21, 0.28, 0.34)
	root.add_child(dim)

	var bg_btn := Button.new()
	bg_btn.flat = true
	bg_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		root.queue_free()
	)
	root.add_child(bg_btn)

	var card := ThemeFactory.make_paper_card(32, 28, 34, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 6)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -440
	card.offset_right = 440
	card.offset_top = -415
	card.offset_bottom = 415
	root.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)

	v.add_child(ThemeFactory.make_section_header("偏好设置", "", ThemeFactory.CORAL))
	v.add_child(ThemeFactory.make_label("音频开关", 20, ThemeFactory.INK_SECONDARY, true))
	var aud_h := HBoxContainer.new()
	aud_h.add_theme_constant_override("separation", 12)

	var b_bgm := Button.new()
	b_bgm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_bgm.custom_minimum_size = Vector2(0, 66)
	b_bgm.text = "音乐：开" if MusicPlayer.is_bgm_enabled() else "音乐：关"
	ThemeFactory.style_tactical_btn(b_bgm, "sage" if MusicPlayer.is_bgm_enabled() else "secondary", 20, 20.0, 0.0, 8, 6)
	b_bgm.pressed.connect(func() -> void:
		var on: bool = MusicPlayer.toggle_bgm()
		b_bgm.text = "音乐：开" if on else "音乐：关"
		ThemeFactory.style_tactical_btn(b_bgm, "sage" if on else "secondary", 20, 20.0, 0.0, 8, 6)
		SynthAudio.play_tap()
	)
	aud_h.add_child(b_bgm)

	var b_vc := Button.new()
	b_vc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_vc.custom_minimum_size = Vector2(0, 66)
	b_vc.text = "语音：开" if VoicePlayer.is_voice_enabled() else "语音：关"
	ThemeFactory.style_tactical_btn(b_vc, "sage" if VoicePlayer.is_voice_enabled() else "secondary", 20, 20.0, 0.0, 8, 6)
	b_vc.pressed.connect(func() -> void:
		var on: bool = VoicePlayer.toggle_voice()
		b_vc.text = "语音：开" if on else "语音：关"
		ThemeFactory.style_tactical_btn(b_vc, "sage" if on else "secondary", 20, 20.0, 0.0, 8, 6)
		SynthAudio.play_tap()
	)
	aud_h.add_child(b_vc)

	var b_sfx := Button.new()
	b_sfx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_sfx.custom_minimum_size = Vector2(0, 66)
	b_sfx.text = "音效：开" if SaveManager.is_sfx_enabled() else "音效：关"
	ThemeFactory.style_tactical_btn(b_sfx, "sage" if SaveManager.is_sfx_enabled() else "secondary", 20, 20.0, 0.0, 8, 6)
	b_sfx.pressed.connect(func() -> void:
		SaveManager.toggle_sfx()
		var on: bool = SaveManager.is_sfx_enabled()
		b_sfx.text = "音效：开" if on else "音效：关"
		ThemeFactory.style_tactical_btn(b_sfx, "sage" if on else "secondary", 20, 20.0, 0.0, 8, 6)
	)
	aud_h.add_child(b_sfx)
	var listening := Button.new()
	listening.name = "ListeningQuestions"
	listening.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	listening.custom_minimum_size = Vector2(0, 66)
	var refresh_listening := func(enabled: bool) -> void:
		listening.text = "听力题：开" if enabled else "听力题：关"
		ThemeFactory.style_tactical_btn(listening, "sage" if enabled else "secondary", 20, 20.0, 0.0, 8, 6)
	refresh_listening.call(SaveManager.listening_questions_enabled())
	listening.pressed.connect(func() -> void:
		refresh_listening.call(SaveManager.toggle_listening_questions())
		SynthAudio.play_tap()
	)
	aud_h.add_child(listening)
	v.add_child(aud_h)

	v.add_child(ThemeFactory.make_label("答题节奏", 20, ThemeFactory.INK_SECONDARY, true))
	var pace_h := HBoxContainer.new()
	pace_h.add_theme_constant_override("separation", 12)
	var cur_pace: String = SaveManager.get_pace_mode()
	for pm in [["steady", "稳健 ×0.85"], ["normal", "标准 ×1.0"], ["turbo", "极速 ×1.25"]]:
		var pb := Button.new()
		pb.text = str(pm[1])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 62)
		ThemeFactory.style_tactical_btn(pb, "primary" if cur_pace == str(pm[0]) else "secondary", 20, 20.0, 0.0, 8, 6)
		var cap_pm: String = str(pm[0])
		pb.pressed.connect(func() -> void:
			SaveManager.set_pace_mode(cap_pm)
			SynthAudio.play_tap()
			open_settings_modal(parent)
		)
		pace_h.add_child(pb)
	v.add_child(pace_h)

	v.add_child(ThemeFactory.make_label("假名显示", 20, ThemeFactory.INK_SECONDARY, true))
	var furi_h := HBoxContainer.new()
	furi_h.add_theme_constant_override("separation", 12)
	var cur_furi: String = SaveManager.get_furi_mode()
	for fm in [["auto", "智能分级"], ["always", "始终显示"], ["never", "隐藏假名"]]:
		var fb := Button.new()
		fb.text = str(fm[1])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 62)
		ThemeFactory.style_tactical_btn(fb, "dusk" if cur_furi == str(fm[0]) else "secondary", 20, 20.0, 0.0, 8, 6)
		var cap_fm: String = str(fm[0])
		fb.pressed.connect(func() -> void:
			SaveManager.set_furi_mode(cap_fm)
			SynthAudio.play_tap()
			open_settings_modal(parent)
		)
		furi_h.add_child(fb)
	v.add_child(furi_h)

	# 诊断开关（默认关闭）
	var diag_row := HBoxContainer.new()
	diag_row.add_theme_constant_override("separation", 14)
	diag_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var diag_v := VBoxContainer.new()
	diag_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diag_v.add_theme_constant_override("separation", 2)
	diag_v.add_child(ThemeFactory.make_label("显示帧率（FPS）", 20, ThemeFactory.INK_PRIMARY, true))
	diag_v.add_child(ThemeFactory.make_label("在顶部安全区显示实时 FPS 与渲染器", 17, ThemeFactory.INK_SECONDARY, false))
	diag_row.add_child(diag_v)
	var b_fps := Button.new()
	b_fps.custom_minimum_size = Vector2(180, 58)
	b_fps.text = "帧率：开" if SaveManager.is_show_fps() else "帧率：关"
	ThemeFactory.style_tactical_btn(b_fps, "sage" if SaveManager.is_show_fps() else "secondary", 20, 18.0, 0.0, 12, 6)
	b_fps.pressed.connect(func() -> void:
		var on: bool = SaveManager.toggle_show_fps()
		b_fps.text = "帧率：开" if on else "帧率：关"
		ThemeFactory.style_tactical_btn(b_fps, "sage" if on else "secondary", 20, 18.0, 0.0, 12, 6)
		SynthAudio.play_tap()
	)
	diag_row.add_child(b_fps)
	v.add_child(diag_row)

	# 版本与热更新区块
	var upd_card := PanelContainer.new()
	upd_card.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 16, 20, 14, 1, 0, 0.0))
	var upd_h := HBoxContainer.new()
	upd_h.add_theme_constant_override("separation", 14)
	upd_h.alignment = BoxContainer.ALIGNMENT_CENTER
	var upd_v := VBoxContainer.new()
	upd_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upd_v.add_theme_constant_override("separation", 4)
	upd_v.add_child(ThemeFactory.make_label("版本与更新  ·  %s" % HotUpdateManager.get_version_display(), 21, ThemeFactory.INK_PRIMARY, true))
	var upd_sub_txt: String = "已是最新版本"
	if HotUpdateManager.pending_reload_patch:
		upd_sub_txt = "新补丁已校验，点击生效"
	elif HotUpdateManager.has_update_available():
		upd_sub_txt = "发现新版本：%s" % str(HotUpdateManager.last_update_info.get("target_version", ""))
	elif HotUpdateManager.get_rollback_notice() != "":
		upd_sub_txt = "检测到上次补丁异常，已自动回滚"
	elif not HotUpdateManager.last_check_result.is_empty() and not bool(HotUpdateManager.last_check_result.get("ok", false)):
		upd_sub_txt = "离线模式，暂未连接更新源"
	upd_v.add_child(ThemeFactory.make_label(upd_sub_txt, 17, ThemeFactory.INK_SECONDARY, false))
	upd_h.add_child(upd_v)

	var upd_btn := Button.new()
	upd_btn.custom_minimum_size = Vector2(180, 60)
	upd_btn.text = "查看更新" if (HotUpdateManager.has_update_available() or HotUpdateManager.pending_reload_patch) else "检查更新"
	ThemeFactory.style_tactical_btn(upd_btn, "sage" if HotUpdateManager.pending_reload_patch else ("primary" if HotUpdateManager.has_update_available() else "secondary"), 20, 18.0, 0.0, 12, 6)
	upd_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		var modal := HotUpdateModal.open(parent, "checking" if (not HotUpdateManager.has_update_available() and not HotUpdateManager.pending_reload_patch) else "")
		if modal != null and not HotUpdateManager.has_update_available() and not HotUpdateManager.pending_reload_patch:
			HotUpdateManager.check_for_updates(false)
	)
	upd_h.add_child(upd_btn)
	upd_card.add_child(upd_h)
	v.add_child(upd_card)

	var done_b := Button.new()
	done_b.text = "完成"
	done_b.custom_minimum_size = Vector2(0, 74)
	ThemeFactory.style_tactical_btn(done_b, "primary", 24, 24.0, 0.0, 14, 8)
	done_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		root.queue_free()
	)
	v.add_child(done_b)


static func build_bottom_nav(parent: Control, active_tab: String, on_codex: Callable = Callable()) -> PanelContainer:
	SaveManager.active_nav_tab = active_tab
	var insets: Dictionary = get_safe_insets()
	var bot_pad: float = float(insets["bottom"])

	var nav := PanelContainer.new()
	nav.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_left = 54
	nav.offset_right = -54
	nav.offset_top = -176 - bot_pad
	nav.offset_bottom = -42 - bot_pad
	var nav_sb := ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.94), ThemeFactory.CARD_BORDER, 40, 12, 8, 2, 4, 3.0)
	nav.add_theme_stylebox_override("panel", nav_sb)
	parent.add_child(nav)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	nav.add_child(h)

	var all_tabs: Array[Array] = [
		["campaign", "大厅", "res://scenes/CampaignMapScene.tscn"],
		["tower", "挑战", "res://scenes/BountyTowerScene.tscn"],
		["gear", "备战", "res://scenes/HeroGearScene.tscn"],
		["codex", "手账", ""],
	]

	for t in all_tabs:
		var key: String = t[0]
		var label_txt: String = t[1]
		var scene_p: String = t[2]
		var is_act: bool = (key == active_tab)

		var slot := Control.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, 114)

		var col_v := VBoxContainer.new()
		col_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col_v.alignment = BoxContainer.ALIGNMENT_CENTER
		col_v.add_theme_constant_override("separation", 6)
		col_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(col_v)

		var ic := LineIcon.create(key, Vector2(42, 42), ThemeFactory.CORAL if is_act else Color("#8A96A6"), 3.1, false)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col_v.add_child(ic)

		var lb := ThemeFactory.make_label(label_txt, 22, ThemeFactory.INK_PRIMARY if is_act else Color("#8A96A6"), is_act, HORIZONTAL_ALIGNMENT_CENTER)
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_v.add_child(lb)

		if is_act:
			var bar := Panel.new()
			bar.custom_minimum_size = Vector2(28, 5)
			bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = ThemeFactory.CORAL
			bsb.set_corner_radius_all(3)
			bar.add_theme_stylebox_override("panel", bsb)
			col_v.add_child(bar)
		else:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(28, 5)
			sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col_v.add_child(sp)

		var btn := Button.new()
		btn.flat = true
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			if key == "codex":
				if on_codex.is_valid():
					on_codex.call()
				else:
					var packed: PackedScene = load("res://scenes/NotebookModal.tscn") as PackedScene
					if packed != null:
						var nb := packed.instantiate() as Control
						parent.add_child(nb)
			elif scene_p != "" and key != active_tab:
				SceneTransition.go_to(scene_p)
		)
		slot.add_child(btn)
		h.add_child(slot)

	return nav


static func make_section_bg(parent: Control, _top_col: Color = ThemeFactory.PAPER_IVORY, _bot_col: Color = ThemeFactory.PAPER_SAND) -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = ThemeFactory.PAPER_IVORY
	bg.z_index = -10
	parent.add_child(bg)
	var gr := ThemeFactory.make_paper_grain_overlay(parent, 0.025)
	gr.z_index = -9
