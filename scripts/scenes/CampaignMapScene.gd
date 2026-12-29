extends Control

## V9.0 清新现代手绘 / 矢量纸片风主大厅 + 课程目录抽屉 + 跳级定级弹窗
## 严格复刻已过审样板图 02（91 分全场最高完成度）。

const TIER_ORDER: Array[String] = ["kana", "n5", "n4", "n3", "n2", "n1"]
const UnitPreviewModalScript = preload("res://scripts/ui/UnitPreviewModal.gd")
const FlashcardModalScript = preload("res://scripts/ui/FlashcardModal.gd")

var _anim_t: float = 0.0
var _top_bar_refs: Dictionary = {}
var _hero_view: Control = null
var _hero_base_y: float = 0.0
var _sakura_particles: CPUParticles2D = null
var _tier_chip_lb: Label = null
var _star_box: HBoxContainer = null
var _lesson_title_lb: Label = null
var _meta_lb: Label = null
var _prog_bar: ProgressBar = null
var _prog_pct_lb: Label = null
var _drawer_root: Control = null
var _drawer_tier: String = "n5"
var _drawer_chapter_idx: int = 0
var _skip_modal_root: Control = null
var _review_due_badge_panel: PanelContainer = null
var _review_due_badge_lb: Label = null
var _review_streak_lb: Label = null
var _goal_new_lb: Label = null
var _goal_new_bar: ProgressBar = null
var _goal_rev_lb: Label = null
var _goal_rev_bar: ProgressBar = null
var _flashcard_btn: Button = null
var _nemesis_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("title_map")

	_drawer_tier = SaveManager.get_current_tier()
	_drawer_chapter_idx = int(DataManager.get_unit(SaveManager.get_current_unit_id()).get("chapter_idx", 0))

	_build_background()
	_build_hero_stage()
	_top_bar_refs = MobileShell.build_top_hero_bar(self, true, true)
	_build_review_card()
	_build_lesson_card()
	MobileShell.build_bottom_nav(self, "campaign")

	_drawer_root = Control.new()
	_drawer_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_root.visible = false
	_drawer_root.z_index = 45
	add_child(_drawer_root)

	_skip_modal_root = Control.new()
	_skip_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip_modal_root.visible = false
	_skip_modal_root.z_index = 55
	add_child(_skip_modal_root)

	ThemeFactory.make_paper_grain_overlay(self, 0.025)
	_refresh_hero_showcase()
	_refresh_review_card()
	_refresh_lesson_card()


func _process(delta: float) -> void:
	var covered: bool = (_drawer_root != null and _drawer_root.visible) or (_skip_modal_root != null and _skip_modal_root.visible) or (get_node_or_null("_UnitPreviewModal") != null) or (get_node_or_null("_FlashcardModal") != null) or (get_node_or_null("_DailyGoalsModal") != null)
	if _sakura_particles != null:
		var want_emit: bool = not covered
		if _sakura_particles.emitting != want_emit:
			_sakura_particles.emitting = want_emit
	if covered:
		return
	_anim_t += delta
	if _hero_view != null:
		var target_y: float = _hero_base_y + sin(_anim_t * 1.6) * 3.0
		if absf(_hero_view.position.y - target_y) > 0.15:
			_hero_view.position.y = target_y


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_ESCAPE:
		if _skip_modal_root != null and _skip_modal_root.visible:
			close_skip_exam_modal()
		elif _drawer_root != null and _drawer_root.visible:
			close_tower_drawer()


func _build_background() -> void:
	var base := ColorRect.new()
	base.color = ThemeFactory.PAPER_IVORY
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)

	var bg := TextureRect.new()
	bg.texture = ThemeFactory.load_art("res://assets/v9/bg_hub_paper.png")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(bg)

	var bot_grad := ThemeFactory.make_gradient_rect(Color(0.965, 0.949, 0.918, 0.0), Color(0.965, 0.949, 0.918, 0.72), false)
	bot_grad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_grad.offset_top = -640
	add_child(bot_grad)

	_sakura_particles = MobileShell.make_soft_sakura_particles(8, 1080.0)
	add_child(_sakura_particles)


func _build_hero_stage() -> void:
	var foot_pos := Vector2(540.0, 1178.0)
	add_child(ThemeFactory.make_contact_shadow(foot_pos + Vector2(-4, 2), Vector2(78, 12), Color(0.24, 0.34, 0.36, 0.17)))

	var hero_box := 424.0
	_hero_base_y = foot_pos.y - hero_box * 0.94
	_hero_view = ThemeFactory.make_sprite_view(
		ThemeFactory.load_art(ThemeFactory.get_hero_sprite_path()),
		Rect2(foot_pos.x - hero_box * 0.5, _hero_base_y, hero_box, hero_box)
	)
	add_child(_hero_view)

	var tap_hero := Button.new()
	tap_hero.flat = true
	tap_hero.position = Vector2(340, 740)
	tap_hero.size = Vector2(400, 440)
	tap_hero.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tap_hero.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		SceneTransition.go_to("res://scenes/HeroGearScene.tscn")
	)
	add_child(tap_hero)


func _refresh_hero_showcase() -> void:
	if _hero_view != null:
		ThemeFactory.set_sprite_view_tex(_hero_view, ThemeFactory.load_art(ThemeFactory.get_hero_sprite_path()))


func _build_review_card() -> void:
	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var card := ThemeFactory.make_paper_card(24, 20, 26, Color(1.0, 0.996, 0.988, 0.94), ThemeFactory.CARD_BORDER, 14)
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	card.offset_left = 54
	card.offset_right = -54
	card.offset_top = 158 + top_safe
	card.offset_bottom = 398 + top_safe
	add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	# Row 1: Title + due badge + streak + goals button
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 10)
	v.add_child(r1)

	r1.add_child(ThemeFactory.make_label("今日待复习", 26, ThemeFactory.INK_PRIMARY, true))

	_review_due_badge_panel = PanelContainer.new()
	_review_due_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_review_due_badge_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.SAGE_SOFT, Color.TRANSPARENT, 999, 14, 5, 0))
	_review_due_badge_lb = ThemeFactory.make_label("已清零", 18, ThemeFactory.SAGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_review_due_badge_panel.add_child(_review_due_badge_lb)
	r1.add_child(_review_due_badge_panel)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(sp)

	var streak_p := PanelContainer.new()
	streak_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.AMBER_SOFT, Color.TRANSPARENT, 999, 14, 5, 0))
	var sth := HBoxContainer.new()
	sth.add_theme_constant_override("separation", 5)
	sth.add_child(LineIcon.create("star", Vector2(18, 18), ThemeFactory.AMBER, 2.4, true))
	_review_streak_lb = ThemeFactory.make_label("连续 0 天", 18, ThemeFactory.INK_PRIMARY, true)
	sth.add_child(_review_streak_lb)
	streak_p.add_child(sth)
	r1.add_child(streak_p)

	var goal_b := Button.new()
	goal_b.text = "目标"
	goal_b.custom_minimum_size = Vector2(78, 44)
	goal_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_tactical_btn(goal_b, "secondary", 18, 999.0, 0.0, 10, 4)
	goal_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_goals_modal()
	)
	r1.add_child(goal_b)

	# Row 2: Dual daily goal bars (new + review)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 18)
	v.add_child(r2)

	var new_v := VBoxContainer.new()
	new_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_v.add_theme_constant_override("separation", 5)
	_goal_new_lb = ThemeFactory.make_label("新学 0 / 15", 18, ThemeFactory.INK_SECONDARY, true)
	new_v.add_child(_goal_new_lb)
	_goal_new_bar = ProgressBar.new()
	_goal_new_bar.custom_minimum_size = Vector2(0, 10)
	_goal_new_bar.show_percentage = false
	_goal_new_bar.add_theme_stylebox_override("background", ThemeFactory.make_flat_badge(Color("#ECE6DA"), Color.TRANSPARENT, 5, 0, 0, 0))
	_goal_new_bar.add_theme_stylebox_override("fill", ThemeFactory.make_flat_badge(ThemeFactory.SAGE, Color.TRANSPARENT, 5, 0, 0, 0))
	new_v.add_child(_goal_new_bar)
	r2.add_child(new_v)

	var rev_v := VBoxContainer.new()
	rev_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rev_v.add_theme_constant_override("separation", 5)
	_goal_rev_lb = ThemeFactory.make_label("复习 0 / 30", 18, ThemeFactory.INK_SECONDARY, true)
	rev_v.add_child(_goal_rev_lb)
	_goal_rev_bar = ProgressBar.new()
	_goal_rev_bar.custom_minimum_size = Vector2(0, 10)
	_goal_rev_bar.show_percentage = false
	_goal_rev_bar.add_theme_stylebox_override("background", ThemeFactory.make_flat_badge(Color("#ECE6DA"), Color.TRANSPARENT, 5, 0, 0, 0))
	_goal_rev_bar.add_theme_stylebox_override("fill", ThemeFactory.make_flat_badge(ThemeFactory.DUSK_BLUE, Color.TRANSPARENT, 5, 0, 0, 0))
	rev_v.add_child(_goal_rev_bar)
	r2.add_child(rev_v)

	# Row 3: Dual active review buttons
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 14)
	v.add_child(r3)

	_flashcard_btn = Button.new()
	_flashcard_btn.text = "极速闪卡"
	_flashcard_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flashcard_btn.custom_minimum_size = Vector2(0, 68)
	ThemeFactory.style_tactical_btn(_flashcard_btn, "sage", 22, 20.0, 0.0, 12, 8)
	_flashcard_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_flashcard_modal()
	)
	r3.add_child(_flashcard_btn)

	_nemesis_btn = Button.new()
	_nemesis_btn.text = "宿敌清算"
	_nemesis_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nemesis_btn.custom_minimum_size = Vector2(0, 68)
	ThemeFactory.style_tactical_btn(_nemesis_btn, "dusk", 22, 20.0, 0.0, 12, 8)
	_nemesis_btn.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		start_nemesis_liquidation()
	)
	r3.add_child(_nemesis_btn)


func _refresh_review_card() -> void:
	if _review_due_badge_lb == null:
		return
	var due_sum: Dictionary = SaveManager.get_due_review_summary()
	var due_total: int = int(due_sum["total"])
	var nem_total: int = int(due_sum["nemesis_count"])
	var prog: Dictionary = SaveManager.get_today_learning_progress()

	if due_total > 0:
		_review_due_badge_lb.text = "%d 项到期" % due_total
		_review_due_badge_lb.add_theme_color_override("font_color", ThemeFactory.CORAL)
		_review_due_badge_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.CORAL_SOFT, Color.TRANSPARENT, 999, 14, 5, 0))
	else:
		_review_due_badge_lb.text = "今日已清零"
		_review_due_badge_lb.add_theme_color_override("font_color", ThemeFactory.SAGE)
		_review_due_badge_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.SAGE_SOFT, Color.TRANSPARENT, 999, 14, 5, 0))

	_review_streak_lb.text = "连续 %d 天" % int(prog["streak"])
	_goal_new_lb.text = "新学 %d / %d" % [int(prog["new"]), int(prog["new_goal"])]
	_goal_new_bar.max_value = float(maxi(1, int(prog["new_goal"])))
	_goal_new_bar.value = float(mini(int(prog["new"]), int(prog["new_goal"])))
	_goal_rev_lb.text = "复习 %d / %d" % [int(prog["review"]), int(prog["review_goal"])]
	_goal_rev_bar.max_value = float(maxi(1, int(prog["review_goal"])))
	_goal_rev_bar.value = float(mini(int(prog["review"]), int(prog["review_goal"])))

	_flashcard_btn.text = ("极速闪卡（%d）" % due_total) if due_total > 0 else "极速闪卡 · 已清零"
	ThemeFactory.style_tactical_btn(_flashcard_btn, "sage" if due_total > 0 else "secondary", 21, 20.0, 0.0, 12, 8)
	_nemesis_btn.text = ("宿敌清算（%d）" % nem_total) if nem_total > 0 else "宿敌清算"
	ThemeFactory.style_tactical_btn(_nemesis_btn, "dusk", 21, 20.0, 0.0, 12, 8)


func open_flashcard_modal(include_nemesis_if_empty: bool = false) -> Control:
	return FlashcardModalScript.show_modal(self, func() -> void:
		_refresh_review_card()
		_refresh_lesson_card()
	, func() -> void:
		start_nemesis_liquidation()
	, FlashcardModalScript.DEFAULT_SESSION_LIMIT, include_nemesis_if_empty)


func open_goals_modal() -> Control:
	return FlashcardModalScript.open_goals_modal(self, func() -> void:
		_refresh_review_card()
	)


func start_nemesis_liquidation() -> void:
	RoguelikeRun.start_nemesis_liquidation()
	SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")


func _build_lesson_card() -> void:
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var card := ThemeFactory.make_paper_card(44, 38, 34, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 26)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_left = 54
	card.offset_right = -54
	card.offset_top = -690 - bot_safe
	card.offset_bottom = -222 - bot_safe
	add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	card.add_child(v)

	# 顶行：段位标签 + 哑光琥珀砂三星
	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 12)
	v.add_child(top_r)

	var tag_p := PanelContainer.new()
	tag_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.SAGE_SOFT, Color(0, 0, 0, 0), 999, 20, 8, 0))
	_tier_chip_lb = ThemeFactory.make_label("N5 · 初心域", 22, ThemeFactory.SAGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	tag_p.add_child(_tier_chip_lb)
	top_r.add_child(tag_p)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(sp)

	_star_box = HBoxContainer.new()
	_star_box.add_theme_constant_override("separation", 10)
	_star_box.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_child(_star_box)

	# 主标题与元信息
	var title_v := VBoxContainer.new()
	title_v.add_theme_constant_override("separation", 10)
	v.add_child(title_v)

	_lesson_title_lb = ThemeFactory.make_label("第 01 课 · 日常问候与动词", 42, ThemeFactory.INK_PRIMARY, true)
	_lesson_title_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_v.add_child(_lesson_title_lb)

	_meta_lb = ThemeFactory.make_label("24 词  ·  4 语法  ·  离线语音 24/24", 24, ThemeFactory.INK_SECONDARY, false)
	title_v.add_child(_meta_lb)

	# 鼠尾草青极细进度条
	var pr_row := HBoxContainer.new()
	pr_row.add_theme_constant_override("separation", 16)
	v.add_child(pr_row)

	_prog_bar = ProgressBar.new()
	_prog_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prog_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prog_bar.custom_minimum_size = Vector2(0, 14)
	_prog_bar.max_value = 100.0
	_prog_bar.value = 0.0
	_prog_bar.show_percentage = false
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color("#ECE6DA")
	pbg.set_corner_radius_all(7)
	_prog_bar.add_theme_stylebox_override("background", pbg)
	var pfl := StyleBoxFlat.new()
	pfl.bg_color = ThemeFactory.SAGE
	pfl.set_corner_radius_all(7)
	_prog_bar.add_theme_stylebox_override("fill", pfl)
	pr_row.add_child(_prog_bar)

	_prog_pct_lb = ThemeFactory.make_label("0%", 23, ThemeFactory.SAGE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_prog_pct_lb.custom_minimum_size = Vector2(68, 0)
	pr_row.add_child(_prog_pct_lb)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color("#EFEAE0")
	v.add_child(div)

	# 底部均衡三元操作行：[课前速览] [切换课程 ▾] [开始本课]
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 14)
	v.add_child(act_row)

	var preview_b := Button.new()
	preview_b.text = "快速一览"
	preview_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_b.size_flags_stretch_ratio = 1.0
	preview_b.custom_minimum_size = Vector2(0, 88)
	ThemeFactory.style_tactical_btn(preview_b, "secondary", 24, 24.0, 0.0, 12, 10)
	preview_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_unit_preview(SaveManager.get_current_unit_id())
	)
	act_row.add_child(preview_b)

	var lesson := Button.new()
	lesson.text = "先学再战"
	lesson.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeFactory.style_tactical_btn(lesson, "primary", 26, 24.0, 0.0, 10, 10)
	lesson.pressed.connect(func() -> void:
		open_unit_preview(SaveManager.get_current_unit_id()).call("study")
	)
	act_row.add_child(lesson)
	act_row.move_child(lesson, 0)

	var switch_b := Button.new()
	switch_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	switch_b.size_flags_stretch_ratio = 1.0
	switch_b.custom_minimum_size = Vector2(0, 88)
	switch_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sw_sb := ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER_SOFT, 24, 12, 10, 2, 0, 0.0)
	var sw_sb_h := ThemeFactory.make_paper_card_style(Color("#E9E2D4"), ThemeFactory.CARD_BORDER, 24, 12, 10, 2, 0, 0.0)
	switch_b.add_theme_stylebox_override("normal", sw_sb)
	switch_b.add_theme_stylebox_override("hover", sw_sb_h)
	switch_b.add_theme_stylebox_override("pressed", sw_sb_h)
	switch_b.add_theme_stylebox_override("focus", sw_sb)
	ThemeFactory.add_press_feedback(switch_b)
	var swh := HBoxContainer.new()
	swh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	swh.alignment = BoxContainer.ALIGNMENT_CENTER
	swh.add_theme_constant_override("separation", 6)
	swh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var swl := ThemeFactory.make_label("切换课程", 24, ThemeFactory.INK_PRIMARY, false)
	swl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swh.add_child(swl)
	swh.add_child(LineIcon.create("chevron_down", Vector2(22, 22), ThemeFactory.INK_SECONDARY, 2.8, false))
	switch_b.add_child(swh)
	switch_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_tower_drawer()
	)
	act_row.add_child(switch_b)

	var go_b := Button.new()
	go_b.text = "直接战斗"
	go_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_b.size_flags_stretch_ratio = 1.28
	go_b.custom_minimum_size = Vector2(0, 88)
	ThemeFactory.style_tactical_btn(go_b, "secondary", 25, 24.0, 0.0, 16, 10)
	go_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		RoguelikeRun.start_unit_run(SaveManager.get_current_unit_id())
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	act_row.add_child(go_b)


func _refresh_lesson_card() -> void:
	var uid: String = SaveManager.get_current_unit_id()
	var u: Dictionary = DataManager.get_unit(uid)
	if u.is_empty():
		return
	var tid: String = str(u.get("tier", "n5")).to_lower()
	var t_info: Dictionary = DataManager.get_tier(tid)
	var t_short: String = "假名" if tid == "kana" else tid.to_upper()
	var domain_name: String = str(t_info.get("domain", ""))
	if domain_name == "":
		match tid:
			"kana": domain_name = "启程域"
			"n5": domain_name = "初心域"
			"n4": domain_name = "樱风域"
			"n3": domain_name = "行云域"
			"n2": domain_name = "墨林域"
			_: domain_name = "紫宸域"
	if _tier_chip_lb != null:
		_tier_chip_lb.text = "%s · %s" % [t_short, domain_name]

	if _star_box != null:
		for ch in _star_box.get_children():
			ch.queue_free()
		var stars: int = SaveManager.get_unit_stars(uid)
		for i in range(3):
			var on: bool = (i < stars)
			_star_box.add_child(LineIcon.create("star", Vector2(34, 34), ThemeFactory.AMBER if on else Color("#CBD5E1"), 2.8, on))

	if _lesson_title_lb != null:
		_lesson_title_lb.text = "第 %02d 课 · %s" % [int(u.get("order", 1)), str(u.get("short_title", u.get("title", "")))]

	var cov: Dictionary = UnitPreviewModalScript.get_audio_coverage_for_unit(u)
	var v_cnt: int = (u.get("vocab_ids", []) as Array).size()
	var g_cnt: int = (u.get("grammar_ids", []) as Array).size()
	if _meta_lb != null:
		if g_cnt > 0:
			_meta_lb.text = "%d 词  ·  %d 语法  ·  离线语音 %d/%d" % [v_cnt, g_cnt, int(cov["audio_covered"]), int(cov["audio_total"])]
		else:
			_meta_lb.text = "%d 项发音  ·  假名基础  ·  离线语音 %d/%d" % [v_cnt, int(cov["audio_covered"]), int(cov["audio_total"])]

	var tsum: Dictionary = SaveManager.get_tier_summary(tid)
	var pct := int(round(100.0 * float(tsum.get("cleared_units", 0)) / float(maxi(1, int(tsum.get("total_units", 1))))))
	if _prog_bar != null:
		_prog_bar.value = float(pct)
	if _prog_pct_lb != null:
		_prog_pct_lb.text = "%d%%" % pct


func open_unit_preview(unit_id: String, initial_tab: int = 0) -> Control:
	var m: Control = UnitPreviewModalScript.show_modal(self, unit_id, func() -> void:
		_refresh_lesson_card()
	)
	if initial_tab != 0:
		m.call("switch_tab", initial_tab)
	return m


func open_tower_drawer() -> void:
	_drawer_tier = SaveManager.get_current_tier()
	var cur_u: Dictionary = DataManager.get_unit(SaveManager.get_current_unit_id())
	_drawer_chapter_idx = int(cur_u.get("chapter_idx", 0)) if str(cur_u.get("tier", "")) == _drawer_tier else 0
	open_curriculum_drawer(_drawer_tier, _drawer_chapter_idx)


func open_curriculum_drawer(tier_id: String, chapter_idx: int = 0) -> void:
	if _drawer_root == null:
		return
	_drawer_tier = tier_id.to_lower() if tier_id.to_lower() in TIER_ORDER else "n5"
	var tier: Dictionary = DataManager.get_tier(_drawer_tier)
	var chapters: Array = tier.get("chapters", [])
	_drawer_chapter_idx = clampi(chapter_idx, 0, maxi(0, chapters.size() - 1))

	for ch in _drawer_root.get_children():
		ch.queue_free()
	_drawer_root.visible = true
	if _top_bar_refs.has("bar") and _top_bar_refs["bar"] != null:
		(_top_bar_refs["bar"] as Control).visible = false

	ThemeFactory.make_tactical_backdrop(_drawer_root, Color.TRANSPARENT, Color.TRANSPARENT, 1.0)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = 42
	root_v.offset_right = -42
	root_v.offset_top = 46 + top_safe
	root_v.offset_bottom = -42 - bot_safe
	root_v.add_theme_constant_override("separation", 20)
	_drawer_root.add_child(root_v)

	# 顶部标题与返回
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var hdr := ThemeFactory.make_section_header("课程目录", "", ThemeFactory.CORAL)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hdr)
	var close_b := Button.new()
	close_b.text = "返回"
	close_b.custom_minimum_size = Vector2(126, 60)
	ThemeFactory.style_tactical_btn(close_b, "secondary", 22, 20.0, 0.0, 14, 6)
	close_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		close_tower_drawer()
	)
	head.add_child(close_b)
	root_v.add_child(head)

	# 6 段位纸质胶囊 Tab + 右侧复仇快捷
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_v.add_child(tab_row)

	var tab_labels: Dictionary = {"kana": "假名", "n5": "N5", "n4": "N4", "n3": "N3", "n2": "N2", "n1": "N1"}
	for tid in TIER_ORDER:
		var is_sel: bool = (tid == _drawer_tier)
		var unlocked: bool = SaveManager.is_tier_unlocked(tid)
		var tb := Button.new()
		tb.text = str(tab_labels[tid]) if unlocked else ""
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 64)
		ThemeFactory.style_tactical_btn(tb, "primary" if is_sel else "secondary", 22, 999.0, 0.0, 8, 4)
		if not unlocked:
			var th := HBoxContainer.new()
			th.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			th.alignment = BoxContainer.ALIGNMENT_CENTER
			th.add_theme_constant_override("separation", 5)
			th.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tc: Color = Color("#FFFFFF") if is_sel else ThemeFactory.INK_SECONDARY
			var tl := ThemeFactory.make_label(str(tab_labels[tid]), 21, tc, true)
			tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			th.add_child(tl)
			th.add_child(LineIcon.create("lock", Vector2(16, 16), tc, 2.2, true))
			tb.add_child(th)
		var cap_tid: String = tid
		tb.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			open_curriculum_drawer(cap_tid, 0)
		)
		tab_row.add_child(tb)

	var rev_b := Button.new()
	rev_b.text = "复仇"
	rev_b.custom_minimum_size = Vector2(102, 64)
	ThemeFactory.style_tactical_btn(rev_b, "sage", 21, 999.0, 0.0, 10, 4)
	rev_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		close_tower_drawer()
		RoguelikeRun.start_new_run("tower_revenge")
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	tab_row.add_child(rev_b)

	# 纯白特种纸段位进度横卡
	var tsum: Dictionary = SaveManager.get_tier_summary(_drawer_tier)
	var tier_unlocked: bool = bool(tsum.get("unlocked", false))
	var tier_promoted: bool = bool(tsum.get("promoted", false))
	var exam_ok: bool = bool(tsum.get("exam_unlocked", false))

	var prog_card := ThemeFactory.make_paper_card(28, 22, 30, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 18)
	root_v.add_child(prog_card)

	var pr_row := HBoxContainer.new()
	pr_row.add_theme_constant_override("separation", 18)
	prog_card.add_child(pr_row)

	var pr_info := VBoxContainer.new()
	pr_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pr_info.add_theme_constant_override("separation", 10)
	pr_row.add_child(pr_info)

	var badge_s: String = "  ·  已结业" if tier_promoted else ("  ·  已跳级" if bool(tsum.get("skipped", false)) else ("  ·  未解锁" if not tier_unlocked else ""))
	pr_info.add_child(ThemeFactory.make_label("%s%s" % [str(tsum["title"]), badge_s], 28, ThemeFactory.INK_PRIMARY, true))

	var stat_txt: String = "已通 %d/%d 课  ·  掌握 %d/%d 词  ·  %d/%d ★" % [
		int(tsum["cleared_units"]), int(tsum["total_units"]),
		int(tsum["mastered_words"]), int(tsum["total_words"]),
		int(tsum["stars"]), int(tsum["max_stars"]),
	]
	pr_info.add_child(ThemeFactory.make_label(stat_txt, 20, ThemeFactory.INK_SECONDARY, false))

	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(0, 10)
	pb.max_value = float(maxi(1, int(tsum["total_units"])))
	pb.value = float(int(tsum["cleared_units"]))
	pb.show_percentage = false
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color("#ECE6DA")
	pb_bg.set_corner_radius_all(5)
	pb.add_theme_stylebox_override("background", pb_bg)
	var pb_f := StyleBoxFlat.new()
	pb_f.bg_color = ThemeFactory.SAGE
	pb_f.set_corner_radius_all(5)
	pb.add_theme_stylebox_override("fill", pb_f)
	pr_info.add_child(pb)

	var act_b := Button.new()
	act_b.custom_minimum_size = Vector2(216, 72)
	act_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not tier_unlocked:
		act_b.text = ""
		ThemeFactory.style_tactical_btn(act_b, "dusk", 22, 999.0, 0.0, 14, 8)
		var ah := HBoxContainer.new()
		ah.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ah.alignment = BoxContainer.ALIGNMENT_CENTER
		ah.add_theme_constant_override("separation", 8)
		ah.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ah.add_child(LineIcon.create("bolt", Vector2(22, 22), Color("#FFFFFF"), 2.4, true))
		var al := ThemeFactory.make_label("跳级考核", 22, Color("#FFFFFF"), true)
		al.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ah.add_child(al)
		act_b.add_child(ah)
		var cap_skip: String = _drawer_tier
		act_b.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			open_skip_exam_modal(cap_skip)
		)
	elif tier_promoted:
		act_b.text = "重温大考"
		ThemeFactory.style_tactical_btn(act_b, "secondary", 21, 999.0, 0.0, 14, 8)
		var cap_pt: String = _drawer_tier
		act_b.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			close_tower_drawer()
			RoguelikeRun.start_promotion_exam(cap_pt)
			SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		)
	elif exam_ok:
		act_b.text = "结业大考"
		ThemeFactory.style_tactical_btn(act_b, "primary", 22, 999.0, 0.0, 14, 8)
		var cap_pt2: String = _drawer_tier
		act_b.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			close_tower_drawer()
			RoguelikeRun.start_promotion_exam(cap_pt2)
			SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		)
	else:
		act_b.text = "结业大考 (需%d课)" % int(tsum["exam_need_units"])
		act_b.disabled = true
		ThemeFactory.style_tactical_btn(act_b, "disabled", 19, 999.0, 0.0, 12, 8)
	pr_row.add_child(act_b)

	# 卷轴翻页栏
	var cur_ch: Dictionary = chapters[_drawer_chapter_idx] if not chapters.is_empty() else {}
	var ch_units: Array = cur_ch.get("units", [])
	var first_ord: int = int((ch_units[0] as Dictionary).get("order", 1)) if not ch_units.is_empty() else 1
	var last_ord: int = int((ch_units[ch_units.size() - 1] as Dictionary).get("order", 1)) if not ch_units.is_empty() else 1

	var pager_card := ThemeFactory.make_paper_card(16, 12, 22, ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER_SOFT, 0)
	root_v.add_child(pager_card)
	var pager := HBoxContainer.new()
	pager.add_theme_constant_override("separation", 12)
	pager_card.add_child(pager)

	var prev_ch_b := Button.new()
	prev_ch_b.text = "‹"
	prev_ch_b.custom_minimum_size = Vector2(72, 54)
	prev_ch_b.disabled = (_drawer_chapter_idx <= 0)
	ThemeFactory.style_tactical_btn(prev_ch_b, "secondary" if _drawer_chapter_idx > 0 else "disabled", 28, 16.0, 0.0, 4, 2)
	prev_ch_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_curriculum_drawer(_drawer_tier, _drawer_chapter_idx - 1)
	)
	pager.add_child(prev_ch_b)

	var ch_title_lb := ThemeFactory.make_label("%s（第 %02d–%02d 课）" % [str(cur_ch.get("title", "卷一")), first_ord, last_ord], 24, ThemeFactory.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	ch_title_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager.add_child(ch_title_lb)

	var next_ch_b := Button.new()
	next_ch_b.text = "›"
	next_ch_b.custom_minimum_size = Vector2(72, 54)
	next_ch_b.disabled = (_drawer_chapter_idx + 1 >= chapters.size())
	ThemeFactory.style_tactical_btn(next_ch_b, "secondary" if _drawer_chapter_idx + 1 < chapters.size() else "disabled", 28, 16.0, 0.0, 4, 2)
	next_ch_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		open_curriculum_drawer(_drawer_tier, _drawer_chapter_idx + 1)
	)
	pager.add_child(next_ch_b)

	# 课程卡片列表（每屏 5-6 张紧凑饱满纯白特种纸卡 + 精选词预览；外包 ScrollContainer 兼顾小屏竖向滑动）
	var cards_scroll := ScrollContainer.new()
	cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(cards_scroll)
	root_v.add_child(cards_scroll)

	var cards_v := VBoxContainer.new()
	cards_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_v.add_theme_constant_override("separation", 14)
	cards_scroll.add_child(cards_v)

	var cur_uid: String = SaveManager.get_current_unit_id()
	for raw_u in ch_units:
		var u: Dictionary = raw_u
		var uid: String = str(u.get("id", ""))
		var u_unlocked: bool = SaveManager.is_unit_unlocked(uid)
		var u_stars: int = SaveManager.get_unit_stars(uid)
		var is_cur: bool = (uid == cur_uid)
		var is_mile: bool = bool(u.get("is_milestone", false))
		var v_ids_u: Array = u.get("vocab_ids", [])
		var v_cnt: int = v_ids_u.size()
		var g_cnt: int = (u.get("grammar_ids", []) as Array).size()

		var sample_words: Array[String] = []
		for sw_i in range(mini(3, v_ids_u.size())):
			var ve: Dictionary = DataManager.get_vocab_by_id(str(v_ids_u[sw_i]))
			if not ve.is_empty():
				sample_words.append(str(ve.get("surface", ve.get("word", ""))))

		var card_b := Button.new()
		card_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_b.custom_minimum_size = Vector2(0, 128)
		var c_bg: Color = ThemeFactory.CARD_WHITE if u_unlocked else Color("#F1ECE2")
		var c_bd: Color = ThemeFactory.CORAL if is_cur else (ThemeFactory.CARD_BORDER if u_unlocked else ThemeFactory.CARD_BORDER_SOFT)
		var sb_n := ThemeFactory.make_paper_card_style(c_bg, c_bd, 28, 0, 0, 3 if is_cur else 2, 14 if u_unlocked else 0, 5.0)
		var sb_h := ThemeFactory.make_paper_card_style(Color("#FCF9F3") if u_unlocked else c_bg, ThemeFactory.CORAL if u_unlocked else c_bd, 28, 0, 0, 2, 16 if u_unlocked else 0, 6.0)
		card_b.add_theme_stylebox_override("normal", sb_n)
		card_b.add_theme_stylebox_override("hover", sb_h)
		card_b.add_theme_stylebox_override("pressed", sb_h)
		card_b.add_theme_stylebox_override("focus", sb_n)
		ThemeFactory.add_press_feedback(card_b)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 28
		row.offset_right = -28
		row.offset_top = 14
		row.offset_bottom = -14
		row.add_theme_constant_override("separation", 20)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_b.add_child(row)

		var ord_pill := PanelContainer.new()
		ord_pill.custom_minimum_size = Vector2(92, 92)
		ord_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ord_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var op_bg: Color = ThemeFactory.CORAL_SOFT if is_cur else (ThemeFactory.SAGE_SOFT if u_unlocked else Color("#E5DFD3"))
		ord_pill.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(op_bg, Color(0, 0, 0, 0), 22, 0, 0, 0, 0, 0.0))
		var ord_v := VBoxContainer.new()
		ord_v.alignment = BoxContainer.ALIGNMENT_CENTER
		ord_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ord_col: Color = ThemeFactory.CORAL if is_cur else (ThemeFactory.SAGE if u_unlocked else ThemeFactory.INK_MUTED)
		ord_v.add_child(ThemeFactory.make_label("%02d" % int(u.get("order", 1)), 38, ord_col, true, HORIZONTAL_ALIGNMENT_CENTER))
		ord_v.add_child(ThemeFactory.make_label("小考" if is_mile else "课节", 15, ord_col, true, HORIZONTAL_ALIGNMENT_CENTER))
		ord_pill.add_child(ord_v)
		row.add_child(ord_pill)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.alignment = BoxContainer.ALIGNMENT_CENTER
		info_v.add_theme_constant_override("separation", 6)
		info_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_v.add_child(ThemeFactory.make_label(str(u.get("short_title", u.get("title", ""))), 29, ThemeFactory.INK_PRIMARY if u_unlocked else ThemeFactory.INK_SECONDARY, true))
		var meta_txt: String = ("%d 词  ·  %d 语法" % [v_cnt, g_cnt]) if g_cnt > 0 else ("%d 项发音  ·  假名基础" % v_cnt)
		if not sample_words.is_empty():
			meta_txt += "  ·  " + " / ".join(PackedStringArray(sample_words))
		info_v.add_child(ThemeFactory.make_label(meta_txt, 20, ThemeFactory.INK_SECONDARY, false))
		row.add_child(info_v)

		var right_v := VBoxContainer.new()
		right_v.alignment = BoxContainer.ALIGNMENT_CENTER
		right_v.add_theme_constant_override("separation", 8)
		right_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not u_unlocked:
			var lock_row := HBoxContainer.new()
			lock_row.alignment = BoxContainer.ALIGNMENT_END
			lock_row.add_theme_constant_override("separation", 6)
			lock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock_row.add_child(LineIcon.create("lock", Vector2(18, 18), ThemeFactory.INK_MUTED, 2.2, true))
			lock_row.add_child(ThemeFactory.make_label("未解锁", 20, ThemeFactory.INK_MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT))
			right_v.add_child(lock_row)
		else:
			var star_h := HBoxContainer.new()
			star_h.alignment = BoxContainer.ALIGNMENT_END
			star_h.add_theme_constant_override("separation", 4)
			star_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for si in range(3):
				var on := si < u_stars
				star_h.add_child(LineIcon.create("star", Vector2(26, 26), ThemeFactory.AMBER if on else Color("#CBD5E1"), 2.4, on))
			right_v.add_child(star_h)
			right_v.add_child(ThemeFactory.make_label("当前课节" if is_cur else "快速一览", 18, ThemeFactory.CORAL if is_cur else ThemeFactory.INK_SECONDARY, is_cur, HORIZONTAL_ALIGNMENT_RIGHT))
		row.add_child(right_v)

		if u_unlocked:
			var cap_uid: String = uid
			card_b.pressed.connect(func() -> void:
				SynthAudio.play_tap()
				open_unit_preview(cap_uid)
			)
		else:
			var cap_need_skip: bool = not tier_unlocked
			var cap_t_skip: String = _drawer_tier
			card_b.pressed.connect(func() -> void:
				SynthAudio.play_tap()
				if cap_need_skip:
					open_skip_exam_modal(cap_t_skip)
			)
		cards_v.add_child(card_b)

	var foot_lb := ThemeFactory.make_label("第 %d / %d 卷  ·  通关上一课解锁下一课，达标 70%% 可挑战结业大考" % [_drawer_chapter_idx + 1, maxi(1, chapters.size())], 18, ThemeFactory.INK_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	root_v.add_child(foot_lb)


func close_tower_drawer() -> void:
	if _drawer_root != null:
		_drawer_root.visible = false
		for ch in _drawer_root.get_children():
			ch.queue_free()
	if _top_bar_refs.has("bar") and _top_bar_refs["bar"] != null:
		(_top_bar_refs["bar"] as Control).visible = true
	_refresh_lesson_card()


func open_skip_exam_modal(target_tier: String) -> void:
	if _skip_modal_root == null:
		return
	for ch in _skip_modal_root.get_children():
		ch.queue_free()
	_skip_modal_root.visible = true

	var tid: String = target_tier.to_lower()
	var t_info: Dictionary = DataManager.get_tier(tid)
	var t_title: String = str(t_info.get("title", tid.to_upper()))

	# 低饱和深靛半透明幕布，让纯白精装考核卡立体浮起
	var seal := ColorRect.new()
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.color = Color(0.10, 0.14, 0.19, 0.30)
	_skip_modal_root.add_child(seal)

	var frame := ThemeFactory.make_paper_card(40, 36, 36, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 32)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -450
	frame.offset_right = 450
	frame.offset_top = -290
	frame.offset_bottom = 290
	_skip_modal_root.add_child(frame)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	frame.add_child(v)

	var hdr_h := HBoxContainer.new()
	hdr_h.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_h.add_theme_constant_override("separation", 10)
	hdr_h.add_child(LineIcon.create("bolt", Vector2(26, 26), ThemeFactory.DUSK_BLUE, 2.6, true))
	hdr_h.add_child(ThemeFactory.make_label("跳级定级考核", 22, ThemeFactory.DUSK_BLUE, true))
	v.add_child(hdr_h)

	v.add_child(ThemeFactory.make_label("直通：%s" % t_title.strip_edges(), 42, ThemeFactory.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))

	# 3 枚淡砂规则徽章
	var metrics_h := HBoxContainer.new()
	metrics_h.add_theme_constant_override("separation", 14)
	v.add_child(metrics_h)
	for m_item in [
		["8 层综合塔", "16 词 · 6 语法", ThemeFactory.INK_PRIMARY],
		["≥80% 达标", "击破守关 Boss", ThemeFactory.CORAL],
		["直接解锁", "前置与本域全开", ThemeFactory.SAGE],
	]:
		var mc := PanelContainer.new()
		mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mc.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER_SOFT, 20, 14, 14, 0, 0, 0.0))
		var mv := VBoxContainer.new()
		mv.alignment = BoxContainer.ALIGNMENT_CENTER
		mv.add_theme_constant_override("separation", 4)
		mv.add_child(ThemeFactory.make_label(m_item[0], 23, m_item[2], true, HORIZONTAL_ALIGNMENT_CENTER))
		mv.add_child(ThemeFactory.make_label(m_item[1], 17, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))
		mc.add_child(mv)
		metrics_h.add_child(mc)

	var desc_lb := ThemeFactory.make_label("通过后立即跳过前置阶段，永久开放前置与本阶段全部课节自由选课。", 21, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
	desc_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc_lb)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	v.add_child(foot)

	var cancel_b := Button.new()
	cancel_b.text = "再想想"
	cancel_b.custom_minimum_size = Vector2(200, 90)
	ThemeFactory.style_tactical_btn(cancel_b, "secondary", 25, 24.0, 0.0, 14, 10)
	cancel_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		close_skip_exam_modal()
	)
	foot.add_child(cancel_b)

	var go_b := Button.new()
	go_b.text = ""
	go_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_b.custom_minimum_size = Vector2(0, 90)
	ThemeFactory.style_tactical_btn(go_b, "primary", 28, 24.0, 0.0, 18, 10)
	var go_h := HBoxContainer.new()
	go_h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	go_h.alignment = BoxContainer.ALIGNMENT_CENTER
	go_h.add_theme_constant_override("separation", 10)
	go_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	go_h.add_child(LineIcon.create("bolt", Vector2(26, 26), Color("#FFFFFF"), 2.4, true))
	var go_l := ThemeFactory.make_label("立即发起考核", 28, Color("#FFFFFF"), true)
	go_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	go_h.add_child(go_l)
	go_b.add_child(go_h)
	go_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		close_skip_exam_modal()
		close_tower_drawer()
		RoguelikeRun.start_skip_exam(tid)
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	foot.add_child(go_b)


func close_skip_exam_modal() -> void:
	if _skip_modal_root != null:
		_skip_modal_root.visible = false
		for ch in _skip_modal_root.get_children():
			ch.queue_free()
