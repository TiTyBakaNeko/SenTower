class_name PixelWidgets
extends RefCounted

## Reusable crisp Japanese pixel UI components: sakura petals, virtual joystick, HUD bar.


static func make_sakura_particles(amount: int = 24, box_w: float = 1080.0, box_h: float = 1920.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var img := Image.create(8, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(1, 7):
		for y in range(1, 5):
			img.set_pixel(x, y, Color("#F9B7CA"))
	img.set_pixel(2, 2, Color("#FFF0F5"))
	img.set_pixel(3, 2, Color("#FFF0F5"))
	img.set_pixel(5, 3, Color("#E67FA3"))
	var tex := ImageTexture.create_from_image(img)
	p.texture = tex
	p.amount = amount
	p.lifetime = 8.5
	p.preprocess = 4.0
	p.position = Vector2(box_w * 0.5, -20.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(box_w * 0.58, 10.0)
	p.direction = Vector2(-0.35, 1.0)
	p.spread = 28.0
	p.gravity = Vector2(-12.0, 22.0)
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 95.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 1.6
	p.scale_amount_max = 2.8
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return p


static func make_top_hud(parent: Control, title_text: String, on_back: Callable, on_notebook: Callable = Callable()) -> Dictionary:
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 20
	bar.offset_right = -20
	bar.offset_top = 24
	bar.offset_bottom = 114
	bar.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 18, 10))
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(hbox)

	var back_btn := Button.new()
	back_btn.text = "← 返回"
	back_btn.custom_minimum_size = Vector2(148, 66)
	ThemeFactory.style_button(back_btn, "secondary", 26, true)
	back_btn.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		if on_back.is_valid():
			on_back.call()
	)
	hbox.add_child(back_btn)

	var title_lb := ThemeFactory.make_label(title_text, 30, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	title_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lb.clip_text = true
	hbox.add_child(title_lb)

	var coin_box := HBoxContainer.new()
	coin_box.add_theme_constant_override("separation", 6)
	var coin_ic := TextureRect.new()
	coin_ic.texture = ThemeFactory.get_icon_tex("coin")
	coin_ic.custom_minimum_size = Vector2(34, 34)
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_box.add_child(coin_ic)
	var coin_lb := ThemeFactory.make_label(str(SaveManager.get_coins()), 26, ThemeFactory.INK, true)
	coin_box.add_child(coin_lb)
	hbox.add_child(coin_box)

	var nb_btn: Button = null
	if on_notebook.is_valid():
		nb_btn = Button.new()
		nb_btn.text = "手账"
		nb_btn.icon = ThemeFactory.get_icon_tex("book")
		nb_btn.expand_icon = true
		nb_btn.custom_minimum_size = Vector2(138, 66)
		ThemeFactory.style_button(nb_btn, "secondary", 26, false)
		nb_btn.pressed.connect(func() -> void:
			SynthAudio.play_tap()
			on_notebook.call()
		)
		hbox.add_child(nb_btn)

	return {"bar": bar, "title": title_lb, "coins": coin_lb, "notebook_btn": nb_btn}


static func make_icon(icon_name: String, px_size: int = 36) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = ThemeFactory.get_icon_tex(icon_name)
	tr.custom_minimum_size = Vector2(px_size, px_size)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return tr
