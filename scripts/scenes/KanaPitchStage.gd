extends Control

## KanaPitchStage: Blind Tokyo Pitch-Accent Listening Contour & Kana/Dakuten/Yoon Assembly Stage.

var _stage: Dictionary = {}
var _mode: String = "pitch" # pitch | kana_build | dakuten | yoon
var _questions: Array[Dictionary] = []
var _q_idx: int = 0
var _combo: int = 0
var _correct_count: int = 0
var _answered: bool = false
var _user_pattern: Array[String] = []
var _selected_base: String = ""
var _selected_mod: String = ""

# UI refs
var _prog_lb: Label = null
var _combo_lb: Label = null
var _stage_card: PanelContainer = null
var _blind_prompt: Label = null
var _wave_bars: Control = null
var _reveal_box: VBoxContainer = null
var _reveal_word: Label = null
var _reveal_meta: Label = null
var _reveal_ex: Label = null
const Review = preload("res://scripts/ui/MistakeCard.gd")
var _feedback_panel: PanelContainer = null
var _feedback_lb: Label = null
var _op_area: VBoxContainer = null
var _next_btn: Button = null
var _mora_buttons: Array[Button] = []
var _listening: bool = true
var _pulse_t: float = 0.0
var _pulse_active: bool = false
var _wave_redraw_acc: float = 0.0
var _done_panel: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_listening = SaveManager.listening_questions_enabled()
	_stage = SaveManager.current_stage
	if _stage.is_empty():
		_stage = DataManager.find_stage("st-0-5")
	_mode = str(_stage.get("mode", "pitch"))

	# Clean bright daylight sky-shrine backdrop (100% opaque, zero ghost map)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#E8F3F7")
	add_child(bg)

	# Upper decorative washi indoor shrine backdrop (100% opaque, full rect)
	var horizon := Control.new()
	horizon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizon.draw.connect(func() -> void:
		horizon.draw_rect(Rect2(0, 0, 1080, 1060), Color("#D2EAF5"))
		horizon.draw_rect(Rect2(0, 1060, 1080, 860), Color("#DFEFE0"))
		horizon.draw_rect(Rect2(0, 1054, 1080, 10), Color("#92C482"))
		horizon.draw_circle(Vector2(180, 260), 78, Color(1, 0.96, 0.84, 0.82))
		horizon.draw_circle(Vector2(890, 340), 116, Color(1, 0.82, 0.88, 0.45))
	)
	add_child(horizon)

	add_child(PixelWidgets.make_sakura_particles(14, 1080.0, 960.0))

	PixelWidgets.make_top_hud(
		self,
		str(_stage.get("title", "音调共振关")),
		func() -> void: SceneTransition.go_to("res://scenes/WorldMapScene.tscn")
	)

	# Progress & Combo strip
	var stat_row := HBoxContainer.new()
	stat_row.position = Vector2(36, 132)
	stat_row.custom_minimum_size = Vector2(1008, 52)
	stat_row.add_theme_constant_override("separation", 18)
	add_child(stat_row)
	_prog_lb = ThemeFactory.make_label("第 1 / 5 题", 28, ThemeFactory.INK, true)
	_prog_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_child(_prog_lb)
	_combo_lb = ThemeFactory.make_label("连击 ×0", 28, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_RIGHT)
	stat_row.add_child(_combo_lb)

	# UPPER STAGE: Listening Resonance Shrine Card
	_stage_card = PanelContainer.new()
	_stage_card.position = Vector2(36, 198)
	_stage_card.size = Vector2(1008, 790)
	_stage_card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 32, 26))
	add_child(_stage_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 20)
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage_card.add_child(sv)

	# Character guide row
	var guide_h := HBoxContainer.new()
	guide_h.alignment = BoxContainer.ALIGNMENT_CENTER
	guide_h.add_theme_constant_override("separation", 18)
	var por := TextureRect.new()
	por.texture = ThemeFactory.get_portrait_tex("miko")
	por.custom_minimum_size = Vector2(96, 96)
	por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	por.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	guide_h.add_child(por)
	var g_tag := ThemeFactory.make_label(
		("盲听高低音阶 · 描绘东京音调曲线" if _listening else "看提示描绘东京音调曲线") if _mode == "pitch" else "五十音槽位拼合工坊",
		28, ThemeFactory.CEDAR, true
	)
	guide_h.add_child(g_tag)
	sv.add_child(guide_h)

	_blind_prompt = ThemeFactory.make_label("？ ？ （盲听阶段隐藏答案）", 48, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	_blind_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_blind_prompt)

	# Animated Pitch Wave Visualizer
	_wave_bars = Control.new()
	_wave_bars.custom_minimum_size = Vector2(0, 128)
	_wave_bars.draw.connect(_draw_wave_bars)
	sv.add_child(_wave_bars)

	# Play audio button
	var listen_btn := Button.new()
	listen_btn.text = "播放音调提示（再听一遍）"
	listen_btn.custom_minimum_size = Vector2(460, 82)
	listen_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThemeFactory.style_button(listen_btn, "secondary", 28, false)
	listen_btn.pressed.connect(func() -> void:
		_play_current_hint()
	)
	listen_btn.visible = _listening
	sv.add_child(listen_btn)

	# Reveal card (strictly hidden until answered!)
	_reveal_box = VBoxContainer.new()
	_reveal_box.visible = false
	_reveal_box.add_theme_constant_override("separation", 8)
	sv.add_child(_reveal_box)
	_reveal_word = ThemeFactory.make_label("", 44, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER)
	_reveal_meta = ThemeFactory.make_label("", 26, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	_reveal_ex = ThemeFactory.make_label("", 25, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_reveal_box.add_child(_reveal_word)
	_reveal_box.add_child(_reveal_meta)
	_reveal_box.add_child(_reveal_ex)

	# Feedback strip
	_feedback_panel = PanelContainer.new()
	_feedback_panel.position = Vector2(36, 1012)
	_feedback_panel.size = Vector2(1008, 126)
	_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 16, 24, 14))
	add_child(_feedback_panel)
	_feedback_lb = ThemeFactory.make_label("点击下方音阶砖块，切换每一拍的「高 H / 低 L」，完成后点「提交共振」", 26, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_feedback_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_panel.add_child(_feedback_lb)

	# LOWER AREA: Tightened comfortable one-handed thumb deck
	var op_bg := PanelContainer.new()
	op_bg.position = Vector2(36, 1164)
	op_bg.size = Vector2(1008, 720)
	op_bg.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 28, 24))
	add_child(op_bg)

	_op_area = VBoxContainer.new()
	_op_area.add_theme_constant_override("separation", 22)
	_op_area.alignment = BoxContainer.ALIGNMENT_CENTER
	op_bg.add_child(_op_area)

	_build_questions()
	_render_question()


func _build_questions() -> void:
	_questions.clear()
	var count: int = maxi(3, int(_stage.get("target_count", 5)))
	if _mode == "pitch":
		var pool: Array[Dictionary] = DataManager.get_pitch_pairs()
		pool.shuffle()
		for i in range(mini(count, pool.size())):
			_questions.append(pool[i])
	elif _mode == "dakuten":
		var pool: Array[Dictionary] = DataManager.get_dakuten_kana()
		pool.shuffle()
		for i in range(mini(count, pool.size())):
			_questions.append(pool[i])
	elif _mode == "yoon":
		var pool: Array[Dictionary] = DataManager.get_yoon_kana()
		pool.shuffle()
		for i in range(mini(count, pool.size())):
			_questions.append(pool[i])
	else:
		var pool: Array[Dictionary] = DataManager.get_basic_kana()
		var sub: Array[Dictionary] = pool.slice(0, 25)
		sub.shuffle()
		for i in range(mini(count, sub.size())):
			_questions.append(sub[i])


func _render_question() -> void:
	Review.clear(_feedback_lb)
	_answered = false
	_pulse_t = 0.0
	_reveal_box.visible = false
	for c in _op_area.get_children():
		c.queue_free()
	_mora_buttons.clear()

	if _q_idx >= _questions.size():
		_show_victory()
		return

	var q: Dictionary = _questions[_q_idx]
	_prog_lb.text = "第 %d / %d 题 · %s" % [_q_idx + 1, _questions.size(), ("音调盲听" if _listening else "音调读图") if _mode == "pitch" else "假名拼合"]
	_combo_lb.text = "连击 ×%d" % _combo

	if _mode == "pitch":
		var mora: Array = q.get("mora", ["あ", "め"])
		_user_pattern.clear()
		for _i in range(mora.size()):
			_user_pattern.append("L")
		if _listening:
			# Strictly hide kanji & kana answer during blind phase!
			var dots: Array[String] = []
			for _i in range(mora.size()):
				dots.append("拍 %d" % (_i + 1))
			_blind_prompt.text = "盲听 %d 拍词 · 音高轮廓？\n%s" % [mora.size(), "   |   ".join(dots)]
			_feedback_lb.text = "请点击「播放音调提示」细听高低音跃迁，再用下方砖块还原每一拍的 H / L 轮廓！"
		else:
			var levels: PackedStringArray = []
			for tone in q.get("pitch_pattern", []):
				levels.append("高" if tone == "H" else "低")
			_blind_prompt.text = "%s\n%s" % [str(q.get("word", "")), " → ".join(levels)]
			_feedback_lb.text = "照着上面的音调顺序，点击下方砖块切换高低。"
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCF8EE"), ThemeFactory.CEDAR, 16, 24, 14))

		_op_area.add_child(ThemeFactory.make_label("点击各拍音阶砖块描绘 L / H 走势：", 28, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))

		var tile_row := HBoxContainer.new()
		tile_row.alignment = BoxContainer.ALIGNMENT_CENTER
		tile_row.add_theme_constant_override("separation", 26)
		_op_area.add_child(tile_row)

		for i in range(mora.size()):
			var col_v := VBoxContainer.new()
			col_v.add_theme_constant_override("separation", 12)
			col_v.alignment = BoxContainer.ALIGNMENT_CENTER
			tile_row.add_child(col_v)

			var b := Button.new()
			b.text = "第 %d 拍\nL  低" % (i + 1)
			b.custom_minimum_size = Vector2(210, 220)
			ThemeFactory.style_button(b, "secondary", 34, true)
			var idx: int = i
			b.pressed.connect(func() -> void:
				if _answered:
					return
				_user_pattern[idx] = "H" if _user_pattern[idx] == "L" else "L"
				_refresh_mora_btn(idx)
				if _listening:
					SynthAudio.play_pitch_pattern([_user_pattern[idx]])
				_wave_bars.queue_redraw()
			)
			col_v.add_child(b)
			_mora_buttons.append(b)

		var submit_btn := Button.new()
		submit_btn.text = "提交音调共振"
		submit_btn.custom_minimum_size = Vector2(0, 104)
		ThemeFactory.style_button(submit_btn, "primary", 36, false)
		submit_btn.pressed.connect(func() -> void:
			_submit_pitch()
		)
		_op_area.add_child(submit_btn)

		_next_btn = Button.new()
		_next_btn.text = "下一题 →"
		_next_btn.custom_minimum_size = Vector2(0, 96)
		_next_btn.visible = false
		ThemeFactory.style_button(_next_btn, "secondary", 34, false)
		_next_btn.pressed.connect(func() -> void:
			_q_idx += 1
			_render_question()
		)
		_op_area.add_child(_next_btn)

		if _listening:
			_play_current_hint()
	else:
		# Kana / Dakuten / Yoon slot assembly
		_selected_base = ""
		_selected_mod = ""
		var romaji: String = str(q.get("romaji", ""))
		_blind_prompt.text = "%s\n[  %s  ]" % ["听音拼合假名" if _listening else "看罗马字拼合假名", romaji.to_upper()]
		_feedback_lb.text = "助记：%s" % str(q.get("mnemonic", "请选出正确的基础假名与变音标记！"))
		var slot_preview := ThemeFactory.make_label("当前拼合：[  ＿  ] + [  ＿  ]", 36, ThemeFactory.CEDAR, true, HORIZONTAL_ALIGNMENT_CENTER)
		_op_area.add_child(slot_preview)

		if _mode == "dakuten" or _mode == "yoon":
			var base_target: String = str(q.get("base", "か"))
			var mod_target: String = str(q.get("mark", q.get("small", "゛")))
			var bases: Array[String] = [base_target]
			var distract_bases: Array[String] = ["か", "き", "さ", "し", "た", "ち", "は", "ひ", "に", "み", "り"]
			distract_bases.shuffle()
			for db in distract_bases:
				if not bases.has(db):
					bases.append(db)
				if bases.size() >= 4:
					break
			bases.shuffle()

			_op_area.add_child(ThemeFactory.make_label("① 选择基础清音：", 26, ThemeFactory.INK, true))
			var bh := HBoxContainer.new()
			bh.alignment = BoxContainer.ALIGNMENT_CENTER
			bh.add_theme_constant_override("separation", 16)
			_op_area.add_child(bh)
			for ch in bases:
				var bb := Button.new()
				bb.text = ch
				bb.custom_minimum_size = Vector2(180, 110)
				ThemeFactory.style_button(bb, "secondary", 44, true)
				var captured: String = ch
				bb.pressed.connect(func() -> void:
					_selected_base = captured
					SynthAudio.play_tap()
					slot_preview.text = "当前拼合：[  %s  ] + [  %s  ]" % [_selected_base, _selected_mod if _selected_mod != "" else "＿"]
				)
				bh.add_child(bb)

			var mods: Array[String] = ["゛", "゜", "无"] if _mode == "dakuten" else ["ゃ", "ゅ", "ょ"]
			_op_area.add_child(ThemeFactory.make_label("② 选择变音/小拗音槽位：", 26, ThemeFactory.INK, true))
			var mh := HBoxContainer.new()
			mh.alignment = BoxContainer.ALIGNMENT_CENTER
			mh.add_theme_constant_override("separation", 18)
			_op_area.add_child(mh)
			for md in mods:
				var mb := Button.new()
				mb.text = md
				mb.custom_minimum_size = Vector2(220, 110)
				ThemeFactory.style_button(mb, "secondary", 42, false)
				var cm: String = md
				mb.pressed.connect(func() -> void:
					_selected_mod = cm
					SynthAudio.play_tap()
					slot_preview.text = "当前拼合：[  %s  ] + [  %s  ]" % [_selected_base if _selected_base != "" else "＿", _selected_mod]
				)
				mh.add_child(mb)

			var ok_b := Button.new()
			ok_b.text = "校验拼合"
			ok_b.custom_minimum_size = Vector2(0, 96)
			ThemeFactory.style_button(ok_b, "primary", 34, false)
			ok_b.pressed.connect(func() -> void:
				if _answered:
					return
				var hit: bool = (_selected_base == base_target and _selected_mod == mod_target)
				_finish_kana_answer(hit, q, _selected_base + " + " + _selected_mod)
			)
			_op_area.add_child(ok_b)
		else:
			var target_h: String = str(q.get("hira", "あ"))
			var pool_b: Array[Dictionary] = DataManager.get_basic_kana()
			var opts: Array[String] = [target_h]
			pool_b.shuffle()
			for item in pool_b:
				var hh: String = str(item.get("hira", ""))
				if hh != "" and not opts.has(hh):
					opts.append(hh)
				if opts.size() >= 4:
					break
			opts.shuffle()
			var gh := GridContainer.new()
			gh.columns = 2
			gh.add_theme_constant_override("h_separation", 24)
			gh.add_theme_constant_override("v_separation", 24)
			_op_area.add_child(gh)
			for op in opts:
				var ob := Button.new()
				ob.text = op
				ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ob.custom_minimum_size = Vector2(0, 140)
				ThemeFactory.style_button(ob, "secondary", 54, true)
				var co: String = op
				ob.pressed.connect(func() -> void:
					if _answered:
						return
					_finish_kana_answer(co == target_h, q, co)
				)
				gh.add_child(ob)

		_next_btn = Button.new()
		_next_btn.text = "下一题 →"
		_next_btn.custom_minimum_size = Vector2(0, 92)
		_next_btn.visible = false
		ThemeFactory.style_button(_next_btn, "secondary", 34, false)
		_next_btn.pressed.connect(func() -> void:
			_q_idx += 1
			_render_question()
		)
		_op_area.add_child(_next_btn)

	_wave_bars.queue_redraw()


func _refresh_mora_btn(idx: int) -> void:
	var b: Button = _mora_buttons[idx]
	var is_h: bool = (_user_pattern[idx] == "H")
	b.text = "第 %d 拍\n%s" % [idx + 1, "H  高 ↑" if is_h else "L  低 ↓"]
	ThemeFactory.style_button(b, "primary" if is_h else "secondary", 34, false)


func _submit_pitch() -> void:
	if _answered:
		return
	var q: Dictionary = _questions[_q_idx]
	var expected: Array = q.get("pitch_pattern", [])
	var ok: bool = (_user_pattern.size() == expected.size())
	if ok:
		for i in range(expected.size()):
			if _user_pattern[i] != str(expected[i]):
				ok = false
				break
	_answered = true
	_combo = (_combo + 1) if ok else 0
	if ok:
		_correct_count += 1
		SynthAudio.play_ok()
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 16, 24, 14))
		_feedback_lb.text = "音调共振成功！这就是「%s」的标准东京高低走势。" % str(q.get("word", ""))
	else:
		SynthAudio.play_wrong()
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 16, 24, 14))
		_feedback_lb.text = "差一点点！正确音调为 %s（对照词：%s）。" % ["→".join(PackedStringArray(expected)), str(q.get("pair_word", ""))]
	_combo_lb.text = "连击 ×%d" % _combo

	# Flip reveal card with kanji, reading, pitch nucleus & example!
	_blind_prompt.text = "答案揭晓"
	_reveal_word.text = "%s（%s）" % [str(q.get("word", "")), str(q.get("reading", ""))]
	_reveal_meta.text = "释义：%s · 音调核：%d 型（%s）" % [str(q.get("meaning", "")), int(q.get("pitch_nucleus", 0)), "→".join(PackedStringArray(expected))]
	_reveal_ex.text = "例句：%s" % str(q.get("example", ""))
	_reveal_box.visible = true

	if not ok:
		Review.offer(self, _feedback_lb, q.id, " → ".join(_user_pattern), " → ".join(expected), _reveal_word.text + " · " + _reveal_meta.text, q.reading)
	SaveManager.record_answer(str(q.get("id", "pitch")), "pitch_minimal", str(_stage.get("level", "PRE")), str(q.get("word", "")), ok)
	if _next_btn != null:
		_next_btn.visible = true
	_wave_bars.queue_redraw()


func _finish_kana_answer(ok: bool, q: Dictionary, chosen: String) -> void:
	_answered = true
	_combo = (_combo + 1) if ok else 0
	if ok:
		_correct_count += 1
		SynthAudio.play_ok()
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#E3F4E7"), ThemeFactory.MATCHA, 16, 24, 14))
		_feedback_lb.text = "拼合精准！平假名 %s / 片假名 %s" % [str(q.get("hira", "")), str(q.get("kata", ""))]
	else:
		SynthAudio.play_wrong()
		_feedback_panel.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color("#FCE8E6"), ThemeFactory.VERMILION, 16, 24, 14))
		_feedback_lb.text = "正确答案是 %s（%s · 读音 %s）" % [str(q.get("hira", "")), str(q.get("kata", "")), str(q.get("romaji", ""))]
	_reveal_word.text = "%s  /  %s" % [str(q.get("hira", "")), str(q.get("kata", ""))]
	_reveal_meta.text = "罗马音：%s" % str(q.get("romaji", ""))
	_reveal_ex.text = str(q.get("mnemonic", ""))
	_reveal_box.visible = true
	if not ok:
		Review.offer(self, _feedback_lb, "kana-" + q.romaji, chosen, _reveal_word.text, _reveal_meta.text + "  " + _reveal_ex.text, q.hira)
	SaveManager.record_answer("kana-" + str(q.get("romaji", "")), "kana_" + _mode, "PRE", str(q.get("hira", "")), ok)
	if _next_btn != null:
		_next_btn.visible = true


func _play_current_hint() -> void:
	if _q_idx >= _questions.size():
		return
	var q: Dictionary = _questions[_q_idx]
	if _mode == "pitch":
		SynthAudio.play_pitch_pattern(q.get("pitch_pattern", ["L", "H"]))
	else:
		SynthAudio.play_ok()
	_pulse_active = true
	_pulse_t = 0.0


func _draw_wave_bars() -> void:
	var w: float = _wave_bars.size.x
	var h: float = _wave_bars.size.y
	if w <= 10.0:
		return
	var q: Dictionary = _questions[_q_idx] if _q_idx < _questions.size() else {}
	var pat: Array = _user_pattern if _mode == "pitch" else ["L", "H", "L"]
	if _answered and _mode == "pitch":
		pat = q.get("pitch_pattern", _user_pattern)
	var n: int = maxi(1, pat.size())
	var step_w: float = minf(200.0, (w - 140.0) / float(n))
	var start_x: float = (w - step_w * n) * 0.5
	var prev_pt: Vector2 = Vector2.ZERO

	for i in range(n):
		var is_h: bool = str(pat[i]) == "H"
		var cx: float = start_x + step_w * (i + 0.5)
		var cy: float = 34.0 if is_h else h - 32.0
		var pt := Vector2(cx, cy)
		if i > 0:
			_wave_bars.draw_line(prev_pt, pt, ThemeFactory.VERMILION if is_h else ThemeFactory.SKY, 7.0)
		var bar_col: Color = ThemeFactory.VERMILION if is_h else ThemeFactory.SKY
		_wave_bars.draw_rect(Rect2(cx - 28, cy + 10, 56, h - cy - 10), Color(bar_col.r, bar_col.g, bar_col.b, 0.25))
		_wave_bars.draw_circle(pt, 18.0, ThemeFactory.INK)
		_wave_bars.draw_circle(pt, 13.0, bar_col)
		prev_pt = pt


func _process(delta: float) -> void:
	if _pulse_active:
		_pulse_t += delta
		_wave_redraw_acc += delta
		if _pulse_t > 0.9:
			_pulse_active = false
			_wave_redraw_acc = 0.0
			_wave_bars.queue_redraw()
		elif _wave_redraw_acc >= 0.05:
			_wave_redraw_acc = 0.0
			_wave_bars.queue_redraw()


func _show_victory() -> void:
	var acc: float = float(_correct_count) / maxf(1.0, float(_questions.size()))
	var stars: int = 3 if acc >= 0.9 else (2 if acc >= 0.65 else 1)
	SaveManager.record_stage_clear(str(_stage.get("id", "st-0-5")), stars)

	_done_panel = PanelContainer.new()
	_done_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_done_panel.offset_left = -430
	_done_panel.offset_right = 430
	_done_panel.offset_top = -310
	_done_panel.offset_bottom = 310
	_done_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 34, 30))
	add_child(_done_panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 22)
	_done_panel.add_child(vb)
	vb.add_child(ThemeFactory.make_label("共振完成 · 通关达成！", 44, ThemeFactory.VERMILION, true, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(ThemeFactory.make_label("正确率 %d / %d  ·  获得 %d★" % [_correct_count, _questions.size(), stars], 32, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(ThemeFactory.make_label("奖励：+40 金币  +60 经验  已加入复习队列", 24, ThemeFactory.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))

	var back_b := Button.new()
	back_b.text = "返回世界地图"
	back_b.custom_minimum_size = Vector2(0, 96)
	ThemeFactory.style_button(back_b, "secondary", 34, false)
	back_b.pressed.connect(func() -> void:
		SceneTransition.go_to("res://scenes/WorldMapScene.tscn")
	)
	vb.add_child(back_b)
