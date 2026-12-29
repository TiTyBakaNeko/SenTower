class_name FlashcardModal
extends Control

## Phase B: Fast Anki-style FSRS Flashcard Review Modal + Daily Goals Editor Modal.
## - Uses FSRS.get_due_cards + FSRS.review_card directly (4 ratings: 重来 / 困难 / 良好 / 简单).
## - Strictly honors both SaveManager voice_enabled and listening_questions toggles.
## - Zero ShaderMaterial, zero idle _process loop, TouchScrollHelper wired.

const T = preload("res://scripts/core/ThemeFactory.gd")
const DEFAULT_SESSION_LIMIT: int = 20

var _on_closed: Callable = Callable()
var _on_start_nemesis: Callable = Callable()
var _deck: Array[Dictionary] = []
var _index: int = 0
var _revealed: bool = false
var _show_front_kana: bool = false
var _session_done: bool = false
var _rating_lock: bool = false
var _rewards_granted: bool = false
var _include_fallback_nemesis: bool = false
var _rating_counts: Array[int] = [0, 0, 0, 0] # indices 0..3 -> ratings 1..4
var _credited_today_count: int = 0
var _earned_coins: int = 0
var _earned_xp: int = 0
var _pitch_cache: Dictionary = {}

var _heading_lb: Label = null
var _meta_chip_lb: Label = null
var _progress_bar: ProgressBar = null
var _scroll: ScrollContainer = null
var _body: VBoxContainer = null
var _foot: VBoxContainer = null


static func show_modal(parent: Control, on_closed: Callable = Callable(), on_start_nemesis: Callable = Callable(), max_cards: int = DEFAULT_SESSION_LIMIT, include_nemesis_if_empty: bool = false) -> Control:
	var old := parent.get_node_or_null("_FlashcardModal")
	if old != null:
		old.queue_free()
	var m := new()
	m.name = "_FlashcardModal"
	m._on_closed = on_closed
	m._on_start_nemesis = on_start_nemesis
	m._include_fallback_nemesis = include_nemesis_if_empty
	m.z_index = 70
	parent.add_child(m)
	m._load_deck(max_cards, include_nemesis_if_empty)
	m._build_shell()
	m._render()
	return m


static func build_deck(max_cards: int = DEFAULT_SESSION_LIMIT, include_nemesis_if_empty: bool = false, now_ms: int = -1) -> Array[Dictionary]:
	var cap: int = clampi(max_cards, 1, 50)
	var due: Array[Dictionary] = FSRS.get_due_cards(SaveManager.data.get("fsrs_cards", {}), now_ms)
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for card in due:
		if out.size() >= cap:
			break
		var cid: String = str(card.get("id", ""))
		if cid == "" or seen.has(cid):
			continue
		var entry: Dictionary = _resolve_entry(cid)
		if entry.is_empty():
			continue
		seen[cid] = true
		out.append({
			"id": cid,
			"card": card.duplicate(true),
			"entry": entry,
			"source_tag": "到期复习",
			"is_grammar": entry.has("pattern") or str(entry.get("source", "")) == "grammar",
			"is_nemesis": SaveManager.get_nemesis_history().has(cid) or SaveManager.get_item_mistake_count(cid) > 0,
		})
	if out.is_empty() and include_nemesis_if_empty:
		for nid in SaveManager.get_nemesis_history():
			if out.size() >= cap:
				break
			if seen.has(nid):
				continue
			var entry_n: Dictionary = _resolve_entry(nid)
			if entry_n.is_empty():
				continue
			var cards_map: Dictionary = SaveManager.data.get("fsrs_cards", {})
			var c_obj: Dictionary = cards_map.get(nid, FSRS.create_card(nid, "grammar" if entry_n.has("pattern") else "vocab", str(entry_n.get("level", "N5")), str(entry_n.get("pattern", entry_n.get("surface", nid))), now_ms))
			seen[nid] = true
			out.append({
				"id": nid,
				"card": c_obj.duplicate(true),
				"entry": entry_n,
				"source_tag": "宿敌温习",
				"is_grammar": entry_n.has("pattern") or str(entry_n.get("source", "")) == "grammar",
				"is_nemesis": true,
			})
	return out


static func _resolve_entry(item_id: String) -> Dictionary:
	var v: Dictionary = DataManager.get_vocab_by_id(item_id)
	if not v.is_empty():
		return v
	var g: Dictionary = DataManager.get_grammar_by_id(item_id)
	if not g.is_empty():
		return g
	return RoguelikeRun.find_entry_by_id(item_id)


static func format_interval_label(card: Dictionary, rating: int, now_ms: int = -1) -> String:
	var ts: int = now_ms if now_ms >= 0 else int(Time.get_unix_time_from_system() * 1000.0)
	var sim: Dictionary = FSRS.review_card(card, rating, ts)
	var delta_ms: int = maxi(0, int(sim.get("due", ts)) - ts)
	if delta_ms < 60 * 60 * 1000:
		return "%d分钟" % maxi(1, int(round(float(delta_ms) / 60000.0)))
	var days: int = maxi(1, int(round(float(delta_ms) / 86400000.0)))
	return "%d天" % days


func _load_deck(max_cards: int, include_nemesis_if_empty: bool) -> void:
	_deck = build_deck(max_cards, include_nemesis_if_empty)
	_index = 0
	_revealed = false
	_show_front_kana = false
	_session_done = false
	_rating_lock = false
	_rewards_granted = false
	_rating_counts = [0, 0, 0, 0]
	_credited_today_count = 0
	_earned_coins = 0
	_earned_xp = 0
	if _pitch_cache.is_empty():
		for p in DataManager.get_pitch_pairs():
			_pitch_cache[str(p.get("id", ""))] = p


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		close_modal()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		close_modal()


func close_modal() -> void:
	VoicePlayer.stop()
	var cb: Callable = _on_closed
	queue_free()
	if cb.is_valid():
		cb.call()


func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = T.build_base_theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = T.PAPER_IVORY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	T.make_paper_grain_overlay(self, 0.025)

	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	var bot_safe: float = float(MobileShell.get_safe_insets()["bottom"])

	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 42
	stack.offset_right = -42
	stack.offset_top = 48 + top_safe
	stack.offset_bottom = -48 - bot_safe
	stack.add_theme_constant_override("separation", 20)
	add_child(stack)

	# Top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	stack.add_child(top)

	var close_b := Button.new()
	close_b.text = "返回"
	close_b.custom_minimum_size = Vector2(126, 60)
	T.style_tactical_btn(close_b, "secondary", 22, 999.0, 0.0, 14, 6)
	close_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		close_modal()
	)
	top.add_child(close_b)

	_heading_lb = T.make_label("极速闪卡", 28, T.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER)
	_heading_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_heading_lb)

	var chip_p := PanelContainer.new()
	chip_p.add_theme_stylebox_override("panel", T.make_flat_badge(T.SAGE_SOFT, Color.TRANSPARENT, 999, 18, 8, 0))
	_meta_chip_lb = T.make_label("0 / 0", 20, T.SAGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	chip_p.add_child(_meta_chip_lb)
	top.add_child(chip_p)

	# Progress bar
	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0, 12)
	_progress_bar.max_value = 1.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.add_theme_stylebox_override("background", T.make_flat_badge(Color("#E6DFD2"), Color.TRANSPARENT, 6, 0, 0, 0))
	_progress_bar.add_theme_stylebox_override("fill", T.make_flat_badge(T.SAGE, Color.TRANSPARENT, 6, 0, 0, 0))
	stack.add_child(_progress_bar)

	# Main paper card
	var card := T.make_paper_card(36, 36, 32, T.CARD_WHITE, T.CARD_BORDER, 14)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(card)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	T.setup_touch_scroll(_scroll)
	card.add_child(_scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_theme_constant_override("separation", 22)
	_scroll.add_child(_body)

	_foot = VBoxContainer.new()
	_foot.add_theme_constant_override("separation", 14)
	stack.add_child(_foot)


func _clear_areas() -> void:
	for parent in [_body, _foot]:
		for ch in parent.get_children():
			parent.remove_child(ch)
			ch.queue_free()
	if _scroll != null:
		_scroll.scroll_vertical = 0


func _make_label(parent: Control, txt: String, px: int, color: Color = T.INK_PRIMARY, bold: bool = false, jp: bool = false) -> Label:
	var lb := T.make_label(txt, px, color, bold, HORIZONTAL_ALIGNMENT_CENTER)
	if jp:
		lb.add_theme_font_override("font", T.get_jp_font(bold))
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(lb)
	return lb


func _make_voice_button(parent: Control, audio_id: String, spoken_text: String, btn_text: String = "听读发音") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 74)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var voice_on: bool = VoicePlayer.is_voice_enabled()
	var listen_on: bool = SaveManager.listening_questions_enabled()
	if not voice_on:
		b.text = "语音已关闭"
		b.disabled = true
		T.style_tactical_btn(b, "disabled", 22, 20.0, 0.0, 14, 8)
	else:
		var v_lbl: String = VoicePlayer.get_voice_label(audio_id)
		var suffix: String = (" · " + v_lbl) if v_lbl != "" else (" · 系统日语" if VoicePlayer.has_japanese_tts() else "")
		b.text = "%s%s" % [btn_text, suffix]
		T.style_tactical_btn(b, "secondary", 22, 20.0, 0.0, 14, 8)
		var sp_ic := LineIcon.create("speaker", Vector2(26, 26), T.INK_PRIMARY, 2.4, false)
		sp_ic.position = Vector2(26, 24)
		sp_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sp_ic)
		b.pressed.connect(func() -> void:
			if not VoicePlayer.is_voice_enabled():
				b.disabled = true
				b.text = "语音已关闭"
				return
			if not VoicePlayer.play_jp(audio_id, spoken_text, true):
				b.disabled = true
				b.text = "暂无日语语音"
		)
	parent.add_child(b)
	return b


func _render() -> void:
	_clear_areas()
	if _deck.is_empty():
		_render_empty_state()
		return
	if _session_done or _index >= _deck.size():
		_render_summary()
		return
	_render_card(_deck[_index])


func _render_empty_state() -> void:
	_heading_lb.text = "极速闪卡"
	_meta_chip_lb.text = "已清零"
	_progress_bar.max_value = 1.0
	_progress_bar.value = 1.0

	var ic := LineIcon.create("check", Vector2(96, 96), T.SAGE, 4.0, false)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(ic)
	_make_label(_body, "今日待复习已全部清零", 40, T.INK_PRIMARY, true)
	var today_p: Dictionary = SaveManager.get_today_learning_progress()
	_make_label(_body, "今日已复习 %d / %d 项  ·  连续打卡 %d 天" % [int(today_p["review"]), int(today_p["review_goal"]), int(today_p["streak"])], 24, T.INK_SECONDARY, false)

	var nem_cnt: int = SaveManager.get_nemesis_history().size()
	if nem_cnt > 0:
		var b_nem := Button.new()
		b_nem.text = "温习宿敌错题（%d 项）" % nem_cnt
		b_nem.custom_minimum_size = Vector2(0, 88)
		T.style_tactical_btn(b_nem, "dusk", 24, 22.0, 0.0, 16, 10)
		b_nem.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			_load_deck(DEFAULT_SESSION_LIMIT, true)
			_render()
		)
		_foot.add_child(b_nem)

	var back_b := Button.new()
	back_b.text = "返回"
	back_b.custom_minimum_size = Vector2(0, 88)
	T.style_tactical_btn(back_b, "primary", 26, 22.0, 0.0, 16, 10)
	back_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		close_modal()
	)
	_foot.add_child(back_b)


func _render_card(item: Dictionary) -> void:
	var cid: String = str(item["id"])
	var card: Dictionary = item["card"]
	var entry: Dictionary = item["entry"]
	var is_g: bool = bool(item["is_grammar"])
	var is_nem: bool = bool(item["is_nemesis"])
	var total: int = _deck.size()

	_heading_lb.text = "极速闪卡"
	_meta_chip_lb.text = "%d / %d" % [_index + 1, total]
	_progress_bar.max_value = float(maxi(1, total))
	_progress_bar.value = float(_index)

	# Badge row
	var badge_row := HBoxContainer.new()
	badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_row.add_theme_constant_override("separation", 10)
	_body.add_child(badge_row)

	var lv_txt: String = str(entry.get("level", card.get("level", "N5")))
	var type_txt: String = "%s · %s" % [lv_txt, "语法" if is_g else "词汇"]
	var b1 := PanelContainer.new()
	b1.add_theme_stylebox_override("panel", T.make_flat_badge(T.DUSK_SOFT if is_g else T.SAGE_SOFT, Color.TRANSPARENT, 999, 16, 6, 0))
	b1.add_child(T.make_label(type_txt, 19, T.DUSK_BLUE if is_g else T.SAGE, true))
	badge_row.add_child(b1)

	var tag_bg: Color = T.CORAL_SOFT if is_nem else T.PAPER_SAND
	var tag_fg: Color = T.CORAL if is_nem else T.INK_SECONDARY
	var b2 := PanelContainer.new()
	b2.add_theme_stylebox_override("panel", T.make_flat_badge(tag_bg, Color.TRANSPARENT, 999, 16, 6, 0))
	b2.add_child(T.make_label("高频宿敌" if is_nem else str(item.get("source_tag", "到期复习")), 19, tag_fg, true))
	badge_row.add_child(b2)

	# Front prompt
	var surface: String = str(entry.get("pattern", entry.get("surface", cid)))
	var reading: String = str(entry.get("reading", "")).strip_edges()
	var meaning: String = str(entry.get("meaning_zh", entry.get("meaning", ""))).replace("\\n", " ")
	var front_size: int = 58 if is_g else (88 if surface.length() <= 6 else 60)
	_make_label(_body, surface, front_size, T.INK_PRIMARY, true, true)

	# Optional kana hint on front (non-grammar only)
	if not is_g and reading != "" and reading != surface:
		if _revealed or _show_front_kana:
			_make_label(_body, reading, 38, T.DUSK_BLUE, false, true)
		else:
			var kana_b := Button.new()
			kana_b.text = "显示假名"
			kana_b.custom_minimum_size = Vector2(180, 52)
			kana_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			T.style_tactical_btn(kana_b, "secondary", 19, 999.0, 0.0, 14, 4)
			kana_b.pressed.connect(func() -> void:
				SynthAudio.play_tap()
				_show_front_kana = true
				_render()
			)
			_body.add_child(kana_b)

	# Spoken text
	var spoken: String = str(entry.get("example_jp", "")) if is_g else (reading if reading != "" else surface)
	if _revealed:
		# Meaning & extra detail block
		var div := ColorRect.new()
		div.custom_minimum_size = Vector2(0, 2)
		div.color = Color("#EAE3D7")
		_body.add_child(div)

		if is_g:
			var conn: String = str(entry.get("connection", "")).strip_edges()
			if conn != "":
				_make_label(_body, "接续：" + conn, 28, T.DUSK_BLUE, true, true)
			_make_label(_body, meaning, 34, T.INK_PRIMARY, true, false)
			var ex_jp: String = str(entry.get("example_jp", "")).strip_edges()
			var ex_zh: String = str(entry.get("example_zh", "")).strip_edges()
			if ex_jp != "":
				var ex_card := PanelContainer.new()
				ex_card.add_theme_stylebox_override("panel", T.make_paper_card_style(T.PAPER_SAND, Color.TRANSPARENT, 18, 22, 16, 0, 0, 0.0))
				var ev := VBoxContainer.new()
				ev.add_theme_constant_override("separation", 8)
				_make_label(ev, ex_jp, 28, T.INK_PRIMARY, false, true)
				if ex_zh != "":
					_make_label(ev, ex_zh, 22, T.INK_SECONDARY, false, false)
				ex_card.add_child(ev)
				_body.add_child(ex_card)
		else:
			_make_label(_body, meaning, 36, T.INK_PRIMARY, true, false)
			var pitch_info: String = _get_pitch_text(cid)
			if pitch_info != "":
				_make_label(_body, pitch_info, 24, T.DUSK_BLUE, true, false)

		# FSRS status caption
		var tier_val: int = int(card.get("mastery_tier", FSRS.compute_mastery_tier(card)))
		var stab_val: float = float(card.get("stability", 1.0))
		var reps_val: int = int(card.get("reps", 0))
		var lapses_val: int = int(card.get("lapses", 0))
		_make_label(_body, "%s  ·  稳定 %.1f 天  ·  复习 %d 次  ·  失误 %d 次" % [FSRS.get_tier_label(tier_val), stab_val, reps_val, lapses_val], 19, T.INK_MUTED, false, false)

		# Manual pronunciation button (respects voice_enabled + listening_questions)
		_make_voice_button(_body, cid, spoken, "听读例句" if is_g else "听读单词")

		# 4-tier FSRS rating row
		_make_label(_foot, "按回忆熟练度评分（更新 FSRS 间隔）", 20, T.INK_SECONDARY, false, false)
		var r_row := HBoxContainer.new()
		r_row.add_theme_constant_override("separation", 10)
		_foot.add_child(r_row)

		var ratings_meta := [
			[1, "重来", "primary"],
			[2, "困难", "amber"],
			[3, "良好", "sage"],
			[4, "简单", "dusk"],
		]
		for rm in ratings_meta:
			var r_val: int = int(rm[0])
			var r_name: String = str(rm[1])
			var r_style: String = str(rm[2])
			var ivl_s: String = format_interval_label(card, r_val)
			var rb := Button.new()
			rb.text = "%s\n%s" % [r_name, ivl_s]
			rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rb.custom_minimum_size = Vector2(0, 102)
			T.style_tactical_btn(rb, r_style, 22, 20.0, 0.0, 8, 8)
			if r_style == "amber":
				rb.add_theme_color_override("font_color", Color("#7C4F0D"))
				rb.add_theme_color_override("font_hover_color", Color("#6A4208"))
				rb.add_theme_color_override("font_pressed_color", Color("#6A4208"))
			var cap_idx: int = _index
			rb.pressed.connect(func() -> void:
				submit_rating(r_val, cap_idx)
			)
			r_row.add_child(rb)
	else:
		# Front audio button only when voice is on (never auto-plays if listening_questions is off).
		_make_voice_button(_body, cid, spoken, "先听发音" if not is_g else "听读例句")

		var flip_b := Button.new()
		flip_b.text = "翻面查看释义"
		flip_b.custom_minimum_size = Vector2(0, 104)
		T.style_tactical_btn(flip_b, "primary", 28, 24.0, 0.0, 18, 12)
		flip_b.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			reveal_current()
		)
		_foot.add_child(flip_b)


func _get_pitch_text(item_id: String) -> String:
	var p: Dictionary = _pitch_cache.get(item_id, {})
	if not p.is_empty():
		var n: int = int(p.get("pitch_nucleus", 0))
		return "东京音调：平板型（无下降核）" if n == 0 else "东京音调核 %d（第 %d 拍后下降）" % [n, n]
	if DataManager.lesson_pitch.has(item_id):
		var n2: int = int(DataManager.lesson_pitch[item_id])
		return "东京音调：平板型（无下降核）" if n2 == 0 else "东京音调核 %d（第 %d 拍后下降）" % [n2, n2]
	return ""


func reveal_current() -> void:
	if _deck.is_empty() or _session_done or _index >= _deck.size():
		return
	_revealed = true
	_render()


func submit_rating(rating: int, expected_index: int = -1) -> bool:
	if _rating_lock or _session_done or _deck.is_empty() or _index >= _deck.size():
		return false
	if expected_index >= 0 and expected_index != _index:
		return false
	_rating_lock = true
	var item: Dictionary = _deck[_index]
	var r: int = clampi(rating, 1, 4)
	var is_blind: bool = (not _show_front_kana) and (not bool(item["is_grammar"]))
	var res: Dictionary = SaveManager.review_flashcard(str(item["id"]), r, is_blind, item["entry"])
	if bool(res.get("ok", false)):
		_rating_counts[r - 1] += 1
		if bool(res.get("counted_today", false)):
			_credited_today_count += 1
		if r <= 1:
			SynthAudio.play_wrong()
		else:
			SynthAudio.play_ok()
	_index += 1
	_revealed = false
	_show_front_kana = false
	if _index >= _deck.size():
		_finish_session()
	_rating_lock = false
	_render()
	return bool(res.get("ok", false))


func _finish_session() -> void:
	_session_done = true
	if _rewards_granted:
		return
	var rated_total: int = _rating_counts[0] + _rating_counts[1] + _rating_counts[2] + _rating_counts[3]
	if rated_total <= 0:
		return
	_rewards_granted = true
	var coins_raw: int = _rating_counts[0] * 1 + (_rating_counts[1] + _rating_counts[2] + _rating_counts[3]) * 3
	var xp_raw: int = _rating_counts[0] * 2 + (_rating_counts[1] + _rating_counts[2] + _rating_counts[3]) * 4
	_earned_coins = mini(60, coins_raw)
	_earned_xp = mini(80, xp_raw)
	SaveManager.grant_flashcard_rewards(_earned_coins, _earned_xp)


func _render_summary() -> void:
	var rated_total: int = _rating_counts[0] + _rating_counts[1] + _rating_counts[2] + _rating_counts[3]
	var today_p: Dictionary = SaveManager.get_today_learning_progress()
	var remain_due: int = SaveManager.get_due_review_summary()["total"]

	_heading_lb.text = "复习结算"
	_meta_chip_lb.text = "完成 %d 张" % rated_total
	_progress_bar.max_value = 1.0
	_progress_bar.value = 1.0

	var ic := LineIcon.create("star", Vector2(96, 96), T.AMBER, 4.0, true)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(ic)
	_make_label(_body, "本轮闪卡完成", 46, T.INK_PRIMARY, true)
	_make_label(_body, "+%d 金币  ·  +%d 经验" % [_earned_coins, _earned_xp], 28, T.CORAL, true)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	for rm in [
		["重来", _rating_counts[0], T.CORAL],
		["困难", _rating_counts[1], T.AMBER],
		["良好", _rating_counts[2], T.SAGE],
		["简单", _rating_counts[3], T.DUSK_BLUE],
	]:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", T.make_paper_card_style(T.PAPER_SAND, Color.TRANSPARENT, 16, 10, 12, 0, 0, 0.0))
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 4)
		_make_label(cv, str(rm[0]), 19, T.INK_SECONDARY, false)
		_make_label(cv, str(int(rm[1])), 34, rm[2], true)
		cell.add_child(cv)
		grid.add_child(cell)

	_make_label(_body, "今日复习进度：%d / %d  （本轮新增计数 %d）" % [int(today_p["review"]), int(today_p["review_goal"]), _credited_today_count], 22, T.INK_PRIMARY, true)
	_make_label(_body, "连续打卡 %d 天  ·  剩余到期 %d 项" % [int(today_p["streak"]), remain_due], 21, T.INK_SECONDARY, false)

	if remain_due > 0:
		var more_b := Button.new()
		more_b.text = "再刷一组（剩余 %d 项）" % remain_due
		more_b.custom_minimum_size = Vector2(0, 88)
		T.style_tactical_btn(more_b, "sage", 25, 22.0, 0.0, 16, 10)
		more_b.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			_load_deck(DEFAULT_SESSION_LIMIT, false)
			_render()
		)
		_foot.add_child(more_b)

	if _on_start_nemesis.is_valid() and (SaveManager.get_nemesis_history().size() > 0 or remain_due > 0):
		var boss_b := Button.new()
		boss_b.text = "进入宿敌清算战"
		boss_b.custom_minimum_size = Vector2(0, 84)
		T.style_tactical_btn(boss_b, "dusk", 24, 22.0, 0.0, 16, 10)
		boss_b.pressed.connect(func() -> void:
			SynthAudio.play_ok()
			var cb: Callable = _on_start_nemesis
			VoicePlayer.stop()
			queue_free()
			cb.call()
		)
		_foot.add_child(boss_b)

	var done_b := Button.new()
	done_b.text = "完成返回"
	done_b.custom_minimum_size = Vector2(0, 92)
	T.style_tactical_btn(done_b, "primary", 26, 22.0, 0.0, 16, 10)
	done_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		close_modal()
	)
	_foot.add_child(done_b)


# --- Daily Goals Editor Modal (shared by CampaignMapScene & NotebookModal) ---

static func open_goals_modal(parent: Control, on_saved: Callable = Callable()) -> Control:
	var old := parent.get_node_or_null("_DailyGoalsModal")
	if old != null:
		old.queue_free()

	var root_m := Control.new()
	root_m.name = "_DailyGoalsModal"
	root_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_m.z_index = 75
	root_m.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(root_m)

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.10, 0.14, 0.19, 0.34)
	root_m.add_child(scrim)

	var frame := T.make_paper_card(36, 32, 32, T.CARD_WHITE, T.CARD_BORDER, 26)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -430
	frame.offset_right = 430
	frame.offset_top = -300
	frame.offset_bottom = 300
	root_m.add_child(frame)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 20)
	frame.add_child(v)

	v.add_child(T.make_label("每日学习目标", 36, T.INK_PRIMARY, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(T.make_label("同一天内同一词条只计入一次进度", 19, T.INK_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER))

	var goals: Dictionary = SaveManager.get_daily_goals()
	var state := {"new": int(goals["new"]), "review": int(goals["review"])}

	var new_val_lb := T.make_label("%d 项" % int(state["new"]), 30, T.SAGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	var rev_val_lb := T.make_label("%d 项" % int(state["review"]), 30, T.DUSK_BLUE, true, HORIZONTAL_ALIGNMENT_CENTER)
	var preset_btns: Array[Dictionary] = []
	var refresh_presets := func() -> void:
		for entry in preset_btns:
			var is_match: bool = (int(state["new"]) == int(entry["n"]) and int(state["review"]) == int(entry["r"]))
			T.style_tactical_btn(entry["btn"], "sage" if is_match else "secondary", 18, 16.0, 0.0, 6, 4)

	for row_spec in [
		["新学目标", "new", 5, 100, new_val_lb],
		["复习目标", "review", 5, 200, rev_val_lb],
	]:
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 14)
		var name_lb := T.make_label(str(row_spec[0]), 24, T.INK_PRIMARY, true)
		name_lb.custom_minimum_size = Vector2(140, 0)
		rh.add_child(name_lb)

		var minus_b := Button.new()
		minus_b.text = "−5"
		minus_b.custom_minimum_size = Vector2(96, 68)
		T.style_tactical_btn(minus_b, "secondary", 22, 18.0, 0.0, 8, 6)
		var cap_k: String = str(row_spec[1])
		var cap_min: int = int(row_spec[2])
		var cap_max: int = int(row_spec[3])
		var cap_lb: Label = row_spec[4]
		var refresh_all := func() -> void:
			cap_lb.text = "%d 项" % int(state[cap_k])
			refresh_presets.call()
		minus_b.pressed.connect(func() -> void:
			state[cap_k] = clampi(int(state[cap_k]) - 5, cap_min, cap_max)
			refresh_all.call()
			SynthAudio.play_tap()
		)
		rh.add_child(minus_b)

		cap_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(cap_lb)

		var plus_b := Button.new()
		plus_b.text = "+5"
		plus_b.custom_minimum_size = Vector2(96, 68)
		T.style_tactical_btn(plus_b, "secondary", 22, 18.0, 0.0, 8, 6)
		plus_b.pressed.connect(func() -> void:
			state[cap_k] = clampi(int(state[cap_k]) + 5, cap_min, cap_max)
			refresh_all.call()
			SynthAudio.play_tap()
		)
		rh.add_child(plus_b)
		v.add_child(rh)

	# Quick presets with active highlight
	var presets_h := HBoxContainer.new()
	presets_h.add_theme_constant_override("separation", 10)
	v.add_child(presets_h)
	for pr in [[10, 20, "轻松"], [15, 30, "推荐"], [25, 50, "强化"], [40, 80, "冲刺"]]:
		var pb := Button.new()
		pb.text = "%s\n%d/%d" % [str(pr[2]), int(pr[0]), int(pr[1])]
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 74)
		var pn: int = int(pr[0])
		var pr_v: int = int(pr[1])
		preset_btns.append({"btn": pb, "n": pn, "r": pr_v})
		pb.pressed.connect(func() -> void:
			state["new"] = pn
			state["review"] = pr_v
			new_val_lb.text = "%d 项" % pn
			rev_val_lb.text = "%d 项" % pr_v
			refresh_presets.call()
			SynthAudio.play_tap()
		)
		presets_h.add_child(pb)
	refresh_presets.call()

	var foot_h := HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 14)
	v.add_child(foot_h)

	var cancel_b := Button.new()
	cancel_b.text = "取消"
	cancel_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_b.custom_minimum_size = Vector2(0, 80)
	T.style_tactical_btn(cancel_b, "secondary", 24, 20.0, 0.0, 12, 8)
	cancel_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		root_m.queue_free()
	)
	foot_h.add_child(cancel_b)

	var save_b := Button.new()
	save_b.text = "保存目标"
	save_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_b.custom_minimum_size = Vector2(0, 80)
	T.style_tactical_btn(save_b, "primary", 24, 20.0, 0.0, 12, 8)
	save_b.pressed.connect(func() -> void:
		SaveManager.set_daily_goals(int(state["new"]), int(state["review"]))
		SynthAudio.play_ok()
		root_m.queue_free()
		if on_saved.is_valid():
			on_saved.call()
	)
	foot_h.add_child(save_b)
	return root_m
