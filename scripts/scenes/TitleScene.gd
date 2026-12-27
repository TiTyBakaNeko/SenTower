extends Control

## V9.0 清新现代手绘 / 矢量纸片风标题页 — 千言塔
## 复刻已过审样板图 01，并按速检微调：标题右下小红印简化为纯粹克制的极简朱印。

var _btn_start: Button = null
var _btn_continue: Button = null
var _btn_update_badge: Button = null
var _foot_lb: Label = null
var _title_box: Control = null
var _title_base_y: float = 214.0
var _anim_t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("title_map")

	var base := ColorRect.new()
	base.color = ThemeFactory.PAPER_IVORY
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)

	var art := TextureRect.new()
	art.texture = ThemeFactory.load_art("res://assets/v9/bg_title_paper.png")
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(art)

	# 顶部与底部极克制的柔和象牙水彩雾
	var top_veil := ThemeFactory.make_gradient_rect(Color(0.955, 0.945, 0.922, 0.50), Color(0.955, 0.945, 0.922, 0.0), false)
	top_veil.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_veil.offset_bottom = 500
	add_child(top_veil)

	var bot_veil := ThemeFactory.make_gradient_rect(Color(0.965, 0.949, 0.918, 0.0), Color(0.965, 0.949, 0.918, 0.68), false)
	bot_veil.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_veil.offset_top = -540
	add_child(bot_veil)

	add_child(MobileShell.make_soft_sakura_particles(8, 1080.0))

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	# 上部精装书封排版「千 言 塔」
	_title_base_y = 214.0 + top_safe
	_title_box = Control.new()
	_title_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title_box.offset_top = _title_base_y
	_title_box.offset_bottom = _title_base_y + 290
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_box)

	var f_title := FontVariation.new()
	f_title.base_font = ThemeFactory.get_font(true)
	f_title.spacing_glyph = 24
	var lbl_title := Label.new()
	lbl_title.text = "千言塔"
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_title.add_theme_font_override("font", f_title)
	lbl_title.add_theme_font_size_override("font_size", 114)
	lbl_title.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
	lbl_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lbl_title.offset_left = -10
	lbl_title.offset_right = -10
	lbl_title.offset_top = 0
	lbl_title.offset_bottom = 146
	lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.add_child(lbl_title)

	# 清晰阴刻单字「千」珊瑚朱印方章
	var hanko := Control.new()
	hanko.position = Vector2(730, 92)
	hanko.size = Vector2(36, 36)
	hanko.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hanko.draw.connect(func() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = ThemeFactory.CORAL
		sb.set_corner_radius_all(7)
		sb.anti_aliasing = true
		hanko.draw_style_box(sb, Rect2(Vector2.ZERO, hanko.size))
		hanko.draw_rect(Rect2(Vector2(3.0, 3.0), hanko.size - Vector2(6.0, 6.0)), Color(1.0, 0.992, 0.980, 0.42), false, 1.4, true)
	)
	_title_box.add_child(hanko)
	var hanko_lb := Label.new()
	hanko_lb.text = "千"
	hanko_lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hanko_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hanko_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hanko_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
	hanko_lb.add_theme_font_size_override("font_size", 21)
	hanko_lb.add_theme_color_override("font_color", Color("#FFFDFA"))
	hanko_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hanko.add_child(hanko_lb)

	# 极细珊瑚短分隔线
	var rule := ColorRect.new()
	rule.color = Color(ThemeFactory.CORAL.r, ThemeFactory.CORAL.g, ThemeFactory.CORAL.b, 0.50)
	rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	rule.offset_left = -38
	rule.offset_right = 38
	rule.offset_top = 174
	rule.offset_bottom = 177
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.add_child(rule)

	var f_sub := FontVariation.new()
	f_sub.base_font = ThemeFactory.get_font(false)
	f_sub.spacing_glyph = 6
	var lbl_sub := Label.new()
	lbl_sub.text = "SEN TOWER  ·  日语攀登手账"
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_override("font", f_sub)
	lbl_sub.add_theme_font_size_override("font_size", 27)
	lbl_sub.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
	lbl_sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lbl_sub.offset_top = 200
	lbl_sub.offset_bottom = 250
	lbl_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.add_child(lbl_sub)

	# 下部留白：扁平柔珊瑚朱红圆角主按钮「开始攀登」
	var dock := VBoxContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 286
	dock.offset_right = -286
	dock.offset_top = -402 - bot_safe
	dock.offset_bottom = -146 - bot_safe
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation", 34)
	add_child(dock)

	_btn_start = Button.new()
	_btn_start.text = "开始攀登"
	_btn_start.custom_minimum_size = Vector2(0, 108)
	ThemeFactory.style_tactical_btn(_btn_start, "primary", 37, 28.0, 0.0, 24, 12)
	_btn_start.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
	)
	dock.add_child(_btn_start)

	var uid: String = SaveManager.get_current_unit_id()
	var u: Dictionary = DataManager.get_unit(uid)
	var t_short: String = "假名" if str(u.get("tier", "n5")).to_lower() == "kana" else str(u.get("tier", "n5")).to_upper()
	var cont_txt: String = "继续上次旅程 · %s 第 %02d 课" % [t_short, int(u.get("order", 1))]

	var cont_wrap := VBoxContainer.new()
	cont_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	cont_wrap.add_theme_constant_override("separation", 4)
	dock.add_child(cont_wrap)

	_btn_continue = Button.new()
	_btn_continue.flat = true
	_btn_continue.text = cont_txt
	_btn_continue.custom_minimum_size = Vector2(0, 44)
	_btn_continue.add_theme_font_override("font", ThemeFactory.get_font(false))
	_btn_continue.add_theme_font_size_override("font_size", 27)
	_btn_continue.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
	_btn_continue.add_theme_color_override("font_hover_color", ThemeFactory.INK_PRIMARY)
	_btn_continue.add_theme_color_override("font_pressed_color", ThemeFactory.CORAL)
	_btn_continue.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn_continue.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		if RoguelikeRun.active and not RoguelikeRun.run_finished:
			SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		else:
			SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
	)
	cont_wrap.add_child(_btn_continue)

	var ul := ColorRect.new()
	ul.custom_minimum_size = Vector2(332, 2)
	ul.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ul.color = Color(71.0 / 255.0, 85.0 / 255.0, 105.0 / 255.0, 0.28)
	ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont_wrap.add_child(ul)

	# 右上角克制纸片风更新提示角标（仅发现新版本或发生回滚时显现）
	_btn_update_badge = Button.new()
	_btn_update_badge.visible = false
	_btn_update_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_btn_update_badge.offset_left = -316
	_btn_update_badge.offset_right = -42
	_btn_update_badge.offset_top = 42 + top_safe
	_btn_update_badge.offset_bottom = 104 + top_safe
	ThemeFactory.style_tactical_btn(_btn_update_badge, "sage", 20, 999.0, 0.0, 18, 8)
	_btn_update_badge.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		HotUpdateModal.open(self)
	)
	add_child(_btn_update_badge)

	# 底部版本落款（适度提升对比度）
	_foot_lb = ThemeFactory.make_label("五十音 — JLPT N1  ·  离线精装版  ·  %s" % HotUpdateManager.get_version_display(), 21, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
	_foot_lb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_foot_lb.offset_top = -100 - bot_safe
	_foot_lb.offset_bottom = -60 - bot_safe
	_foot_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot_lb)

	ThemeFactory.make_paper_grain_overlay(self, 0.026)

	# 启动健康确认（3s 后清除 pending_boot.flag，防止崩溃回滚误触发）
	if DisplayServer.get_name() != "headless":
		HotUpdateManager.schedule_boot_healthy_mark(3.0)
	if not HotUpdateManager.check_finished.is_connected(_on_hotupdate_check_finished):
		HotUpdateManager.check_finished.connect(_on_hotupdate_check_finished)
	if not HotUpdateManager.state_changed.is_connected(_refresh_hotupdate_ui):
		HotUpdateManager.state_changed.connect(_refresh_hotupdate_ui)
	_refresh_hotupdate_ui()

	# 静默检查更新（非 headless 且无阻塞）
	if DisplayServer.get_name() != "headless":
		var check_timer := get_tree().create_timer(0.6)
		check_timer.timeout.connect(func() -> void:
			if is_inside_tree():
				HotUpdateManager.check_for_updates(true)
		)


func _exit_tree() -> void:
	if HotUpdateManager.check_finished.is_connected(_on_hotupdate_check_finished):
		HotUpdateManager.check_finished.disconnect(_on_hotupdate_check_finished)
	if HotUpdateManager.state_changed.is_connected(_refresh_hotupdate_ui):
		HotUpdateManager.state_changed.disconnect(_refresh_hotupdate_ui)


func _on_hotupdate_check_finished(res: Dictionary) -> void:
	_refresh_hotupdate_ui()
	if bool(res.get("ok", false)):
		var info: Dictionary = res.get("update_info", {})
		if bool(info.get("force", false)) and str(info.get("status", "")) == "apk_update":
			HotUpdateModal.open(self, "available")


func _refresh_hotupdate_ui() -> void:
	if _foot_lb != null:
		_foot_lb.text = "五十音 — JLPT N1  ·  离线精装版  ·  %s" % HotUpdateManager.get_version_display()
	if _btn_update_badge == null:
		return
	if HotUpdateManager.pending_reload_patch:
		_btn_update_badge.text = "● 补丁待生效"
		ThemeFactory.style_tactical_btn(_btn_update_badge, "sage", 20, 999.0, 0.0, 18, 8)
		_btn_update_badge.visible = true
	elif HotUpdateManager.has_update_available():
		var tv: String = str(HotUpdateManager.last_update_info.get("target_version", "新版"))
		_btn_update_badge.text = "● 可更新 %s" % tv
		ThemeFactory.style_tactical_btn(_btn_update_badge, "primary", 20, 999.0, 0.0, 18, 8)
		_btn_update_badge.visible = true
	elif HotUpdateManager.get_rollback_notice() != "":
		_btn_update_badge.text = "● 已自动回滚"
		ThemeFactory.style_tactical_btn(_btn_update_badge, "amber", 20, 999.0, 0.0, 18, 8)
		_btn_update_badge.visible = true
	else:
		_btn_update_badge.visible = false


func show_update_badge_for_preview(label_txt: String) -> void:
	if _btn_update_badge != null:
		_btn_update_badge.text = label_txt
		ThemeFactory.style_tactical_btn(_btn_update_badge, "primary", 20, 999.0, 0.0, 18, 8)
		_btn_update_badge.visible = true


func _process(delta: float) -> void:
	_anim_t += delta
	if _title_box != null:
		var target_y: float = _title_base_y + sin(_anim_t * 1.4) * 3.5
		if absf(_title_box.position.y - target_y) > 0.15:
			_title_box.position.y = target_y


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode in [KEY_1, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if _btn_start != null:
			_btn_start.emit_signal("pressed")
	elif ke.keycode == KEY_2 and _btn_continue != null:
		_btn_continue.emit_signal("pressed")
