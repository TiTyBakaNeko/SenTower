extends Control

## V9.0 清新现代手绘 / 矢量纸片风备战编成页（HeroGearScene）
## 浅色水彩纸展示 4 职业纸片主角立绘 + 纯白特种纸天赋卡（鼠尾草青进度点）。

var _toast_lb: Label = null
var _root_scroll_v: VBoxContainer = null
var _top_bar_refs: Dictionary = {}
var _view_tab: String = "talents"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ThemeFactory.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	MusicPlayer.set_tension(false)
	MusicPlayer.play_track("title_map")

	MobileShell.make_section_bg(self)
	_top_bar_refs = MobileShell.build_top_hero_bar(self, true, true)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 48
	scroll.offset_right = -48
	scroll.offset_top = 156 + top_safe
	scroll.offset_bottom = -202 - bot_safe
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ThemeFactory.setup_touch_scroll(scroll)
	add_child(scroll)

	_root_scroll_v = VBoxContainer.new()
	_root_scroll_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_scroll_v.add_theme_constant_override("separation", 20)
	scroll.add_child(_root_scroll_v)

	MobileShell.build_bottom_nav(self, "gear")
	MobileShell.bind_safe_area_responsive(self, _on_safe_area_changed)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE):
		SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		SceneTransition.go_to("res://scenes/CampaignMapScene.tscn")
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.flush_save()


func _on_safe_area_changed() -> void:
	if is_inside_tree():
		queue_redraw()


func _refresh() -> void:
	for c in _root_scroll_v.get_children():
		c.queue_free()

	var s_lb: Label = _top_bar_refs.get("shards") as Label
	if s_lb != null:
		s_lb.text = str(SaveManager.get_shards())

	var cdef_cur: Dictionary = ClassCatalog.get_class_def(SaveManager.get_selected_class_id())
	var cur_cc := Color(str(cdef_cur["color"]))
	var stats: Dictionary = SaveManager.get_roguelike_base_stats()

	# 纯白特种纸职业展示主卡
	var hero_card := ThemeFactory.make_paper_card(28, 24, 34, ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER, 18)
	hero_card.custom_minimum_size = Vector2(0, 412)
	_root_scroll_v.add_child(hero_card)

	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 24)
	hero_card.add_child(hh)

	var stand := PanelContainer.new()
	stand.custom_minimum_size = Vector2(340, 360)
	stand.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, ThemeFactory.CARD_BORDER_SOFT, 26, 12, 12, 0, 0, 0.0))
	var sp_wrap := Control.new()
	sp_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stand.add_child(sp_wrap)
	var shadow := ThemeFactory.make_contact_shadow(Vector2(158, 326), Vector2(68, 12), Color(0.24, 0.34, 0.36, 0.14))
	sp_wrap.add_child(shadow)
	var hero_v := ThemeFactory.make_sprite_view(ThemeFactory.load_art(ThemeFactory.get_hero_sprite_path()), Rect2(14, 10, 290, 316))
	sp_wrap.add_child(hero_v)
	hh.add_child(stand)

	var stat_v := VBoxContainer.new()
	stat_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_v.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_v.add_theme_constant_override("separation", 10)
	hh.add_child(stat_v)

	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(cur_cc.r, cur_cc.g, cur_cc.b, 0.14), Color(0, 0, 0, 0), 999, 14, 5, 0))
	badge.add_child(ThemeFactory.make_label("当前职业 · 荣誉 %d 阶" % int(stats["lv"]), 17, cur_cc, true))
	stat_v.add_child(badge)

	stat_v.add_child(ThemeFactory.make_label(str(cdef_cur["name"]), 36, ThemeFactory.INK_PRIMARY, true))

	var cp_lb := ThemeFactory.make_label("%s\n%s" % [str(cdef_cur["blessing_desc"]), str(cdef_cur["passive_desc"])], 18, ThemeFactory.INK_SECONDARY, false)
	cp_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat_v.add_child(cp_lb)

	var rl_stats: Dictionary = SaveManager.get_roguelike_base_stats()
	var base_atk_disp: int = int(round(float(rl_stats["atk"]) * (1.0 + float(cdef_cur.get("atk_bonus_pct", 0.0)))))
	for row_info in [
		["战内生命", str(int(rl_stats["max_hp"]) + int(cdef_cur.get("hp_bonus", 0))), ThemeFactory.SAGE],
		["战内攻击", str(base_atk_disp), ThemeFactory.CORAL],
		["答题时限", "%.2fs" % (RoguelikeRun.BASE_ANSWER_TIME + float(rl_stats.get("base_time_bonus", 0.0)) + float(cdef_cur.get("time_bonus", 0.0))), ThemeFactory.DUSK_BLUE],
	]:
		var sr := PanelContainer.new()
		sr.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_IVORY, Color(0, 0, 0, 0), 16, 16, 8, 0, 0, 0.0))
		var sh := HBoxContainer.new()
		var kl := ThemeFactory.make_label(row_info[0], 18, ThemeFactory.INK_SECONDARY, false)
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sh.add_child(kl)
		sh.add_child(ThemeFactory.make_label(row_info[1], 24, row_info[2], true))
		sr.add_child(sh)
		stat_v.add_child(sr)

	# 4 职业纸片切换栏
	var cls_row := HBoxContainer.new()
	cls_row.add_theme_constant_override("separation", 12)
	_root_scroll_v.add_child(cls_row)
	var cur_cid: String = SaveManager.get_selected_class_id()
	for cd in ClassCatalog.get_all_classes():
		var cid: String = str(cd["id"])
		var is_sel: bool = (cid == cur_cid)
		var cc := Color(str(cd["color"]))
		var cb := Button.new()
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 148)
		var sb := ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, cc if is_sel else ThemeFactory.CARD_BORDER, 24, 6, 8, 3 if is_sel else 2, 12 if is_sel else 4, 4.0)
		cb.add_theme_stylebox_override("normal", sb)
		cb.add_theme_stylebox_override("hover", sb)
		cb.add_theme_stylebox_override("pressed", sb)
		ThemeFactory.add_press_feedback(cb)

		var cv := VBoxContainer.new()
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cv.offset_top = 8
		cv.offset_bottom = -8
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 6)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp_mini := ThemeFactory.make_sprite_view(ThemeFactory.load_art(str(cd["hero_tex"])), Rect2(0, 0, 82, 86))
		sp_mini.custom_minimum_size = Vector2(82, 86)
		sp_mini.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(sp_mini)
		var nlb := ThemeFactory.make_label(str(cd["name"]), 18, ThemeFactory.INK_PRIMARY if is_sel else ThemeFactory.INK_SECONDARY, is_sel, HORIZONTAL_ALIGNMENT_CENTER)
		nlb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(nlb)
		cb.add_child(cv)
		var cap_cid: String = cid
		cb.pressed.connect(func() -> void:
			SaveManager.set_selected_class_id(cap_cid)
			SynthAudio.play_ok()
			if _top_bar_refs.has("bar") and _top_bar_refs["bar"] != null:
				(_top_bar_refs["bar"] as Node).queue_free()
			_top_bar_refs = MobileShell.build_top_hero_bar(self, true, true)
			_refresh()
		)
		cls_row.add_child(cb)

	# 分段视图切换 Tab
	var tab_tray := PanelContainer.new()
	tab_tray.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.PAPER_SAND, Color(0, 0, 0, 0), 22, 8, 8, 0, 0, 0.0))
	_root_scroll_v.add_child(tab_tray)
	var tab_h := HBoxContainer.new()
	tab_h.add_theme_constant_override("separation", 8)
	tab_tray.add_child(tab_h)
	for ti in [["talents", "永久天赋 (6)"], ["relics", "遗物图鉴 (10)"], ["gear", "行囊装备"]]:
		var b := Button.new()
		b.text = ti[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 58)
		var act: bool = (_view_tab == str(ti[0]))
		if act:
			var sb_a := ThemeFactory.make_paper_card_style(ThemeFactory.CARD_WHITE, ThemeFactory.CARD_BORDER_SOFT, 16, 10, 6, 1, 6, 2.0)
			b.add_theme_stylebox_override("normal", sb_a)
			b.add_theme_stylebox_override("hover", sb_a)
			b.add_theme_stylebox_override("pressed", sb_a)
			b.add_theme_font_override("font", ThemeFactory.get_font(true))
			b.add_theme_color_override("font_color", ThemeFactory.INK_PRIMARY)
		else:
			var emp := StyleBoxEmpty.new()
			b.add_theme_stylebox_override("normal", emp)
			b.add_theme_stylebox_override("hover", emp)
			b.add_theme_stylebox_override("pressed", emp)
			b.add_theme_font_override("font", ThemeFactory.get_font(false))
			b.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
		b.add_theme_font_size_override("font_size", 22)
		var ck: String = str(ti[0])
		b.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			_view_tab = ck
			_refresh()
		)
		tab_h.add_child(b)

	_toast_lb = ThemeFactory.make_label("消耗灵石永久强化基础能力", 19, ThemeFactory.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER)
	_root_scroll_v.add_child(_toast_lb)

	match _view_tab:
		"relics": _render_relic_codex()
		"gear": _render_gear_backpack()
		_: _render_talents()

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 24)
	_root_scroll_v.add_child(sp)


func _render_talents() -> void:
	for t in BlessingCatalog.TALENTS:
		var tid: String = str(t["id"])
		var cur_lv: int = SaveManager.get_talent_lv(tid)
		var max_lv: int = int(t["max_lv"])
		var cost: int = BlessingCatalog.get_talent_cost(tid, cur_lv)
		var is_max: bool = (cur_lv >= max_lv)

		var card := ThemeFactory.make_paper_card(24, 18, 26, ThemeFactory.CARD_WHITE, ThemeFactory.SAGE if cur_lv > 0 else ThemeFactory.CARD_BORDER, 10)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 18)
		card.add_child(h)

		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(72, 72)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_box.add_theme_stylebox_override("panel", ThemeFactory.make_paper_card_style(ThemeFactory.SAGE_SOFT if cur_lv > 0 else ThemeFactory.PAPER_SAND, Color(0, 0, 0, 0), 20, 0, 0, 0, 0, 0.0))
		var ic := LineIcon.create("spark" if cur_lv > 0 else "shield", Vector2(34, 34), ThemeFactory.SAGE if cur_lv > 0 else ThemeFactory.INK_MUTED, 2.8, cur_lv > 0)
		ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		ic.offset_left = -17
		ic.offset_right = 17
		ic.offset_top = -17
		ic.offset_bottom = 17
		ic_box.add_child(ic)
		h.add_child(ic_box)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 8)

		var title_r := HBoxContainer.new()
		title_r.add_theme_constant_override("separation", 10)
		title_r.add_child(ThemeFactory.make_label(str(t["name"]), 26, ThemeFactory.INK_PRIMARY, true))
		title_r.add_child(ThemeFactory.make_label("%d / %d" % [cur_lv, max_lv], 20, ThemeFactory.SAGE, true))
		info.add_child(title_r)

		# 鼠尾草青进度点
		var seg_h := HBoxContainer.new()
		seg_h.add_theme_constant_override("separation", 8)
		for k in range(max_lv):
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(28, 10)
			var dsb := StyleBoxFlat.new()
			dsb.bg_color = ThemeFactory.SAGE if k < cur_lv else Color("#E5DFD3")
			dsb.set_corner_radius_all(5)
			dot.add_theme_stylebox_override("panel", dsb)
			seg_h.add_child(dot)
		info.add_child(seg_h)

		info.add_child(ThemeFactory.make_label("%s · 当前：%s" % [str(t["desc"]), BlessingCatalog.get_talent_bonus_text(tid, cur_lv)], 18, ThemeFactory.INK_SECONDARY))
		h.add_child(info)

		var up_b := Button.new()
		up_b.text = "已满" if is_max else ("强化\n%d 灵石" % cost)
		up_b.disabled = is_max or SaveManager.get_shards() < cost
		up_b.custom_minimum_size = Vector2(142, 78)
		up_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ThemeFactory.style_tactical_btn(up_b, "disabled" if is_max else ("primary" if SaveManager.get_shards() >= cost else "secondary"), 19, 20.0, 0.0, 10, 6)
		up_b.pressed.connect(func() -> void:
			var res: Dictionary = SaveManager.upgrade_talent(tid)
			SynthAudio.play_ok() if bool(res["ok"]) else SynthAudio.play_wrong()
			_refresh()
			if _toast_lb != null:
				_toast_lb.text = str(res["msg"])
		)
		h.add_child(up_b)
		_root_scroll_v.add_child(card)


func _render_relic_codex() -> void:
	var collected: Array = SaveManager.data.get("collected_relics", [])
	for r in BlessingCatalog.RELICS:
		var rid: String = str(r["id"])
		var got: bool = collected.has(rid)
		var card := ThemeFactory.make_paper_card(22, 16, 24, ThemeFactory.CARD_WHITE if got else Color("#F3EFE8"), ThemeFactory.CARD_BORDER, 6 if got else 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		card.add_child(h)
		var ic := ThemeFactory.make_portrait_frame(str(r["icon_path"]), 74, ThemeFactory.AMBER if got else ThemeFactory.CARD_BORDER_SOFT, ThemeFactory.PAPER_IVORY, false)
		if not got:
			ic.modulate = Color(0.75, 0.75, 0.75, 0.55)
		h.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 4)
		info.add_child(ThemeFactory.make_label("%s  ·  %s" % [str(r["name"]), "已收录" if got else "未发现"], 23, ThemeFactory.INK_PRIMARY if got else ThemeFactory.INK_MUTED, true))
		info.add_child(ThemeFactory.make_label(str(r["desc"]), 18, ThemeFactory.INK_SECONDARY))
		h.add_child(info)
		_root_scroll_v.add_child(card)


func _render_gear_backpack() -> void:
	for g in SaveManager.get_inventory():
		var uid: String = str(g.get("uid", ""))
		var equipped: bool = SaveManager.is_equipped(uid)
		var gs: Dictionary = GameConfig.calc_gear_stats(g)
		var cost: int = GameConfig.get_upgrade_cost(g)

		var card := ThemeFactory.make_paper_card(22, 16, 24, ThemeFactory.CARD_WHITE, ThemeFactory.SAGE if equipped else ThemeFactory.CARD_BORDER, 8)
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 16)
		card.add_child(ch)
		ch.add_child(ThemeFactory.make_gear_icon_frame(g, 76))
		var gv := VBoxContainer.new()
		gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gv.alignment = BoxContainer.ALIGNMENT_CENTER
		gv.add_theme_constant_override("separation", 4)
		gv.add_child(ThemeFactory.make_label("%s +%d%s" % [str(g.get("name", "")), int(g.get("plus", 0)), "（已穿戴）" if equipped else ""], 23, ThemeFactory.SAGE if equipped else ThemeFactory.INK_PRIMARY, true))
		gv.add_child(ThemeFactory.make_label("攻击+%d · 生命+%d" % [int(gs["atk"]), int(gs["hp"])], 18, ThemeFactory.INK_SECONDARY))
		ch.add_child(gv)

		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 8)
		var eq_b := Button.new()
		eq_b.text = "已穿戴" if equipped else "穿戴"
		eq_b.custom_minimum_size = Vector2(132, 48)
		eq_b.disabled = equipped
		ThemeFactory.style_tactical_btn(eq_b, "disabled" if equipped else "secondary", 19, 16.0, 0.0, 8, 4)
		eq_b.pressed.connect(func() -> void:
			SaveManager.equip_gear(uid)
			SynthAudio.play_ok()
			_refresh()
		)
		bv.add_child(eq_b)

		var up_b := Button.new()
		up_b.text = "强化 %dG" % cost
		up_b.custom_minimum_size = Vector2(132, 48)
		ThemeFactory.style_tactical_btn(up_b, "primary", 18, 16.0, 0.0, 8, 4)
		up_b.pressed.connect(func() -> void:
			var res: Dictionary = SaveManager.upgrade_gear(uid)
			SynthAudio.play_ok() if bool(res["ok"]) else SynthAudio.play_wrong()
			_refresh()
			if _toast_lb != null:
				_toast_lb.text = str(res["msg"])
		)
		bv.add_child(up_b)
		ch.add_child(bv)
		_root_scroll_v.add_child(card)
