extends RefCounted

const T = preload("res://scripts/core/ThemeFactory.gd")


static func button(parent: Control, title: String, primary := false) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(188, 88)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	T.style_tactical_btn(b, "primary" if primary else "secondary", 30, 22, 0, 12, 8)
	parent.add_child(b)
	return b


static func line(parent: Control, txt: String, color: Color, px := 32) -> void:
	var l := T.make_label(txt, px, color, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)


static func clear(feedback: Label) -> void:
	var old := feedback.get_parent().get_node_or_null("Why")
	if old:
		old.get_parent().remove_child(old)
		old.queue_free()


static func offer(host: Control, feedback: Label, id: String, chosen: String, correct: String, note: String, jp: String) -> void:
	clear(feedback)
	if feedback.get_parent() is PanelContainer:
		var h := HBoxContainer.new()
		feedback.get_parent().add_child(h)
		feedback.reparent(h, false)
		feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := button(feedback.get_parent(), "为什么错")
	b.name = "Why"
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(func():
		show_detail(host, id, chosen, correct, note, jp, id, Callable())
	)


static func show_detail(host: Control, id: String, chosen: String, correct: String, note: String, jp: String, key: String, done: Callable) -> void:
	if host.has_node("MistakeDetail"):
		return
	var seal := ColorRect.new()
	seal.name = "MistakeDetail"
	seal.color = Color(0.12, 0.11, 0.1, 0.62)
	seal.z_index = 80
	seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(seal)
	var card := T.make_paper_card(44, 42, 36, T.CARD_WHITE, T.CARD_BORDER, 16)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.offset_left = 58
	card.offset_right = -58
	card.offset_top = 420
	card.offset_bottom = -420
	seal.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 32)
	card.add_child(v)
	line(v, "为什么错", T.INK_PRIMARY, 48)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	T.setup_touch_scroll(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	scroll.add_child(body)
	line(body, "你的选择", T.CORAL, 28)
	line(body, chosen, T.INK_PRIMARY, 38)
	line(body, "正解", T.DUSK_BLUE, 28)
	line(body, correct, T.INK_PRIMARY, 40)
	line(body, note, T.INK_SECONDARY)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var has_audio_src: bool = VoicePlayer.has_clip(key) or (jp != "" and VoicePlayer.has_japanese_tts())
	var audio_label: String = "语音已关闭" if not VoicePlayer.is_voice_enabled() else ("听读正解" if has_audio_src else "暂无语音")
	var audio := button(h, audio_label)
	audio.disabled = (not VoicePlayer.is_voice_enabled()) or (not has_audio_src)
	audio.pressed.connect(func():
		if not VoicePlayer.play_jp(key, jp):
			audio.disabled = true
			audio.text = "暂无语音"
	)
	var star := button(h, "已标星" if SaveManager.is_in_wordbook(id) else "标星复习")
	star.disabled = id.is_empty()
	star.pressed.connect(func():
		star.text = "已标星" if SaveManager.toggle_wordbook(id) else "标星复习"
	)
	button(h, "继续", true).pressed.connect(func():
		seal.queue_free()
		if done.is_valid():
			done.call()
	)
