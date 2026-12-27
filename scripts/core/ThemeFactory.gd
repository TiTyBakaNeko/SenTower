class_name ThemeFactory
extends RefCounted

## V9.0 清新现代手绘 / 矢量纸片风设计系统（对标 GRIS × Monument Valley）
## 统一色板：温润象牙水彩纸浅底 + 纯白特种纸卡 + 莫兰迪纯扁平按钮 + 高清深靛墨印刷体

# --- V9.0 Authoritative Palette Tokens ---
const PAPER_IVORY: Color = Color("#F6F2EA")
const PAPER_SAND: Color = Color("#EFE9DD")
const PAPER_MIST: Color = Color("#EAF0F1")
const CARD_WHITE: Color = Color("#FFFDFA")
const CARD_BORDER: Color = Color("#E2DACB")
const CARD_BORDER_SOFT: Color = Color("#EAE3D7")
const CARD_EDGE_BOTTOM: Color = Color("#DAD0BF")

const INK_PRIMARY: Color = Color("#1E293B")     # 高清深靛墨（主字）
const INK_SECONDARY: Color = Color("#475569")   # 清晰石板灰（次字，速检加深）
const INK_MUTED: Color = Color("#64748B")       # 柔和注脚灰（仍保持高可读）

const CORAL: Color = Color("#D9625B")           # 主 CTA / 警示 / 一闪高光
const CORAL_DARK: Color = Color("#C4524B")      # 悬停/按下微加深
const CORAL_SOFT: Color = Color("#F6E3E1")
const SAGE: Color = Color("#5D8B86")            # 进度 / 护盾 / 一闪槽 / 已掌握
const SAGE_SOFT: Color = Color("#E1ECEA")
const DUSK_BLUE: Color = Color("#5A749A")       # 次级语义 / 语法接续
const DUSK_SOFT: Color = Color("#E4EBF2")
const AMBER: Color = Color("#D2A052")           # 哑光琥珀砂（星级荣誉，零发光）
const AMBER_SOFT: Color = Color("#F4EBD9")

const SHADOW_SOFT: Color = Color(30.0 / 255.0, 41.0 / 255.0, 59.0 / 255.0, 0.06)
const SHADOW_CTA: Color = Color(30.0 / 255.0, 41.0 / 255.0, 59.0 / 255.0, 0.14)

# --- Backward-Compatible Semantic Aliases (100% remapped to V9 Light Paper Palette) ---
const OBSIDIAN_BG: Color = PAPER_IVORY
const OBSIDIAN_PANEL: Color = CARD_WHITE
const OBSIDIAN_PANEL_BOT: Color = CARD_WHITE
const OBSIDIAN_SUB: Color = PAPER_SAND
const OBSIDIAN_LINE: Color = CARD_BORDER
const OBSIDIAN_LINE_DIM: Color = CARD_BORDER_SOFT

const TAC_GOLD: Color = AMBER
const TAC_CRIMSON: Color = CORAL
const TAC_CYAN: Color = DUSK_BLUE
const TAC_EMERALD: Color = SAGE
const TAC_VIOLET: Color = DUSK_BLUE
const TAC_SAKURA: Color = CORAL
const TAC_AMBER: Color = AMBER

const TXT_PRIMARY: Color = INK_PRIMARY
const TXT_SECONDARY: Color = INK_SECONDARY
const TXT_MICRO: Color = INK_MUTED

const INK: Color = INK_PRIMARY
const INK_SOFT: Color = INK_SECONDARY
const INK_MUTE: Color = INK_MUTED
const WASHI_BG: Color = CARD_WHITE
const WASHI_LIGHT: Color = PAPER_IVORY
const WASHI_DEEP: Color = PAPER_SAND
const VERMILION: Color = CORAL
const NAVY: Color = INK_PRIMARY
const MATCHA: Color = SAGE
const SKY: Color = DUSK_BLUE
const GOLD: Color = AMBER
const GOLD_LIGHT: Color = Color("#E7C68E")
const SAKURA: Color = CORAL
const CEDAR: Color = INK_SECONDARY
const BORDER_SOFT: Color = CARD_BORDER

const SCREEN_MARGIN: int = 24
const CARD_GAP: int = 12
const TITLE_GAP: int = 8
const CONTENT_GAP: int = 16
const TOP_BAR_HEIGHT: int = 104
const BOTTOM_BAR_HEIGHT: int = 112
const MIN_TOUCH_HEIGHT: int = 168
const MIN_LABEL_SIZE: int = 14

static var _font_regular: Font = null
static var _font_bold: Font = null
static var _font_jp_reg: Font = null
static var _font_jp_bold: Font = null
static var _tex_cache: Dictionary = {}
static var _shader_cache: Dictionary = {}
static var _paper_grain_tex: ImageTexture = null
static var _style_cache: Dictionary = {}


static func get_font(bold: bool = false) -> Font:
	if bold and _font_bold != null:
		return _font_bold
	if not bold and _font_regular != null:
		return _font_regular

	var primary_path: String = "res://assets/fonts/NotoSansSC-Bold.otf" if bold else "res://assets/fonts/NotoSansSC-Medium.otf"
	var fallback_path: String = "res://assets/fonts/BIZ-UDGothicB.ttc" if bold else "res://assets/fonts/BIZ-UDGothicR.ttc"
	var primary: FontFile = load(primary_path) as FontFile
	var fallback: FontFile = load(fallback_path) as FontFile
	if primary != null and fallback != null:
		var fv := FontVariation.new()
		fv.base_font = primary
		fv.fallbacks = [fallback]
		if bold:
			_font_bold = fv
		else:
			_font_regular = fv
		return fv
	if primary != null:
		if bold:
			_font_bold = primary
		else:
			_font_regular = primary
		return primary
	return ThemeDB.fallback_font


static func get_jp_font(bold: bool = true) -> Font:
	if bold and _font_jp_bold != null:
		return _font_jp_bold
	if not bold and _font_jp_reg != null:
		return _font_jp_reg
	var p_path: String = "res://assets/fonts/BIZ-UDGothicB.ttc" if bold else "res://assets/fonts/BIZ-UDGothicR.ttc"
	var fb_path: String = "res://assets/fonts/NotoSansSC-Bold.otf" if bold else "res://assets/fonts/NotoSansSC-Medium.otf"
	var primary: FontFile = load(p_path) as FontFile
	var fallback: FontFile = load(fb_path) as FontFile
	if primary != null:
		var fv := FontVariation.new()
		fv.base_font = primary
		if fallback != null:
			fv.fallbacks = [fallback]
		if bold:
			_font_jp_bold = fv
		else:
			_font_jp_reg = fv
		return fv
	return get_font(bold)


static func load_shader(path: String) -> Shader:
	if _shader_cache.has(path):
		return _shader_cache[path] as Shader
	if ResourceLoader.exists(path):
		var sh: Shader = load(path) as Shader
		if sh != null:
			_shader_cache[path] = sh
			return sh
	return null


static func load_art(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if path.begins_with("res://") and ResourceLoader.exists(path):
		var t: Texture2D = load(path) as Texture2D
		if t != null:
			_tex_cache[path] = t
			return t
	var abs_p: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			var itex := ImageTexture.create_from_image(img)
			_tex_cache[path] = itex
			return itex
	if ResourceLoader.exists(path):
		var t2: Texture2D = load(path) as Texture2D
		if t2 != null:
			_tex_cache[path] = t2
			return t2
	return null


static func make_sprite_view(tex: Texture2D, rect: Rect2 = Rect2()) -> Control:
	## 像素级精确绘制立绘，规避 Godot TextureRect STRETCH_KEEP_ASPECT_CENTERED 撑大缺陷
	var c := Control.new()
	if rect.size.x > 0.0 and rect.size.y > 0.0:
		c.position = rect.position
		c.size = rect.size
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("_sprite_tex", tex)
	c.draw.connect(func() -> void:
		var t: Texture2D = c.get_meta("_sprite_tex") as Texture2D
		if t == null or c.size.x <= 1.0 or c.size.y <= 1.0:
			return
		var tw := float(t.get_width())
		var th := float(t.get_height())
		var sc := minf(c.size.x / tw, c.size.y / th)
		var dw := tw * sc
		var dh := th * sc
		var dx := (c.size.x - dw) * 0.5
		var dy := c.size.y - dh
		c.draw_texture_rect(t, Rect2(dx, dy, dw, dh), false)
	)
	return c


static func set_sprite_view_tex(c: Control, tex: Texture2D) -> void:
	if c == null:
		return
	c.set_meta("_sprite_tex", tex)
	c.queue_redraw()


static func make_contact_shadow(center: Vector2, radii: Vector2, color: Color = Color(0.24, 0.34, 0.36, 0.16)) -> Control:
	var c := Control.new()
	c.position = center - radii * 1.4
	c.size = radii * 2.8
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var mid := c.size * 0.5
		for i in range(3):
			var scale_f := 1.0 - float(i) * 0.23
			var alpha_f := color.a * (0.42 if i == 0 else (0.58 if i == 1 else 0.78))
			var pts := PackedVector2Array()
			for k in range(40):
				var ang := float(k) / 40.0 * TAU
				pts.append(mid + Vector2(cos(ang) * radii.x * scale_f, sin(ang) * radii.y * scale_f))
			c.draw_colored_polygon(pts, Color(color.r, color.g, color.b, alpha_f))
	)
	return c


# --- V9.0 Special Paper Texture Overlay & Backdrops (Zero-Shader Cached Tile) ---

static func get_paper_grain_texture() -> ImageTexture:
	if _paper_grain_tex != null:
		return _paper_grain_tex
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	# 确定性伪随机纤维纸纹（仅首次生成一次 128x128 静态平铺纹理，零每帧片元噪声运算）
	for y in range(sz):
		var sy: float = sin(float(y) * 0.49087385) # seamless tileable wave
		for x in range(sz):
			var n1: float = fmod(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)
			if n1 < 0.0:
				n1 += 1.0
			var n2: float = fmod(sin(float(x + 37) * 93.9898 + float(y + 19) * 67.345) * 24634.6345, 1.0)
			if n2 < 0.0:
				n2 += 1.0
			var fiber: float = 0.5 + 0.5 * (sin(float(x) * 0.19634954 + sy * 1.4))
			var v: float = clampf(0.45 * n1 + 0.35 * n2 + 0.20 * fiber, 0.0, 1.0)
			if v >= 0.5:
				var a: float = (v - 0.5) * 2.0
				img.set_pixel(x, y, Color(1.0, 0.992, 0.975, a))
			else:
				var a: float = (0.5 - v) * 2.0
				img.set_pixel(x, y, Color(0.28, 0.23, 0.18, a))
	_paper_grain_tex = ImageTexture.create_from_image(img)
	return _paper_grain_tex


static func make_paper_grain_overlay(parent: Control, opacity: float = 0.028) -> TextureRect:
	var ov := TextureRect.new()
	ov.name = "_PaperGrainOverlay"
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.texture = get_paper_grain_texture()
	ov.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ov.stretch_mode = TextureRect.STRETCH_TILE
	ov.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ov.modulate = Color(1.0, 1.0, 1.0, clampf(opacity * 2.0, 0.0, 0.18))
	parent.add_child(ov)
	return ov


static func make_tactical_backdrop(parent: Control, _grid_col: Color = Color.TRANSPARENT, _accent_glow: Color = Color.TRANSPARENT, alpha: float = 1.0) -> ColorRect:
	# 零 Shader、单层轻量象牙纸底幕（弹窗不再叠加第二层全屏噪声 Shader）
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, clampf(alpha, 0.0, 1.0))
	parent.add_child(bg)
	return bg


static func make_paper_card_style(bg: Color = CARD_WHITE, border: Color = CARD_BORDER, radius: int = 28, pad_h: int = 24, pad_v: int = 20, border_w: int = 2, shadow_size: int = 4, shadow_y: float = 3.0) -> StyleBoxFlat:
	var eff_shadow: int = mini(shadow_size, 6) if shadow_size > 0 else 0
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	if eff_shadow > 0:
		sb.shadow_color = SHADOW_SOFT
		sb.shadow_size = eff_shadow
		sb.shadow_offset = Vector2(0, minf(shadow_y, 4.0))
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.0
	return sb


static func _get_cached_flat_style(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var key := "%s|%s|%d|%d" % [bg.to_html(true), border.to_html(true), radius, border_w]
	if _style_cache.has(key):
		return _style_cache[key] as StyleBoxFlat
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.0
	if _style_cache.size() >= 256:
		_style_cache.clear()
	_style_cache[key] = sb
	return sb


static func make_paper_option_style(bg: Color = CARD_WHITE, border: Color = CARD_BORDER, radius: int = 26, pad_h: int = 20, pad_v: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	sb.shadow_color = Color(30.0 / 255.0, 41.0 / 255.0, 59.0 / 255.0, 0.045)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.0
	return sb


static func make_paper_card(pad_h: int = 24, pad_v: int = 20, radius: int = 28, bg: Color = CARD_WHITE, border: Color = CARD_BORDER, shadow_size: int = 4) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	pc.add_theme_stylebox_override("panel", make_paper_card_style(bg, border, radius, pad_h, pad_v, 2, shadow_size))
	return pc


static func setup_touch_scroll(scroll: ScrollContainer) -> TouchScrollHelper:
	return TouchScrollHelper.setup_touch_scroll(scroll)


static func attach_chamfer_bg(host: Control, opts: Dictionary = {}) -> Control:
	# 零 ShaderMaterial 原生轻量纸卡背景，彻底消除打断 2D 批处理与移动端管线切换
	var bg := Panel.new()
	bg.name = "_ChamferBg"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true

	var raw_bg: Color = opts.get("bg", CARD_WHITE)
	var lum := raw_bg.r * 0.299 + raw_bg.g * 0.587 + raw_bg.b * 0.114
	var safe_bg: Color = raw_bg
	var safe_border: Color = opts.get("border", CARD_BORDER)
	if lum < 0.25 and raw_bg.a > 0.35:
		safe_bg = CARD_WHITE
		if safe_border.a < 0.35 or (safe_border.r + safe_border.g + safe_border.b) > 2.6:
			safe_border = CARD_BORDER

	var rad: int = int(maxf(float(opts.get("chamfer", 26.0)), 14.0))
	var bw: int = int(clampf(float(opts.get("border_w", 2.0)), 0.0, 4.0))
	bg.add_theme_stylebox_override("panel", _get_cached_flat_style(safe_bg, safe_border, rad, bw))

	var accent_w: float = float(opts.get("accent_bar", 0.0))
	if accent_w > 0.5:
		var bar := ColorRect.new()
		bar.name = "_AccentBar"
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.color = opts.get("accent_color", CORAL)
		bar.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		bar.offset_left = 0
		bar.offset_right = clampf(accent_w, 2.0, 12.0)
		bar.offset_top = float(rad) * 0.4
		bar.offset_bottom = -float(rad) * 0.4
		bg.add_child(bar)

	host.add_child(bg)
	host.move_child(bg, 0)
	if host is Container:
		bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var w_bg: WeakRef = weakref(bg)
		var w_host: WeakRef = weakref(host)
		var sync_bg := func() -> void:
			var b_ref: Control = w_bg.get_ref() as Control
			var h_ref: Control = w_host.get_ref() as Control
			if b_ref != null and h_ref != null:
				b_ref.position = Vector2.ZERO
				b_ref.size = h_ref.size
		(host as Container).sort_children.connect(sync_bg)
		host.resized.connect(sync_bg)
		sync_bg.call_deferred()
	return bg


static func attach_washi_panel9(host: Control, opts: Dictionary = {}) -> Control:
	var v9_opts: Dictionary = opts.duplicate(true)
	if not v9_opts.has("chamfer"):
		v9_opts["chamfer"] = 26.0
	return attach_chamfer_bg(host, v9_opts)


static func make_washi_panel9(pad_h: int = SCREEN_MARGIN, pad_v: int = CARD_GAP, opts: Dictionary = {}) -> PanelContainer:
	var pc := PanelContainer.new()
	var emp := StyleBoxEmpty.new()
	emp.content_margin_left = float(pad_h)
	emp.content_margin_right = float(pad_h)
	emp.content_margin_top = float(pad_v)
	emp.content_margin_bottom = float(pad_v)
	pc.add_theme_stylebox_override("panel", emp)
	attach_washi_panel9(pc, opts)
	return pc


static func load_ui_asset(asset_id: String) -> Texture2D:
	var map: Dictionary = {
		"nav_campaign": "res://assets/icons/nav_campaign.png",
		"nav_tower": "res://assets/icons/nav_tower.png",
		"nav_gear": "res://assets/icons/nav_gear.png",
		"nav_codex": "res://assets/icons/nav_codex.png",
		"sword": "res://assets/icons/icon_sword_slash.png",
		"shield": "res://assets/icons/icon_shield_crystal.png",
		"treasure": "res://assets/icons/icon_treasure_chest.png",
	}
	return load_art(str(map.get(asset_id, asset_id)))


static func make_line_icon(icon_name: String, px_size: int = 32, active: bool = false, custom_color: Color = Color(0, 0, 0, 0), is_filled: bool = false) -> LineIcon:
	var col := custom_color if custom_color.a > 0.01 else (CORAL if active else INK_MUTED)
	return LineIcon.create(icon_name, Vector2(px_size, px_size), col, 0.0, is_filled)


static func make_chamfer_panel(pad_h: int = 20, pad_v: int = 16, opts: Dictionary = {}) -> PanelContainer:
	var raw_bg: Color = opts.get("bg", CARD_WHITE)
	var lum := raw_bg.r * 0.299 + raw_bg.g * 0.587 + raw_bg.b * 0.114
	var safe_bg: Color = CARD_WHITE if (lum < 0.25 and raw_bg.a > 0.35) else raw_bg
	var safe_bd: Color = opts.get("border", CARD_BORDER)
	if safe_bd.a < 0.25 or (lum < 0.25 and safe_bd.r > 0.9 and safe_bd.g > 0.9 and safe_bd.b > 0.9):
		safe_bd = CARD_BORDER
	var rad := int(clampf(float(opts.get("chamfer", 28.0)), 14.0, 36.0))
	var pc := PanelContainer.new()
	var sb := make_paper_card_style(safe_bg, safe_bd, rad, pad_h, pad_v, int(clampf(float(opts.get("border_w", 2.0)), 1.0, 3.0)), 4, 3.0)
	var accent_w := float(opts.get("accent_bar", 0.0))
	if accent_w > 0.5:
		sb.border_width_left = maxi(sb.border_width_left, int(round(accent_w)))
	pc.add_theme_stylebox_override("panel", sb)
	return pc


static func attach_holo_card_bg(host: Control, accent_col: Color, _holo_tint: Color = DUSK_BLUE, is_cursed: bool = false, _phase: float = 0.0, _chamfer_px: float = 28.0) -> Control:
	var card_bg: Color = Color("#F9F1F0") if is_cursed else CARD_WHITE
	return attach_chamfer_bg(host, {
		"bg": card_bg,
		"bg_bot": card_bg,
		"border": Color(accent_col.r, accent_col.g, accent_col.b, 0.72),
		"border_w": 2.5,
		"chamfer": 28.0,
		"accent_bar": 0.0,
	})


static func add_press_feedback(btn: Button) -> void:
	if btn.has_meta("_tac_press_wired"):
		return
	btn.set_meta("_tac_press_wired", true)
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(btn, "scale", Vector2(0.97, 0.97), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func() -> void:
		var tw := btn.create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


static func make_tactical_btn(text: String, variant: String = "secondary", font_size: int = 26, radius: float = 24.0, _shimmer: float = 0.0, pad_h: int = 20, pad_v: int = 10) -> Button:
	var btn := Button.new()
	btn.text = text
	style_tactical_btn(btn, variant, font_size, radius, 0.0, pad_h, pad_v)
	return btn


static func style_tactical_btn(btn: Button, variant: String = "secondary", font_size: int = 24, radius: float = 24.0, _shimmer: float = 0.0, pad_h: int = 18, pad_v: int = 10) -> void:
	var old_bg: Node = btn.get_node_or_null("_ChamferBg")
	if old_bg != null:
		old_bg.queue_free()

	var rad := int(clampf(radius if radius >= 8.0 else 20.0, 12.0, 34.0))
	var normal_sb: StyleBox = StyleBoxFlat.new()
	var hover_sb: StyleBox = StyleBoxFlat.new()
	var press_sb: StyleBox = StyleBoxFlat.new()
	var dis_sb: StyleBox = StyleBoxFlat.new()

	var txt_col: Color = INK_PRIMARY
	var txt_dis: Color = INK_MUTED

	match variant:
		"primary":
			normal_sb = make_paper_card_style(CORAL, Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 4, 3.0)
			normal_sb.shadow_color = SHADOW_CTA
			hover_sb = make_paper_card_style(CORAL.lightened(0.05), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 5, 3.0)
			hover_sb.shadow_color = SHADOW_CTA
			press_sb = make_paper_card_style(CORAL_DARK, Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 2, 1.0)
			press_sb.shadow_color = SHADOW_CTA
			txt_col = Color("#FFFFFF")
		"sage":
			normal_sb = make_paper_card_style(SAGE, Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 4, 3.0)
			normal_sb.shadow_color = SHADOW_CTA
			hover_sb = make_paper_card_style(SAGE.lightened(0.05), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 5, 3.0)
			hover_sb.shadow_color = SHADOW_CTA
			press_sb = make_paper_card_style(SAGE.darkened(0.08), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 2, 1.0)
			press_sb.shadow_color = SHADOW_CTA
			txt_col = Color("#FFFFFF")
		"dusk":
			normal_sb = make_paper_card_style(DUSK_BLUE, Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 4, 3.0)
			normal_sb.shadow_color = SHADOW_CTA
			hover_sb = make_paper_card_style(DUSK_BLUE.lightened(0.05), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 5, 3.0)
			hover_sb.shadow_color = SHADOW_CTA
			press_sb = make_paper_card_style(DUSK_BLUE.darkened(0.08), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 2, 1.0)
			press_sb.shadow_color = SHADOW_CTA
			txt_col = Color("#FFFFFF")
		"amber":
			normal_sb = make_paper_card_style(Color("#F9F0DC"), Color("#E2C285"), rad, pad_h, pad_v, 2, 4, 2.0)
			normal_sb.shadow_color = SHADOW_SOFT
			hover_sb = make_paper_card_style(Color("#FCF5E6"), Color("#D8B16A"), rad, pad_h, pad_v, 2, 5, 3.0)
			press_sb = make_paper_card_style(Color("#F1E4C8"), Color("#D2A052"), rad, pad_h, pad_v, 2, 2, 1.0)
			txt_col = Color("#7B5010")
		"danger", "cursed_dark":
			normal_sb = make_paper_card_style(Color("#B84A44"), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 4, 3.0)
			normal_sb.shadow_color = SHADOW_CTA
			hover_sb = make_paper_card_style(Color("#C95B55"), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 5, 3.0)
			press_sb = make_paper_card_style(Color("#9D3E39"), Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 2, 1.0)
			txt_col = Color("#FFFFFF")
		"disabled":
			normal_sb = make_paper_card_style(Color("#EDE8DE"), Color("#D8D0C2"), rad, pad_h, pad_v, 2, 0, 0.0)
			hover_sb = normal_sb
			press_sb = normal_sb
			txt_col = Color("#475569")
			txt_dis = Color("#475569")
		"ghost":
			normal_sb = StyleBoxEmpty.new()
			normal_sb.content_margin_left = float(pad_h)
			normal_sb.content_margin_right = float(pad_h)
			normal_sb.content_margin_top = float(pad_v)
			normal_sb.content_margin_bottom = float(pad_v)
			hover_sb = make_paper_card_style(PAPER_SAND, Color(0, 0, 0, 0), rad, pad_h, pad_v, 0, 0, 0.0)
			press_sb = hover_sb
			txt_col = INK_SECONDARY
		_:
			normal_sb = make_paper_card_style(CARD_WHITE, CARD_BORDER, rad, pad_h, pad_v, 2, 3, 2.0)
			hover_sb = make_paper_card_style(Color("#FBF8F3"), Color("#D5CBB9"), rad, pad_h, pad_v, 2, 4, 2.0)
			press_sb = make_paper_card_style(PAPER_SAND, CARD_BORDER, rad, pad_h, pad_v, 2, 1, 1.0)
			txt_col = INK_PRIMARY

	dis_sb = make_paper_card_style(PAPER_SAND, CARD_BORDER_SOFT, rad, pad_h, pad_v, 2, 0, 0.0)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)
	btn.add_theme_stylebox_override("focus", normal_sb)
	btn.add_theme_stylebox_override("disabled", dis_sb)
	btn.add_theme_font_override("font", get_font(true if variant in ["primary", "sage", "dusk", "danger", "amber"] else false))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", txt_dis)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 48.0)
	add_press_feedback(btn)


static func make_section_header(zh_title: String, en_code: String = "", accent_col: Color = CORAL) -> VBoxContainer:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 6)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	wrap.add_child(row)

	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(6, 26)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = accent_col
	bsb.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("panel", bsb)
	row.add_child(bar)

	var title_lb := make_label(zh_title, 28, INK_PRIMARY, true)
	title_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_lb)

	if en_code != "":
		var clean_en: String = en_code.replace("//", "").strip_edges().to_upper()
		if clean_en != "":
			var code_lb := make_label(clean_en, 14, INK_MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT)
			code_lb.size_flags_vertical = Control.SIZE_SHRINK_END
			row.add_child(code_lb)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = CARD_BORDER
	wrap.add_child(rule)
	return wrap


static func make_chamfer_chip(text: String, accent_col: Color = SAGE, bg_col: Color = Color(0, 0, 0, 0), font_size: int = 18) -> PanelContainer:
	var safe_bg: Color = bg_col
	if bg_col.a < 0.05 or (bg_col.r * 0.299 + bg_col.g * 0.587 + bg_col.b * 0.114) < 0.35:
		safe_bg = Color(accent_col.r, accent_col.g, accent_col.b, 0.13)
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = safe_bg
	sb.border_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	sb.anti_aliasing = true
	p.add_theme_stylebox_override("panel", sb)
	var txt_c := accent_col.darkened(0.18) if accent_col.get_luminance() > 0.5 else accent_col
	p.add_child(make_label(text, font_size, txt_c, true, HORIZONTAL_ALIGNMENT_CENTER))
	return p


static func make_panel_style(variant: String = "card", pad_h: int = 20, pad_v: int = 16) -> StyleBoxFlat:
	if variant in ["primary", "btn_gold", "btn_gold_gloss"]:
		return make_paper_card_style(CORAL, Color(0, 0, 0, 0), 24, pad_h, pad_v, 0, 4, 3.0)
	if variant == "danger":
		return make_paper_card_style(Color("#B84A44"), Color(0, 0, 0, 0), 24, pad_h, pad_v, 0, 4, 3.0)
	if variant == "disabled":
		return make_paper_card_style(PAPER_SAND, CARD_BORDER_SOFT, 24, pad_h, pad_v, 2, 0, 0.0)
	return make_paper_card_style(CARD_WHITE, CARD_BORDER, 28, pad_h, pad_v, 2, 4, 3.0)


static func make_flat_badge(bg: Color, border: Color, radius: int = 16, pad_h: int = 14, pad_v: int = 8, border_w: int = 1) -> StyleBoxFlat:
	var safe_bg: Color = bg
	var lum := bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114
	if bg.a > 0.25 and lum < 0.25:
		safe_bg = CARD_WHITE
	var safe_bd: Color = border
	if lum < 0.25 and border.a < 0.3:
		safe_bd = CARD_BORDER
	var sb := StyleBoxFlat.new()
	sb.bg_color = safe_bg
	sb.border_color = safe_bd
	sb.set_border_width_all(maxi(0, border_w))
	sb.set_corner_radius_all(maxi(radius, 12) if radius <= 8 else radius)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	return sb


static func style_button(btn: Button, variant: String = "secondary", font_size: int = 26, _dark_text: bool = true, pad_h: int = 18, pad_v: int = 10) -> void:
	style_tactical_btn(btn, variant, font_size, 22.0, 0.0, pad_h, pad_v)


static func make_label(text: String, size: int = 26, color: Color = INK_PRIMARY, bold: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.horizontal_alignment = align
	lb.add_theme_font_override("font", get_font(bold))
	lb.add_theme_font_size_override("font_size", size)
	lb.add_theme_color_override("font_color", color)
	return lb


static func make_gradient_rect(top_col: Color, bot_col: Color, horizontal: bool = false) -> TextureRect:
	var tr := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([top_col, bot_col])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(1.0, 0.0) if horizontal else Vector2(0.0, 1.0)
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func make_portrait_frame(tex_path: String, px_size: int = 88, border_col: Color = CARD_BORDER, bg_col: Color = PAPER_IVORY, circle: bool = false) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(px_size, px_size)
	var rad: int = px_size / 2 if circle else 20
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	sb.anti_aliasing = true
	frame.add_theme_stylebox_override("panel", sb)
	var tex := load_art(tex_path)
	var sp := make_sprite_view(tex)
	sp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(sp)
	return frame


static func get_hero_sprite_path() -> String:
	var cid: String = "flash"
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var sm: Node = tree.root.get_node_or_null("SaveManager")
		if sm != null:
			cid = str(sm.call("get_selected_class_id"))
	var cdef: Dictionary = ClassCatalog.get_class_def(cid)
	var sp: String = str(cdef.get("hero_tex", "res://assets/v9/characters/hero_flash_paper.png"))
	if FileAccess.file_exists(ProjectSettings.globalize_path(sp)):
		return sp
	return "res://assets/v9/characters/hero_flash_paper.png"


static func make_hero_avatar(px_size: int = 72) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px_size, px_size)
	c.size = Vector2(px_size, px_size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var mid := c.size * 0.5
		var r := minf(c.size.x, c.size.y) * 0.5
		var cid := "flash"
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			var sm := tree.root.get_node_or_null("SaveManager")
			if sm != null:
				cid = str(sm.call("get_selected_class_id"))
		var cloak_col := DUSK_BLUE
		match cid:
			"frost": cloak_col = SAGE
			"revenge": cloak_col = CORAL
			"sakura": cloak_col = Color("#D99499")
		c.draw_circle(mid, r, Color("#E3EBEF"))
		c.draw_arc(mid, r - 1.5, 0, TAU, 40, CARD_BORDER, 2.2, true)
		var cloak := PackedVector2Array([
			mid + Vector2(-r * 0.54, r * 0.66),
			mid + Vector2(-r * 0.22, r * 0.05),
			mid + Vector2(r * 0.22, r * 0.05),
			mid + Vector2(r * 0.54, r * 0.66),
		])
		c.draw_colored_polygon(cloak, cloak_col)
		var hat := PackedVector2Array([
			mid + Vector2(-r * 0.58, -r * 0.02),
			mid + Vector2(0, -r * 0.50),
			mid + Vector2(r * 0.58, -r * 0.02),
		])
		c.draw_colored_polygon(hat, CARD_WHITE)
		c.draw_polyline(PackedVector2Array([hat[0], hat[1], hat[2], hat[0]]), INK_PRIMARY, 2.2, true)
		c.draw_circle(mid + Vector2(0, r * 0.07), r * 0.13, INK_PRIMARY)
		# Give each selected class a stable silhouette cue in the profile badge.
		# The old badge only changed cloak color, which made class switches look
		# like the same avatar.
		match cid:
			"frost":
				c.draw_arc(mid + Vector2(0, -r * 0.02), r * 0.48, PI * 1.05, PI * 1.95, 20, Color("#B9D8D4"), 3.0, true)
				c.draw_line(mid + Vector2(-r * 0.30, r * 0.18), mid + Vector2(r * 0.30, r * 0.18), Color("#B9D8D4"), 3.0, true)
			"revenge":
				c.draw_colored_polygon(PackedVector2Array([
					mid + Vector2(-r * 0.48, -r * 0.10), mid + Vector2(-r * 0.26, -r * 0.42),
					mid + Vector2(0, -r * 0.22), mid + Vector2(r * 0.26, -r * 0.42),
					mid + Vector2(r * 0.48, -r * 0.10), mid + Vector2(r * 0.34, r * 0.04),
					mid + Vector2(-r * 0.34, r * 0.04),
				]), CORAL)
			"sakura":
				c.draw_circle(mid + Vector2(-r * 0.38, -r * 0.18), r * 0.13, Color("#F0A8B0"))
				c.draw_circle(mid + Vector2(r * 0.38, -r * 0.18), r * 0.13, Color("#F0A8B0"))
				c.draw_line(mid + Vector2(-r * 0.28, -r * 0.34), mid + Vector2(r * 0.28, -r * 0.34), Color("#C98288"), 3.0, true)
	)
	return c


static func make_gear_icon_frame(gear: Dictionary, px_size: int = 84) -> PanelContainer:
	var r_meta: Dictionary = GameConfig.RARITY_META.get(str(gear.get("rarity", "common")), GameConfig.RARITY_META["common"])
	var rc: Color = r_meta["color"]
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(px_size, px_size)
	frame.add_theme_stylebox_override("panel", make_paper_card_style(PAPER_IVORY, rc, 20, 8, 8, 2, 0, 0.0))
	var sp := make_sprite_view(load_art(GameConfig.get_gear_icon_path(gear)))
	sp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(sp)
	return frame


static func get_icon_tex(_icon_name: String) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/icons/nav_codex.png") as Texture2D
	at.region = Rect2(0, 0, 64, 64)
	return at


static func get_portrait_tex(_portrait_id: String = "miko") -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/art/hero_avatar.png") as Texture2D
	at.region = Rect2(0, 0, 256, 256)
	return at


static func get_chars_tex() -> Texture2D:
	return load("res://assets/v9/characters/hero_flash_paper.png") as Texture2D


static func get_props_tex() -> Texture2D:
	return load("res://assets/v9/bg_hub_paper.png") as Texture2D


static func get_joystick_tex(_knob: bool = false) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/icons/icon_shield_crystal.png") as Texture2D
	at.region = Rect2(0, 0, 128, 128)
	return at


static func build_base_theme() -> Theme:
	var t := Theme.new()
	t.default_font = get_font(false)
	t.default_font_size = 24
	return t
