extends Control

## MorphologyForgeStage: Two-step Stem/Onbin + Ending Forging Anvil with spark particles & bounce-back feedback.

var _stage: Dictionary = {}
var _puzzles: Array[Dictionary] = []
var _q_idx: int = 0
var _combo: int = 0
var _correct_count: int = 0
var _selected_stem: String = ""
var _selected_end: String = ""
var _stem_ok: bool = false
var _end_ok: bool = false
var _step: int = 1 # 1=stem, 2=ending, 3=done

# UI refs
var _prog_lb: Label = null
var _heat_bar: ProgressBar = null
var _sparks: CPUParticles2D = null
var _lexeme_lb: Label = null
var _group_lb: Label = null
var _task_lb: Label = null
var _slot_stem_btn: PanelContainer = null
var _slot_stem_lb: Label = null
var _slot_end_btn: PanelContainer = null
var _slot_end_lb: Label = null
const Review = preload("res://scripts/ui/MistakeCard.gd")
var _feedback_panel: PanelContainer = null
var _feedback_lb: Label = null
var _op_box: VBoxContainer = null
var _next_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_stage = SaveManager.current_stage
	if _stage.is_empty():
		_stage = DataManager.find_stage("st-1-3")

	# Warm cedar forge room backdrop (100% opaque)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#F5EAE0")
	add_child(bg)

	var deco := Control.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(func() -> void:
		deco.draw_rect(Rect2(0, 0, 1080, 1080), Color("#EBD9C8"))
		deco.draw_rect(Rect2(0, 1080, 1080, 840), Color("#D2BCAA"))
		deco.draw_rect(Rect2(0, 1076, 1080, 10), Color("#A68870"))
		# Warm forge glow arch behind anvil card
		deco.draw_circle(Vector2(540, 480), 230, Color(0.98, 0.72, 0.36, 0.28))
		deco.draw_circle(Vector2(540, 480), 130, Color(1.0, 0.85, 0.48, 0.40))
	)
	add_child(deco)

	# Spark particles for successful forging hits!
	_sparks = CPUParticles2D.new()
	_sparks.position = Vector2(540, 440)
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.88
	_sparks.amount = 28
	_sparks.lifetime = 0.7
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 80.0
	_sparks.initial_velocity_min = 180.0
	_sparks.initial_velocity_max = 420.0
	_sparks.gravity = Vector2(0, 620.0)
	_sparks.scale_amount_min = 7.0
	_sparks.scale_amount_max = 12.0
	_sparks.color = Color("#FFD56B")
	add_child(_sparks)

	PixelWidgets.make_top_hud(
		self,
		str(_stage.get("title", "活用锻造工坊")),
		func() -> void: SceneTransition.go_to("res://scenes/WorldMapScene.tscn")
	)

	# Progress & Forge Heat Bar
	var stat_h := HBoxContainer.new()
	stat_h.position = Vector2(36, 132)
	stat_h.size = Vector2(1008, 52)
	stat_h.add_theme_constant_override("separation", 18)
	add_child(stat_h)
	_prog_lb = ThemeFactory.make_label("第 1 / 6 题", 28, ThemeFactory.INK, true)
	stat_h.add_child(_prog_lb)
	stat_h.add_child(ThemeFactory.make_label("炉温连击", 24, ThemeFactory.VERMILION, true))
	_heat_bar = ProgressBar.new()
	_heat_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heat_bar.custom_minimum_size = Vector2(0, 32)
	_heat_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_heat_bar.max_value = 100.0
	_heat_bar.value = 0.0
	_heat_bar.show_percentage = false
	_heat_bar.add_theme_stylebox_override("background", ThemeFactory.make_flat_badge(Color("#E3D2BE"), ThemeFactory.CEDAR, 10, 2, 2))
	_heat_bar.add_theme_stylebox_override("fill", ThemeFactory.make_flat_badge(Color("#F07436"), Color("#8E2520"), 8, 2, 2))
	stat_h.add_child(_heat_bar)

	# UPPER STAGE: Anvil Card & Dynamic Two-Slot Blueprint
	var anvil_card := PanelContainer.new()
	anvil_card.position = Vector2(36, 198)
	anvil_card.size = Vector2(1008, 760)
	anvil_card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 32, 26))
	add_child(anvil_card)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 18)
	av.alignment = BoxContainer.ALIGNMENT_CENTER
	anvil_card.add_child(av)

	var top_smith := HBoxContainer.new()
	top_smith.alignment = BoxContainer.ALIGNMENT_CENTER
	top_smith.add_theme_constant_override("separation", 18)
	var sp := TextureRect.new()
	sp.texture = ThemeFactory.get_portrait_tex("smith")
	sp.custom_minimum_size = Vector2(92, 92)
	sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_smith.add_child(sp)
	var ic_anvil := PixelWidgets.make_icon("anvil", 54)
	top_smith.add_child(ic_anvil)
	_group_lb = ThemeFactory.make_label("五段动词 · 音便锻造", 28, ThemeFactory.CEDAR, true)
	top_smith.add_child(_group_lb)
	av.add_child(top_smith)

	_lexeme_lb = ThemeFactory.make_label("書く（かく）", 66, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	av.add_child(_lexeme_lb)

	var task_badge := PanelContainer.new()
	task_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	task_badge.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FFE8C8"), ThemeFactory.VERMILION, 14, 28, 10))
	_task_lb = ThemeFactory.make_label("目标：变为 て形（连接/请求）", 30, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER)
	task_badge.add_child(_task_lb)
	av.add_child(task_badge)

	# Visual Two-Step Assembly Slots on the Anvil!
	var slot_row := HBoxContainer.new()
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_row.add_theme_constant_override("separation", 18)
	av.add_child(slot_row)

	_slot_stem_btn = PanelContainer.new()
	_slot_stem_btn.custom_minimum_size = Vector2(340, 128)
	_slot_stem_btn.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FFFDF5"), ThemeFactory.CEDAR, 18, 18, 12))
	_slot_stem_lb = ThemeFactory.make_label("① 词干 / 音便干\n[  ？  ]", 26, ThemeFactory.INK_MUTE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_slot_stem_btn.add_child(_slot_stem_lb)
	slot_row.add_child(_slot_stem_btn)

	slot_row.add_child(ThemeFactory.make_label("＋", 48, ThemeFactory.CEDAR, true))

	_slot_end_btn = PanelContainer.new()
	_slot_end_btn.custom_minimum_size = Vector2(340, 128)
	_slot_end_btn.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#F0E6D0"), ThemeFactory.INK_MUTE, 18, 18, 12))
	_slot_end_lb = ThemeFactory.make_label("② 活用词尾\n[  ？  ]", 26, ThemeFactory.INK_MUTE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_slot_end_btn.add_child(_slot_end_lb)
	slot_row.add_child(_slot_end_btn)

	# Rule Feedback Strip
	_feedback_panel = PanelContainer.new()
	_feedback_panel.position = Vector2(36, 986)
	_feedback_panel.size = Vector2(1008, 128)
	_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 16, 24, 14))
	add_child(_feedback_panel)
	_feedback_lb = ThemeFactory.make_label("第一步：先从下方锻造出正确的「词干 / 音便干」！", 26, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_feedback_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_panel.add_child(_feedback_lb)

	# LOWER AREA: Tightened Two-Step Tile Forging Deck
	var op_bg := PanelContainer.new()
	op_bg.position = Vector2(36, 1140)
	op_bg.size = Vector2(1008, 744)
	op_bg.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 28, 24))
	add_child(op_bg)

	_op_box = VBoxContainer.new()
	_op_box.add_theme_constant_override("separation", 20)
	_op_box.alignment = BoxContainer.ALIGNMENT_CENTER
	op_bg.add_child(_op_box)

	_build_puzzles()
	_render_puzzle()


func _build_puzzles() -> void:
	_puzzles.clear()
	var lv: String = str(_stage.get("level", "N5"))
	var forms: Array = _stage.get("forms", ["te", "ta"])
	var count: int = maxi(3, int(_stage.get("target_count", 6)))
	var verbs: Array[Dictionary] = DataManager.get_verbs_for_level(lv, forms)
	verbs.shuffle()
	for i in range(mini(count, verbs.size())):
		var form: String = str(forms[i % forms.size()])
		_puzzles.append(Morphology.generate_forge_puzzle(verbs[i], form))


func _render_puzzle() -> void:
	Review.clear(_feedback_lb)
	_step = 1
	_selected_stem = ""
	_selected_end = ""
	_stem_ok = false
	_end_ok = false
	if _q_idx >= _puzzles.size():
		_show_victory()
		return

	var pz: Dictionary = _puzzles[_q_idx]
	var lex: Dictionary = pz["lexeme"]
	_prog_lb.text = "第 %d / %d 题 · 连击 ×%d" % [_q_idx + 1, _puzzles.size(), _combo]
	_lexeme_lb.text = "%s（%s）" % [str(lex.get("surface", "")), str(lex.get("reading", ""))]
	_group_lb.text = "%s · 释义：%s" % [str(pz["group_label"]), str(lex.get("meaning", ""))]
	_task_lb.text = "锻造指令：变为 %s" % str(pz["form_label"])

	_slot_stem_btn.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FFF8E1"), ThemeFactory.GOLD, 18, 18, 12))
	_slot_stem_lb.text = "① 词干 / 音便干\n[  ？  ]"
	_slot_stem_lb.add_theme_color_override("font_color", ThemeFactory.CEDAR)
	_slot_end_btn.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#F0E6D0"), ThemeFactory.INK_MUTE, 18, 18, 12))
	_slot_end_lb.text = "② 活用词尾\n[  待装配  ]"
	_slot_end_lb.add_theme_color_override("font_color", ThemeFactory.INK_MUTE)

	_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 16, 24, 14))
	_feedback_lb.text = "第一步：先点击下方正确的「变换词干 / 音便干」块！"

	_rebuild_op_buttons(pz)


func _rebuild_op_buttons(pz: Dictionary) -> void:
	for c in _op_box.get_children():
		c.queue_free()

	if _step == 1:
		_op_box.add_child(ThemeFactory.make_label("① 请选择正确的「词干 / 音便干」：", 30, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
		var opts: Array[Dictionary] = pz["stem_options"]
		for opt in opts:
			var b := Button.new()
			b.text = str(opt["text"])
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 124)
			ThemeFactory.style_button(b, "secondary", 44, true)
			var captured: Dictionary = opt
			b.pressed.connect(func() -> void:
				_on_pick_stem(b, captured, pz)
			)
			_op_box.add_child(b)
	elif _step == 2:
		_op_box.add_child(ThemeFactory.make_label("② 词干锁定！现在装配「活用词尾」：", 30, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
		var opts: Array[Dictionary] = pz["ending_options"]
		for opt in opts:
			var b := Button.new()
			b.text = str(opt["text"])
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 124)
			ThemeFactory.style_button(b, "secondary", 44, false)
			var captured: Dictionary = opt
			b.pressed.connect(func() -> void:
				_on_pick_ending(b, captured, pz)
			)
			_op_box.add_child(b)
	else:
		var target: Dictionary = pz["target"]
		var res_lb := ThemeFactory.make_label("锻造成品：%s（%s）" % [str(target["surface"]), str(target["reading"])], 44, ThemeFactory.MATCHA, true, HORIZONTAL_ALIGNMENT_CENTER)
		_op_box.add_child(res_lb)
		var note_lb := ThemeFactory.make_label(str(target["rule_note"]), 26, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
		note_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_op_box.add_child(note_lb)

		_next_btn = Button.new()
		_next_btn.text = "锻造下一件 →"
		_next_btn.custom_minimum_size = Vector2(0, 118)
		ThemeFactory.style_button(_next_btn, "secondary", 36, false)
		_next_btn.pressed.connect(func() -> void:
			_q_idx += 1
			_render_puzzle()
		)
		_op_box.add_child(_next_btn)


func _bounce_wrong(btn: Button) -> void:
	SynthAudio.play_wrong()
	var orig_x: float = btn.position.x
	var tw := create_tween()
	tw.tween_property(btn, "position:x", orig_x - 22.0, 0.05)
	tw.tween_property(btn, "position:x", orig_x + 22.0, 0.05)
	tw.tween_property(btn, "position:x", orig_x - 10.0, 0.05)
	tw.tween_property(btn, "position:x", orig_x, 0.05)
	btn.modulate = Color(1.0, 0.72, 0.72)
	var tw2 := create_tween()
	tw2.tween_property(btn, "modulate", Color.WHITE, 0.35)


func _on_pick_stem(btn: Button, opt: Dictionary, pz: Dictionary) -> void:
	if bool(opt.get("correct", false)):
		Review.clear(_feedback_lb)
		_stem_ok = true
		_selected_stem = str(opt["text"])
		_slot_stem_lb.text = "① 词干 / 音便干\n[  %s  ]" % _selected_stem
		_slot_stem_lb.add_theme_color_override("font_color", ThemeFactory.MATCHA)
		_slot_stem_btn.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 18, 18, 12))
		_slot_end_btn.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FFF8E1"), ThemeFactory.GOLD, 18, 18, 12))
		_slot_end_lb.text = "② 活用词尾\n[  ？  ]"
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 16, 24, 14))
		_feedback_lb.text = "第一步精准！现在选择匹配的「活用词尾」完成锻造。"
		SynthAudio.play_tap()
		_step = 2
		_rebuild_op_buttons(pz)
	else:
		_combo = 0
		_heat_bar.value = maxf(15.0, _heat_bar.value - 18.0)
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 16, 24, 14))
		_feedback_lb.text = "弹回！%s" % str(opt.get("reason", "词干音便不对哦！"))
		Review.offer(self, _feedback_lb, pz.lexeme.id, opt.text, pz.target.stem + "  →  " + pz.target.surface, _feedback_lb.text, pz.target.reading)
		_bounce_wrong(btn)


func _on_pick_ending(btn: Button, opt: Dictionary, pz: Dictionary) -> void:
	var lex: Dictionary = pz["lexeme"]
	if bool(opt.get("correct", false)):
		Review.clear(_feedback_lb)
		_end_ok = true
		_selected_end = str(opt["text"])
		_combo += 1
		_correct_count += 1
		_heat_bar.value = minf(100.0, _heat_bar.value + 22.0)
		_slot_end_lb.text = "② 活用词尾\n[  %s  ]" % _selected_end
		_slot_end_lb.add_theme_color_override("font_color", ThemeFactory.MATCHA)
		_slot_end_btn.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 18, 18, 12))
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 16, 24, 14))
		_feedback_lb.text = "叮！锻造成功！炉温暴涨至 %d%%！" % int(_heat_bar.value)
		_sparks.restart()
		_sparks.emitting = true
		SynthAudio.play_ok()
		SaveManager.record_answer(str(lex.get("id", "vb")), str(lex.get("group", "godan")) + "_" + str(pz["form"]), str(_stage.get("level", "N5")), "%s → %s" % [str(lex.get("surface", "")), str(pz["target"]["surface"])], true)
		_step = 3
		_rebuild_op_buttons(pz)
	else:
		_combo = 0
		_heat_bar.value = maxf(15.0, _heat_bar.value - 18.0)
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 16, 24, 14))
		_feedback_lb.text = "弹回！%s" % str(opt.get("reason", "词尾配合有误！"))
		SaveManager.record_answer(str(lex.get("id", "vb")), str(lex.get("group", "godan")) + "_" + str(pz["form"]), str(_stage.get("level", "N5")), "%s → %s" % [str(lex.get("surface", "")), str(pz["target"]["surface"])], false)
		Review.offer(self, _feedback_lb, pz.lexeme.id, opt.text, pz.target.ending + "  →  " + pz.target.surface, _feedback_lb.text, pz.target.reading)
		_bounce_wrong(btn)


func _show_victory() -> void:
	var stars: int = 3 if _correct_count >= _puzzles.size() else 2
	SaveManager.record_stage_clear(str(_stage.get("id", "st-1-3")), stars)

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
	vb.add_child(ThemeFactory.make_label("名刀出炉 · 锻造通关！", 44, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(ThemeFactory.make_label("成功锻造 %d 件  ·  获得 %d★" % [_correct_count, stars], 32, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(ThemeFactory.make_label("奖励：+40 金币  +60 XP", 24, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))

	var b := Button.new()
	b.text = "返回世界地图"
	b.custom_minimum_size = Vector2(0, 96)
	ThemeFactory.style_button(b, "secondary", 34, false)
	b.pressed.connect(func() -> void:
		SceneTransition.go_to("res://scenes/WorldMapScene.tscn")
	)
	vb.add_child(b)
