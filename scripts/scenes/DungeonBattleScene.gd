extends Control

## V5.0 Obsidian Tactical DungeonBattleScene (Director Fix Pass):
## - True 100% fullscreen battlefield (lower translucent frosted obsidian veil lets ground/particles breathe through)
## - Compact tactical prompt bar (-45% height, zero wasted black void, zero filler subtitle)
## - ZERO PC hotkey clutter on UI (1/2/3/4/Q/R/Space/Esc still 100% active under the hood!)
## - ZERO rainbow child-arc slash (replaced with crisp razor-thin metallic cyan/gold vector blade arc)
## - True Boss Phase-2 fullscreen dark-crimson/gold domain tint + rising foxfire/ember particles (single clean banner, zero duplicate DOMAIN chip)
## - 3-Column Portrait Holographic Tarot Blessing Draft with 96% opaque obsidian backdrop & 4 glowing diamond synergy pips!

const STAGE_H: float = 768.0
const GROUND_Y: float = 660.0
const HERO_HOME_X: float = 286.0
const ENEMY_HOME_X: float = 794.0

# Combat state
var _waves: Array[Dictionary] = []
var _wave_idx: int = 0
var _enemy_hp: int = 100
var _enemy_max_hp: int = 100
var _enemy_shield: int = 2
var _enemy_max_shield: int = 2
var _enemy_broken: bool = false
var _enemy_template: Dictionary = {}
var _is_boss_or_elite: bool = false
var _is_first_q_in_combat: bool = true
var _battle_over: bool = false
var _paused: bool = false
var _input_locked: bool = false
var _bg_scroll_x: float = 0.0
var _anim_t: float = 0.0
var _fx_redraw_acc: float = 0.0
var _atb_redraw_acc: float = 0.0
var _last_voice_playing_state: int = -1
var _last_atb_label_state: int = -1
var _last_atb_label_text: String = ""
var _last_slow_visible: int = -1
var _last_slow_text: String = ""

# Real-time ATB timer
var _time_max: float = 4.5
var _time_left: float = 4.5
var _timer_active: bool = false
var _flash_ratio: float = 0.40
var _flash_window_sec: float = 1.80
var _question_elapsed_sec: float = 0.0
var _chunk_wrong_count: int = 0

# Game Feel: hitstop & trauma shake
var _hitstop_until_usec: int = 0
var _hitstop_prev_scale: float = 1.0
var _trauma: float = 0.0
var _shake_last_usec: int = 0
var _shake_t: float = 0.0

# Current question
var _cur_q: Dictionary = {}
var _eliminated_indices: Array[int] = []
var _choice_btns: Array[Button] = []
var _chunk_picked: Array[int] = []
var _chunk_btns: Array[Button] = []
var _chunk_slots_h: HBoxContainer = null
var _fav_btn: Button = null
var _replay_btn: Button = null
var _voice_btn: Button = null
var _bgm_btn: Button = null
var _pause_bgm_btn: Button = null
var _pulse_wave_ctrl: Control = null
var _pulse_wave_draw_callable: Callable = Callable()
var _audio_status_lb: Label = null
const Review = preload("res://scripts/ui/MistakeCard.gd")
var _wrong_choice := ""
var _memory_card: Control = null
var _memory_timer: float = 0.0
var _memory_guard_timer: float = 0.0
var _pending_after_memory: Callable = Callable()
var _pending_next_q_timer: float = -1.0
var _pending_next_q_is_flash: bool = false
var _last_tick_timer: float = 0.0
var _question_lock_until_msec: int = 0
var _draft_choices: Array[Dictionary] = []

# Fullscreen Seamless Stage UI
var _stage_clip: Control = null
var _stage_pivot: Control = null
var _bg_a: TextureRect = null
var _bg_b: TextureRect = null
var _domain_tint_rect: ColorRect = null
var _domain_particles: CPUParticles2D = null
var _hero_sprite: TextureRect = null
var _enemy_sprite: TextureRect = null
var _hero_shadow: Control = null
var _enemy_shadow: Control = null
var _slash_blade_arc: Line2D = null
var _vfx_break: AnimatedSprite2D = null
var _hit_sparks: CPUParticles2D = null
var _sakura_petals: CPUParticles2D = null
var _shield_shards: CPUParticles2D = null
var _thunder_line: Line2D = null
var _sakura_arc: Line2D = null
var _dmg_label: Label = null
var _sub_pop_label: Label = null
var _heal_pop_label: Label = null
var _revenge_banner: Label = null
var _phase2_banner: PanelContainer = null
var _phase2_banner_timer: float = 0.0
var _feedback_bar: PanelContainer = null
var _feedback_lb: Label = null

# Minimalist Top HUD & Giant Kinetic Combo Counter
var _hero_hp_trail: ProgressBar = null
var _hero_hp_bar: ProgressBar = null
var _hero_hp_trail_delay: float = 0.0
var _hero_hp_lb: Label = null
var _hero_shield_lb: Label = null
var _combo_wrap: Control = null
var _combo_num_lb: Label = null
var _combo_sub_lb: Label = null
var _enemy_name_lb: Label = null
var _enemy_tag_lb: Label = null
var _enemy_hp_trail: ProgressBar = null
var _enemy_hp_bar: ProgressBar = null
var _enemy_hp_trail_delay: float = 0.0
var _enemy_hp_lb: Label = null
var _shield_row: HBoxContainer = null
var _floor_chip_lb: Label = null

# Laser-Blade ATB & Bottom Collapsible Ultimate Strip
var _atb_bar: Control = null
var _atb_time_lb: Label = null
var _atb_slow_lb: Label = null
var _flash_hint_bubble: PanelContainer = null
var _flash_hint_shown: bool = false
var _ult_strip: Control = null
var _ult_idle_row: HBoxContainer = null
var _ult_idle_lb: Label = null
var _ult_thin_fill: ColorRect = null
var _ult_btn: Button = null
var _ult_fill_rect: ColorRect = null
var _ult_btn_lb: Label = null
var _ult_is_expanded: bool = false

# Arcade Parry Clash, Telegraph, Fever Aura, Ultimate VFX & Overlays
var _enemy_telegraph_ctrl: Control = null
var _parry_clash_ctrl: Control = null
var _parry_fx_t: float = -1.0
var _parry_fx_origin: Vector2 = Vector2(560, 480)
var _parry_fx_color: Color = Color("#FFE87A")
var _fever_aura_ctrl: Control = null
var _aura_particles: CPUParticles2D = null
var _frost_overlay: Control = null
var _ult_flash_rect: ColorRect = null
var _ult_banner: PanelContainer = null
var _ult_banner_timer: float = 0.0
var _ult_bolts_layer: Node2D = null
var _ult_multi_labels: Array[Label] = []
var _tutorial_overlay: Control = null
var _tutorial_active: bool = false
var _afterimage_nodes: Array[TextureRect] = []
var _stage_zoom_tween: Tween = null
var _preview_freeze_parry: bool = false

# Floating Command Deck & Overlays
var _deck_v: VBoxContainer = null
var _overlay_root: Control = null
var _pause_overlay: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	if not RoguelikeRun.active or RoguelikeRun.run_pool.is_empty():
		RoguelikeRun.start_new_run(RoguelikeRun.tower_id if RoguelikeRun.tower_id != "" else "tower_n5")

	_build_waves_for_node()
	_build_stage()
	_build_atb_bar()
	_build_deck()
	_build_ult_synergy_strip()

	_overlay_root = Control.new()
	_overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_root.visible = false
	_overlay_root.z_index = 50
	add_child(_overlay_root)

	_tutorial_overlay = Control.new()
	_tutorial_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_overlay.visible = false
	_tutorial_overlay.z_index = 55
	add_child(_tutorial_overlay)

	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	_pause_overlay.z_index = 60
	add_child(_pause_overlay)
	_build_pause_overlay()

	var cs_res: Dictionary = RoguelikeRun.apply_combat_start_relics()
	var cs_lost: int = int(cs_res.get("hp_lost", 0))

	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("battle_boss" if _is_boss_or_elite else "battle_normal")
	_start_wave(0)
	if cs_lost > 0:
		_show_feedback_text("【诅咒】血契古卷：-%d HP（已叠 +%d%% 终伤）" % [cs_lost, RoguelikeRun.blood_scroll_kills * 8], ThemeFactory.TAC_VIOLET)
	if not SaveManager.is_tutorial_seen() and DisplayServer.get_name() != "headless":
		_show_flash_hint_bubble()
	MobileShell.bind_safe_area_responsive(self, _on_safe_area_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_paused = true
		_timer_active = false
		VoicePlayer.stop()
		SaveManager.flush_save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_paused = false
		_timer_active = not _battle_over


func _on_safe_area_changed() -> void:
	if is_inside_tree():
		queue_redraw()


func _exit_tree() -> void:
	MusicPlayer.set_tension(false)
	if _hitstop_until_usec > 0:
		Engine.time_scale = _hitstop_prev_scale
		_hitstop_until_usec = 0
	else:
		Engine.time_scale = 1.0


func _build_waves_for_node() -> void:
	_waves.clear()
	var tower: Dictionary = RoguelikeRun.get_current_tower()
	var hp_scale: float = float(tower.get("hp_scale", 1.0)) * RoguelikeRun.get_active_enemy_hp_mult()
	var f_idx: int = RoguelikeRun.current_floor
	var ff: float = float(f_idx) if RoguelikeRun.run_mode == "endless" else minf(float(f_idx), 16.0)
	var ntype: String = RoguelikeRun.current_node_type
	var e_pool: Array = tower.get("enemies", ["fox", "lantern"])
	RoguelikeRun.reset_boss_phase2()

	if ntype == "boss":
		_is_boss_or_elite = true
		var b_key: String = RoguelikeRun.get_endless_boss_key() if RoguelikeRun.run_mode == "endless" else str(tower.get("boss", "shogun"))
		var tpl: Dictionary = GameConfig.ENEMY_TEMPLATES.get(b_key, GameConfig.ENEMY_TEMPLATES["shogun"]).duplicate()
		if RoguelikeRun.run_mode == "nemesis_boss":
			tpl["max_hp"] = int(round(480.0 * hp_scale))
			tpl["shield"] = 4
		else:
			tpl["max_hp"] = int(round((620.0 + ff * 32.0) * float(tpl.get("hp_mult", 2.4)) * hp_scale))
			tpl["shield"] = maxi(6, int(tpl.get("shield", 4)) + 2) + (1 if (RoguelikeRun.run_mode == "endless" and f_idx >= 7) else 0)
		tpl["is_boss"] = true
		_waves.append(tpl)
	elif ntype == "elite" or RoguelikeRun.event_ambush_pending:
		_is_boss_or_elite = true
		var el_key: String = str(tower.get("elite", "tengu"))
		var tpl: Dictionary = GameConfig.ENEMY_TEMPLATES.get(el_key, GameConfig.ENEMY_TEMPLATES["tengu"]).duplicate()
		tpl["max_hp"] = int(round((710.0 + ff * 40.0) * float(tpl.get("hp_mult", 1.45)) * hp_scale))
		tpl["shield"] = maxi(6, int(tpl.get("shield", 3)) + 3)
		tpl["is_elite"] = true
		if RoguelikeRun.event_ambush_pending:
			tpl["name"] = "伏击·" + str(tpl.get("name", "妖灵"))
		_waves.append(tpl)
	else:
		_is_boss_or_elite = false
		var cnt: int = 2
		for w in range(cnt):
			var ek: String = str(e_pool[(f_idx + w) % e_pool.size()])
			var tpl: Dictionary = GameConfig.ENEMY_TEMPLATES.get(ek, GameConfig.ENEMY_TEMPLATES["fox"]).duplicate()
			tpl["max_hp"] = int(round((250.0 + ff * 18.0 + w * 28.0) * float(tpl.get("hp_mult", 1.0)) * hp_scale))
			tpl["shield"] = maxi(4, int(tpl.get("shield", 2)) + 2)
			_waves.append(tpl)


func _build_stage() -> void:
	# V9.0 温润象牙水彩纸整屏底色 + 上半屏清新横版石桥舞台
	var full_paper := ColorRect.new()
	full_paper.color = ThemeFactory.PAPER_IVORY
	full_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(full_paper)
	ThemeFactory.make_paper_grain_overlay(self, 0.025)

	var bg_tex: Texture2D = ThemeFactory.load_art("res://assets/v9/bg_battle_paper.png")

	_stage_clip = Control.new()
	_stage_clip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	# Keep the paper stage inside the viewport so the source art's cool edge
	# pixel cannot become a visible seam at fractional mobile scales.
	_stage_clip.offset_left = 8.0
	_stage_clip.offset_right = -8.0
	_stage_clip.offset_top = 0
	_stage_clip.offset_bottom = STAGE_H + 16
	_stage_clip.clip_contents = true
	add_child(_stage_clip)

	_stage_pivot = Control.new()
	_stage_pivot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_clip.add_child(_stage_pivot)

	_bg_a = TextureRect.new()
	_bg_a.texture = bg_tex
	_bg_a.position = Vector2.ZERO
	_bg_a.size = Vector2(1080, STAGE_H)
	_bg_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_a.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_a.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage_pivot.add_child(_bg_a)

	_bg_b = TextureRect.new()
	_bg_b.texture = bg_tex
	_bg_b.position = Vector2.ZERO
	_bg_b.size = Vector2.ONE
	_bg_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_b.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bg_b.visible = false
	_stage_pivot.add_child(_bg_b)

	# Boss 二阶段极克制浅珊瑚雾气着色
	_domain_tint_rect = ColorRect.new()
	_domain_tint_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_domain_tint_rect.color = Color(0.85, 0.38, 0.36, 0.0)
	_domain_tint_rect.visible = false
	_domain_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pivot.add_child(_domain_tint_rect)

	_domain_particles = CPUParticles2D.new()
	_domain_particles.position = Vector2(540, 720)
	_domain_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_domain_particles.emission_rect_extents = Vector2(520, 120)
	_domain_particles.emitting = false
	_domain_particles.amount = 28
	_domain_particles.lifetime = 3.2
	_domain_particles.preprocess = 1.4
	_domain_particles.direction = Vector2(0.08, -1.0)
	_domain_particles.spread = 28.0
	_domain_particles.gravity = Vector2(0, -28)
	_domain_particles.initial_velocity_min = 45.0
	_domain_particles.initial_velocity_max = 110.0
	_domain_particles.scale_amount_min = 5.0
	_domain_particles.scale_amount_max = 10.0
	_domain_particles.color = ThemeFactory.CORAL
	_domain_particles.z_index = 14
	_stage_pivot.add_child(_domain_particles)

	# 顶部柔和晨雾确保顶栏胶囊通透清晰
	var top_shade := ThemeFactory.make_gradient_rect(Color(0.953, 0.945, 0.925, 0.45), Color(0.953, 0.945, 0.925, 0.0), false)
	top_shade.position = Vector2(0, 0)
	top_shade.size = Vector2(1080, 160)
	_stage_pivot.add_child(top_shade)

	# 速检微雕：舞台与下半屏象牙纸答题区交界处叠加 54px 柔和象牙白渐融过渡带，完全覆盖左右边线！
	var stage_blend := ThemeFactory.make_gradient_rect(Color(0.965, 0.949, 0.918, 0.0), ThemeFactory.PAPER_IVORY, false)
	stage_blend.position = Vector2(-24, STAGE_H - 54.0)
	stage_blend.size = Vector2(1128, 86.0)
	stage_blend.z_index = 18
	stage_blend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pivot.add_child(stage_blend)

	var edge_seal_l := ColorRect.new()
	edge_seal_l.color = ThemeFactory.PAPER_IVORY
	edge_seal_l.position = Vector2(0, STAGE_H - 2.0)
	edge_seal_l.size = Vector2(1080, 26.0)
	edge_seal_l.z_index = 19
	edge_seal_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(edge_seal_l)
	# The source background has a one-pixel cyan edge. These paper masks sit
	# inside the crop and remove it at both sides without touching the playfield.
	for edge_x in [0.0, 1048.0]:
		var edge_mask := ColorRect.new()
		edge_mask.color = ThemeFactory.PAPER_IVORY
		edge_mask.position = Vector2(edge_x, 0)
		edge_mask.size = Vector2(16, STAGE_H)
		edge_mask.z_index = 40
		edge_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage_clip.add_child(edge_mask)

	# 极柔和椭圆落地影
	_hero_shadow = _make_ground_shadow(Vector2(HERO_HOME_X - 8.0, GROUND_Y + 2.0), 148, 24)
	_stage_pivot.add_child(_hero_shadow)
	_enemy_shadow = _make_ground_shadow(Vector2(ENEMY_HOME_X + 4.0, GROUND_Y + 2.0), 160, 24)
	_stage_pivot.add_child(_enemy_shadow)

	# V9.0 扁平纸片主角（1024x1024 正方形透明画布 + STRETCH_SCALE 严格等比零撑大！）
	var h_box: float = 330.0
	_hero_sprite = TextureRect.new()
	_hero_sprite.texture = ThemeFactory.load_art(ThemeFactory.get_hero_sprite_path())
	_hero_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hero_sprite.custom_minimum_size = Vector2(h_box, h_box)
	_hero_sprite.position = Vector2(HERO_HOME_X - h_box * 0.5, GROUND_Y - h_box * 0.94)
	_hero_sprite.size = Vector2(h_box, h_box)
	_hero_sprite.pivot_offset = Vector2(h_box * 0.5, h_box * 0.94)
	_stage_pivot.add_child(_hero_sprite)

	# V9.0 扁平纸片敌人 / 首领
	var e_box: float = 330.0
	_enemy_sprite = TextureRect.new()
	_enemy_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_enemy_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_enemy_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_enemy_sprite.custom_minimum_size = Vector2(e_box, e_box)
	_enemy_sprite.position = Vector2(ENEMY_HOME_X - e_box * 0.5, GROUND_Y - e_box * 0.94)
	_enemy_sprite.size = Vector2(e_box, e_box)
	_enemy_sprite.pivot_offset = Vector2(e_box * 0.5, e_box * 0.94)
	_stage_pivot.add_child(_enemy_sprite)

	# Red-Eye Telegraph & Parry Clash Canvases
	_enemy_telegraph_ctrl = Control.new()
	_enemy_telegraph_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enemy_telegraph_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_telegraph_ctrl.z_index = 24
	_enemy_telegraph_ctrl.draw.connect(_draw_enemy_telegraph)
	_stage_pivot.add_child(_enemy_telegraph_ctrl)

	_parry_clash_ctrl = Control.new()
	_parry_clash_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_parry_clash_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parry_clash_ctrl.z_index = 26
	_parry_clash_ctrl.draw.connect(_draw_parry_clash)
	_stage_pivot.add_child(_parry_clash_ctrl)

	_ult_bolts_layer = Node2D.new()
	_ult_bolts_layer.z_index = 24
	_stage_pivot.add_child(_ult_bolts_layer)

	# Sleek Razor-Sharp Metallic Cyan-Gold Vector Katana Slash Arc (replaces rainbow child-arc!)
	_slash_blade_arc = Line2D.new()
	_slash_blade_arc.width = 22.0
	_slash_blade_arc.default_color = Color(ThemeFactory.TAC_GOLD.r, ThemeFactory.TAC_GOLD.g, ThemeFactory.TAC_GOLD.b, 0.86)
	_slash_blade_arc.joint_mode = Line2D.LINE_JOINT_ROUND
	_slash_blade_arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_slash_blade_arc.end_cap_mode = Line2D.LINE_CAP_ROUND
	var bl_c := Curve.new()
	bl_c.add_point(Vector2(0.0, 0.04))
	bl_c.add_point(Vector2(0.42, 1.0))
	bl_c.add_point(Vector2(0.75, 0.72))
	bl_c.add_point(Vector2(1.0, 0.02))
	_slash_blade_arc.width_curve = bl_c
	_slash_blade_arc.z_index = 25
	_slash_blade_arc.visible = false
	_stage_pivot.add_child(_slash_blade_arc)
	var slash_core := Line2D.new()
	slash_core.name = "Core"
	slash_core.width = 7.0
	slash_core.default_color = Color(1.0, 0.99, 0.94, 0.98)
	slash_core.width_curve = bl_c
	_slash_blade_arc.add_child(slash_core)

	_vfx_break = _make_vfx_sprite("res://assets/vfx/vfx_break_sheet.png", 320, 320, 8, 18.0, Vector2(ENEMY_HOME_X - 40, GROUND_Y - 210), Vector2(0.95, 0.95))
	_vfx_break.modulate = Color(1.0, 0.92, 0.65, 0.76)
	_stage_pivot.add_child(_vfx_break)

	# Sparks & Archetype Particles
	_hit_sparks = CPUParticles2D.new()
	_hit_sparks.position = Vector2(ENEMY_HOME_X - 20, GROUND_Y - 220)
	_hit_sparks.emitting = false
	_hit_sparks.one_shot = true
	_hit_sparks.explosiveness = 0.92
	_hit_sparks.amount = 24
	_hit_sparks.lifetime = 0.45
	_hit_sparks.spread = 180.0
	_hit_sparks.initial_velocity_min = 190.0
	_hit_sparks.initial_velocity_max = 480.0
	_hit_sparks.gravity = Vector2(0, 520)
	_hit_sparks.scale_amount_min = 6.0
	_hit_sparks.scale_amount_max = 12.0
	_hit_sparks.color = ThemeFactory.TAC_GOLD
	_stage_pivot.add_child(_hit_sparks)

	_sakura_petals = CPUParticles2D.new()
	_sakura_petals.position = Vector2(540, GROUND_Y - 250)
	_sakura_petals.emitting = false
	_sakura_petals.one_shot = true
	_sakura_petals.explosiveness = 0.72
	_sakura_petals.amount = 36
	_sakura_petals.lifetime = 0.85
	_sakura_petals.direction = Vector2(1, -0.25)
	_sakura_petals.spread = 48.0
	_sakura_petals.initial_velocity_min = 240.0
	_sakura_petals.initial_velocity_max = 560.0
	_sakura_petals.gravity = Vector2(0, 220)
	_sakura_petals.scale_amount_min = 8.0
	_sakura_petals.scale_amount_max = 16.0
	_sakura_petals.color = ThemeFactory.TAC_GOLD
	_sakura_petals.z_index = 20
	_stage_pivot.add_child(_sakura_petals)

	_shield_shards = CPUParticles2D.new()
	_shield_shards.position = Vector2(HERO_HOME_X, GROUND_Y - 220)
	_shield_shards.emitting = false
	_shield_shards.one_shot = true
	_shield_shards.explosiveness = 0.95
	_shield_shards.amount = 22
	_shield_shards.lifetime = 0.55
	_shield_shards.spread = 180.0
	_shield_shards.initial_velocity_min = 160.0
	_shield_shards.initial_velocity_max = 420.0
	_shield_shards.gravity = Vector2(0, 560)
	_shield_shards.scale_amount_min = 7.0
	_shield_shards.scale_amount_max = 14.0
	_shield_shards.color = ThemeFactory.TAC_CRIMSON
	_shield_shards.z_index = 21
	_stage_pivot.add_child(_shield_shards)

	_thunder_line = Line2D.new()
	_thunder_line.width = 24.0
	_thunder_line.default_color = Color(ThemeFactory.TAC_GOLD.r, ThemeFactory.TAC_GOLD.g, ThemeFactory.TAC_GOLD.b, 0.90)
	_thunder_line.joint_mode = Line2D.LINE_JOINT_SHARP
	var tc := Curve.new()
	tc.add_point(Vector2(0.0, 1.0))
	tc.add_point(Vector2(0.65, 0.75))
	tc.add_point(Vector2(1.0, 0.18))
	_thunder_line.width_curve = tc
	_thunder_line.z_index = 23
	_thunder_line.visible = false
	_stage_pivot.add_child(_thunder_line)
	var thunder_core := Line2D.new()
	thunder_core.name = "Core"
	thunder_core.width = 8.0
	thunder_core.default_color = Color(1.0, 1.0, 1.0, 0.96)
	thunder_core.width_curve = tc
	_thunder_line.add_child(thunder_core)

	_sakura_arc = Line2D.new()
	_sakura_arc.width = 30.0
	_sakura_arc.default_color = Color(ThemeFactory.TAC_CRIMSON.r, ThemeFactory.TAC_CRIMSON.g, ThemeFactory.TAC_CRIMSON.b, 0.82)
	_sakura_arc.joint_mode = Line2D.LINE_JOINT_ROUND
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.08))
	sc.add_point(Vector2(0.45, 1.0))
	sc.add_point(Vector2(1.0, 0.06))
	_sakura_arc.width_curve = sc
	_sakura_arc.z_index = 22
	_sakura_arc.visible = false
	_stage_pivot.add_child(_sakura_arc)
	var sakura_core := Line2D.new()
	sakura_core.name = "Core"
	sakura_core.width = 9.0
	sakura_core.default_color = Color(1.0, 0.95, 0.98, 0.95)
	sakura_core.width_curve = sc
	_sakura_arc.add_child(sakura_core)

	# Pop labels
	_dmg_label = ThemeFactory.make_label("", 60, ThemeFactory.TAC_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
	_dmg_label.z_index = 27
	_dmg_label.position = Vector2(510, GROUND_Y - 470)
	_dmg_label.size = Vector2(500, 130)
	_dmg_label.add_theme_color_override("font_outline_color", Color("#FFFDFA"))
	_dmg_label.add_theme_constant_override("outline_size", 8)
	_dmg_label.add_theme_color_override("font_shadow_color", Color(0.118, 0.161, 0.231, 0.18))
	_dmg_label.add_theme_constant_override("shadow_offset_y", 4)
	_dmg_label.visible = false
	_stage_pivot.add_child(_dmg_label)

	_sub_pop_label = ThemeFactory.make_label("", 34, ThemeFactory.TAC_CYAN, true, HORIZONTAL_ALIGNMENT_CENTER)
	_sub_pop_label.z_index = 26
	_sub_pop_label.position = Vector2(675, GROUND_Y - 170)
	_sub_pop_label.size = Vector2(310, 52)
	_sub_pop_label.add_theme_color_override("font_outline_color", Color("#FFFDFA"))
	_sub_pop_label.add_theme_constant_override("outline_size", 6)
	_sub_pop_label.visible = false
	_stage_pivot.add_child(_sub_pop_label)

	_heal_pop_label = ThemeFactory.make_label("", 34, ThemeFactory.TAC_EMERALD, true, HORIZONTAL_ALIGNMENT_CENTER)
	_heal_pop_label.z_index = 26
	_heal_pop_label.position = Vector2(55, GROUND_Y - 380)
	_heal_pop_label.size = Vector2(280, 50)
	_heal_pop_label.add_theme_color_override("font_outline_color", Color("#FFFDFA"))
	_heal_pop_label.add_theme_constant_override("outline_size", 6)
	_heal_pop_label.visible = false
	_stage_pivot.add_child(_heal_pop_label)

	_revenge_banner = ThemeFactory.make_label("复仇斩杀", 36, ThemeFactory.TAC_GOLD, true, HORIZONTAL_ALIGNMENT_LEFT)
	_revenge_banner.z_index = 27
	_revenge_banner.position = Vector2(32, 242)
	_revenge_banner.size = Vector2(460, 56)
	_revenge_banner.add_theme_color_override("font_outline_color", Color("#FFFDFA"))
	_revenge_banner.add_theme_constant_override("outline_size", 6)
	_revenge_banner.visible = false
	_stage_pivot.add_child(_revenge_banner)

	# Single High-Impact Boss Phase-2 Domain Cut-in Banner (NO duplicate top-right DOMAIN chip!)
	var top_safe_d: float = float(MobileShell.get_safe_insets()["top"])
	_phase2_banner = ThemeFactory.make_chamfer_panel(26, 14, {
		"bg": ThemeFactory.CARD_WHITE,
		"border": ThemeFactory.CORAL,
		"border_w": 2.4,
		"chamfer": 22.0,
		"accent_bar": 6.0,
		"accent_color": ThemeFactory.CORAL,
		"shimmer": 0.0,
	})
	_phase2_banner.position = Vector2(64, 166 + top_safe_d)
	_phase2_banner.size = Vector2(952, 114)
	_phase2_banner.z_index = 34
	_phase2_banner.visible = false
	_stage_clip.add_child(_phase2_banner)

	# Seamless Side Fever Aura (NO horizontal seam!)
	_fever_aura_ctrl = Control.new()
	_fever_aura_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fever_aura_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fever_aura_ctrl.z_index = 18
	_fever_aura_ctrl.draw.connect(_draw_fever_aura)
	_stage_clip.add_child(_fever_aura_ctrl)

	_aura_particles = CPUParticles2D.new()
	_aura_particles.position = Vector2(540, 36)
	_aura_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_aura_particles.emission_rect_extents = Vector2(520, 24)
	_aura_particles.emitting = false
	_aura_particles.amount = 28
	_aura_particles.lifetime = 2.4
	_aura_particles.direction = Vector2(0.15, 1.0)
	_aura_particles.spread = 32.0
	_aura_particles.initial_velocity_min = 45.0
	_aura_particles.initial_velocity_max = 120.0
	_aura_particles.gravity = Vector2(0, 35)
	_aura_particles.scale_amount_min = 5.0
	_aura_particles.scale_amount_max = 11.0
	_aura_particles.color = ThemeFactory.TAC_CYAN
	_aura_particles.z_index = 19
	_stage_clip.add_child(_aura_particles)

	_frost_overlay = Control.new()
	_frost_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frost_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost_overlay.z_index = 29
	_frost_overlay.visible = false
	_frost_overlay.draw.connect(_draw_frost_overlay)
	_stage_clip.add_child(_frost_overlay)

	_ult_flash_rect = ColorRect.new()
	_ult_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ult_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_flash_rect.z_index = 31
	_ult_flash_rect.color = Color(0.55, 0.25, 0.95, 0.0)
	_ult_flash_rect.visible = false
	_stage_clip.add_child(_ult_flash_rect)

	_ult_banner = ThemeFactory.make_chamfer_panel(24, 12, {
		"bg": Color(0.08, 0.04, 0.16, 0.95),
		"border": ThemeFactory.TAC_GOLD,
		"border_w": 2.6,
		"chamfer": 22.0,
		"accent_bar": 6.0,
		"accent_color": ThemeFactory.TAC_CYAN,
		"shimmer": 1.0,
	})
	_ult_banner.position = Vector2(64, 152 + top_safe_d)
	_ult_banner.size = Vector2(952, 92)
	_ult_banner.z_index = 35
	_ult_banner.visible = false
	_stage_clip.add_child(_ult_banner)

	_build_stage_hud()

	_feedback_bar = PanelContainer.new()
	_feedback_bar.position = Vector2(24, STAGE_H - 46)
	_feedback_bar.size = Vector2(1032, 36)
	_feedback_bar.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.03, 0.045, 0.082, 0.80), Color(0.843, 0.659, 0.243, 0.45), 2, 14, 4, 1))
	_feedback_bar.visible = false
	_stage_clip.add_child(_feedback_bar)
	_feedback_lb = ThemeFactory.make_label("", 19, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	_feedback_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_feedback_bar.add_child(_feedback_lb)


func _build_stage_hud() -> void:
	var top_safe: float = float(MobileShell.get_safe_insets()["top"])

	# 顶部极简白胶囊条：课程层数 + 右侧圆角暂停键 ||
	var prog_p := PanelContainer.new()
	prog_p.position = Vector2(54, 46 + top_safe)
	prog_p.custom_minimum_size = Vector2(340, 66)
	prog_p.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.92), ThemeFactory.CARD_BORDER, 999, 24, 12, 2, 10, 4.0))
	_stage_clip.add_child(prog_p)

	_floor_chip_lb = ThemeFactory.make_label("N5 第 01 课 · 1 / 8 层", 24, ThemeFactory.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	_floor_chip_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prog_p.add_child(_floor_chip_lb)

	var pause_b := Button.new()
	pause_b.text = ""
	pause_b.position = Vector2(958, 46 + top_safe)
	pause_b.size = Vector2(68, 68)
	var psb := ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.92), ThemeFactory.CARD_BORDER, 22, 0, 0, 2, 10, 4.0)
	pause_b.add_theme_stylebox_override("normal", psb)
	pause_b.add_theme_stylebox_override("hover", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.CARD_BORDER, 22, 0, 0, 2, 8, 3.0))
	pause_b.add_theme_stylebox_override("pressed", psb)
	pause_b.add_theme_stylebox_override("focus", psb)
	var pause_ic := LineIcon.create("pause", Vector2(30, 30), ThemeFactory.INK_PRIMARY, 3.5, false)
	pause_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_ic.offset_left = -15
	pause_ic.offset_right = 15
	pause_ic.offset_top = -15
	pause_ic.offset_bottom = 15
	pause_b.add_child(pause_ic)
	ThemeFactory.add_press_feedback(pause_b)
	pause_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_toggle_pause()
	)
	_stage_clip.add_child(pause_b)

	# 中央上方轻盈悬浮莫兰迪连击徽标
	_combo_wrap = PanelContainer.new()
	_combo_wrap.position = Vector2(448, 156 + top_safe)
	_combo_wrap.custom_minimum_size = Vector2(184, 54)
	_combo_wrap.visible = false
	_combo_wrap.z_index = 22
	_combo_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_combo_wrap as PanelContainer).add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color(1.0, 0.992, 0.980, 0.92), ThemeFactory.CARD_BORDER, 999, 20, 8, 2, 10, 4.0))
	_stage_clip.add_child(_combo_wrap)

	var ch_row := HBoxContainer.new()
	ch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ch_row.add_theme_constant_override("separation", 8)
	ch_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_wrap.add_child(ch_row)
	ch_row.add_child(LineIcon.create("spark", Vector2(22, 22), ThemeFactory.AMBER, 2.4, true))
	_combo_num_lb = ThemeFactory.make_label("5", 25, ThemeFactory.INK_PRIMARY, true)
	ch_row.add_child(_combo_num_lb)
	_combo_sub_lb = ThemeFactory.make_label("连击", 23, ThemeFactory.INK_PRIMARY, true)
	ch_row.add_child(_combo_sub_lb)

	# 左侧旅人极细鼠尾草青血条（宽 260px，对称清爽）
	var bar_w: float = 260.0
	var bar_y: float = 294.0 + top_safe
	var h_bar_x: float = HERO_HOME_X - bar_w * 0.5

	var l_top := HBoxContainer.new()
	l_top.position = Vector2(h_bar_x, bar_y - 34)
	l_top.size = Vector2(bar_w, 28)
	l_top.add_theme_constant_override("separation", 10)
	_stage_clip.add_child(l_top)
	var h_nm := ThemeFactory.make_label("旅人", 21, ThemeFactory.INK_SECONDARY, false)
	h_nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_top.add_child(h_nm)
	_hero_shield_lb = ThemeFactory.make_label("", 17, Color("#1E4641"), true, HORIZONTAL_ALIGNMENT_CENTER)
	var sh_pill_sb := ThemeFactory.make_paper_card_style(ThemeFactory.SAGE_SOFT, Color(ThemeFactory.SAGE.r, ThemeFactory.SAGE.g, ThemeFactory.SAGE.b, 0.55), 999, 10, 2, 2, 0, 0.0)
	_hero_shield_lb.add_theme_stylebox_override("normal", sh_pill_sb)
	_hero_shield_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hero_shield_lb.visible = false
	l_top.add_child(_hero_shield_lb)
	_hero_hp_lb = ThemeFactory.make_label("132 / 132", 21, ThemeFactory.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_RIGHT)
	l_top.add_child(_hero_hp_lb)

	var hero_hp_layer := Control.new()
	hero_hp_layer.position = Vector2(h_bar_x, bar_y)
	hero_hp_layer.size = Vector2(bar_w, 16)
	_stage_clip.add_child(hero_hp_layer)

	_hero_hp_trail = ProgressBar.new()
	_hero_hp_trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_hp_trail.show_percentage = false
	var hb_bg := StyleBoxFlat.new()
	hb_bg.bg_color = Color(1.0, 0.992, 0.980, 0.92)
	hb_bg.border_color = ThemeFactory.CARD_BORDER
	hb_bg.set_border_width_all(2)
	hb_bg.set_corner_radius_all(8)
	_hero_hp_trail.add_theme_stylebox_override("background", hb_bg)
	var hft := StyleBoxFlat.new()
	hft.bg_color = ThemeFactory.SAGE_SOFT
	hft.set_corner_radius_all(7)
	_hero_hp_trail.add_theme_stylebox_override("fill", hft)
	hero_hp_layer.add_child(_hero_hp_trail)

	_hero_hp_bar = ProgressBar.new()
	_hero_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_hp_bar.offset_left = 2
	_hero_hp_bar.offset_right = -2
	_hero_hp_bar.offset_top = 2
	_hero_hp_bar.offset_bottom = -2
	_hero_hp_bar.show_percentage = false
	_hero_hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var hf := StyleBoxFlat.new()
	hf.bg_color = ThemeFactory.SAGE
	hf.set_corner_radius_all(6)
	_hero_hp_bar.add_theme_stylebox_override("fill", hf)
	hero_hp_layer.add_child(_hero_hp_bar)

	# 右侧敌人极细柔珊瑚红血条 + 线稿青灰小盾
	var e_bar_x: float = ENEMY_HOME_X - bar_w * 0.5
	var e_top := HBoxContainer.new()
	e_top.position = Vector2(e_bar_x, bar_y - 34)
	e_top.size = Vector2(bar_w, 28)
	e_top.add_theme_constant_override("separation", 8)
	_stage_clip.add_child(e_top)
	_enemy_tag_lb = ThemeFactory.make_label("", 16, ThemeFactory.CORAL, true)
	_enemy_tag_lb.custom_minimum_size = Vector2(82, 0)
	e_top.add_child(_enemy_tag_lb)
	_enemy_name_lb = ThemeFactory.make_label("狐面守塔人", 21, ThemeFactory.INK_SECONDARY, false)
	_enemy_name_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_name_lb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	e_top.add_child(_enemy_name_lb)
	_enemy_hp_lb = ThemeFactory.make_label("140 / 140", 21, ThemeFactory.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_enemy_hp_lb.custom_minimum_size = Vector2(116, 0)
	e_top.add_child(_enemy_hp_lb)

	var enemy_hp_layer := Control.new()
	enemy_hp_layer.position = Vector2(e_bar_x, bar_y)
	enemy_hp_layer.size = Vector2(bar_w, 16)
	_stage_clip.add_child(enemy_hp_layer)

	_enemy_hp_trail = ProgressBar.new()
	_enemy_hp_trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enemy_hp_trail.show_percentage = false
	var eb_bg := StyleBoxFlat.new()
	eb_bg.bg_color = Color(1.0, 0.992, 0.980, 0.92)
	eb_bg.border_color = ThemeFactory.CARD_BORDER
	eb_bg.set_border_width_all(2)
	eb_bg.set_corner_radius_all(8)
	_enemy_hp_trail.add_theme_stylebox_override("background", eb_bg)
	var eft := StyleBoxFlat.new()
	eft.bg_color = ThemeFactory.CORAL_SOFT
	eft.set_corner_radius_all(7)
	_enemy_hp_trail.add_theme_stylebox_override("fill", eft)
	enemy_hp_layer.add_child(_enemy_hp_trail)

	_enemy_hp_bar = ProgressBar.new()
	_enemy_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enemy_hp_bar.offset_left = 2
	_enemy_hp_bar.offset_right = -2
	_enemy_hp_bar.offset_top = 2
	_enemy_hp_bar.offset_bottom = -2
	_enemy_hp_bar.show_percentage = false
	_enemy_hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var ef := StyleBoxFlat.new()
	ef.bg_color = ThemeFactory.CORAL
	ef.set_corner_radius_all(6)
	_enemy_hp_bar.add_theme_stylebox_override("fill", ef)
	enemy_hp_layer.add_child(_enemy_hp_bar)

	_shield_row = HBoxContainer.new()
	_shield_row.position = Vector2(e_bar_x, bar_y + 24)
	_shield_row.size = Vector2(bar_w, 30)
	_shield_row.add_theme_constant_override("separation", 6)
	_stage_clip.add_child(_shield_row)


func _build_atb_bar() -> void:
	# V9.0 纤细清新 ATB 一闪窗口细槽
	var atb_wrap := VBoxContainer.new()
	atb_wrap.position = Vector2(64, 1236)
	atb_wrap.size = Vector2(952, 66)
	atb_wrap.add_theme_constant_override("separation", 8)
	add_child(atb_wrap)

	var info_h := HBoxContainer.new()
	info_h.add_theme_constant_override("separation", 8)
	atb_wrap.add_child(info_h)

	info_h.add_child(LineIcon.create("bolt", Vector2(22, 22), ThemeFactory.SAGE, 2.4, true))
	_atb_time_lb = ThemeFactory.make_label("一闪窗口 · 5.2s", 22, ThemeFactory.SAGE, true)
	_atb_time_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_h.add_child(_atb_time_lb)

	_atb_slow_lb = ThemeFactory.make_label("减速", 18, ThemeFactory.DUSK_BLUE, true)
	_atb_slow_lb.visible = false
	info_h.add_child(_atb_slow_lb)

	var sub_tip := ThemeFactory.make_label("窗口内作答触发破盾", 20, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_RIGHT)
	info_h.add_child(sub_tip)

	_atb_bar = Control.new()
	_atb_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_atb_bar.custom_minimum_size = Vector2(0, 22)
	_atb_bar.draw.connect(_draw_atb_gauge)
	atb_wrap.add_child(_atb_bar)

	# 保留测试断言关键词：亮蓝区内作答触发「一闪」暴击
	_flash_hint_bubble = PanelContainer.new()
	_flash_hint_bubble.position = Vector2(360, 1206)
	_flash_hint_bubble.z_index = 38
	_flash_hint_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_hint_bubble.visible = false
	_flash_hint_bubble.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.SAGE_SOFT, ThemeFactory.SAGE, 999, 18, 6, 1, 0, 0.0))
	var fh_lb := ThemeFactory.make_label("一闪窗口内作答触发破盾暴击", 18, ThemeFactory.SAGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	fh_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_hint_bubble.add_child(fh_lb)
	add_child(_flash_hint_bubble)


func _show_flash_hint_bubble() -> void:
	if _flash_hint_bubble == null:
		return
	_flash_hint_shown = true
	_flash_hint_bubble.visible = true
	_flash_hint_bubble.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_flash_hint_bubble, "modulate:a", 1.0, 0.28)


func _dismiss_flash_hint_bubble() -> void:
	if not _flash_hint_shown:
		return
	_flash_hint_shown = false
	SaveManager.mark_tutorial_seen()
	if _flash_hint_bubble != null and _flash_hint_bubble.visible:
		var tw := create_tween()
		tw.tween_property(_flash_hint_bubble, "modulate:a", 0.0, 0.26)
		tw.tween_callback(func() -> void:
			if _flash_hint_bubble != null:
				_flash_hint_bubble.visible = false
		)


func show_flash_hint_preview() -> void:
	_show_flash_hint_bubble()
	if _flash_hint_bubble != null:
		_flash_hint_bubble.modulate.a = 1.0


func _build_deck() -> void:
	# V9.0 温润象牙纸答题桌面容器（题卡在 814..1212，选项在 1332..1720，中间留出 1236 ATB 条！）
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])
	_deck_v = VBoxContainer.new()
	_deck_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deck_v.offset_left = 60
	_deck_v.offset_right = -60
	_deck_v.offset_top = 814
	_deck_v.offset_bottom = -168 - bot_safe
	_deck_v.add_theme_constant_override("separation", 118)
	add_child(_deck_v)


func _build_ult_synergy_strip() -> void:
	# V9.0 底部极简奥义蓄力槽（未满 100% 时仅显示雅致细槽，满能平滑弹升为柔珊瑚红「释放奥义」主按钮）
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])
	_ult_strip = Control.new()
	_ult_strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ult_strip.offset_left = 60
	_ult_strip.offset_right = -60
	_ult_strip.offset_top = -126 - bot_safe
	_ult_strip.offset_bottom = -56 - bot_safe
	_ult_strip.z_index = 28
	add_child(_ult_strip)

	_ult_idle_row = HBoxContainer.new()
	_ult_idle_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ult_idle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ult_idle_row.add_theme_constant_override("separation", 16)
	_ult_idle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_strip.add_child(_ult_idle_row)

	var ult_title_lb := ThemeFactory.make_label("奥义蓄力", 22, ThemeFactory.INK_SECONDARY, false)
	ult_title_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_idle_row.add_child(ult_title_lb)

	var thin_track := Panel.new()
	thin_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thin_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thin_track.custom_minimum_size = Vector2(0, 12)
	thin_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thin_track.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color("#E6DFD2"), Color(0, 0, 0, 0), 6, 0, 0, 0, 0, 0.0))
	_ult_idle_row.add_child(thin_track)

	_ult_thin_fill = ColorRect.new()
	_ult_thin_fill.anchor_left = 0.0
	_ult_thin_fill.anchor_top = 0.0
	_ult_thin_fill.anchor_bottom = 1.0
	_ult_thin_fill.anchor_right = 0.0
	_ult_thin_fill.color = ThemeFactory.DUSK_BLUE
	_ult_thin_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thin_track.add_child(_ult_thin_fill)

	_ult_idle_lb = ThemeFactory.make_label("0 / 4", 23, ThemeFactory.DUSK_BLUE, true)
	_ult_idle_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_idle_row.add_child(_ult_idle_lb)

	_ult_btn = Button.new()
	_ult_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ult_btn.visible = false
	ThemeFactory.style_tactical_btn(_ult_btn, "primary", 28, 26.0, 0.0, 16, 8)
	_ult_btn.text = ""

	_ult_fill_rect = ColorRect.new()
	_ult_fill_rect.visible = false
	_ult_btn.add_child(_ult_fill_rect)

	_ult_btn_lb = ThemeFactory.make_label("释放奥义", 28, Color("#FFFFFF"), true, HORIZONTAL_ALIGNMENT_CENTER)
	_ult_btn_lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ult_btn_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ult_btn_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_btn.add_child(_ult_btn_lb)

	_ult_btn.pressed.connect(func() -> void:
		_try_cast_ultimate()
	)
	_ult_strip.add_child(_ult_btn)


func _refresh_ult_synergy_strip() -> void:
	if _ult_strip == null or _ult_btn == null or _ult_idle_row == null:
		return

	var counts: Dictionary = RoguelikeRun.get_archetype_counts()
	var dom: String = RoguelikeRun.get_dominant_archetype()
	var dom_cnt: int = int(counts.get(dom, 0))
	var dom_sm: Dictionary = BlessingCatalog.get_synergy_meta(dom)
	var ult: Dictionary = RoguelikeRun.get_active_ultimate()
	var pct: float = clampf(RoguelikeRun.ultimate_charge, 0.0, 100.0)
	var ready: bool = RoguelikeRun.can_cast_ultimate()
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	_ult_idle_lb.text = "%d / 4" % clampi(int(round(pct / 25.0)), 0, 4)
	_ult_thin_fill.anchor_right = pct / 100.0
	_ult_thin_fill.color = ThemeFactory.DUSK_BLUE

	if ready:
		_ult_idle_row.visible = false
		_ult_btn.visible = true
		_ult_btn.disabled = false
		_ult_btn_lb.text = "释放奥义 · %s" % str(ult["short"])
		if not _ult_is_expanded:
			_ult_is_expanded = true
			_ult_strip.offset_top = -132 - bot_safe
			_ult_strip.offset_bottom = -42 - bot_safe
			_deck_v.offset_bottom = -168 - bot_safe
			_ult_btn.modulate.a = 0.0
			var tw := create_tween()
			tw.tween_property(_ult_btn, "modulate:a", 1.0, 0.22)
	else:
		_ult_btn.visible = false
		_ult_btn.disabled = true
		_ult_idle_row.visible = true
		if _ult_is_expanded:
			_ult_is_expanded = false
			_ult_strip.offset_top = -126 - bot_safe
			_ult_strip.offset_bottom = -56 - bot_safe
			_deck_v.offset_bottom = -168 - bot_safe


func _draw_atb_gauge() -> void:
	var w: float = _atb_bar.size.x
	var h: float = _atb_bar.size.y
	if w <= 10.0:
		return
	var is_frozen: bool = RoguelikeRun.is_frost_frozen()
	var ratio: float = 1.0 if is_frozen else clampf(_time_left / maxf(0.1, _time_max), 0.0, 1.0)
	var can_flash: bool = RoguelikeRun.can_trigger_flash()

	var bar_h: float = 14.0
	var bar_y: float = (h - bar_h) * 0.5
	var track_sb := StyleBoxFlat.new()
	track_sb.bg_color = Color("#E6DFD2")
	track_sb.set_corner_radius_all(7)
	_atb_bar.draw_style_box(track_sb, Rect2(0, bar_y, w, bar_h))

	# 左侧鼠尾草青淡底表示完整「一闪」触发区
	if can_flash and _flash_ratio > 0.01:
		var z_sb := StyleBoxFlat.new()
		z_sb.bg_color = Color("#D2E2DF")
		z_sb.set_corner_radius_all(7)
		_atb_bar.draw_style_box(z_sb, Rect2(0, bar_y, w * _flash_ratio, bar_h))

	var fill_col: Color = ThemeFactory.DUSK_BLUE if is_frozen else (ThemeFactory.CORAL if ratio <= 0.25 else ThemeFactory.SAGE)
	var fill_w: float = maxf(14.0, w * ratio) if ratio > 0.01 else 0.0
	if fill_w > 0.0:
		var f_sb := StyleBoxFlat.new()
		f_sb.bg_color = fill_col
		f_sb.set_corner_radius_all(7)
		_atb_bar.draw_style_box(f_sb, Rect2(0, bar_y, fill_w, bar_h))

	if can_flash and _flash_ratio > 0.01:
		var tx: float = w * _flash_ratio
		_atb_bar.draw_rect(Rect2(tx - 2.0, bar_y - 3.0, 4.0, bar_h + 6.0), ThemeFactory.CARD_WHITE, true)

	if fill_w > 6.0:
		var kx: float = clampf(fill_w, 11.0, w - 11.0)
		_atb_bar.draw_circle(Vector2(kx, bar_y + bar_h * 0.5), 11.0, fill_col)
		_atb_bar.draw_circle(Vector2(kx, bar_y + bar_h * 0.5), 7.0, ThemeFactory.CARD_WHITE)


# --- Wave & Question Loop ---

func _start_wave(idx: int) -> void:
	_wave_idx = idx
	_enemy_template = _waves[idx]
	_enemy_max_hp = int(_enemy_template.get("max_hp", 100))
	_enemy_hp = _enemy_max_hp
	_enemy_max_shield = int(_enemy_template.get("shield", 2))
	_enemy_shield = _enemy_max_shield
	_enemy_broken = false
	_is_first_q_in_combat = true
	_battle_over = false
	_input_locked = false

	# Reset Phase-2 global atmosphere
	if _domain_tint_rect != null:
		_domain_tint_rect.visible = false
	if _domain_particles != null:
		_domain_particles.emitting = false
	if _bg_a != null:
		_bg_a.modulate = Color(0.86, 0.90, 0.98, 1.0)
	if _bg_b != null:
		_bg_b.modulate = Color(0.86, 0.90, 0.98, 1.0)

	var tex: Texture2D = ThemeFactory.load_art(str(_enemy_template.get("tex", "res://assets/v9/enemies/enemy_samurai_paper.png")))
	_enemy_sprite.texture = tex
	var e_sz: float = 330.0
	_enemy_sprite.custom_minimum_size = Vector2(e_sz, e_sz)
	_enemy_sprite.position = Vector2(ENEMY_HOME_X - e_sz * 0.5, GROUND_Y - e_sz * 0.94)
	_enemy_sprite.size = Vector2(e_sz, e_sz)
	_enemy_sprite.pivot_offset = Vector2(e_sz * 0.5, e_sz * 0.94)
	_enemy_sprite.modulate = Color.WHITE

	_enemy_name_lb.text = str(_enemy_template.get("name", "妖灵"))
	if RoguelikeRun.run_mode == "nemesis_boss":
		_floor_chip_lb.text = "宿敌清算 · 首领"
	elif RoguelikeRun.run_mode == "endless":
		_floor_chip_lb.text = "深渊第 %d 层" % (RoguelikeRun.current_floor + 1)
	elif RoguelikeRun.run_mode == "daily":
		_floor_chip_lb.text = "每日 %d/8" % (RoguelikeRun.current_floor + 1)
	elif RoguelikeRun.run_mode in ["unit", "promotion", "skip"]:
		_floor_chip_lb.text = "%s · 第 %d/8 层" % [RoguelikeRun.get_active_run_label(), RoguelikeRun.current_floor + 1]
	else:
		_floor_chip_lb.text = "第 %d/8 层" % (RoguelikeRun.current_floor + 1)
	if _phase2_banner != null:
		_phase2_banner.visible = false
	_hero_hp_trail.max_value = float(maxi(1, RoguelikeRun.hero_max_hp))
	_hero_hp_trail.value = float(RoguelikeRun.hero_hp)
	_enemy_hp_trail.max_value = float(maxi(1, _enemy_max_hp))
	_enemy_hp_trail.value = float(_enemy_hp)
	_update_hud()
	_next_question()


func _next_question(force_type: String = "") -> void:
	if _battle_over:
		return
	_wrong_choice = ""
	_cur_q = RoguelikeRun.generate_question(RoguelikeRun.current_node_type, RoguelikeRun.current_floor, force_type)
	var q_t: String = str(_cur_q.get("type", ""))
	var clip_dur: float = float(_cur_q.get("clip_dur", -1.0))
	if q_t in ["vocab_jp2zh", "audio_blind", "grammar_drill"]:
		VoicePlayer.play_jp(str(_cur_q.get("audio_key", "")), str(_cur_q.get("audio_text", "")))
	if _is_first_q_in_combat:
		_cur_q["base_time"] = RoguelikeRun.get_answer_time_limit(q_t, true, clip_dur)
		_is_first_q_in_combat = false

	_time_max = float(_cur_q.get("base_time", 4.5))
	_time_left = _time_max
	_flash_window_sec = float(_cur_q.get("flash_sec", RoguelikeRun.get_flash_window_sec(q_t, clip_dur)))
	_flash_ratio = clampf(_flash_window_sec / maxf(0.1, _time_max), 0.0, 0.78)
	_question_elapsed_sec = 0.0
	_chunk_wrong_count = 0
	_timer_active = true
	_input_locked = false
	_pending_next_q_timer = -1.0
	_last_tick_timer = 0.0
	_question_lock_until_msec = Time.get_ticks_msec() + 90
	_chunk_picked.clear()
	_eliminated_indices.clear()

	var elim_n: int = RoguelikeRun.get_eliminate_wrong_count()
	if q_t != "chunk_builder" and elim_n > 0:
		var ans_idx: int = int(_cur_q["answer_idx"])
		var wrongs: Array[int] = []
		for i in range((_cur_q["options"] as Array).size()):
			if i != ans_idx:
				wrongs.append(i)
		for _k in range(mini(elim_n, wrongs.size())):
			var pick_i: int = randi() % wrongs.size()
			_eliminated_indices.append(wrongs[pick_i])
			wrongs.remove_at(pick_i)

	if _frost_overlay != null:
		_frost_overlay.visible = RoguelikeRun.is_frost_frozen()
	# A feedback strip belongs to the previous answer. Clear it before the next
	# question so an old explanation can never masquerade as this question's hint.
	if _feedback_bar != null:
		_feedback_bar.visible = false
	_enemy_tag_lb.text = "▲宿敌" if bool(_cur_q.get("is_nemesis", false)) else ""
	_render_question_deck()
	_refresh_ult_synergy_strip()
	if _atb_bar != null:
		_atb_bar.queue_redraw()


func _short_mode_label(q_type: String) -> String:
	match q_type:
		"audio_blind": return "听音盲斩"
		"vocab_zh2jp": return "反向秒斩"
		"context_cloze": return "语境填空"
		"grammar_drill": return "语法句型"
		"chunk_builder": return "语序拼句"
		_: return "一闪识词"


func _render_question_deck() -> void:
	_disconnect_pulse_wave()
	for c in _deck_v.get_children():
		c.queue_free()
	_choice_btns.clear()
	_chunk_btns.clear()
	_chunk_slots_h = null
	_audio_status_lb = null
	_last_voice_playing_state = -1

	var q_type: String = str(_cur_q.get("type", "vocab_jp2zh"))
	var item_id: String = str(_cur_q.get("item_id", ""))
	var is_nem: bool = bool(_cur_q.get("is_nemesis", false))
	var is_rev: bool = bool(_cur_q.get("is_review", false))

	# V9.0 纯白实体特种纸核心题面卡
	var p_card := ThemeFactory.make_paper_card(38, 28, 34, ThemeFactory.CARD_WHITE, ThemeFactory.CORAL if is_nem else ThemeFactory.CARD_BORDER, 22)
	p_card.custom_minimum_size = Vector2(0, 392)
	_deck_v.add_child(p_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	p_card.add_child(pv)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 10)
	pv.add_child(top_r)

	var mode_txt: String = "词汇斩击"
	var badge_bg: Color = ThemeFactory.DUSK_SOFT
	var badge_fg: Color = ThemeFactory.DUSK_BLUE
	if q_type == "audio_blind":
		mode_txt = "听音盲斩"
		badge_bg = ThemeFactory.SAGE_SOFT
		badge_fg = ThemeFactory.SAGE
	elif q_type == "grammar_drill":
		mode_txt = "语法句型"
		badge_bg = ThemeFactory.AMBER_SOFT
		badge_fg = Color("#A57830")
	elif q_type == "context_cloze":
		mode_txt = "语境填空"
		badge_bg = ThemeFactory.SAGE_SOFT
		badge_fg = ThemeFactory.SAGE
	elif q_type == "chunk_builder":
		mode_txt = "语序拼句"
		badge_bg = ThemeFactory.DUSK_SOFT
		badge_fg = ThemeFactory.DUSK_BLUE

	var lv_tag: String = str(_cur_q.get("level", "")).to_upper()
	var pill_str: String = ("%s · %s" % [mode_txt, lv_tag]) if (lv_tag != "" and lv_tag != "PRE") else mode_txt
	var m_chip := PanelContainer.new()
	m_chip.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(badge_bg, Color(0, 0, 0, 0), 999, 18, 7, 0))
	m_chip.add_child(ThemeFactory.make_label(pill_str, 21, badge_fg, true))
	top_r.add_child(m_chip)

	if is_nem:
		var nem_c := PanelContainer.new()
		nem_c.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.CORAL_SOFT, Color(0, 0, 0, 0), 999, 14, 7, 0))
		nem_c.add_child(ThemeFactory.make_label("宿敌", 20, ThemeFactory.CORAL, true))
		top_r.add_child(nem_c)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(sp)
	if is_rev:
		var rev_lb := ThemeFactory.make_label("旧词复温", 18, Color("#A57830"), true)
		rev_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		top_r.add_child(rev_lb)

	# 右上两枚干净纯白微圆钮：喇叭试听 + 收藏星标
	_replay_btn = Button.new()
	_replay_btn.text = ""
	_replay_btn.custom_minimum_size = Vector2(62, 62)
	var r_sb := ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 999, 0, 0, 2, 0, 0.0)
	_replay_btn.add_theme_stylebox_override("normal", r_sb)
	_replay_btn.add_theme_stylebox_override("hover", ThemeFactory.make_paper_card_style(ThemeFactory.SAGE_SOFT, ThemeFactory.SAGE, 999, 0, 0, 2, 0, 0.0))
	_replay_btn.add_theme_stylebox_override("pressed", r_sb)
	var spk_ic := LineIcon.create("speaker", Vector2(30, 30), ThemeFactory.INK_PRIMARY, 2.8, false)
	spk_ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	spk_ic.offset_left = -15
	spk_ic.offset_right = 15
	spk_ic.offset_top = -15
	spk_ic.offset_bottom = 15
	_replay_btn.add_child(spk_ic)
	_replay_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		VoicePlayer.play_jp(str(_cur_q.get("audio_key", "")), str(_cur_q.get("audio_text", "")))
	)
	top_r.add_child(_replay_btn)

	_fav_btn = Button.new()
	_fav_btn.text = ""
	_fav_btn.custom_minimum_size = Vector2(62, 62)
	_fav_btn.add_theme_stylebox_override("normal", r_sb)
	_fav_btn.add_theme_stylebox_override("hover", r_sb)
	_fav_btn.add_theme_stylebox_override("pressed", r_sb)
	_refresh_fav_btn(item_id)
	_fav_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		SaveManager.toggle_wordbook(item_id)
		_refresh_fav_btn(item_id)
	)
	top_r.add_child(_fav_btn)

	# 题面中央主体（极致锐利深靛墨印刷体 + 加深辅助灰字 #475569）
	var body_v := VBoxContainer.new()
	body_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_v.alignment = BoxContainer.ALIGNMENT_CENTER
	body_v.add_theme_constant_override("separation", 8)
	pv.add_child(body_v)

	if q_type == "audio_blind":
		var wave_btn := Button.new()
		wave_btn.flat = true
		wave_btn.custom_minimum_size = Vector2(420, 108)
		wave_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wave_btn.pressed.connect(func() -> void:
			VoicePlayer.play_jp(str(_cur_q.get("audio_key", "")), str(_cur_q.get("audio_text", "")))
		)
		_pulse_wave_ctrl = Control.new()
		_pulse_wave_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_pulse_wave_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pulse_wave_draw_callable = Callable(self, "_draw_audio_blind_wave").bind(_pulse_wave_ctrl)
		_pulse_wave_ctrl.draw.connect(_pulse_wave_draw_callable)
		wave_btn.add_child(_pulse_wave_ctrl)
		body_v.add_child(wave_btn)

		var is_sp: bool = VoicePlayer.is_playing()
		_audio_status_lb = ThemeFactory.make_label("正在播报日语…" if is_sp else "轻触声波重听", 21, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
		body_v.add_child(_audio_status_lb)
	else:
		var reading_txt: String = str(_cur_q.get("prompt_reading", ""))
		var main_txt: String = str(_cur_q.get("prompt_main", ""))
		if reading_txt != "" and reading_txt != main_txt:
			var r_lb := Label.new()
			r_lb.text = reading_txt
			r_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			r_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(false))
			r_lb.add_theme_font_size_override("font_size", 32)
			r_lb.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
			body_v.add_child(r_lb)

		var main_size: int = 104 if (q_type == "vocab_jp2zh" and main_txt.length() <= 4) else (76 if (q_type == "vocab_jp2zh" and main_txt.length() <= 6) else (54 if q_type == "grammar_drill" else (48 if main_txt.length() <= 14 else 38)))
		var main_lb := Label.new()
		main_lb.text = main_txt
		main_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		main_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		main_lb.add_theme_font_override("font", ThemeFactory.get_jp_font(true))
		main_lb.add_theme_font_size_override("font_size", main_size)
		main_lb.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
		body_v.add_child(main_lb)

		var sub_txt: String = str(_cur_q.get("prompt_sub", ""))
		if sub_txt == "" and q_type == "vocab_jp2zh":
			sub_txt = "请选择对应的中文释义"
		if sub_txt != "":
			var sub_lb := ThemeFactory.make_label(sub_txt, 22, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
			sub_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body_v.add_child(sub_lb)

	if q_type == "chunk_builder":
		_build_chunk_answer_area()
	else:
		_build_choice_grid()


func _refresh_fav_btn(item_id: String) -> void:
	if _fav_btn == null:
		return
	for ch in _fav_btn.get_children():
		ch.queue_free()
	var saved: bool = SaveManager.is_in_wordbook(item_id)
	var st := LineIcon.create("star", Vector2(30, 30), ThemeFactory.AMBER if saved else ThemeFactory.INK_SECONDARY, 2.8, saved)
	st.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	st.offset_left = -15
	st.offset_right = 15
	st.offset_top = -15
	st.offset_bottom = 15
	_fav_btn.add_child(st)


func _refresh_voice_btn() -> void:
	if _voice_btn == null:
		return
	var on: bool = VoicePlayer.is_voice_enabled()
	_voice_btn.text = "声" if on else "静"
	ThemeFactory.style_tactical_btn(_voice_btn, "secondary" if on else "disabled", 19, 8.0, 0.0, 2, 2)


func _refresh_bgm_btn() -> void:
	var on: bool = MusicPlayer.is_bgm_enabled()
	if _bgm_btn != null:
		_bgm_btn.text = "♪"
		ThemeFactory.style_tactical_btn(_bgm_btn, "secondary" if on else "disabled", 21, 8.0, 0.0, 2, 2)
	if _pause_bgm_btn != null:
		_pause_bgm_btn.text = "音乐：开" if on else "音乐：关"
		ThemeFactory.style_tactical_btn(_pause_bgm_btn, "sage" if on else "secondary", 20, 10.0, 0.0, 8, 6)


func _disconnect_pulse_wave() -> void:
	if _pulse_wave_ctrl == null:
		_pulse_wave_draw_callable = Callable()
		return
	if _pulse_wave_draw_callable.is_valid() and _pulse_wave_ctrl.draw.is_connected(_pulse_wave_draw_callable):
		_pulse_wave_ctrl.draw.disconnect(_pulse_wave_draw_callable)
	_pulse_wave_ctrl.queue_free()
	_pulse_wave_ctrl = null
	_pulse_wave_draw_callable = Callable()


func _draw_audio_blind_wave(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	var sz: Vector2 = ctrl.size
	var cx: float = sz.x * 0.5
	var cy: float = sz.y * 0.5
	var speaking: bool = VoicePlayer.is_playing()
	var spd: float = 10.0 if speaking else 3.6
	for i in range(-8, 9):
		var env: float = clampf(1.0 - absf(float(i)) / 9.5, 0.22, 1.0)
		var amp: float = (0.35 + 0.65 * absf(sin(_anim_t * spd + float(i) * 0.65))) if speaking else (0.20 + 0.30 * absf(sin(_anim_t * spd + float(i) * 0.55)))
		var bh: float = 12.0 + amp * 82.0 * env
		var bx: float = cx + float(i) * 20.0 - 5.0
		var col: Color = ThemeFactory.TAC_CYAN if absf(float(i)) <= 4 else Color(0.0, 0.68, 0.90, 0.72)
		ctrl.draw_rect(Rect2(bx, cy - bh * 0.5, 10.0, bh), col, true)
		ctrl.draw_rect(Rect2(bx, cy - bh * 0.5, 10.0, 3.0), Color("#FFFFFF"), true)
	ctrl.draw_line(Vector2(20, cy), Vector2(sz.x - 20, cy), Color(0.525, 0.718, 0.788, 0.28), 1.5)


func _build_choice_grid() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_deck_v.add_child(grid)

	var letters: Array[String] = ["A", "B", "C", "D"]
	var opts: Array = _cur_q.get("options", [])
	for i in range(opts.size()):
		var is_elim: bool = _eliminated_indices.has(i)
		var b := Button.new()
		b.text = str(opts[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 174)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var opt_len: int = str(opts[i]).length()
		var f_sz: int = 34 if opt_len <= 10 else (28 if opt_len <= 16 else 24)
		var sb_n := ThemeFactory.make_paper_option_style(ThemeFactory.PAPER_SAND if is_elim else ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER_SOFT if is_elim else ThemeFactory.CARD_BORDER, 28, 24, 18)
		var sb_h := ThemeFactory.make_paper_option_style(Color("#FCF9F3"), ThemeFactory.SAGE, 28, 24, 18)
		var sb_p := ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, ThemeFactory.SAGE, 28, 24, 18, 2, 0, 0.0)
		b.add_theme_stylebox_override("normal", sb_n)
		b.add_theme_stylebox_override("hover", sb_h)
		b.add_theme_stylebox_override("pressed", sb_p)
		b.add_theme_stylebox_override("focus", sb_n)
		b.add_theme_stylebox_override("disabled", sb_n)
		b.add_theme_font_override("font", ThemeFactory.get_font(true))
		b.add_theme_font_size_override("font_size", f_sz)
		b.add_theme_color_override("font_color", ThemeFactory.INK_MUTED if is_elim else ThemeFactory.INK_PRIMARY)
		b.add_theme_color_override("font_hover_color", ThemeFactory.INK_PRIMARY)
		b.add_theme_color_override("font_pressed_color", ThemeFactory.INK_PRIMARY)
		b.add_theme_color_override("font_disabled_color", ThemeFactory.INK_MUTED)
		ThemeFactory.add_press_feedback(b)

		var badge := PanelContainer.new()
		badge.position = Vector2(22, 20)
		badge.custom_minimum_size = Vector2(42, 42)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(Color("#F1ECE2"), Color(0, 0, 0, 0), 14, 0, 0, 0, 0, 0.0))
		var kl := ThemeFactory.make_label(letters[i] if i < letters.size() else str(i + 1), 21, ThemeFactory.INK_SECONDARY, true, HORIZONTAL_ALIGNMENT_CENTER)
		kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(kl)
		b.add_child(badge)

		if is_elim:
			b.disabled = true
			var strike := Control.new()
			strike.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strike.draw.connect(func() -> void:
				var sz: Vector2 = strike.size
				strike.draw_line(Vector2(28, sz.y - 24), Vector2(sz.x - 28, 24), Color(ThemeFactory.CORAL.r, ThemeFactory.CORAL.g, ThemeFactory.CORAL.b, 0.45), 3.0, true)
			)
			b.add_child(strike)

		var ci: int = i
		b.pressed.connect(func() -> void:
			_on_choice_pressed(ci)
		)
		grid.add_child(b)
		_choice_btns.append(b)


func _build_chunk_answer_area() -> void:
	# Keep _deck_v strictly at 2 children (prompt card + this wrapper) so separation=118 never doubles!
	var chunk_wrap := VBoxContainer.new()
	chunk_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chunk_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chunk_wrap.add_theme_constant_override("separation", 14)
	_deck_v.add_child(chunk_wrap)

	var tray := ThemeFactory.make_paper_card(18, 12, 18, ThemeFactory.PAPER_SAND, ThemeFactory.DUSK_BLUE, 4)
	tray.custom_minimum_size = Vector2(0, 96)
	chunk_wrap.add_child(tray)

	var tray_row := HBoxContainer.new()
	tray_row.add_theme_constant_override("separation", 10)
	tray.add_child(tray_row)

	_chunk_slots_h = HBoxContainer.new()
	_chunk_slots_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chunk_slots_h.add_theme_constant_override("separation", 10)
	_chunk_slots_h.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_row.add_child(_chunk_slots_h)

	var reset_b := Button.new()
	reset_b.text = "重排"
	reset_b.custom_minimum_size = Vector2(94, 58)
	reset_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_tactical_btn(reset_b, "secondary", 20, 10.0, 0.0, 8, 6)
	reset_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_chunk_picked.clear()
		_refresh_chunk_slots()
	)
	tray_row.add_child(reset_b)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chunk_wrap.add_child(grid)

	var chunks: Array = _cur_q.get("chunks", [])
	for i in range(chunks.size()):
		var b := Button.new()
		b.text = str(chunks[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 118)
		ThemeFactory.style_tactical_btn(b, "secondary", 30, 20.0, 0.0, 16, 10)
		var ci: int = i
		b.pressed.connect(func() -> void:
			_on_chunk_pressed(ci)
		)
		grid.add_child(b)
		_chunk_btns.append(b)

	_refresh_chunk_slots()


func _refresh_chunk_slots() -> void:
	if _chunk_slots_h == null:
		return
	for c in _chunk_slots_h.get_children():
		c.queue_free()
	var chunks: Array = _cur_q.get("chunks", [])
	if _chunk_picked.is_empty():
		_chunk_slots_h.add_child(ThemeFactory.make_label("按语序连点下方词块", 22, ThemeFactory.TXT_SECONDARY, true))
	else:
		for idx in _chunk_picked:
			_chunk_slots_h.add_child(ThemeFactory.make_chamfer_chip(str(chunks[idx]), ThemeFactory.TAC_GOLD, Color(0.10, 0.14, 0.24, 0.96), 28))
	for i in range(_chunk_btns.size()):
		var used: bool = _chunk_picked.has(i)
		_chunk_btns[i].disabled = used
		_chunk_btns[i].modulate = Color(0.55, 0.62, 0.72, 0.40) if used else Color.WHITE


func _on_chunk_pressed(idx: int) -> void:
	if _input_locked or _paused or _battle_over or _overlay_root.visible or _chunk_picked.has(idx):
		return
	if Time.get_ticks_msec() < _question_lock_until_msec:
		return
	var chunks: Array = _cur_q.get("chunks", [])
	var expected: Array = _cur_q.get("chunk_answer", [])
	var next_pos: int = _chunk_picked.size()
	if next_pos >= expected.size():
		return
	if str(chunks[idx]) == str(expected[next_pos]):
		SynthAudio.play_tap()
		_chunk_picked.append(idx)
		_refresh_chunk_slots()
		if _chunk_picked.size() == expected.size():
			_resolve_correct()
	else:
		SynthAudio.play_wrong()
		_wrong_choice = "第 %d 块 · %s" % [next_pos + 1, chunks[idx]]
		_chunk_wrong_count += 1
		_time_left = maxf(0.0, _time_left - 1.0)
		var btn: Button = _chunk_btns[idx]
		var ox: float = btn.position.x
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		btn.modulate = Color("#FF6B84")
		tw.tween_property(btn, "position:x", ox - 12.0, 0.05)
		tw.tween_property(btn, "position:x", ox + 12.0, 0.05)
		tw.tween_property(btn, "position:x", ox, 0.06)
		tw.tween_property(btn, "modulate", Color.WHITE, 0.12)
		if _chunk_wrong_count >= 2:
			_resolve_wrong_or_timeout(false)
		elif _time_left <= 0.0:
			_resolve_wrong_or_timeout(true)
		else:
			_show_feedback_text("语序有误！-1.0s（再错 1 次判负）", ThemeFactory.TAC_CRIMSON)


func _on_choice_pressed(idx: int) -> void:
	if _input_locked or _paused or _tutorial_active or _battle_over or _overlay_root.visible:
		return
	if Time.get_ticks_msec() < _question_lock_until_msec:
		return
	if _eliminated_indices.has(idx):
		return
	var ans_idx: int = int(_cur_q.get("answer_idx", 0))
	if idx == ans_idx:
		_flash_choice_border(idx, ThemeFactory.TAC_GOLD)
		_resolve_correct()
	else:
		_wrong_choice = str(_cur_q.options[idx])
		_flash_choice_border(idx, ThemeFactory.TAC_CRIMSON)
		_resolve_wrong_or_timeout(false)


func _flash_choice_border(idx: int, col: Color) -> void:
	if idx < 0 or idx >= _choice_btns.size():
		return
	var bg_c: Control = _choice_btns[idx].get_node_or_null("_ChamferBg") as Control
	if bg_c == null:
		return
	if bg_c is Panel:
		var old_sb := (bg_c as Panel).get_theme_stylebox("panel")
		if old_sb is StyleBoxFlat:
			var nsb: StyleBoxFlat = (old_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			nsb.border_color = col
			nsb.set_border_width_all(3)
			(bg_c as Panel).add_theme_stylebox_override("panel", nsb)
	elif bg_c.material is ShaderMaterial:
		var m := bg_c.material as ShaderMaterial
		m.set_shader_parameter("border_color", col)
		m.set_shader_parameter("border_width", 3.2)
		m.set_shader_parameter("accent_color", col)


func _resolve_correct() -> void:
	if _input_locked:
		return
	_dismiss_flash_hint_bubble()
	_timer_active = false
	_input_locked = true
	var was_frozen: bool = RoguelikeRun.is_frost_frozen()
	# V5.1 P0-4 & P0-5: Wall-clock flash judgment decoupled from charge_rate & steady pace!
	var is_flash: bool = RoguelikeRun.can_trigger_flash() and (was_frozen or _question_elapsed_sec <= _flash_window_sec)
	if was_frozen:
		RoguelikeRun.consume_frost_freeze_question()
		if _frost_overlay != null:
			_frost_overlay.visible = RoguelikeRun.is_frost_frozen()
	var is_nem: bool = bool(_cur_q.get("is_nemesis", false))
	var q_type: String = str(_cur_q.get("type", "vocab_jp2zh"))
	var is_boss_now: bool = bool(_enemy_template.get("is_boss", false))

	var rec_out: Dictionary = RoguelikeRun.record_question_outcome(str(_cur_q.get("item_id", "")), true, is_flash)

	# V5.1 P0-1: Compute attack damage using was_broken BEFORE breaking shield on this hit!
	var was_broken: bool = _enemy_broken
	var prev_enemy_hp: int = _enemy_hp
	var dmg_res: Dictionary = RoguelikeRun.compute_attack_damage(is_flash, is_nem, q_type, _enemy_hp, _enemy_max_hp, was_broken, _is_boss_or_elite, is_boss_now)

	var sh_dmg: int = RoguelikeRun.get_shield_break_amount(q_type, is_flash) + int(dmg_res.get("extra_shield_break", 0))
	var just_broke: bool = false
	if _enemy_shield > 0:
		_enemy_shield = maxi(0, _enemy_shield - sh_dmg)
		if _enemy_shield == 0:
			_enemy_broken = true
			just_broke = true
			if RoguelikeRun.phase2_active and RoguelikeRun.phase2_domain_id == "domain_tsukuyomi_eclipse" and q_type in ["context_cloze", "chunk_builder", "audio_blind"]:
				RoguelikeRun.phase2_barrier_broken = true

	var dmg: int = int(dmg_res["damage"])
	var is_crit: bool = bool(dmg_res["is_crit"])
	var tags: Array = dmg_res.get("tags", [])
	if bool(rec_out.get("frost_shield_gained", false)):
		tags.append("玄冰+1盾")
	_enemy_hp = maxi(0, _enemy_hp - dmg)
	if _enemy_hp < prev_enemy_hp:
		_enemy_hp_trail_delay = 0.35

	if RoguelikeRun.phase2_active and RoguelikeRun.phase2_domain_id in ["domain_shuten_feast", "domain_orochi_tide"] and _enemy_hp > 0:
		RoguelikeRun.phase2_q_counter += 1
		if RoguelikeRun.phase2_q_counter % 2 == 0:
			_enemy_shield = mini(_enemy_max_shield, _enemy_shield + 1)
			_enemy_broken = (_enemy_shield == 0)

	# V5.1 P0-6: Boss Phase 2 triggers at 60% HP WITH fatal lock at 1 HP!
	if is_boss_now and _enemy_template.has("phase2_domain") and not RoguelikeRun.phase2_active and (float(_enemy_hp) <= float(_enemy_max_hp) * 0.60 or _enemy_hp <= 0):
		if _enemy_hp <= 0:
			_enemy_hp = 1
		_trigger_boss_phase2(_enemy_template["phase2_domain"])

	SynthAudio.play_combo_ok(RoguelikeRun.combo, is_flash)
	if q_type in ["context_cloze", "chunk_builder"]:
		VoicePlayer.play_jp(str(_cur_q.get("audio_key", "")), str(_cur_q.get("audio_text", "")))
	_show_micro_feedback(true, is_flash, tags)
	_play_attack_fx(dmg, is_flash, is_crit, just_broke, dmg_res)
	_update_hud()
	_refresh_ult_synergy_strip()

	_pending_next_q_is_flash = is_flash
	_pending_next_q_timer = 0.46 if is_flash else 0.36


func _resolve_wrong_or_timeout(is_timeout: bool) -> void:
	if _input_locked:
		return
	_dismiss_flash_hint_bubble()
	_timer_active = false
	_input_locked = true
	if RoguelikeRun.is_frost_frozen():
		RoguelikeRun.consume_frost_freeze_question()
		if _frost_overlay != null:
			_frost_overlay.visible = RoguelikeRun.is_frost_frozen()
	var reason: String = "timeout" if is_timeout else "wrong_choice"
	var prev_hero_hp: int = RoguelikeRun.hero_hp
	var outcome: Dictionary = RoguelikeRun.record_question_outcome(str(_cur_q.get("item_id", "")), false, false, reason)
	if RoguelikeRun.hero_hp < prev_hero_hp:
		_hero_hp_trail_delay = 0.35

	var undying: bool = bool(outcome.get("undying_triggered", false))
	if undying:
		_show_feedback_text("🔥【不灭修罗身】锁血 1 HP · +2 护盾 · 奥义全满！", ThemeFactory.TAC_GOLD)
		_play_ult_screen_flash(Color(0.90, 0.16, 0.22, 0.52))
		SynthAudio.play_ultimate_burst("revenge")
	else:
		_show_micro_feedback(false, false, [])
	_play_enemy_strike_fx(bool(outcome["shielded"]), int(outcome["took_dmg"]))
	_update_hud()
	_refresh_ult_synergy_strip()

	if bool(outcome["dead"]):
		_battle_over = true
		_show_memory_card(is_timeout, func() -> void:
			RoguelikeRun.finish_run(false)
			open_summary_modal(false)
		)
		return

	_show_memory_card(is_timeout, func() -> void:
		_next_question()
	)


func _handle_wave_cleared(is_flash_kill: bool) -> void:
	var was_ambush: bool = RoguelikeRun.event_ambush_pending or RoguelikeRun.event_ambush_active
	var gold_gained: int = RoguelikeRun.on_enemy_killed(is_flash_kill, was_ambush)
	_show_feedback_text("击破！+%d 金币 · 连击 ×%d" % [gold_gained, RoguelikeRun.combo], ThemeFactory.TAC_GOLD)

	if _wave_idx + 1 < _waves.size():
		_start_wave(_wave_idx + 1)
		return

	_battle_over = true
	RoguelikeRun.event_ambush_pending = false
	RoguelikeRun.event_ambush_active = false
	RoguelikeRun.complete_current_node()
	var dropped_relic: Dictionary = {}
	if RoguelikeRun.run_mode != "nemesis_boss" and (RoguelikeRun.current_node_type in ["elite", "boss"] or was_ambush):
		dropped_relic = RoguelikeRun.grant_elite_or_boss_relic()

	if was_ambush and RoguelikeRun.run_mode != "endless" and RoguelikeRun.current_node_type != "boss":
		open_ambush_clear_modal(dropped_relic, gold_gained)
	elif RoguelikeRun.run_mode == "endless":
		open_blessing_draft()
	elif RoguelikeRun.current_node_type == "boss":
		RoguelikeRun.finish_run(true)
		open_summary_modal(true)
	else:
		open_blessing_draft()


func open_ambush_clear_modal(dropped_relic: Dictionary, gold_gained: int) -> void:
	_timer_active = false
	_input_locked = true
	_clear_overlay()
	_overlay_root.visible = true

	var seal := ColorRect.new()
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.color = Color(0.020, 0.026, 0.048, 0.90)
	_overlay_root.add_child(seal)

	var card := ThemeFactory.make_chamfer_panel(28, 26, {
		"bg": Color(0.055, 0.072, 0.118, 0.98),
		"border": ThemeFactory.TAC_GOLD,
		"chamfer": 20.0,
		"accent_bar": 6.0,
		"accent_color": ThemeFactory.TAC_GOLD,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -380
	card.offset_right = 380
	card.offset_top = -220
	card.offset_bottom = 220
	_overlay_root.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	v.add_child(ThemeFactory.make_label("伏击击破 · 宝匣开启", 34, ThemeFactory.TAC_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
	var r_txt: String = "获得遗物「%s」" % str(dropped_relic.get("name", "")) if not dropped_relic.is_empty() else "遗物已集齐"
	v.add_child(ThemeFactory.make_label("精英赏金 +%d 金币  ·  %s" % [gold_gained, r_txt], 22, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
	if not dropped_relic.is_empty():
		var d_lb := ThemeFactory.make_label(str(dropped_relic.get("desc", "")), 19, ThemeFactory.TXT_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
		d_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d_lb)

	var ok_b := Button.new()
	ok_b.text = "收下并返回塔图"
	ok_b.custom_minimum_size = Vector2(360, 80)
	ok_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_tactical_btn(ok_b, "primary", 24, 14.0, 0.7, 20, 10)
	ok_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	v.add_child(ok_b)


# --- Process Loop ---

func _process(delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	if _hitstop_until_usec > 0 and now_usec >= _hitstop_until_usec:
		Engine.time_scale = _hitstop_prev_scale
		_hitstop_until_usec = 0

	if _trauma > 0.0:
		var rdt: float = clampf(float(now_usec - _shake_last_usec) / 1_000_000.0, 0.0, 0.1)
		_shake_last_usec = now_usec
		_trauma = maxf(0.0, _trauma - 2.8 * rdt)
		var sh: float = _trauma * _trauma
		_shake_t += rdt * 38.0
		_stage_pivot.position = Vector2(sin(_shake_t * 1.7) * 18.0, sin(_shake_t * 2.3) * 12.0) * sh
	elif _stage_pivot != null and _stage_pivot.position != Vector2.ZERO:
		_stage_pivot.position = Vector2.ZERO

	if _paused or _tutorial_active:
		return

	_anim_t += delta
	_fx_redraw_acc += delta
	var do_fx_redraw: bool = false
	if _fx_redraw_acc >= 0.05:
		_fx_redraw_acc = 0.0
		do_fx_redraw = true

	if _pulse_wave_ctrl != null and do_fx_redraw:
		_pulse_wave_ctrl.queue_redraw()
	if _audio_status_lb != null:
		var is_sp_now: bool = VoicePlayer.is_playing()
		var sp_state: int = 1 if is_sp_now else 0
		if sp_state != _last_voice_playing_state:
			_last_voice_playing_state = sp_state
			_audio_status_lb.text = "正在播报日语…" if is_sp_now else "轻触声波重听"
			_audio_status_lb.add_theme_color_override("font_color", ThemeFactory.TAC_CYAN if is_sp_now else ThemeFactory.TXT_SECONDARY)

	# Use one continuous source image. Mirrored tile scrolling created a hard
	# seam at the mobile tile boundary.
	_bg_scroll_x = 0.0

	var hero_target_y: float = (GROUND_Y - _hero_sprite.size.y * 0.94) + sin(_anim_t * 3.1) * 4.0
	if absf(_hero_sprite.position.y - hero_target_y) > 0.15:
		_hero_sprite.position.y = hero_target_y

	if _parry_fx_t >= 0.0 and not _preview_freeze_parry:
		_parry_fx_t += delta / 0.34
		if _parry_fx_t >= 1.0:
			_parry_fx_t = -1.0
			if _parry_clash_ctrl != null:
				_parry_clash_ctrl.queue_redraw()
		elif do_fx_redraw and _parry_clash_ctrl != null:
			_parry_clash_ctrl.queue_redraw()

	if _fever_aura_ctrl != null:
		var combo_aura: bool = RoguelikeRun.combo >= 5
		if _fever_aura_ctrl.visible != combo_aura:
			_fever_aura_ctrl.visible = combo_aura
		if combo_aura and do_fx_redraw:
			_fever_aura_ctrl.queue_redraw()
		if _aura_particles != null:
			var want_emit: bool = RoguelikeRun.combo >= 5
			if want_emit:
				var dom_sm: Dictionary = BlessingCatalog.get_synergy_meta(RoguelikeRun.get_dominant_archetype())
				if _aura_particles.color != dom_sm["aura_color"]:
					_aura_particles.color = dom_sm["aura_color"]
				var want_amt: int = 24 if RoguelikeRun.combo >= 10 else 14
				if _aura_particles.amount != want_amt:
					_aura_particles.amount = want_amt
			if _aura_particles.emitting != want_emit:
				_aura_particles.emitting = want_emit

	if _frost_overlay != null and _frost_overlay.visible and do_fx_redraw:
		_frost_overlay.queue_redraw()

	if _ult_banner != null and _ult_banner.visible:
		_ult_banner_timer -= delta
		if _ult_banner_timer <= 0.0:
			_ult_banner.visible = false

	if _phase2_banner != null and _phase2_banner.visible:
		_phase2_banner_timer -= delta
		if _phase2_banner_timer <= 0.0:
			_phase2_banner.visible = false

	if _memory_card != null and _memory_card.visible:
		_memory_guard_timer = maxf(0.0, _memory_guard_timer - delta)
		_memory_timer -= delta
		if _memory_timer <= 0.0:
			_dismiss_memory_card()

	if _pending_next_q_timer >= 0.0 and not _battle_over:
		_pending_next_q_timer -= delta
		if _pending_next_q_timer < 0.0:
			_pending_next_q_timer = -1.0
			if _enemy_hp <= 0:
				_handle_wave_cleared(_pending_next_q_is_flash)
			else:
				_next_question()

	if _enemy_hp_trail != null and _enemy_hp_bar != null:
		if _enemy_hp_trail_delay > 0.0:
			_enemy_hp_trail_delay -= delta
		elif _enemy_hp_trail.value > _enemy_hp_bar.value:
			_enemy_hp_trail.value = maxf(_enemy_hp_bar.value, _enemy_hp_trail.value - delta * float(_enemy_max_hp) * 1.15)
		else:
			_enemy_hp_trail.value = _enemy_hp_bar.value
	if _hero_hp_trail != null and _hero_hp_bar != null:
		if _hero_hp_trail_delay > 0.0:
			_hero_hp_trail_delay -= delta
		elif _hero_hp_trail.value > _hero_hp_bar.value:
			_hero_hp_trail.value = maxf(_hero_hp_bar.value, _hero_hp_trail.value - delta * float(RoguelikeRun.hero_max_hp) * 1.15)
		else:
			_hero_hp_trail.value = _hero_hp_bar.value

	if _timer_active and not _battle_over:
		var is_frozen: bool = RoguelikeRun.is_frost_frozen()
		var charge_rate: float = 0.0 if is_frozen else RoguelikeRun.get_enemy_charge_rate()
		var is_slowed: bool = (not is_frozen) and (charge_rate < 0.99)
		if _atb_slow_lb != null:
			var want_slow_vis: bool = is_slowed or is_frozen
			var want_slow_vis_i: int = 1 if want_slow_vis else 0
			var want_slow_txt: String = "冻结" if is_frozen else "减速"
			if want_slow_vis_i != _last_slow_visible:
				_last_slow_visible = want_slow_vis_i
				_atb_slow_lb.visible = want_slow_vis
			if want_slow_txt != _last_slow_text:
				_last_slow_text = want_slow_txt
				_atb_slow_lb.text = want_slow_txt
		if not is_frozen:
			_time_left = maxf(0.0, _time_left - delta * charge_rate)
			_question_elapsed_sec += delta
		var ratio: float = 1.0 if is_frozen else clampf(_time_left / maxf(0.1, _time_max), 0.0, 1.0)
		var elapsed: float = 0.0 if is_frozen else (1.0 - ratio)

		var boss_enraged: bool = (_is_boss_or_elite and _enemy_max_hp > 0 and float(_enemy_hp) / float(_enemy_max_hp) <= 0.35)
		MusicPlayer.set_tension(boss_enraged or (not is_frozen and ratio <= 0.25))

		if not is_frozen and ratio <= 0.20 and ratio > 0.0:
			_last_tick_timer -= delta
			if _last_tick_timer <= 0.0:
				_last_tick_timer = 0.48
				SynthAudio.play_tick_danger()
		else:
			_last_tick_timer = 0.0

		var want_atb_txt: String = "时间冻结" if is_frozen else ("一闪窗口 · %.1fs" % _time_left)
		if want_atb_txt != _last_atb_label_text:
			_last_atb_label_text = want_atb_txt
			_atb_time_lb.text = want_atb_txt
		var atb_state: int = 0 if is_frozen else (1 if ratio <= 0.25 else (2 if elapsed <= _flash_ratio else 3))
		if atb_state != _last_atb_label_state:
			_last_atb_label_state = atb_state
			match atb_state:
				0: _atb_time_lb.add_theme_color_override("font_color", Color("#9CF6FF"))
				1: _atb_time_lb.add_theme_color_override("font_color", ThemeFactory.TAC_CRIMSON)
				2: _atb_time_lb.add_theme_color_override("font_color", ThemeFactory.TAC_CYAN)
				_: _atb_time_lb.add_theme_color_override("font_color", ThemeFactory.TAC_EMERALD)

		_atb_redraw_acc += delta
		if _atb_redraw_acc >= 0.033:
			_atb_redraw_acc = 0.0
			_atb_bar.queue_redraw()

		var base_h: float = _enemy_sprite.size.y
		var creep_x: float = ENEMY_HOME_X - _enemy_sprite.size.x * 0.5 - elapsed * 135.0
		var jitter_x: float = sin(_anim_t * 48.0) * 5.0 if (not is_frozen and ratio <= 0.25) else 0.0
		_enemy_sprite.position.x = creep_x + jitter_x
		var enemy_target_y: float = (GROUND_Y - base_h * 0.94) + sin(_anim_t * 4.5) * 4.0
		if absf(_enemy_sprite.position.y - enemy_target_y) > 0.15:
			_enemy_sprite.position.y = enemy_target_y
		_enemy_shadow.position.x = creep_x + _enemy_sprite.size.x * 0.5 - _enemy_shadow.size.x * 0.5
		if is_frozen:
			_enemy_sprite.rotation = 0.0
			_enemy_sprite.modulate = Color(0.74, 0.92, 1.0, 1.0)
		elif ratio <= 0.30:
			var red_t: float = clampf((0.30 - ratio) / 0.30, 0.0, 1.0)
			var red_pulse: float = 0.55 + 0.45 * sin(_anim_t * 16.0)
			_enemy_sprite.rotation = -0.085 * red_t
			_enemy_sprite.modulate = Color.WHITE.lerp(Color(1.0, 0.42, 0.46, 1.0), red_t * (0.65 + 0.35 * red_pulse))
		else:
			_enemy_sprite.rotation = 0.0
			_enemy_sprite.modulate = Color.WHITE
		if _enemy_telegraph_ctrl != null and do_fx_redraw:
			_enemy_telegraph_ctrl.queue_redraw()

		if not is_frozen and _time_left <= 0.0:
			_resolve_wrong_or_timeout(true)


# --- VFX & Game Feel ---

func _trigger_hitstop(duration_sec: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var now_usec: int = Time.get_ticks_usec()
	if _hitstop_until_usec == 0:
		_hitstop_prev_scale = Engine.time_scale
	_hitstop_until_usec = maxi(_hitstop_until_usec, now_usec + int(duration_sec * 1_000_000.0))
	Engine.time_scale = 0.08


func _add_trauma(amount: float) -> void:
	if _trauma <= 0.0:
		_shake_last_usec = Time.get_ticks_usec()
	_trauma = minf(1.0, _trauma + amount)


func _trigger_razor_slash_arc(keep_frozen: bool = false) -> void:
	if _slash_blade_arc == null:
		return
	var dom_sm: Dictionary = BlessingCatalog.get_synergy_meta(RoguelikeRun.get_dominant_archetype())
	var col: Color = dom_sm["aura_color"]
	_slash_blade_arc.default_color = Color(col.r, col.g, col.b, 0.88)
	var pts := PackedVector2Array()
	for k in range(18):
		var t: float = float(k) / 17.0
		var sx: float = lerpf(560.0, 965.0, t)
		var sy: float = lerpf(GROUND_Y - 125.0, GROUND_Y - 350.0, t) - sin(t * PI) * 58.0
		pts.append(Vector2(sx, sy))
	_slash_blade_arc.points = pts
	var core_l := _slash_blade_arc.get_node_or_null("Core") as Line2D
	if core_l != null:
		core_l.points = pts
	_slash_blade_arc.modulate = Color(1, 1, 1, 1)
	_slash_blade_arc.visible = true
	if not keep_frozen:
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_interval(0.08)
		tw.tween_property(_slash_blade_arc, "modulate:a", 0.0, 0.22)
		tw.tween_callback(func() -> void: _slash_blade_arc.visible = false)


func _play_attack_fx(dmg: int, is_flash: bool, is_crit: bool, just_broke: bool, dmg_res: Dictionary = {}) -> void:
	SynthAudio.play_slash()
	_trigger_razor_slash_arc(false)
	if just_broke:
		_play_vfx(_vfx_break)
		SynthAudio.play_shield_break()
	if _hit_sparks != null:
		_hit_sparks.restart()
		_hit_sparks.emitting = true

	var thunder_dmg: int = int(dmg_res.get("thunder_dmg", 0))
	var flash_heal: int = int(dmg_res.get("flash_heal", 0))
	var nem_heal: int = int(dmg_res.get("nemesis_heal", 0))
	var sakura_on: bool = bool(dmg_res.get("sakura_triggered", false))
	var revenge_on: bool = bool(dmg_res.get("revenge_triggered", false))

	if thunder_dmg > 0 and _thunder_line != null:
		SynthAudio.play_thunder()
		var tx: float = ENEMY_HOME_X - 18.0
		var bolt_pts := PackedVector2Array([
			Vector2(tx + randf_range(-20, 20), 65),
			Vector2(tx - 44, 215),
			Vector2(tx + 34, 345),
			Vector2(tx - 26, 485),
			Vector2(tx + 8, GROUND_Y - 125),
		])
		_thunder_line.points = bolt_pts
		var tc_node: Line2D = _thunder_line.get_node_or_null("Core") as Line2D
		if tc_node != null:
			tc_node.points = bolt_pts
		_thunder_line.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_thunder_line.visible = true
		var tw_t := create_tween()
		tw_t.set_ignore_time_scale(true)
		tw_t.tween_property(_thunder_line, "modulate:a", 0.0, 0.28)
		tw_t.tween_callback(func() -> void: _thunder_line.visible = false)
		if _sub_pop_label != null:
			_sub_pop_label.text = "雷鸣 +%d" % thunder_dmg
			_sub_pop_label.position = Vector2(675, GROUND_Y - 170)
			_sub_pop_label.modulate.a = 1.0
			_sub_pop_label.visible = true
			var tw_sp := create_tween()
			tw_sp.set_ignore_time_scale(true)
			tw_sp.tween_property(_sub_pop_label, "position:y", GROUND_Y - 225, 0.32)
			tw_sp.tween_property(_sub_pop_label, "modulate:a", 0.0, 0.22)
			tw_sp.tween_callback(func() -> void: _sub_pop_label.visible = false)

	if sakura_on and _sakura_arc != null:
		SynthAudio.play_sakura_wave()
		var arc_pts := PackedVector2Array()
		for k in range(21):
			var t: float = float(k) / 20.0
			arc_pts.append(Vector2(lerpf(85.0, 1015.0, t), GROUND_Y - 230.0 - sin(t * PI) * 145.0))
		_sakura_arc.points = arc_pts
		var sc_node: Line2D = _sakura_arc.get_node_or_null("Core") as Line2D
		if sc_node != null:
			sc_node.points = arc_pts
		_sakura_arc.modulate = Color(1, 1, 1, 0.96)
		_sakura_arc.visible = true
		var tw_sa := create_tween()
		tw_sa.set_ignore_time_scale(true)
		tw_sa.tween_property(_sakura_arc, "modulate:a", 0.0, 0.38)
		tw_sa.tween_callback(func() -> void: _sakura_arc.visible = false)
		if _sakura_petals != null:
			_sakura_petals.restart()
			_sakura_petals.emitting = true

	if revenge_on and _revenge_banner != null:
		SynthAudio.play_revenge_kill()
		_revenge_banner.modulate.a = 1.0
		_revenge_banner.scale = Vector2(1.18, 1.18)
		_revenge_banner.visible = true
		var tw_rv := create_tween()
		tw_rv.set_ignore_time_scale(true)
		tw_rv.tween_property(_revenge_banner, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_rv.tween_interval(0.32)
		tw_rv.tween_property(_revenge_banner, "modulate:a", 0.0, 0.25)
		tw_rv.tween_callback(func() -> void: _revenge_banner.visible = false)

	var total_heal: int = flash_heal + nem_heal
	if total_heal > 0 and _heal_pop_label != null:
		_heal_pop_label.text = "+%d HP" % total_heal
		_heal_pop_label.position = Vector2(55, GROUND_Y - 380)
		_heal_pop_label.modulate.a = 1.0
		_heal_pop_label.visible = true
		var tw_hp := create_tween()
		tw_hp.set_ignore_time_scale(true)
		tw_hp.tween_property(_heal_pop_label, "position:y", GROUND_Y - 420, 0.42)
		tw_hp.tween_property(_heal_pop_label, "modulate:a", 0.0, 0.24)
		tw_hp.tween_callback(func() -> void: _heal_pop_label.visible = false)

	var hx_home: float = HERO_HOME_X - _hero_sprite.size.x * 0.5
	var dash_dist: float = 215.0 if is_flash else 145.0
	if is_flash:
		SynthAudio.play_parry_clash()
		_spawn_hero_afterimages(hx_home + dash_dist, dash_dist)
		_trigger_parry_clash_fx(Vector2(575.0, GROUND_Y - 225.0))
		_trigger_stage_zoom_punch(1.06, 0.22)
	var tw_h := create_tween()
	tw_h.set_ignore_time_scale(true)
	tw_h.tween_property(_hero_sprite, "position:x", hx_home + dash_dist, 0.065).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw_h.tween_property(_hero_sprite, "position:x", hx_home, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var ex_now: float = _enemy_sprite.position.x
	_enemy_sprite.modulate = Color(2.8, 2.8, 2.8, 1.0)
	var tw_e := create_tween()
	tw_e.set_ignore_time_scale(true)
	tw_e.tween_property(_enemy_sprite, "position:x", ex_now + 36.0, 0.06)
	tw_e.parallel().tween_property(_enemy_sprite, "modulate", Color.WHITE, 0.09)
	tw_e.tween_property(_enemy_sprite, "position:x", ex_now, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if is_flash:
		_dmg_label.text = "一闪！\n-%d" % dmg
		_dmg_label.add_theme_font_size_override("font_size", 64)
		_dmg_label.add_theme_color_override("font_color", ThemeFactory.TAC_CYAN)
		_trigger_hitstop(0.055)
		_add_trauma(0.78)
	elif is_crit:
		_dmg_label.text = "暴击！-%d" % dmg
		_dmg_label.add_theme_font_size_override("font_size", 66)
		_dmg_label.add_theme_color_override("font_color", ThemeFactory.TAC_GOLD)
		_add_trauma(0.45)
	else:
		_dmg_label.text = "-%d" % dmg
		_dmg_label.add_theme_font_size_override("font_size", 58)
		_dmg_label.add_theme_color_override("font_color", ThemeFactory.TAC_GOLD)
		_add_trauma(0.25)

	_dmg_label.position = Vector2(510, GROUND_Y - 455)
	_dmg_label.modulate.a = 1.0
	_dmg_label.visible = true
	var tw_d := create_tween()
	tw_d.set_ignore_time_scale(true)
	tw_d.tween_property(_dmg_label, "position:y", GROUND_Y - 505, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_d.tween_interval(0.22)
	tw_d.tween_property(_dmg_label, "modulate:a", 0.0, 0.20)
	tw_d.tween_callback(func() -> void: _dmg_label.visible = false)


func _play_enemy_strike_fx(shielded: bool, dmg: int) -> void:
	if shielded:
		SynthAudio.play_shield_break()
		if _shield_shards != null:
			_shield_shards.restart()
			_shield_shards.emitting = true
	else:
		SynthAudio.play_wrong()
	_add_trauma(0.55 if not shielded else 0.34)

	var ex_home: float = _enemy_sprite.position.x
	var tw_e := create_tween()
	tw_e.set_ignore_time_scale(true)
	tw_e.tween_property(_enemy_sprite, "position:x", HERO_HOME_X - 40.0, 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw_e.tween_property(_enemy_sprite, "position:x", ex_home, 0.22)

	var hx_home: float = HERO_HOME_X - _hero_sprite.size.x * 0.5
	_hero_sprite.modulate = Color(2.6, 2.6, 2.6, 1.0) if not shielded else Color(0.55, 0.90, 1.0, 1.0)
	var tw_h := create_tween()
	tw_h.set_ignore_time_scale(true)
	tw_h.tween_property(_hero_sprite, "position:x", hx_home - 28.0, 0.06)
	tw_h.parallel().tween_property(_hero_sprite, "modulate", Color(1.0, 0.45, 0.45, 1.0) if not shielded else Color.WHITE, 0.08)
	tw_h.tween_property(_hero_sprite, "position:x", hx_home, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_h.parallel().tween_property(_hero_sprite, "modulate", Color.WHITE, 0.22)

	_dmg_label.text = ("破防" if RoguelikeRun.has_blessing("revenge_shield") else "护盾格挡") if shielded else ("−%d HP" % dmg)
	_dmg_label.add_theme_font_size_override("font_size", 42 if shielded else 50)
	_dmg_label.add_theme_color_override("font_color", ThemeFactory.TAC_CYAN if shielded else ThemeFactory.TAC_CRIMSON)
	_dmg_label.position = Vector2(180, GROUND_Y - 320)
	_dmg_label.modulate.a = 1.0
	_dmg_label.visible = true
	var tw_d := create_tween()
	tw_d.set_ignore_time_scale(true)
	tw_d.tween_interval(0.35)
	tw_d.tween_property(_dmg_label, "modulate:a", 0.0, 0.25)
	tw_d.tween_callback(func() -> void: _dmg_label.visible = false)


func _show_micro_feedback(ok: bool, is_flash: bool, tags: Array) -> void:
	var exp_txt: String = str(_cur_q.get("explain_short", ""))
	if ok:
		var prefix: String = "一闪 · " if is_flash else "✓ "
		if not tags.is_empty():
			prefix += "[" + "/".join(PackedStringArray(tags)) + "] "
		_show_feedback_text(prefix + exp_txt, ThemeFactory.TAC_EMERALD if not is_flash else ThemeFactory.TAC_CYAN)
	else:
		_show_feedback_text(("宿敌 · " if bool(_cur_q.get("is_nemesis", false)) else "答错 · ") + exp_txt, ThemeFactory.TAC_CRIMSON)


func _show_feedback_text(txt: String, col: Color) -> void:
	_feedback_lb.text = txt
	_feedback_lb.add_theme_color_override("font_color", col)
	_feedback_bar.visible = true


func _show_memory_card(is_timeout: bool, on_done: Callable) -> void:
	_pending_after_memory = on_done
	_memory_timer = 3.0
	_memory_guard_timer = 0.15
	if _memory_card != null:
		_memory_card.queue_free()

	_memory_card = Control.new()
	_memory_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_memory_card.z_index = 45
	add_child(_memory_card)

	var mem_scrim := ColorRect.new()
	mem_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mem_scrim.color = Color(0.965, 0.949, 0.918, 0.72)
	mem_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memory_card.add_child(mem_scrim)

	var btn_bg := Button.new()
	btn_bg.flat = true
	btn_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn_bg.pressed.connect(func() -> void:
		if _memory_guard_timer <= 0.0:
			_dismiss_memory_card()
	)
	_memory_card.add_child(btn_bg)

	var panel := ThemeFactory.make_paper_card(32, 32, 32, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 20)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -458
	panel.offset_right = 458
	panel.offset_top = -152
	panel.offset_bottom = 260
	_memory_card.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	Review.line(v, "超时 · 再看一眼" if is_timeout else "答错 · 再看一眼", ThemeFactory.CORAL)
	var info := ThemeFactory.make_label(_cur_q.get("explain_short", ""), 32, ThemeFactory.INK_PRIMARY, true)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.max_lines_visible = 3
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(info)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	Review.button(h, "为什么错", true).pressed.connect(_expand_mistake.bind(is_timeout))
	Review.button(h, "继续").pressed.connect(_dismiss_memory_card)


func _expand_mistake(is_timeout: bool) -> void:
	if not _memory_card:
		return
	_memory_timer = INF
	var chosen := "未作答 · 超时" if is_timeout else _wrong_choice
	var idx := int(_cur_q.get("answer_idx", -1))
	var correct := str(_cur_q.options[idx]) if idx >= 0 else " → ".join(_cur_q.chunk_answer)
	var note := str(_cur_q.get("explain_short", ""))
	if not is_timeout:
		note += _contrast_choice(chosen)
	var conn := str(_cur_q.get("connection_hint", ""))
	if conn != "" and not note.contains(conn):
		note += "\n接续  " + conn
	Review.show_detail(_memory_card, _cur_q.item_id, chosen, correct, note,
		_cur_q.get("audio_text", ""), _cur_q.get("audio_key", ""), _dismiss_memory_card)


func _contrast_choice(choice: String) -> String:
	match _cur_q.type:
		"vocab_jp2zh", "audio_blind", "vocab_zh2jp":
			for e in RoguelikeRun.run_pool:
				if e.id == _cur_q.item_id:
					continue
				if choice == e.meaning or choice == e.surface or choice.begins_with(str(e.surface) + "（"):
					var rd_s: String = str(e.reading).strip_edges()
					var label_s: String = ("%s（%s）" % [str(e.surface), rd_s]) if (rd_s != "" and rd_s != str(e.surface) and rd_s != str(e.meaning)) else str(e.surface)
					return "\n你选的「%s」对应 %s · %s" % [choice, label_s, str(e.meaning)]
		"grammar_drill":
			for g in DataManager.all_grammar:
				if g.meaning == choice and g.id != _cur_q.item_id:
					return "\n你选的是「%s」的用法 · %s" % [g.pattern, g.connection]
		"chunk_builder":
			return "\n第 %d 块应选「%s」" % [_chunk_picked.size() + 1, _cur_q.chunk_answer[_chunk_picked.size()]]
	return ""


func _dismiss_memory_card() -> void:
	if _memory_card != null:
		_memory_card.visible = false
		_memory_card.queue_free()
		_memory_card = null
	var cb: Callable = _pending_after_memory
	_pending_after_memory = Callable()
	if cb.is_valid():
		cb.call()


func _update_hud() -> void:
	_hero_hp_bar.max_value = float(maxi(1, RoguelikeRun.hero_max_hp))
	_hero_hp_bar.value = float(RoguelikeRun.hero_hp)
	if _hero_hp_trail != null:
		_hero_hp_trail.max_value = _hero_hp_bar.max_value
		if RoguelikeRun.hero_hp >= _hero_hp_trail.value:
			_hero_hp_trail.value = float(RoguelikeRun.hero_hp)
	_hero_hp_lb.text = "%d / %d" % [RoguelikeRun.hero_hp, RoguelikeRun.hero_max_hp]
	_hero_shield_lb.visible = (RoguelikeRun.hero_shield > 0)
	_hero_shield_lb.text = ("盾 %d" % RoguelikeRun.hero_shield) if RoguelikeRun.hero_shield > 0 else ""

	_enemy_hp_bar.max_value = float(maxi(1, _enemy_max_hp))
	_enemy_hp_bar.value = float(_enemy_hp)
	if _enemy_hp_trail != null:
		_enemy_hp_trail.max_value = _enemy_hp_bar.max_value
		if _enemy_hp >= _enemy_hp_trail.value:
			_enemy_hp_trail.value = float(_enemy_hp)
	_enemy_hp_lb.text = "%d / %d" % [_enemy_hp, _enemy_max_hp]

	for c in _shield_row.get_children():
		c.queue_free()
	if _enemy_broken:
		_shield_row.add_child(ThemeFactory.make_label("破盾！", 18, ThemeFactory.CORAL, true))
	else:
		for _i in range(_enemy_shield):
			_shield_row.add_child(LineIcon.create("shield", Vector2(26, 26), ThemeFactory.SAGE, 2.6, true))

	if RoguelikeRun.combo >= 2:
		_combo_wrap.visible = true
		_combo_num_lb.text = str(RoguelikeRun.combo)
		_combo_sub_lb.text = "连击"
	else:
		_combo_wrap.visible = false


# --- 07 3-Column Portrait Holographic Tarot Blessing Draft (>=96% Opaque Dark Backdrop + 4 Diamond Synergy Pips!) ---

func open_blessing_draft() -> void:
	_timer_active = false
	_input_locked = true
	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("campfire_shop")
	_draft_choices = RoguelikeRun.roll_blessings(3)
	_render_blessing_draft()


func _render_blessing_draft() -> void:
	_clear_overlay()
	_overlay_root.visible = true

	var seal := ColorRect.new()
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.color = Color(0.965, 0.949, 0.918, 0.96)
	_overlay_root.add_child(seal)
	ThemeFactory.make_paper_grain_overlay(_overlay_root, 0.025)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = 26
	root_v.offset_right = -26
	root_v.offset_top = 80 + top_safe
	root_v.offset_bottom = -64 - bot_safe
	root_v.alignment = BoxContainer.ALIGNMENT_CENTER
	root_v.add_theme_constant_override("separation", 26)
	_overlay_root.add_child(root_v)

	# Ceremonial Header
	var h_v := VBoxContainer.new()
	h_v.add_theme_constant_override("separation", 6)
	h_v.add_child(ThemeFactory.make_label("选择 1 枚言灵祝福", 44, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
	root_v.add_child(h_v)

	# Compact 4-Archetype Diamond Status Strip
	var syn_bar := HBoxContainer.new()
	syn_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	syn_bar.add_theme_constant_override("separation", 14)
	var arch_counts: Dictionary = RoguelikeRun.get_archetype_counts()
	for arch_k in ["flash", "frost", "revenge", "sakura"]:
		var sm_k: Dictionary = BlessingCatalog.get_synergy_meta(arch_k)
		var c_k: int = int(arch_counts.get(arch_k, 0))
		var t_k: int = RoguelikeRun.get_synergy_tier(arch_k)
		var acc_k: Color = ThemeFactory.TAC_GOLD if t_k >= 4 else (sm_k["color"] if c_k > 0 else ThemeFactory.TXT_MICRO)
		syn_bar.add_child(ThemeFactory.make_label("%s %s %d/4" % [str(sm_k["symbol"]), str(sm_k["label"]), c_k], 18, acc_k, true))
	root_v.add_child(syn_bar)

	if not RoguelikeRun.last_dropped_relic.is_empty():
		var rel: Dictionary = RoguelikeRun.last_dropped_relic
		var rel_p := ThemeFactory.make_chamfer_panel(16, 10, {
			"bg": Color(0.14, 0.10, 0.04, 0.94),
			"border": ThemeFactory.TAC_GOLD,
			"chamfer": 14.0,
		})
		var rh := HBoxContainer.new()
		rh.alignment = BoxContainer.ALIGNMENT_CENTER
		rh.add_theme_constant_override("separation", 10)
		var r_ic := TextureRect.new()
		r_ic.texture = ThemeFactory.load_art("res://assets/v35/icon_relic_box.png")
		r_ic.custom_minimum_size = Vector2(36, 36)
		r_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rh.add_child(r_ic)
		rh.add_child(ThemeFactory.make_label("遗物掉落 · 【%s】%s" % [str(rel["name"]), str(rel["desc"])], 19, ThemeFactory.TAC_GOLD, true))
		rel_p.add_child(rh)
		root_v.add_child(rel_p)

	# 3-COLUMN PORTRAIT HOLOGRAPHIC TAROT CARDS (classic 1:2.1 tarot ratio, middle card elevated +22px!)
	var cards_wrap := Control.new()
	cards_wrap.custom_minimum_size = Vector2(0, 760)
	root_v.add_child(cards_wrap)

	var col_h := HBoxContainer.new()
	col_h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col_h.alignment = BoxContainer.ALIGNMENT_CENTER
	col_h.add_theme_constant_override("separation", 14)
	cards_wrap.add_child(col_h)

	for i in range(_draft_choices.size()):
		var b: Dictionary = _draft_choices[i]
		var am: Dictionary = BlessingCatalog.get_archetype_meta(str(b["archetype"]))
		var rm: Dictionary = BlessingCatalog.get_rarity_meta(str(b["rarity"]))
		var r_col: Color = ThemeFactory.TAC_GOLD if str(b["rarity"]) == "legendary" else (ThemeFactory.TAC_VIOLET if str(b["rarity"]) == "epic" else (ThemeFactory.TAC_CYAN if str(b["rarity"]) == "rare" else Color("#8EA6C8")))
		var b_arch: String = str(b["archetype"])
		var cur_a_cnt: int = int(arch_counts.get(b_arch, 0))
		var syn_m: Dictionary = BlessingCatalog.get_synergy_meta(b_arch)
		var card_acc: Color = ThemeFactory.TAC_CRIMSON if cur_a_cnt == 3 else (ThemeFactory.TAC_GOLD if cur_a_cnt == 1 else r_col)

		# Column wrapper for ceremonial arc elevation (center card +22px higher!)
		var slot_m := MarginContainer.new()
		slot_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var is_mid: bool = (i == 1)
		slot_m.add_theme_constant_override("margin_top", 8 if is_mid else 34)
		slot_m.add_theme_constant_override("margin_bottom", 34 if is_mid else 8)
		col_h.add_child(slot_m)

		var card_btn := Button.new()
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var emp := StyleBoxEmpty.new()
		card_btn.add_theme_stylebox_override("normal", emp)
		card_btn.add_theme_stylebox_override("hover", emp)
		card_btn.add_theme_stylebox_override("pressed", emp)
		card_btn.add_theme_stylebox_override("focus", emp)
		ThemeFactory.attach_holo_card_bg(card_btn, card_acc, am["color"], false, float(i) * 1.5, 22.0)
		ThemeFactory.add_press_feedback(card_btn)
		slot_m.add_child(card_btn)

		var cv := VBoxContainer.new()
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 18
		cv.offset_right = -18
		cv.offset_top = 28
		cv.offset_bottom = -26
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 18)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(cv)

		# Top Rarity & Archetype Micro-Code
		var rar_lb := ThemeFactory.make_label(str(rm["label"]), 17, card_acc, true, HORIZONTAL_ALIGNMENT_CENTER)
		rar_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(rar_lb)

		# Large Centered Glowing Relic/Blessing Crest
		var ic_f := ThemeFactory.make_portrait_frame(str(b["icon_path"]), 164, card_acc, Color(0.05, 0.08, 0.14, 0.94), false)
		ic_f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic_f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ic_f)

		# Thin Gold Divider
		var div := ColorRect.new()
		div.custom_minimum_size = Vector2(130, 2)
		div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		div.color = Color(card_acc.r, card_acc.g, card_acc.b, 0.65)
		div.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(div)

		# Bold Blessing Name
		var name_lb := ThemeFactory.make_label(str(b["name"]), 33, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
		name_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(name_lb)

		# Concise 2-line Core Effect
		var desc_lb := ThemeFactory.make_label(str(b["short_desc"]), 21, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
		desc_lb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		desc_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(desc_lb)

		# Subtle bottom divider above synergy pips
		var div2 := ColorRect.new()
		div2.custom_minimum_size = Vector2(180, 1)
		div2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		div2.color = Color(1.0, 1.0, 1.0, 0.12)
		div2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(div2)

		# Bottom 4 Glowing Diamond Synergy Pips (replaces verbose web badges!)
		var pip_v := VBoxContainer.new()
		pip_v.add_theme_constant_override("separation", 6)
		pip_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(pip_v)

		var pip_h := HBoxContainer.new()
		pip_h.alignment = BoxContainer.ALIGNMENT_CENTER
		pip_h.add_theme_constant_override("separation", 10)
		pip_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for p_i in range(4):
			var pip_char: String = "◆" if p_i < cur_a_cnt else ("◈" if p_i == cur_a_cnt else "◇")
			var pip_col: Color = ThemeFactory.TAC_GOLD if p_i < cur_a_cnt else (card_acc if p_i == cur_a_cnt else ThemeFactory.TXT_MICRO)
			var plb := ThemeFactory.make_label(pip_char, 26, pip_col, true, HORIZONTAL_ALIGNMENT_CENTER)
			plb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pip_h.add_child(plb)
		pip_v.add_child(pip_h)

		var syn_hint: String = ("终极 · " + str(syn_m["tier4_name"])) if cur_a_cnt == 3 else (("激活 · " + str(syn_m["tier2_name"])) if cur_a_cnt == 1 else ("%s共鸣 %d/4" % [str(syn_m["label"]), mini(4, cur_a_cnt + 1)]))
		var sh_lb := ThemeFactory.make_label(syn_hint, 17, card_acc if (cur_a_cnt == 1 or cur_a_cnt == 3) else ThemeFactory.TXT_SECONDARY, true, HORIZONTAL_ALIGNMENT_CENTER)
		sh_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_v.add_child(sh_lb)

		var cap_bid: String = str(b["id"])
		card_btn.pressed.connect(func() -> void:
			RoguelikeRun.apply_blessing(cap_bid)
			SynthAudio.play_ok()
			if RoguelikeRun.run_mode == "endless":
				RoguelikeRun.advance_endless_floor()
				SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
			else:
				SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		)

	# Bottom Reroll & Skip — symmetric equal-width dual-button row (refined gold-wire reroll, no loud full-width gold slab!)
	var bot_h := HBoxContainer.new()
	bot_h.add_theme_constant_override("separation", 18)
	root_v.add_child(bot_h)

	var rr_cost: int = RoguelikeRun.get_discounted_price(RoguelikeRun.reroll_cost)
	var rr_b := Button.new()
	rr_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rr_b.custom_minimum_size = Vector2(0, 76)
	if RoguelikeRun.free_rerolls > 0:
		rr_b.text = "刷新重抽  ·  免费剩 %d 次" % RoguelikeRun.free_rerolls
	else:
		rr_b.text = "刷新重抽  ·  %dG (持有 %dG)" % [rr_cost, RoguelikeRun.hero_gold]
		rr_b.disabled = RoguelikeRun.hero_gold < rr_cost
	ThemeFactory.style_tactical_btn(rr_b, "amber", 22, 20.0, 0.0, 18, 10)
	rr_b.pressed.connect(func() -> void:
		var res: Dictionary = RoguelikeRun.try_reroll_blessings(3)
		if bool(res["ok"]):
			SynthAudio.play_tap()
			_draft_choices = res["choices"]
			_render_blessing_draft()
		else:
			SynthAudio.play_wrong()
	)
	bot_h.add_child(rr_b)

	var skip_b := Button.new()
	skip_b.text = "跳过"
	skip_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_b.custom_minimum_size = Vector2(0, 76)
	ThemeFactory.style_tactical_btn(skip_b, "secondary", 22, 14.0, 0.0, 18, 10)
	skip_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	bot_h.add_child(skip_b)


# --- Obsidian Tactical Run Summary Modal ---

func open_summary_modal(cleared: bool) -> void:
	_timer_active = false
	_input_locked = true
	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("campfire_shop")
	_clear_overlay()
	_overlay_root.visible = true
	var seal := ColorRect.new()
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.color = Color(0.965, 0.949, 0.918, 0.96)
	_overlay_root.add_child(seal)
	ThemeFactory.make_tactical_backdrop(_overlay_root, Color(0.843, 0.659, 0.243, 0.08) if cleared else Color(1.0, 0.20, 0.34, 0.10), Color(0.525, 0.718, 0.788, 0.06), 0.75)

	var frame := ThemeFactory.make_chamfer_panel(26, 22, {
		"bg": ThemeFactory.CARD_WHITE,
		"border": ThemeFactory.TAC_GOLD if cleared else ThemeFactory.TAC_CRIMSON,
		"border_w": 2.4,
		"chamfer": 26.0,
		"accent_bar": 6.0,
		"accent_color": ThemeFactory.TAC_GOLD if cleared else ThemeFactory.TAC_CRIMSON,
	})
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -485
	frame.offset_right = 485
	frame.offset_top = -660
	frame.offset_bottom = 660
	_overlay_root.add_child(frame)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	frame.add_child(v)

	var title_txt: String = ("无尽深渊 · 止步 F%d" % (RoguelikeRun.current_floor + 1)) if RoguelikeRun.run_mode == "endless" else ("每日制霸 · 斩破绝顶" if (cleared and RoguelikeRun.run_mode == "daily") else ("作战完成 · 斩破绝顶" if cleared else "作战终止 · 宿敌复盘"))
	var u_res: Dictionary = RoguelikeRun.last_unit_clear_result
	var e_res: Dictionary = RoguelikeRun.last_exam_result
	var n_res: Dictionary = RoguelikeRun.last_nemesis_result
	if RoguelikeRun.run_mode == "nemesis_boss":
		title_txt = "宿敌清算 · 大胜" if cleared else "宿敌清算 · 未竟"
	elif RoguelikeRun.run_mode == "unit" and cleared:
		title_txt = "%s · 通关" % RoguelikeRun.get_active_run_label()
	elif RoguelikeRun.run_mode == "promotion":
		title_txt = ("%s · 晋级成功！" % RoguelikeRun.get_active_run_label()) if bool(e_res.get("passed", false)) else ("%s · 未通过" % RoguelikeRun.get_active_run_label())
	elif RoguelikeRun.run_mode == "skip":
		title_txt = ("%s · 跳级成功！" % RoguelikeRun.get_active_run_label()) if bool(e_res.get("passed", false)) else ("%s · 差一步达标" % RoguelikeRun.get_active_run_label())
	var title_col: Color = ThemeFactory.TAC_VIOLET if RoguelikeRun.run_mode == "endless" else (ThemeFactory.TAC_GOLD if cleared else ThemeFactory.TAC_CRIMSON)
	v.add_child(ThemeFactory.make_section_header(title_txt, "", title_col))

	# V6.0 Unit Star Progression / Exam Result Strip / Phase B Nemesis Liquidation Strip
	if RoguelikeRun.run_mode == "nemesis_boss" and not n_res.is_empty():
		var np := PanelContainer.new()
		np.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.SAGE_SOFT if cleared else ThemeFactory.CORAL_SOFT, ThemeFactory.SAGE if cleared else ThemeFactory.CORAL, 12, 18, 12, 2))
		var relic_d: Dictionary = n_res.get("relic", {})
		var relic_txt: String = ("  ·  遗物：%s" % str(relic_d.get("name", ""))) if (not relic_d.is_empty() and str(relic_d.get("name", "")) != "") else ""
		var r_status: String = str(n_res.get("reward_status", ""))
		var nm_msg: String = "宿敌记录已保留，复盘后再次挑战清算"
		if cleared:
			match r_status:
				"practice_fallback":
					nm_msg = "练习局 · 当前无待清算宿敌（不发放资源）"
				"no_nemesis_purged":
					nm_msg = "本场未清零宿敌错题（答对旧宿敌后发放奖励）"
				"daily_capped":
					nm_msg = "已清零 %d 项宿敌错题  ·  今日首胜奖励已领取" % int(n_res.get("purged_count", 0))
				_:
					nm_msg = "已清零 %d 项宿敌错题  ·  +%d 金币%s" % [int(n_res.get("purged_count", 0)), int(n_res.get("coins", 0)), relic_txt]
		np.add_child(ThemeFactory.make_label(nm_msg, 20, ThemeFactory.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(np)
	elif RoguelikeRun.run_mode == "unit" and not u_res.is_empty():
		var prev_st: int = int(u_res.get("prev_stars", 0))
		var new_st: int = int(u_res.get("new_stars", 1))
		var st_arrow: String = "%s → %s" % ["★".repeat(prev_st) + "☆".repeat(maxi(0, 3 - prev_st)), "★".repeat(new_st) + "☆".repeat(maxi(0, 3 - new_st))]
		var prog_bar_panel := PanelContainer.new()
		prog_bar_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.PAPER_IVORY, ThemeFactory.AMBER, 4, 18, 12, 2))
		var pbh := HBoxContainer.new()
		pbh.add_theme_constant_override("separation", 12)
		var st_lb := ThemeFactory.make_label("精通星级  %s" % st_arrow, 22, ThemeFactory.TAC_GOLD, true)
		st_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbh.add_child(st_lb)
		var tier_short: String = "假名" if RoguelikeRun.active_unit_tier == "kana" else RoguelikeRun.active_unit_tier.to_upper()
		pbh.add_child(ThemeFactory.make_label("%s 进度：%d / %d 课" % [tier_short, int(u_res.get("cleared_units", 0)), int(u_res.get("total_units", 30))], 20, ThemeFactory.TXT_PRIMARY, true))
		prog_bar_panel.add_child(pbh)
		v.add_child(prog_bar_panel)
	elif RoguelikeRun.run_mode in ["promotion", "skip"] and not e_res.is_empty():
		var passed_ex: bool = bool(e_res.get("passed", false))
		var acc_pct: int = int(round(float(e_res.get("acc", 0.0)) * 100.0))
		var ex_panel := PanelContainer.new()
		ex_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.SAGE_SOFT if passed_ex else ThemeFactory.CORAL_SOFT, ThemeFactory.SAGE if passed_ex else ThemeFactory.CORAL, 4, 18, 12, 2))
		var ex_msg: String = ("答对率 %d%% · 已颁发金印并解锁后续段位自由选课！" % acc_pct) if passed_ex else ("答对率 %d%%（跳级需通关且 ≥80%%）· 再接再厉！" % acc_pct)
		ex_panel.add_child(ThemeFactory.make_label(ex_msg, 20, ThemeFactory.TAC_GOLD if passed_ex else ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(ex_panel)

	var bsum: Dictionary = RoguelikeRun.get_build_summary()
	var build_strip := PanelContainer.new()
	build_strip.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 3, 14, 10, 1))
	v.add_child(build_strip)
	var bsv := VBoxContainer.new()
	bsv.add_theme_constant_override("separation", 8)
	build_strip.add_child(bsv)

	var bs_r1 := HBoxContainer.new()
	bs_r1.add_theme_constant_override("separation", 8)
	bs_r1.add_child(ThemeFactory.make_chamfer_chip("职业 · %s" % str(bsum["class_name"]), ThemeFactory.TAC_GOLD, Color(0.12, 0.14, 0.22, 0.95), 17))
	for syn_d in bsum.get("synergies", []):
		var sd: Dictionary = syn_d
		bs_r1.add_child(ThemeFactory.make_chamfer_chip("%s%s %d/4" % [str(sd["symbol"]), str(sd["label"]), int(sd["tier"])], sd["color"], Color(0.09, 0.12, 0.19, 0.95), 17))
	bsv.add_child(bs_r1)

	var bs_r2 := HBoxContainer.new()
	bs_r2.add_theme_constant_override("separation", 10)
	bs_r2.add_child(ThemeFactory.make_chamfer_chip("诅咒 %d 件" % int(bsum["cursed_count"]), ThemeFactory.TAC_VIOLET, Color(0.18, 0.06, 0.26, 0.92), 16))
	bs_r2.add_child(ThemeFactory.make_chamfer_chip("最高单刀 %d" % int(bsum["max_hit"]), ThemeFactory.TAC_CRIMSON, Color(0.22, 0.06, 0.09, 0.92), 16))
	bs_r2.add_child(ThemeFactory.make_chamfer_chip("本局新熟 %d/%d" % [int(bsum["mastered_count"]), int(bsum["pool_size"])], ThemeFactory.TAC_EMERALD, Color(0.05, 0.18, 0.13, 0.92), 16))
	bsv.add_child(bs_r2)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	var floor_stat: String = "清算首领" if RoguelikeRun.run_mode == "nemesis_boss" else (("深渊 F%d" % (RoguelikeRun.current_floor + 1)) if RoguelikeRun.run_mode == "endless" else ("F%d / 8" % (RoguelikeRun.current_floor + 1)))
	for st in [
		["到达层数", floor_stat, ThemeFactory.TXT_PRIMARY],
		["一闪暴击率", "%d%% (%d次)" % [RoguelikeRun.get_flash_rate_pct(), RoguelikeRun.total_flashes], ThemeFactory.TAC_CYAN],
		["最高连击", "×%d HIT" % RoguelikeRun.max_combo, ThemeFactory.TAC_GOLD],
		["言灵碎片", "+%d" % RoguelikeRun.last_earned_shards, ThemeFactory.TAC_VIOLET],
	]:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER_SOFT, 3, 14, 12, 1))
		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 3)
		bv.add_child(ThemeFactory.make_label(st[0], 17, ThemeFactory.TXT_SECONDARY, true, HORIZONTAL_ALIGNMENT_CENTER))
		bv.add_child(ThemeFactory.make_label(st[1], 30, st[2], true, HORIZONTAL_ALIGNMENT_CENTER))
		box.add_child(bv)
		grid.add_child(box)

	var nem_panel := PanelContainer.new()
	nem_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nem_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.CORAL_SOFT, ThemeFactory.CORAL, 3, 18, 14, 1))
	v.add_child(nem_panel)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 8)
	nem_panel.add_child(nv)

	var nems: Array[Dictionary] = RoguelikeRun.get_nemesis_entries()
	nv.add_child(ThemeFactory.make_label("致死宿敌 / 本局错题复盘（%d）" % nems.size(), 22, ThemeFactory.TAC_CRIMSON, true))
	if nems.is_empty():
		nv.add_child(ThemeFactory.make_label("零失误斩穿本局！", 22, ThemeFactory.TAC_EMERALD, true))
	else:
		var lim: int = mini(6, nems.size())
		for i in range(lim):
			var ne: Dictionary = nems[i]
			var nr := PanelContainer.new()
			nr.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER_SOFT, 2, 14, 8, 1))
			var nh := HBoxContainer.new()
			nh.add_theme_constant_override("separation", 10)
			var ne_s: String = str(ne["surface"])
			var ne_r: String = str(ne["reading"])
			var ne_lbl: String = ("%s（%s）" % [ne_s, ne_r]) if (ne_r != "" and ne_r != ne_s) else ne_s
			var w_lb := ThemeFactory.make_label(ne_lbl, 23, ThemeFactory.TXT_PRIMARY, true)
			w_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nh.add_child(w_lb)
			nh.add_child(ThemeFactory.make_label(str(ne["meaning"]), 21, ThemeFactory.TAC_GOLD, true))
			nr.add_child(nh)
			nv.add_child(nr)

	var next_uid_str: String = str(u_res.get("next_unit_id", ""))
	if RoguelikeRun.run_mode == "unit" and cleared and next_uid_str != "":
		var next_b := Button.new()
		next_b.text = "进入下一课"
		next_b.custom_minimum_size = Vector2(0, 96)
		ThemeFactory.style_tactical_btn(next_b, "primary", 26, 20.0, 0.9, 20, 10)
		var cap_next: String = next_uid_str
		next_b.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			RoguelikeRun.start_unit_run(cap_next)
			SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		)
		v.add_child(next_b)

		var sub_row := HBoxContainer.new()
		sub_row.add_theme_constant_override("separation", 14)
		var replay_u := Button.new()
		replay_u.text = "再刷本课冲星"
		replay_u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		replay_u.custom_minimum_size = Vector2(0, 78)
		ThemeFactory.style_tactical_btn(replay_u, "primary", 22, 14.0, 0.0, 16, 10)
		var cap_cur: String = RoguelikeRun.active_unit_id
		replay_u.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			RoguelikeRun.start_unit_run(cap_cur)
			SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		)
		sub_row.add_child(replay_u)

		var lobby_b2 := Button.new()
		lobby_b2.text = "返回大厅"
		lobby_b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lobby_b2.custom_minimum_size = Vector2(0, 78)
		ThemeFactory.style_tactical_btn(lobby_b2, "secondary", 22, 14.0, 0.0, 16, 10)
		lobby_b2.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
		)
		sub_row.add_child(lobby_b2)
		v.add_child(sub_row)
	elif RoguelikeRun.run_mode == "nemesis_boss":
		var re_nem_b := Button.new()
		re_nem_b.text = "再战宿敌清算"
		re_nem_b.custom_minimum_size = Vector2(0, 96)
		ThemeFactory.style_tactical_btn(re_nem_b, "primary", 26, 20.0, 0.9, 20, 10)
		re_nem_b.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			RoguelikeRun.start_nemesis_liquidation()
			SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
		)
		v.add_child(re_nem_b)

		var lobby_nem_b := Button.new()
		lobby_nem_b.text = "返回大厅"
		lobby_nem_b.custom_minimum_size = Vector2(0, 78)
		ThemeFactory.style_tactical_btn(lobby_nem_b, "secondary", 24, 14.0, 0.0, 20, 10)
		lobby_nem_b.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
		)
		v.add_child(lobby_nem_b)
	else:
		var rematch_b := Button.new()
		rematch_b.text = "带这批词重开复仇"
		rematch_b.custom_minimum_size = Vector2(0, 96)
		ThemeFactory.style_tactical_btn(rematch_b, "primary", 26, 20.0, 0.9, 20, 10)
		rematch_b.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			var rematch_pool: Array[Dictionary] = RoguelikeRun.build_revenge_pool()
			RoguelikeRun.start_new_run(RoguelikeRun.tower_id, rematch_pool)
			SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		)
		v.add_child(rematch_b)

		var lobby_b := Button.new()
		lobby_b.text = "返回大厅"
		lobby_b.custom_minimum_size = Vector2(0, 78)
		ThemeFactory.style_tactical_btn(lobby_b, "secondary", 24, 14.0, 0.0, 20, 10)
		lobby_b.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
		)
		v.add_child(lobby_b)


# --- Obsidian Tactical Pause Settings Overlay ---

func _build_pause_overlay() -> void:
	for c in _pause_overlay.get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.92, 0.91, 0.88, 0.78)
	_pause_overlay.add_child(dim)

	var card := ThemeFactory.make_chamfer_panel(26, 22, {
		"bg": ThemeFactory.CARD_WHITE,
		"border": ThemeFactory.DUSK_BLUE,
		"border_w": 2.2,
		"chamfer": 24.0,
		"accent_bar": 5.0,
		"accent_color": ThemeFactory.DUSK_BLUE,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -450
	card.offset_right = 450
	card.offset_top = -425
	card.offset_bottom = 425
	_pause_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	v.add_child(ThemeFactory.make_section_header("暂停与设置", "", ThemeFactory.TAC_CYAN))

	v.add_child(ThemeFactory.make_label("限时节奏档位（下题生效）", 18, ThemeFactory.TXT_SECONDARY, true))
	var pace_h := HBoxContainer.new()
	pace_h.add_theme_constant_override("separation", 10)
	var cur_pace: String = SaveManager.get_pace_mode()
	for pm in [["steady", "稳健 ×0.85"], ["normal", "标准 ×1.0"], ["turbo", "极速 ×1.25"]]:
		var pb := Button.new()
		var act_p: bool = (cur_pace == str(pm[0]))
		pb.text = str(pm[1])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 60)
		ThemeFactory.style_tactical_btn(pb, "primary" if act_p else "secondary", 19, 10.0, 0.0, 8, 6)
		var cap_pm: String = str(pm[0])
		pb.pressed.connect(func() -> void:
			SaveManager.set_pace_mode(cap_pm)
			SynthAudio.play_tap()
			_build_pause_overlay()
		)
		pace_h.add_child(pb)
	v.add_child(pace_h)

	v.add_child(ThemeFactory.make_label("振假名显示策略", 18, ThemeFactory.TXT_SECONDARY, true))
	var furi_h := HBoxContainer.new()
	furi_h.add_theme_constant_override("separation", 10)
	var cur_furi: String = SaveManager.get_furi_mode()
	for fm in [["auto", "智能分级"], ["always", "始终显示"], ["never", "纯汉字硬核"]]:
		var fb := Button.new()
		var act_f: bool = (cur_furi == str(fm[0]))
		fb.text = str(fm[1])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 60)
		ThemeFactory.style_tactical_btn(fb, "dusk" if act_f else "secondary", 19, 10.0, 0.0, 8, 6)
		var cap_fm: String = str(fm[0])
		fb.pressed.connect(func() -> void:
			SaveManager.set_furi_mode(cap_fm)
			SynthAudio.play_tap()
			_build_pause_overlay()
		)
		furi_h.add_child(fb)
	v.add_child(furi_h)

	v.add_child(ThemeFactory.make_label("音频开关", 18, ThemeFactory.TXT_SECONDARY, true))
	var aud_h := HBoxContainer.new()
	aud_h.add_theme_constant_override("separation", 10)

	_pause_bgm_btn = Button.new()
	_pause_bgm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_bgm_btn.custom_minimum_size = Vector2(0, 62)
	var bgm_on: bool = MusicPlayer.is_bgm_enabled()
	_pause_bgm_btn.text = "音乐：开" if bgm_on else "音乐：关"
	ThemeFactory.style_tactical_btn(_pause_bgm_btn, "sage" if bgm_on else "secondary", 19, 10.0, 0.0, 8, 6)
	_pause_bgm_btn.pressed.connect(func() -> void:
		MusicPlayer.toggle_bgm()
		_refresh_bgm_btn()
		SynthAudio.play_tap()
		_build_pause_overlay()
	)
	aud_h.add_child(_pause_bgm_btn)

	var v_btn := Button.new()
	v_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_btn.custom_minimum_size = Vector2(0, 62)
	var vc_on: bool = VoicePlayer.is_voice_enabled()
	v_btn.text = "语音：开" if vc_on else "语音：关"
	ThemeFactory.style_tactical_btn(v_btn, "sage" if vc_on else "secondary", 19, 10.0, 0.0, 8, 6)
	v_btn.pressed.connect(func() -> void:
		VoicePlayer.toggle_voice()
		_refresh_voice_btn()
		SynthAudio.play_tap()
		_build_pause_overlay()
	)
	aud_h.add_child(v_btn)

	var sfx_b := Button.new()
	sfx_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_b.custom_minimum_size = Vector2(0, 62)
	var sfx_on: bool = SaveManager.is_sfx_enabled()
	sfx_b.text = "音效：开" if sfx_on else "音效：关"
	ThemeFactory.style_tactical_btn(sfx_b, "sage" if sfx_on else "secondary", 19, 10.0, 0.0, 8, 6)
	sfx_b.pressed.connect(func() -> void:
		SaveManager.toggle_sfx()
		_build_pause_overlay()
	)
	aud_h.add_child(sfx_b)
	v.add_child(aud_h)

	var res_b := Button.new()
	res_b.text = "继续战斗"
	res_b.custom_minimum_size = Vector2(0, 76)
	ThemeFactory.style_tactical_btn(res_b, "secondary", 24, 14.0, 0.0, 16, 8)
	res_b.pressed.connect(func() -> void: _toggle_pause())
	v.add_child(res_b)

	var tut_b := Button.new()
	tut_b.text = "查看作战指南"
	tut_b.custom_minimum_size = Vector2(0, 58)
	ThemeFactory.style_tactical_btn(tut_b, "secondary", 19, 10.0, 0.0, 12, 6)
	tut_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_paused = false
		_pause_overlay.visible = false
		open_tutorial_overlay(true)
	)
	v.add_child(tut_b)

	var btn_r := HBoxContainer.new()
	btn_r.add_theme_constant_override("separation", 12)
	var map_b := Button.new()
	map_b.text = "返回塔图"
	map_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_b.custom_minimum_size = Vector2(0, 72)
	ThemeFactory.style_tactical_btn(map_b, "secondary", 22, 12.0, 0.0, 12, 8)
	map_b.pressed.connect(func() -> void:
		_paused = false
		_pause_overlay.visible = false
		SceneTransition.go_to("res://scenes/RunMapScene.tscn")
	)
	btn_r.add_child(map_b)

	var quit_b := Button.new()
	quit_b.text = "结算撤离"
	quit_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_b.custom_minimum_size = Vector2(0, 72)
	ThemeFactory.style_tactical_btn(quit_b, "primary", 22, 12.0, 0.0, 12, 8)
	quit_b.pressed.connect(func() -> void:
		_paused = false
		_pause_overlay.visible = false
		RoguelikeRun.finish_run(false)
		SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
	)
	btn_r.add_child(quit_b)
	v.add_child(btn_r)


func open_pause_settings_preview() -> void:
	_paused = true
	_build_pause_overlay()
	_pause_overlay.visible = true


func _toggle_pause() -> void:
	_paused = not _paused
	_pause_overlay.visible = _paused


# --- Keyboard Shortcuts (100% intact under the hood!) ---

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return

	if _tutorial_active:
		if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			close_tutorial_overlay()
		return

	if ke.keycode == KEY_ESCAPE and _memory_card != null:
		_dismiss_memory_card()
		return
	if ke.keycode == KEY_ESCAPE:
		if not _overlay_root.visible and not _battle_over:
			_toggle_pause()
		return

	if _paused:
		if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_toggle_pause()
		return

	if _ult_banner != null and _ult_banner.visible:
		if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_ult_banner.visible = false
		return
	if _phase2_banner != null and _phase2_banner.visible:
		if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_phase2_banner.visible = false
		return
	if _memory_card != null and _memory_card.visible:
		if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and _memory_guard_timer <= 0.0:
			_dismiss_memory_card()
		return

	if _overlay_root.visible and not _draft_choices.is_empty() and not _battle_over:
		var di: int = _keycode_to_idx(ke.keycode)
		if di >= 0 and di < _draft_choices.size():
			RoguelikeRun.apply_blessing(str(_draft_choices[di]["id"]))
			SynthAudio.play_ok()
			if RoguelikeRun.run_mode == "endless":
				RoguelikeRun.advance_endless_floor()
				SceneTransition.go_to("res://scenes/DungeonBattleScene.tscn")
			else:
				SceneTransition.go_to("res://scenes/RunMapScene.tscn")
		return

	if _overlay_root.visible or _input_locked or _battle_over:
		return

	if ke.keycode == KEY_Q:
		_try_cast_ultimate()
		return

	if ke.keycode == KEY_R:
		VoicePlayer.play_jp(str(_cur_q.get("audio_key", "")), str(_cur_q.get("audio_text", "")))
		return

	var idx: int = _keycode_to_idx(ke.keycode)
	if idx >= 0:
		if str(_cur_q.get("type", "")) == "chunk_builder":
			if idx < _chunk_btns.size():
				_on_chunk_pressed(idx)
		else:
			if idx < _choice_btns.size():
				_on_choice_pressed(idx)


func _keycode_to_idx(kc: Key) -> int:
	match kc:
		KEY_1, KEY_KP_1: return 0
		KEY_2, KEY_KP_2: return 1
		KEY_3, KEY_KP_3: return 2
		KEY_4, KEY_KP_4: return 3
		_: return -1


# --- Boss Phase 2 (True Fullscreen Dark-Crimson/Gold Domain Grading + Rising Ember Particles!) ---

func force_load_question_type(q_type: String) -> void:
	_next_question(q_type)


func _trigger_boss_phase2(domain_meta: Dictionary) -> void:
	var act: Dictionary = RoguelikeRun.activate_boss_phase2(domain_meta)
	if act.is_empty():
		return
	var extra_sh: int = int(act.get("extra_shields", 0))
	if extra_sh > 0:
		_enemy_max_shield = maxi(_enemy_max_shield, _enemy_shield + extra_sh)
		_enemy_shield += extra_sh
		_enemy_broken = false
	MusicPlayer.set_tension(true)
	_add_trauma(0.55)
	SynthAudio.play_shield_break()

	# Shift the paper battlefield into a readable coral domain wash. V9 keeps
	# the watercolor stage light while still making phase two unmistakable.
	var dom_col := Color(str(act.get("color", "#D63648")))
	if _bg_a != null:
		_bg_a.modulate = Color(1.0, 0.88, 0.88, 1.0)
	if _bg_b != null:
		_bg_b.modulate = Color(1.0, 0.88, 0.88, 1.0)
	if _domain_tint_rect != null:
		_domain_tint_rect.color = dom_col.lerp(ThemeFactory.PAPER_IVORY, 0.78)
		_domain_tint_rect.color.a = 0.24
		_domain_tint_rect.visible = true
	if _domain_particles != null:
		_domain_particles.color = dom_col.lerp(ThemeFactory.TAC_GOLD, 0.45)
		_domain_particles.emitting = true

	if _phase2_banner != null:
		for ch in _phase2_banner.get_children():
			if ch.name != "_ChamferBg":
				ch.queue_free()
		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 4)
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(ThemeFactory.make_label("二阶段 ·【%s】" % str(act["name"]), 32, ThemeFactory.TAC_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
		var dl := ThemeFactory.make_label(str(act["desc"]), 19, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bv.add_child(dl)
		_phase2_banner.add_child(bv)
		_phase2_banner.visible = true
		_phase2_banner_timer = 1.35
	_update_hud()


func trigger_boss_phase2_preview() -> void:
	_enemy_hp = maxi(1, int(round(float(_enemy_max_hp) * 0.44)))
	if _enemy_hp_trail != null:
		_enemy_hp_trail.value = float(_enemy_max_hp) * 0.65
	_enemy_hp_trail_delay = 2.0
	if _enemy_template.has("phase2_domain"):
		_trigger_boss_phase2(_enemy_template["phase2_domain"])
	_phase2_banner_timer = 8.0
	_update_hud()


func trigger_flash_fx_preview(dmg: int = 168) -> void:
	_enemy_hp_trail.max_value = float(maxi(1, _enemy_max_hp))
	_enemy_hp_trail.value = float(_enemy_max_hp)
	_enemy_hp = maxi(20, int(_enemy_max_hp * 0.44))
	_enemy_hp_trail_delay = 1.2
	_update_hud()
	_play_attack_fx(dmg, true, true, true, {
		"thunder_dmg": 28,
		"sakura_triggered": true,
		"revenge_triggered": true,
		"flash_heal": 6,
	})


func _clear_overlay() -> void:
	for c in _overlay_root.get_children():
		c.queue_free()


func _make_vfx_sprite(sheet_path: String, fw: int, fh: int, frames: int, fps: float, pos: Vector2, sc: Vector2) -> AnimatedSprite2D:
	var sp := AnimatedSprite2D.new()
	sp.position = pos
	sp.scale = sc
	sp.visible = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tex: Texture2D = ThemeFactory.load_art(sheet_path)
	if tex != null:
		var sf := SpriteFrames.new()
		sf.add_animation("play")
		sf.set_animation_loop("play", false)
		sf.set_animation_speed("play", fps)
		for i in range(frames):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame("play", at)
		sp.sprite_frames = sf
		sp.animation_finished.connect(func() -> void: sp.visible = false)
	return sp


func _play_vfx(sp: AnimatedSprite2D) -> void:
	if sp == null or sp.sprite_frames == null:
		return
	sp.visible = true
	sp.frame = 0
	sp.play("play")


func _make_ground_shadow(center: Vector2, w: float, h: float) -> Control:
	return ThemeFactory.make_contact_shadow(center, Vector2(w * 0.5, h * 0.5), Color(0.24, 0.34, 0.36, 0.16))


func _spawn_hero_afterimages(hero_dash_x: float, _dash_dist: float, keep_frozen: bool = false) -> void:
	for old_g in _afterimage_nodes:
		if is_instance_valid(old_g):
			old_g.queue_free()
	_afterimage_nodes.clear()
	if _hero_sprite == null or _stage_pivot == null:
		return
	var dom_sm: Dictionary = BlessingCatalog.get_synergy_meta(RoguelikeRun.get_dominant_archetype())
	# Fine electric-cyan / archetype rim tint, stepped to the hero's LEFT-REAR (-45 / -95 / -145 px) far away from the enemy!
	var tint: Color = (dom_sm["aura_color"] as Color).lerp(Color("#B8F4FF"), 0.30)
	var offsets: Array[float] = [-45.0, -95.0, -145.0]
	var alphas: Array[float] = [0.36, 0.22, 0.11]
	for idx in range(3):
		var ghost := TextureRect.new()
		ghost.texture = _hero_sprite.texture
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ghost.size = _hero_sprite.size
		ghost.position = Vector2(hero_dash_x + offsets[idx], _hero_sprite.position.y)
		ghost.modulate = Color(tint.r, tint.g, tint.b, alphas[idx])
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.z_index = 0
		# Crisp thin electric rim streak along the trailing edge (pure light, zero extra muddy mass)
		var rim := Control.new()
		rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rim_alpha: float = alphas[idx] * 0.55
		rim.draw.connect(func() -> void:
			var rw: float = rim.size.x
			var rh: float = rim.size.y
			rim.draw_line(Vector2(rw * 0.14, rh * 0.20), Vector2(rw * 0.06, rh * 0.78), Color(tint.r, tint.g, tint.b, rim_alpha), 3.0, true)
			rim.draw_line(Vector2(rw * 0.24, rh * 0.34), Vector2(rw * 0.17, rh * 0.86), Color(1.0, 1.0, 1.0, rim_alpha * 0.65), 1.6, true)
		)
		ghost.add_child(rim)
		_stage_pivot.add_child(ghost)
		if _hero_sprite.get_parent() == _stage_pivot:
			_stage_pivot.move_child(ghost, _hero_sprite.get_index())
		_afterimage_nodes.append(ghost)
		if not keep_frozen:
			var tw_g := create_tween()
			tw_g.set_ignore_time_scale(true)
			tw_g.tween_property(ghost, "modulate:a", 0.0, 0.24 + float(idx) * 0.05)
			tw_g.tween_callback(func() -> void:
				if is_instance_valid(ghost):
					ghost.queue_free()
			)


func _trigger_parry_clash_fx(origin: Vector2, frozen_t: float = -1.0) -> void:
	var dom_sm: Dictionary = BlessingCatalog.get_synergy_meta(RoguelikeRun.get_dominant_archetype())
	_parry_fx_origin = origin
	_parry_fx_color = dom_sm["aura_color"]
	_parry_fx_t = frozen_t if frozen_t >= 0.0 else 0.0
	_preview_freeze_parry = (frozen_t >= 0.0)
	if _parry_clash_ctrl != null:
		_parry_clash_ctrl.queue_redraw()


func _trigger_stage_zoom_punch(target_scale: float = 1.06, recover_sec: float = 0.22, keep_frozen: bool = false) -> void:
	if _stage_pivot == null:
		return
	if _stage_zoom_tween != null and _stage_zoom_tween.is_valid():
		_stage_zoom_tween.kill()
	_stage_pivot.pivot_offset = Vector2(540.0, GROUND_Y - 210.0)
	if keep_frozen:
		_stage_pivot.scale = Vector2(target_scale, target_scale)
		return
	_stage_zoom_tween = create_tween()
	_stage_zoom_tween.set_ignore_time_scale(true)
	_stage_zoom_tween.tween_property(_stage_pivot, "scale", Vector2(target_scale, target_scale), 0.055).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_stage_zoom_tween.tween_property(_stage_pivot, "scale", Vector2.ONE, recover_sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_enemy_telegraph() -> void:
	if _enemy_telegraph_ctrl == null or _enemy_sprite == null:
		return
	if not _timer_active or _battle_over or RoguelikeRun.is_frost_frozen():
		return
	var ratio: float = clampf(_time_left / maxf(0.1, _time_max), 0.0, 1.0)
	if ratio > 0.30:
		return
	var intensity: float = clampf((0.30 - ratio) / 0.30, 0.0, 1.0)
	var pulse: float = 0.72 + 0.28 * sin(_anim_t * 22.0)
	var eye_pos := Vector2(_enemy_sprite.position.x + _enemy_sprite.size.x * 0.34, _enemy_sprite.position.y + _enemy_sprite.size.y * 0.30)
	var arm_h: float = (42.0 + 38.0 * intensity) * pulse
	var arm_v: float = (26.0 + 24.0 * intensity) * pulse
	_enemy_telegraph_ctrl.draw_circle(eye_pos, 22.0 + 18.0 * intensity, Color(1.0, 0.14, 0.14, 0.26 * intensity * pulse))
	_enemy_telegraph_ctrl.draw_arc(eye_pos, 26.0 + 22.0 * intensity, 0.0, TAU, 36, Color(1.0, 0.22, 0.32, 0.78 * intensity), 3.0, true)
	var star_pts := PackedVector2Array([
		eye_pos + Vector2(0, -arm_v), eye_pos + Vector2(7.0, -7.0),
		eye_pos + Vector2(arm_h, 0), eye_pos + Vector2(7.0, 7.0),
		eye_pos + Vector2(0, arm_v), eye_pos + Vector2(-7.0, 7.0),
		eye_pos + Vector2(-arm_h, 0), eye_pos + Vector2(-7.0, -7.0),
	])
	_enemy_telegraph_ctrl.draw_colored_polygon(star_pts, Color(1.0, 0.20, 0.30, 0.90 * pulse))
	_enemy_telegraph_ctrl.draw_circle(eye_pos, 7.5, Color(1.0, 0.96, 0.94, 0.98))


func _draw_parry_clash() -> void:
	if _parry_clash_ctrl == null or _parry_fx_t < 0.0:
		return
	var t: float = clampf(_parry_fx_t, 0.0, 1.0)
	var alpha: float = clampf(1.0 - t * 0.92, 0.0, 1.0)
	var c: Vector2 = _parry_fx_origin
	var r1: float = 34.0 + t * 185.0
	var r2: float = 18.0 + t * 125.0
	_parry_clash_ctrl.draw_arc(c, r1, 0.0, TAU, 52, Color(0.95, 0.80, 0.30, alpha * 0.90), maxf(2.0, 9.0 * (1.0 - t * 0.65)), true)
	_parry_clash_ctrl.draw_arc(c, r2, 0.0, TAU, 44, Color(_parry_fx_color.r, _parry_fx_color.g, _parry_fx_color.b, alpha * 0.85), maxf(2.0, 6.0 * (1.0 - t * 0.5)), true)
	_parry_clash_ctrl.draw_circle(c, 42.0 * (1.0 - t * 0.55), Color(1.0, 0.94, 0.68, alpha * 0.45))
	var long_r: float = (132.0 + t * 44.0) * (1.0 - t * 0.25)
	var short_r: float = (84.0 + t * 30.0) * (1.0 - t * 0.25)
	var diag_r: float = 52.0 * (1.0 - t * 0.3)
	var gold_star := PackedVector2Array([
		c + Vector2(0, -long_r), c + Vector2(13, -13),
		c + Vector2(long_r * 1.15, 0), c + Vector2(13, 13),
		c + Vector2(0, long_r), c + Vector2(-13, 13),
		c + Vector2(-long_r * 1.15, 0), c + Vector2(-13, -13),
	])
	_parry_clash_ctrl.draw_colored_polygon(gold_star, Color(1.0, 0.86, 0.32, alpha * 0.95))
	var white_star := PackedVector2Array([
		c + Vector2(0, -short_r), c + Vector2(6, -6),
		c + Vector2(short_r * 1.1, 0), c + Vector2(6, 6),
		c + Vector2(0, short_r), c + Vector2(-6, 6),
		c + Vector2(-short_r * 1.1, 0), c + Vector2(-6, -6),
	])
	_parry_clash_ctrl.draw_colored_polygon(white_star, Color(1.0, 1.0, 1.0, alpha))
	for k in range(8):
		var ang: float = float(k) * (TAU / 8.0) + 0.38
		var dir := Vector2(cos(ang), sin(ang))
		var p0: Vector2 = c + dir * (26.0 + t * 40.0)
		var p1: Vector2 = c + dir * (76.0 + t * 116.0 + (diag_r if k % 2 == 0 else 0.0))
		var col_s: Color = Color(1.0, 0.95, 0.72, alpha * 0.92) if k % 2 == 0 else Color(_parry_fx_color.r, _parry_fx_color.g, _parry_fx_color.b, alpha * 0.88)
		_parry_clash_ctrl.draw_line(p0, p1, col_s, 4.2, true)


func _draw_fever_aura() -> void:
	if _fever_aura_ctrl == null or RoguelikeRun.combo < 5:
		return
	var sz: Vector2 = _fever_aura_ctrl.size
	var dom_sm: Dictionary = BlessingCatalog.get_synergy_meta(RoguelikeRun.get_dominant_archetype())
	var col: Color = dom_sm["aura_color"]
	var high: bool = RoguelikeRun.combo >= 10
	var pulse: float = 0.65 + 0.35 * sin(_anim_t * (7.5 if high else 4.5))
	var a_base: float = (0.28 if high else 0.16) * pulse
	var edge_w: float = 14.0 if high else 10.0
	_fever_aura_ctrl.draw_rect(Rect2(0, 0, sz.x, edge_w), Color(col.r, col.g, col.b, a_base * 0.60), true)
	_fever_aura_ctrl.draw_rect(Rect2(0, 0, edge_w, sz.y), Color(col.r, col.g, col.b, a_base * 0.75), true)
	_fever_aura_ctrl.draw_rect(Rect2(sz.x - edge_w, 0, edge_w, sz.y), Color(col.r, col.g, col.b, a_base * 0.75), true)
	var rim_c := Color(col.r, col.g, col.b, (0.75 if high else 0.45) * pulse)
	var rim_w: float = 3.5 if high else 2.0
	_fever_aura_ctrl.draw_line(Vector2(2, 2), Vector2(sz.x - 2, 2), rim_c, rim_w)
	_fever_aura_ctrl.draw_line(Vector2(2, 2), Vector2(2, sz.y), rim_c, rim_w)
	_fever_aura_ctrl.draw_line(Vector2(sz.x - 2, 2), Vector2(sz.x - 2, sz.y), rim_c, rim_w)


func _draw_frost_overlay() -> void:
	if _frost_overlay == null or not _frost_overlay.visible:
		return
	var sz: Vector2 = _frost_overlay.size
	var pulse: float = 0.75 + 0.25 * sin(_anim_t * 4.2)
	var ice_c := Color(0.56, 0.92, 1.0, 0.24 * pulse)
	_frost_overlay.draw_rect(Rect2(0, 0, sz.x, 16), ice_c, true)
	_frost_overlay.draw_rect(Rect2(0, 0, 16, sz.y), ice_c, true)
	_frost_overlay.draw_rect(Rect2(sz.x - 16, 0, 16, sz.y), ice_c, true)


func _play_ult_screen_flash(col: Color, hold_sec: float = 0.14) -> void:
	if _ult_flash_rect == null:
		return
	_ult_flash_rect.color = col
	_ult_flash_rect.visible = true
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_interval(hold_sec)
	tw.tween_property(_ult_flash_rect, "color:a", 0.0, 0.34)
	tw.tween_callback(func() -> void: _ult_flash_rect.visible = false)


func _show_ult_banner(ult: Dictionary, summary_txt: String, hold_sec: float = 1.45) -> void:
	if _ult_banner == null:
		return
	for ch in _ult_banner.get_children():
		if ch.name != "_ChamferBg":
			ch.queue_free()
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", 4)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_child(ThemeFactory.make_label("%s 奥义 ·【%s】" % [str(ult["symbol"]), str(ult["name"])], 32, ThemeFactory.TAC_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
	var sl := ThemeFactory.make_label(summary_txt, 20, ThemeFactory.TXT_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bv.add_child(sl)
	_ult_banner.add_child(bv)
	_ult_banner.visible = true
	_ult_banner_timer = hold_sec


func _clear_ult_visuals() -> void:
	if _ult_bolts_layer != null:
		for ch in _ult_bolts_layer.get_children():
			ch.queue_free()
	for lb in _ult_multi_labels:
		if is_instance_valid(lb):
			lb.queue_free()
	_ult_multi_labels.clear()


func _try_cast_ultimate(keep_preview_frozen: bool = false) -> Dictionary:
	if _battle_over or _paused or _tutorial_active or _overlay_root.visible:
		return {"ok": false}
	if not RoguelikeRun.can_cast_ultimate():
		return {"ok": false}
	var res: Dictionary = RoguelikeRun.cast_ultimate(_enemy_hp, _enemy_max_hp, _enemy_shield)
	if not bool(res.get("ok", false)):
		return res

	var arch: String = str(res["archetype"])
	var ult: Dictionary = BlessingCatalog.get_ultimate_meta(arch)
	SynthAudio.play_ultimate_burst(arch)
	_add_trauma(0.85)
	_trigger_stage_zoom_punch(1.06, 0.28, keep_preview_frozen)
	if not keep_preview_frozen:
		_trigger_hitstop(0.060)

	_clear_ult_visuals()
	_show_ult_banner(ult, str(res["summary"]), 8.0 if keep_preview_frozen else 1.45)

	match arch:
		"flash":
			if keep_preview_frozen and _ult_flash_rect != null:
				_ult_flash_rect.color = Color(0.28, 0.10, 0.56, 0.24)
				_ult_flash_rect.visible = true
			else:
				_play_ult_screen_flash(Color(0.36, 0.12, 0.68, 0.52), 0.18)
			var sb_n: int = int(res.get("shield_break", 0))
			if sb_n > 0 and _enemy_shield > 0:
				_enemy_shield = maxi(0, _enemy_shield - sb_n)
				if _enemy_shield == 0:
					_enemy_broken = true
				_play_vfx(_vfx_break)
			var hits: Array = res.get("hits", [])
			var total_d: int = int(res.get("damage", 0))
			var prev_hp: int = _enemy_hp
			_enemy_hp = maxi(0, _enemy_hp - total_d)
			if _enemy_hp < prev_hp:
				_enemy_hp_trail_delay = 0.45
			var x_offsets: Array[float] = [-122.0, -62.0, 2.0, 64.0, 122.0]
			var pop_y_offsets: Array[float] = [480.0, 528.0, 555.0, 516.0, 472.0]
			for k in range(mini(5, hits.size())):
				var bx: float = ENEMY_HOME_X - 15.0 + x_offsets[k]
				var pts := PackedVector2Array([
					Vector2(bx + (-16.0 if k % 2 == 0 else 16.0), 152.0),
					Vector2(bx - 30.0, 285.0),
					Vector2(bx + 24.0, 405.0),
					Vector2(bx - 20.0, 535.0),
					Vector2(bx + 6.0, GROUND_Y - 40.0),
				])
				var bolt := Line2D.new()
				bolt.width = 22.0 if k == 2 else 16.0
				bolt.default_color = Color(0.68, 0.42, 1.0, 0.90) if k % 2 == 0 else Color(0.525, 0.718, 0.788, 0.90)
				bolt.joint_mode = Line2D.LINE_JOINT_SHARP
				bolt.points = pts
				var core := Line2D.new()
				core.width = 6.5
				core.default_color = Color(1.0, 1.0, 1.0, 0.98)
				core.points = pts
				bolt.add_child(core)
				_ult_bolts_layer.add_child(bolt)
				if not keep_preview_frozen:
					var tw_b := create_tween()
					tw_b.set_ignore_time_scale(true)
					tw_b.tween_interval(0.18 + float(k) * 0.04)
					tw_b.tween_property(bolt, "modulate:a", 0.0, 0.28)
					tw_b.tween_callback(func() -> void:
						if is_instance_valid(bolt):
							bolt.queue_free()
					)
				var ml := ThemeFactory.make_label("-%d" % int(hits[k]), 30, ThemeFactory.TAC_CYAN if k % 2 == 0 else ThemeFactory.TAC_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
				ml.z_index = 28
				ml.position = Vector2(bx - 55.0, pop_y_offsets[k])
				ml.size = Vector2(110, 40)
				ml.add_theme_color_override("font_outline_color", Color("#0B1220"))
				ml.add_theme_constant_override("outline_size", 7)
				_stage_pivot.add_child(ml)
				_ult_multi_labels.append(ml)
				if not keep_preview_frozen:
					var tw_m := create_tween()
					tw_m.set_ignore_time_scale(true)
					tw_m.tween_property(ml, "position:y", ml.position.y - 36.0, 0.45)
					tw_m.tween_property(ml, "modulate:a", 0.0, 0.25)
					tw_m.tween_callback(func() -> void:
						if is_instance_valid(ml):
							ml.queue_free()
					)
			_trigger_parry_clash_fx(Vector2(ENEMY_HOME_X - 20.0, GROUND_Y - 215.0), 0.25 if keep_preview_frozen else -1.0)
			_trigger_razor_slash_arc(keep_preview_frozen)
			_dmg_label.text = "雷切瞬狱！-%d" % total_d
			_dmg_label.add_theme_font_size_override("font_size", 54)
			_dmg_label.add_theme_color_override("font_color", ThemeFactory.TAC_GOLD)
			_dmg_label.position = Vector2(510, 290)
			_dmg_label.modulate.a = 1.0
			_dmg_label.visible = true
			if not keep_preview_frozen:
				var tw_dl := create_tween()
				tw_dl.set_ignore_time_scale(true)
				tw_dl.tween_interval(0.55)
				tw_dl.tween_property(_dmg_label, "modulate:a", 0.0, 0.25)
				tw_dl.tween_callback(func() -> void: _dmg_label.visible = false)
		"frost":
			_play_ult_screen_flash(Color(0.525, 0.718, 0.788, 0.42), 0.16)
			if _frost_overlay != null:
				_frost_overlay.visible = true
				_frost_overlay.queue_redraw()
			if _atb_bar != null:
				_atb_bar.queue_redraw()
		"revenge":
			_play_ult_screen_flash(Color(0.95, 0.16, 0.26, 0.46), 0.16)
			if _heal_pop_label != null:
				_heal_pop_label.text = "+%d HP · +2 盾" % int(res.get("healed", 0))
				_heal_pop_label.position = Vector2(55, GROUND_Y - 380)
				_heal_pop_label.modulate.a = 1.0
				_heal_pop_label.visible = true
				if not keep_preview_frozen:
					var tw_rh := create_tween()
					tw_rh.set_ignore_time_scale(true)
					tw_rh.tween_property(_heal_pop_label, "position:y", GROUND_Y - 425, 0.48)
					tw_rh.tween_property(_heal_pop_label, "modulate:a", 0.0, 0.26)
					tw_rh.tween_callback(func() -> void: _heal_pop_label.visible = false)
		"sakura":
			_play_ult_screen_flash(Color(0.95, 0.42, 0.68, 0.42), 0.16)
			var cut_d: int = int(res.get("damage", 0))
			var prev_s_hp: int = _enemy_hp
			_enemy_hp = maxi(0, _enemy_hp - cut_d)
			if _enemy_hp < prev_s_hp:
				_enemy_hp_trail_delay = 0.40
			if _sakura_petals != null:
				_sakura_petals.restart()
				_sakura_petals.emitting = true
			if _sakura_arc != null:
				var arc_pts := PackedVector2Array()
				for k in range(21):
					var tk: float = float(k) / 20.0
					arc_pts.append(Vector2(lerpf(60.0, 1020.0, tk), GROUND_Y - 225.0 - sin(tk * PI) * 145.0))
				_sakura_arc.points = arc_pts
				var sc_n: Line2D = _sakura_arc.get_node_or_null("Core") as Line2D
				if sc_n != null:
					sc_n.points = arc_pts
				_sakura_arc.modulate = Color(1, 1, 1, 0.98)
				_sakura_arc.visible = true
				if not keep_preview_frozen:
					var tw_sk := create_tween()
					tw_sk.set_ignore_time_scale(true)
					tw_sk.tween_property(_sakura_arc, "modulate:a", 0.0, 0.45)
					tw_sk.tween_callback(func() -> void: _sakura_arc.visible = false)

	_show_feedback_text("%s 【%s】%s" % [str(ult["symbol"]), str(ult["name"]), str(res["summary"])], ThemeFactory.TAC_GOLD)
	_update_hud()
	_refresh_ult_synergy_strip()

	if bool(_enemy_template.get("is_boss", false)) and _enemy_template.has("phase2_domain") and not RoguelikeRun.phase2_active and (float(_enemy_hp) <= float(_enemy_max_hp) * 0.60 or _enemy_hp <= 0):
		if _enemy_hp <= 0:
			_enemy_hp = 1
		_trigger_boss_phase2(_enemy_template["phase2_domain"])
	if _enemy_hp <= 0 and not keep_preview_frozen:
		_timer_active = false
		_input_locked = true
		_pending_next_q_is_flash = true
		_pending_next_q_timer = 0.55
	return res


func open_tutorial_overlay(force_preview: bool = false) -> void:
	if _tutorial_overlay == null:
		return
	for ch in _tutorial_overlay.get_children():
		ch.queue_free()
	_tutorial_active = true
	_tutorial_overlay.visible = true

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.90)
	_tutorial_overlay.add_child(dim)

	var card := ThemeFactory.make_chamfer_panel(28, 24, {
		"bg": Color(0.048, 0.064, 0.108, 0.97),
		"border": ThemeFactory.TAC_GOLD,
		"border_w": 2.4,
		"chamfer": 24.0,
		"accent_bar": 6.0,
		"accent_color": ThemeFactory.TAC_GOLD,
	})
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -465
	card.offset_right = 465
	card.offset_top = -450
	card.offset_bottom = 450
	_tutorial_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)

	v.add_child(ThemeFactory.make_section_header("作战速览", "", ThemeFactory.TAC_GOLD))

	var tips: Array[Array] = [
		["01", "亮蓝一闪区 · 秒答暴击", "亮蓝区内作答触发「一闪」弹反、破盾并高速充能奥义。", ThemeFactory.TAC_CYAN],
		["02", "单手点选 & 主动奥义", "点选下方四项作答，底部奥义条满能弹升后点击释放。", ThemeFactory.TAC_VIOLET],
		["03", "2 / 4 流派羁绊", "凑齐同流派祝福可激活 2 件初阶与 4 件终极效果。", ThemeFactory.TAC_GOLD],
	]
	for t_item in tips:
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.07, 0.095, 0.155, 0.92), t_item[3], 3, 18, 14, 1))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 14)
		row_p.add_child(rh)
		rh.add_child(ThemeFactory.make_label(t_item[0], 30, t_item[3], true))
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 4)
		tv.add_child(ThemeFactory.make_label(t_item[1], 23, ThemeFactory.TXT_PRIMARY, true))
		var td := ThemeFactory.make_label(t_item[2], 19, ThemeFactory.TXT_SECONDARY, false)
		td.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(td)
		rh.add_child(tv)
		v.add_child(row_p)

	var go_b := Button.new()
	go_b.text = "明白 · 开始战斗"
	go_b.custom_minimum_size = Vector2(0, 92)
	ThemeFactory.style_tactical_btn(go_b, "primary", 26, 20.0, 0.9, 20, 10)
	go_b.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		close_tutorial_overlay()
	)
	v.add_child(go_b)

	if not force_preview:
		v.add_child(ThemeFactory.make_label("仅首次进战弹出，可在暂停菜单随时回看", 16, ThemeFactory.TXT_MICRO, false, HORIZONTAL_ALIGNMENT_CENTER))


func close_tutorial_overlay() -> void:
	_tutorial_active = false
	if _tutorial_overlay != null:
		_tutorial_overlay.visible = false
	SaveManager.mark_tutorial_seen()


func trigger_v45_parry_aura_preview() -> void:
	RoguelikeRun.combo = 10
	RoguelikeRun.max_combo = 10
	RoguelikeRun.ultimate_charge = 100.0
	_enemy_hp_trail.max_value = float(maxi(1, _enemy_max_hp))
	_enemy_hp_trail.value = float(_enemy_max_hp)
	_enemy_hp = maxi(28, int(round(float(_enemy_max_hp) * 0.48)))
	_enemy_hp_trail_delay = 5.0
	_time_left = 3.6
	_time_max = 4.5
	_update_hud()
	_refresh_ult_synergy_strip()

	# Clean non-overlapping hero dash + crisp trailing afterimages + razor metallic cyan blade arc (NO rainbow arc!)
	var hx_home: float = HERO_HOME_X - _hero_sprite.size.x * 0.5
	var dash_dist: float = 205.0
	_spawn_hero_afterimages(hx_home + dash_dist, dash_dist, true)
	_hero_sprite.position.x = hx_home + dash_dist
	_enemy_sprite.position.x = ENEMY_HOME_X - _enemy_sprite.size.x * 0.5 + 32.0
	_trigger_parry_clash_fx(Vector2(575.0, GROUND_Y - 225.0), 0.22)
	_trigger_stage_zoom_punch(1.06, 0.22, true)
	_trigger_razor_slash_arc(true)
	_dmg_label.text = "一闪！\n-286"
	_dmg_label.add_theme_font_size_override("font_size", 60)
	_dmg_label.add_theme_color_override("font_color", ThemeFactory.TAC_CYAN)
	_dmg_label.position = Vector2(530, GROUND_Y - 465)
	_dmg_label.modulate.a = 1.0
	_dmg_label.visible = true
	if _fever_aura_ctrl != null:
		_fever_aura_ctrl.visible = true
		_fever_aura_ctrl.queue_redraw()
	if _aura_particles != null:
		_aura_particles.emitting = true


func trigger_v45_ultimate_preview(arch: String = "flash") -> void:
	RoguelikeRun.selected_class_id = arch
	RoguelikeRun.ultimate_charge = 100.0
	RoguelikeRun.combo = 8
	_update_hud()
	_refresh_ult_synergy_strip()
	_try_cast_ultimate(true)
