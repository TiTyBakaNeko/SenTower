class_name LineIcon
extends Control

## V9.0 统一极细矢量线稿图标库（静态 Analytical SDF 透明贴图 + 有界 LRU 缓存）
## 通过纯白 alpha 模板 + draw_texture_rect 变色实现零同步读回、零每帧建图与极低 Draw Call。

static var USE_TEXTURE_CACHE: bool = true
const MAX_CACHE_ENTRIES: int = 64
const PAD_RATIO: float = 0.08
const MAX_TEX_SIDE: int = 160
const MIN_TEX_SIDE: int = 32

static var _tex_cache: Dictionary = {}
static var _tex_lru: Array[String] = []
static var _cache_hits: int = 0
static var _cache_misses: int = 0

var _cached_tex: Texture2D = null
var _cached_key: String = ""

@export var icon_name: String = "home":
	set(v):
		if icon_name == v:
			return
		icon_name = v
		_invalidate_tex()
		queue_redraw()

@export var line_color: Color = Color("#64748B"):
	set(v):
		if line_color == v:
			return
		line_color = v
		queue_redraw()

@export var stroke_width: float = 0.0:
	set(v):
		if is_equal_approx(stroke_width, v):
			return
		stroke_width = v
		_invalidate_tex()
		queue_redraw()

@export var filled: bool = false:
	set(v):
		if filled == v:
			return
		filled = v
		_invalidate_tex()
		queue_redraw()


static func create(name_id: String, icon_size: Vector2, color: Color, lw: float = 0.0, is_filled: bool = false) -> LineIcon:
	var ic := LineIcon.new()
	ic.icon_name = name_id
	ic.line_color = color
	ic.stroke_width = lw
	ic.filled = is_filled
	ic.custom_minimum_size = icon_size
	ic.size = icon_size
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return ic


static func get_cache_size() -> int:
	return _tex_cache.size()


static func get_cache_hits() -> int:
	return _cache_hits


static func get_cache_misses() -> int:
	return _cache_misses


static func reset_cache_stats() -> void:
	_cache_hits = 0
	_cache_misses = 0


static func clear_cache() -> void:
	_tex_cache.clear()
	_tex_lru.clear()
	_cache_hits = 0
	_cache_misses = 0


static func canonical_icon_name(raw_name: String) -> String:
	match raw_name:
		"home", "campaign":
			return "campaign"
		"tower", "swords", "challenge":
			return "tower"
		"gear", "bag":
			return "gear"
		"codex", "book":
			return "codex"
		"gem", "shard":
			return "gem"
		"speaker", "audio":
			return "speaker"
		"skull", "boss":
			return "skull"
		"event", "question":
			return "event"
		"map", "compass":
			return "map"
		"settings", "shield", "heart", "star", "pause", "bolt", "spark", "lock", "check", "back", "close", "chevron_down", "campfire", "shop", "hanko":
			return raw_name
		_:
			return "default"


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_invalidate_tex()
		queue_redraw()


func _invalidate_tex() -> void:
	_cached_tex = null
	_cached_key = ""


func _draw() -> void:
	var w := size.x
	var h := size.y
	var s := minf(w, h)
	if s <= 1.0:
		return
	var c := Vector2(w * 0.5, h * 0.5)
	var lw := stroke_width if stroke_width > 0.1 else clampf(s * 0.075, 2.2, 3.8)
	var col := line_color

	if not USE_TEXTURE_CACHE:
		_draw_vector_fallback(c, s, lw, col)
		return

	var canon: String = canonical_icon_name(icon_name)
	var s_q: int = clampi(int(round(s)), 8, 128)
	var lw_norm: float = clampf(lw / s, 0.01, 0.5)
	var lw_q: int = clampi(int(round(lw_norm * 400.0)), 4, 200)
	var key: String = "%s|%d|%d|%d" % [canon, s_q, lw_q, 1 if filled else 0]

	if _cached_key != key or _cached_tex == null:
		_cached_key = key
		_cached_tex = _get_or_build_texture(key, canon, s_q, float(lw_q) / 400.0, filled)

	if _cached_tex != null:
		var span: float = s * (1.0 + PAD_RATIO * 2.0)
		var dst := Rect2(c - Vector2(span * 0.5, span * 0.5), Vector2(span, span))
		draw_texture_rect(_cached_tex, dst, false, col)
		if canon == "hanko":
			# 朱印中央保持极克制单细白横线
			draw_line(
				c + Vector2(-s * 0.16, 0.0),
				c + Vector2(s * 0.16, 0.0),
				Color(1.0, 0.992, 0.980, col.a),
				maxf(2.0, lw * 0.75),
				true
			)


static func _touch_lru(key: String) -> void:
	_tex_lru.erase(key)
	_tex_lru.push_back(key)


static func _get_or_build_texture(key: String, canon: String, s_q: int, lw_norm: float, is_filled: bool) -> ImageTexture:
	if _tex_cache.has(key):
		_cache_hits += 1
		_touch_lru(key)
		return _tex_cache[key] as ImageTexture

	_cache_misses += 1
	var tex_side: int = clampi(int(ceil(float(s_q) * 2.0 * (1.0 + PAD_RATIO * 2.0))), MIN_TEX_SIDE, MAX_TEX_SIDE)
	var img: Image = _rasterize_icon(canon, tex_side, lw_norm, is_filled, float(s_q))
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	_touch_lru(key)
	while _tex_lru.size() > MAX_CACHE_ENTRIES:
		var stale: String = _tex_lru.pop_front()
		_tex_cache.erase(stale)
	return tex


# ---------------------------------------------------------------------------
# Pure-CPU Bounding-Box Culled Analytical SDF Rasterizer (no GPU readback)
# ---------------------------------------------------------------------------

static func _rasterize_icon(canon: String, side: int, lw: float, is_filled: bool, s_ref: float) -> Image:
	var alpha := PackedFloat32Array()
	alpha.resize(side * side)
	var domain: float = 1.0 + PAD_RATIO * 2.0
	var aa: float = 1.15 * domain / float(side)

	match canon:
		"campaign":
			_r_line(alpha, side, domain, aa, Vector2(0.0, -0.42), Vector2(0.0, -0.28), lw)
			_r_poly(alpha, side, domain, aa, [Vector2(-0.22, -0.20), Vector2(0.0, -0.29), Vector2(0.22, -0.20)], false, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.14, -0.20), Vector2(-0.14, -0.04), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.14, -0.20), Vector2(0.14, -0.04), lw)
			_r_poly(alpha, side, domain, aa, [Vector2(-0.30, 0.0), Vector2(0.0, -0.06), Vector2(0.30, 0.0)], false, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.20, 0.0), Vector2(-0.20, 0.20), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.20, 0.0), Vector2(0.20, 0.20), lw)
			_r_poly(alpha, side, domain, aa, [Vector2(-0.36, 0.23), Vector2(0.0, 0.17), Vector2(0.36, 0.23)], false, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.28, 0.23), Vector2(-0.28, 0.38), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.28, 0.23), Vector2(0.28, 0.38), lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.38, 0.38), Vector2(0.38, 0.38), lw)

		"tower":
			_r_line(alpha, side, domain, aa, Vector2(-0.32, 0.32), Vector2(0.30, -0.30), lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.22, 0.06), Vector2(-0.06, 0.22), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.32, 0.32), Vector2(-0.30, -0.30), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.22, 0.06), Vector2(0.06, 0.22), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.22, -0.30), Vector2(0.30, -0.30), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.30, -0.22), Vector2(0.30, -0.30), lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.22, -0.30), Vector2(-0.30, -0.30), lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.30, -0.22), Vector2(-0.30, -0.30), lw)

		"gear":
			_r_round_rect_stroke(alpha, side, domain, aa, Rect2(-0.32, -0.14, 0.64, 0.50), 0.11, lw)
			_r_arc(alpha, side, domain, aa, Vector2(0.0, -0.14), 0.17, PI, TAU, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.31, 0.06), Vector2(0.31, 0.06), lw)
			_r_round_rect_stroke(alpha, side, domain, aa, Rect2(-0.07, 0.01, 0.14, 0.11), 0.03, lw * 0.9)

		"settings":
			_r_circle_stroke(alpha, side, domain, aa, Vector2.ZERO, 0.15, lw)
			_r_circle_stroke(alpha, side, domain, aa, Vector2.ZERO, 0.28, lw)
			for i in range(6):
				var ang := float(i) * TAU / 6.0
				var dir := Vector2(cos(ang), sin(ang))
				_r_line(alpha, side, domain, aa, dir * 0.27, dir * 0.40, lw * 1.1)

		"codex":
			_r_round_rect_stroke(alpha, side, domain, aa, Rect2(-0.28, -0.36, 0.56, 0.72), 0.08, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.12, -0.35), Vector2(-0.12, 0.35), lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.01, -0.14), Vector2(0.16, -0.14), lw * 0.9)
			_r_line(alpha, side, domain, aa, Vector2(-0.01, 0.0), Vector2(0.16, 0.0), lw * 0.9)
			_r_line(alpha, side, domain, aa, Vector2(-0.01, 0.14), Vector2(0.10, 0.14), lw * 0.9)

		"gem":
			var pts: Array[Vector2] = [Vector2(0.0, -0.38), Vector2(0.30, 0.0), Vector2(0.0, 0.38), Vector2(-0.30, 0.0)]
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 0.18)
			_r_poly(alpha, side, domain, aa, pts, true, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.27, 0.0), Vector2(0.27, 0.0), lw * 0.75)
			_r_line(alpha, side, domain, aa, Vector2(0.0, -0.36), Vector2(0.0, 0.36), lw * 0.75)

		"shield":
			var pts: Array[Vector2] = [
				Vector2(0.0, -0.40),
				Vector2(0.30, -0.26),
				Vector2(0.26, 0.08),
				Vector2(0.0, 0.39),
				Vector2(-0.26, 0.08),
				Vector2(-0.30, -0.26),
			]
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 0.22)
			_r_poly(alpha, side, domain, aa, pts, true, lw)

		"heart":
			var pts: Array[Vector2] = []
			for i in range(28):
				var t := float(i) / 28.0 * TAU
				var hx := 16.0 * pow(sin(t), 3.0)
				var hy := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(Vector2(hx, hy) * 0.023)
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 1.0)
			_r_poly(alpha, side, domain, aa, pts, true, lw)

		"speaker":
			var pts: Array[Vector2] = [
				Vector2(-0.34, -0.13),
				Vector2(-0.14, -0.13),
				Vector2(0.08, -0.31),
				Vector2(0.08, 0.31),
				Vector2(-0.14, 0.13),
				Vector2(-0.34, 0.13),
			]
			_r_poly(alpha, side, domain, aa, pts, true, lw)
			_r_arc(alpha, side, domain, aa, Vector2(0.12, 0.0), 0.16, -0.78, 0.78, lw)
			_r_arc(alpha, side, domain, aa, Vector2(0.12, 0.0), 0.29, -0.72, 0.72, lw)

		"star":
			var pts: Array[Vector2] = []
			for i in range(10):
				var ang := -PI * 0.5 + float(i) * PI / 5.0
				var r := 0.39 if (i % 2 == 0) else 0.17
				pts.append(Vector2(cos(ang), sin(ang)) * r)
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 1.0)
				_r_poly(alpha, side, domain, aa, pts, true, maxf(1.2 / maxf(8.0, s_ref), lw * 0.45))
			else:
				_r_poly(alpha, side, domain, aa, pts, true, lw)

		"pause":
			_r_line(alpha, side, domain, aa, Vector2(-0.14, -0.26), Vector2(-0.14, 0.26), lw * 1.25)
			_r_line(alpha, side, domain, aa, Vector2(0.14, -0.26), Vector2(0.14, 0.26), lw * 1.25)

		"bolt":
			var pts: Array[Vector2] = [
				Vector2(0.06, -0.39),
				Vector2(-0.24, 0.04),
				Vector2(0.0, 0.04),
				Vector2(-0.08, 0.39),
				Vector2(0.24, -0.05),
				Vector2(0.0, -0.05),
			]
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 1.0)
			else:
				_r_poly(alpha, side, domain, aa, pts, true, lw)

		"spark":
			var pts: Array[Vector2] = [
				Vector2(0.0, -0.38),
				Vector2(0.10, -0.10),
				Vector2(0.38, 0.0),
				Vector2(0.10, 0.10),
				Vector2(0.0, 0.38),
				Vector2(-0.10, 0.10),
				Vector2(-0.38, 0.0),
				Vector2(-0.10, -0.10),
			]
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 1.0)
			else:
				_r_poly(alpha, side, domain, aa, pts, true, lw)

		"lock":
			var rad: float = maxf(2.0 / maxf(8.0, s_ref), 0.10)
			_r_round_rect_fill(alpha, side, domain, aa, Rect2(-0.28, -0.04, 0.56, 0.42), rad, 1.0)
			var shackle_lw: float = clampf(lw * 0.92, 1.8 / maxf(8.0, s_ref), 3.2 / maxf(8.0, s_ref))
			_r_arc(alpha, side, domain, aa, Vector2(0.0, -0.05), 0.17, PI, TAU, shackle_lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.17, -0.05), Vector2(-0.17, 0.0), shackle_lw)
			_r_line(alpha, side, domain, aa, Vector2(0.17, -0.05), Vector2(0.17, 0.0), shackle_lw)

		"check":
			_r_poly(alpha, side, domain, aa, [Vector2(-0.28, 0.02), Vector2(-0.06, 0.24), Vector2(0.30, -0.20)], false, lw * 1.1)

		"back":
			_r_poly(alpha, side, domain, aa, [Vector2(0.12, -0.26), Vector2(-0.16, 0.0), Vector2(0.12, 0.26)], false, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.14, 0.0), Vector2(0.30, 0.0), lw)

		"close":
			_r_line(alpha, side, domain, aa, Vector2(-0.22, -0.22), Vector2(0.22, 0.22), lw)
			_r_line(alpha, side, domain, aa, Vector2(0.22, -0.22), Vector2(-0.22, 0.22), lw)

		"chevron_down":
			_r_poly(alpha, side, domain, aa, [Vector2(-0.22, -0.10), Vector2(0.0, 0.12), Vector2(0.22, -0.10)], false, lw)

		"campfire":
			_r_line(alpha, side, domain, aa, Vector2(-0.30, 0.30), Vector2(0.30, 0.16), lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.30, 0.16), Vector2(0.30, 0.30), lw)
			var pts: Array[Vector2] = [
				Vector2(0.0, -0.34),
				Vector2(0.20, -0.02),
				Vector2(0.14, 0.16),
				Vector2(0.0, 0.18),
				Vector2(-0.14, 0.16),
				Vector2(-0.20, -0.02),
			]
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 0.25)
			_r_poly(alpha, side, domain, aa, pts, true, lw)

		"shop":
			_r_round_rect_stroke(alpha, side, domain, aa, Rect2(-0.30, -0.12, 0.60, 0.46), 0.06, lw)
			_r_poly(alpha, side, domain, aa, [Vector2(-0.36, -0.12), Vector2(-0.22, -0.34), Vector2(0.22, -0.34), Vector2(0.36, -0.12)], false, lw)

		"hanko":
			_r_round_rect_fill(alpha, side, domain, aa, Rect2(-0.38, -0.38, 0.76, 0.76), 0.18, 1.0)

		"skull":
			var pts: Array[Vector2] = [
				Vector2(-0.32, 0.22),
				Vector2(-0.36, -0.18),
				Vector2(-0.14, -0.02),
				Vector2(0.0, -0.32),
				Vector2(0.14, -0.02),
				Vector2(0.36, -0.18),
				Vector2(0.32, 0.22),
			]
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 0.22)
			_r_poly(alpha, side, domain, aa, pts, true, lw)
			_r_line(alpha, side, domain, aa, Vector2(-0.28, 0.32), Vector2(0.28, 0.32), lw)

		"event":
			_r_circle_stroke(alpha, side, domain, aa, Vector2.ZERO, 0.34, lw)
			_r_arc(alpha, side, domain, aa, Vector2(0.0, -0.08), 0.10, -PI * 0.9, PI * 0.28, lw)
			_r_circle_fill(alpha, side, domain, aa, Vector2(0.0, 0.17), lw * 0.55, 1.0)

		"map":
			_r_circle_stroke(alpha, side, domain, aa, Vector2.ZERO, 0.34, lw)
			var pts: Array[Vector2] = [Vector2(0.0, -0.20), Vector2(0.10, 0.0), Vector2(0.0, 0.20), Vector2(-0.10, 0.0)]
			if is_filled:
				_r_fill_poly(alpha, side, domain, aa, pts, 1.0)
			else:
				_r_poly(alpha, side, domain, aa, pts, true, lw)

		_:
			_r_circle_stroke(alpha, side, domain, aa, Vector2.ZERO, 0.28, lw)

	var rgba := PackedByteArray()
	rgba.resize(side * side * 4)
	for i in range(side * side):
		var o := i * 4
		rgba[o] = 255
		rgba[o + 1] = 255
		rgba[o + 2] = 255
		rgba[o + 3] = clampi(int(round(alpha[i] * 255.0)), 0, 255)
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, rgba)


static func _px_bounds(side: int, domain: float, min_p: Vector2, max_p: Vector2, margin: float) -> Vector4i:
	var inv_d: float = float(side) / domain
	var x0: int = clampi(int(floor(((min_p.x - margin) / domain + 0.5) * float(side))), 0, side - 1)
	var x1: int = clampi(int(ceil(((max_p.x + margin) / domain + 0.5) * float(side))), 0, side - 1)
	var y0: int = clampi(int(floor(((min_p.y - margin) / domain + 0.5) * float(side))), 0, side - 1)
	var y1: int = clampi(int(ceil(((max_p.y + margin) / domain + 0.5) * float(side))), 0, side - 1)
	if inv_d <= 0.0:
		return Vector4i(0, side - 1, 0, side - 1)
	return Vector4i(x0, x1, y0, y1)


static func _write_alpha(alpha: PackedFloat32Array, idx: int, cov: float) -> void:
	if cov > alpha[idx]:
		alpha[idx] = cov


static func _sdf_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var denom: float = ab.length_squared()
	if denom <= 0.000001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _sdf_round_rect(p: Vector2, rect: Rect2, rad: float) -> float:
	var center: Vector2 = rect.position + rect.size * 0.5
	var half: Vector2 = rect.size * 0.5
	var r: float = clampf(rad, 0.0, minf(half.x, half.y))
	var q: Vector2 = (p - center).abs() - (half - Vector2(r, r))
	var out_d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	var in_d: float = minf(maxf(q.x, q.y), 0.0)
	return out_d + in_d - r


static func _r_line(alpha: PackedFloat32Array, side: int, domain: float, aa: float, a: Vector2, b: Vector2, lw: float) -> void:
	var half_lw: float = lw * 0.5
	var bb := _px_bounds(side, domain, Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(maxf(a.x, b.x), maxf(a.y, b.y)), half_lw + aa)
	var inv_s: float = domain / float(side)
	var half_d: float = domain * 0.5
	for y in range(bb.z, bb.w + 1):
		var py: float = (float(y) + 0.5) * inv_s - half_d
		var row: int = y * side
		for x in range(bb.x, bb.y + 1):
			var px: float = (float(x) + 0.5) * inv_s - half_d
			var d: float = _sdf_segment(Vector2(px, py), a, b)
			var cov: float = clampf((half_lw - d) / aa + 0.5, 0.0, 1.0)
			if cov > 0.0:
				_write_alpha(alpha, row + x, cov)


static func _r_poly(alpha: PackedFloat32Array, side: int, domain: float, aa: float, pts: Array, closed: bool, lw: float) -> void:
	var n: int = pts.size()
	if n < 2:
		return
	var seg_count: int = n if closed else (n - 1)
	for i in range(seg_count):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		_r_line(alpha, side, domain, aa, a, b, lw)


static func _r_fill_poly(alpha: PackedFloat32Array, side: int, domain: float, aa: float, pts: Array, fill_opacity: float) -> void:
	var n: int = pts.size()
	if n < 3:
		return
	var min_p: Vector2 = pts[0]
	var max_p: Vector2 = pts[0]
	for i in range(1, n):
		var pt: Vector2 = pts[i]
		min_p.x = minf(min_p.x, pt.x)
		min_p.y = minf(min_p.y, pt.y)
		max_p.x = maxf(max_p.x, pt.x)
		max_p.y = maxf(max_p.y, pt.y)
	var bb := _px_bounds(side, domain, min_p, max_p, aa * 1.5)
	var inv_s: float = domain / float(side)
	var half_d: float = domain * 0.5
	for y in range(bb.z, bb.w + 1):
		var py: float = (float(y) + 0.5) * inv_s - half_d
		var row: int = y * side
		for x in range(bb.x, bb.y + 1):
			var px: float = (float(x) + 0.5) * inv_s - half_d
			var p := Vector2(px, py)
			var inside: bool = false
			var min_d: float = 1e9
			var j: int = n - 1
			for i in range(n):
				var a: Vector2 = pts[i]
				var b: Vector2 = pts[j]
				var d: float = _sdf_segment(p, a, b)
				if d < min_d:
					min_d = d
				if ((a.y > p.y) != (b.y > p.y)):
					var x_int: float = (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x
					if p.x < x_int:
						inside = not inside
				j = i
			var sd: float = -min_d if inside else min_d
			var cov: float = clampf(-sd / aa + 0.5, 0.0, 1.0) * fill_opacity
			if cov > 0.0:
				_write_alpha(alpha, row + x, cov)


static func _r_circle_stroke(alpha: PackedFloat32Array, side: int, domain: float, aa: float, center: Vector2, r: float, lw: float) -> void:
	var half_lw: float = lw * 0.5
	var rad_ext := Vector2(r, r)
	var bb := _px_bounds(side, domain, center - rad_ext, center + rad_ext, half_lw + aa)
	var inv_s: float = domain / float(side)
	var half_d: float = domain * 0.5
	for y in range(bb.z, bb.w + 1):
		var py: float = (float(y) + 0.5) * inv_s - half_d
		var row: int = y * side
		for x in range(bb.x, bb.y + 1):
			var px: float = (float(x) + 0.5) * inv_s - half_d
			var d: float = absf(Vector2(px, py).distance_to(center) - r)
			var cov: float = clampf((half_lw - d) / aa + 0.5, 0.0, 1.0)
			if cov > 0.0:
				_write_alpha(alpha, row + x, cov)


static func _r_circle_fill(alpha: PackedFloat32Array, side: int, domain: float, aa: float, center: Vector2, r: float, fill_opacity: float) -> void:
	var rad_ext := Vector2(r, r)
	var bb := _px_bounds(side, domain, center - rad_ext, center + rad_ext, aa)
	var inv_s: float = domain / float(side)
	var half_d: float = domain * 0.5
	for y in range(bb.z, bb.w + 1):
		var py: float = (float(y) + 0.5) * inv_s - half_d
		var row: int = y * side
		for x in range(bb.x, bb.y + 1):
			var px: float = (float(x) + 0.5) * inv_s - half_d
			var sd: float = Vector2(px, py).distance_to(center) - r
			var cov: float = clampf(-sd / aa + 0.5, 0.0, 1.0) * fill_opacity
			if cov > 0.0:
				_write_alpha(alpha, row + x, cov)


static func _r_arc(alpha: PackedFloat32Array, side: int, domain: float, aa: float, center: Vector2, r: float, a0: float, a1: float, lw: float) -> void:
	var half_lw: float = lw * 0.5
	var rad_ext := Vector2(r, r)
	var bb := _px_bounds(side, domain, center - rad_ext, center + rad_ext, half_lw + aa)
	var p0: Vector2 = center + Vector2(cos(a0), sin(a0)) * r
	var p1: Vector2 = center + Vector2(cos(a1), sin(a1)) * r
	var span_ang: float = a1 - a0
	var inv_s: float = domain / float(side)
	var half_d: float = domain * 0.5
	for y in range(bb.z, bb.w + 1):
		var py: float = (float(y) + 0.5) * inv_s - half_d
		var row: int = y * side
		for x in range(bb.x, bb.y + 1):
			var px: float = (float(x) + 0.5) * inv_s - half_d
			var p := Vector2(px, py)
			var rel: Vector2 = p - center
			var ang: float = atan2(rel.y, rel.x) - a0
			while ang < 0.0:
				ang += TAU
			while ang >= TAU:
				ang -= TAU
			var d: float
			if ang <= span_ang:
				d = absf(rel.length() - r)
			else:
				d = minf(p.distance_to(p0), p.distance_to(p1))
			var cov: float = clampf((half_lw - d) / aa + 0.5, 0.0, 1.0)
			if cov > 0.0:
				_write_alpha(alpha, row + x, cov)


static func _r_round_rect_stroke(alpha: PackedFloat32Array, side: int, domain: float, aa: float, rect: Rect2, rad: float, lw: float) -> void:
	var half_lw: float = lw * 0.5
	var bb := _px_bounds(side, domain, rect.position, rect.end, half_lw + aa)
	var inv_s: float = domain / float(side)
	var half_d: float = domain * 0.5
	for y in range(bb.z, bb.w + 1):
		var py: float = (float(y) + 0.5) * inv_s - half_d
		var row: int = y * side
		for x in range(bb.x, bb.y + 1):
			var px: float = (float(x) + 0.5) * inv_s - half_d
			var d: float = absf(_sdf_round_rect(Vector2(px, py), rect, rad))
			var cov: float = clampf((half_lw - d) / aa + 0.5, 0.0, 1.0)
			if cov > 0.0:
				_write_alpha(alpha, row + x, cov)


static func _r_round_rect_fill(alpha: PackedFloat32Array, side: int, domain: float, aa: float, rect: Rect2, rad: float, fill_opacity: float) -> void:
	var bb := _px_bounds(side, domain, rect.position, rect.end, aa)
	var inv_s: float = domain / float(side)
	var half_d: float = domain * 0.5
	for y in range(bb.z, bb.w + 1):
		var py: float = (float(y) + 0.5) * inv_s - half_d
		var row: int = y * side
		for x in range(bb.x, bb.y + 1):
			var px: float = (float(x) + 0.5) * inv_s - half_d
			var sd: float = _sdf_round_rect(Vector2(px, py), rect, rad)
			var cov: float = clampf(-sd / aa + 0.5, 0.0, 1.0) * fill_opacity
			if cov > 0.0:
				_write_alpha(alpha, row + x, cov)


# ---------------------------------------------------------------------------
# Vector fallback path (reversible via USE_TEXTURE_CACHE = false)
# ---------------------------------------------------------------------------

func _draw_vector_fallback(c: Vector2, s: float, lw: float, col: Color) -> void:
	match icon_name:
		"home", "campaign":
			_line_aa(c + Vector2(0, -s * 0.42), c + Vector2(0, -s * 0.28), lw, col)
			_poly_aa([c + Vector2(-s * 0.22, -s * 0.20), c + Vector2(0, -s * 0.29), c + Vector2(s * 0.22, -s * 0.20)], lw, col)
			_line_aa(c + Vector2(-s * 0.14, -s * 0.20), c + Vector2(-s * 0.14, -s * 0.04), lw, col)
			_line_aa(c + Vector2(s * 0.14, -s * 0.20), c + Vector2(s * 0.14, -s * 0.04), lw, col)
			_poly_aa([c + Vector2(-s * 0.30, 0.0), c + Vector2(0, -s * 0.06), c + Vector2(s * 0.30, 0.0)], lw, col)
			_line_aa(c + Vector2(-s * 0.20, 0.0), c + Vector2(-s * 0.20, s * 0.20), lw, col)
			_line_aa(c + Vector2(s * 0.20, 0.0), c + Vector2(s * 0.20, s * 0.20), lw, col)
			_poly_aa([c + Vector2(-s * 0.36, s * 0.23), c + Vector2(0, s * 0.17), c + Vector2(s * 0.36, s * 0.23)], lw, col)
			_line_aa(c + Vector2(-s * 0.28, s * 0.23), c + Vector2(-s * 0.28, s * 0.38), lw, col)
			_line_aa(c + Vector2(s * 0.28, s * 0.23), c + Vector2(s * 0.28, s * 0.38), lw, col)
			_line_aa(c + Vector2(-s * 0.38, s * 0.38), c + Vector2(s * 0.38, s * 0.38), lw, col)

		"tower", "swords", "challenge":
			_line_aa(c + Vector2(-s * 0.32, s * 0.32), c + Vector2(s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(-s * 0.22, s * 0.06), c + Vector2(-s * 0.06, s * 0.22), lw, col)
			_line_aa(c + Vector2(s * 0.32, s * 0.32), c + Vector2(-s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(s * 0.22, s * 0.06), c + Vector2(s * 0.06, s * 0.22), lw, col)
			_line_aa(c + Vector2(s * 0.22, -s * 0.30), c + Vector2(s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(s * 0.30, -s * 0.22), c + Vector2(s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(-s * 0.22, -s * 0.30), c + Vector2(-s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(-s * 0.30, -s * 0.22), c + Vector2(-s * 0.30, -s * 0.30), lw, col)

		"gear", "bag":
			_round_rect_stroke(Rect2(c + Vector2(-s * 0.32, -s * 0.14), Vector2(s * 0.64, s * 0.50)), s * 0.11, lw, col)
			draw_arc(c + Vector2(0, -s * 0.14), s * 0.17, PI, TAU, 24, col, lw, true)
			_line_aa(c + Vector2(-s * 0.31, s * 0.06), c + Vector2(s * 0.31, s * 0.06), lw, col)
			_round_rect_stroke(Rect2(c + Vector2(-s * 0.07, s * 0.01), Vector2(s * 0.14, s * 0.11)), s * 0.03, lw * 0.9, col)

		"settings":
			draw_arc(c, s * 0.15, 0, TAU, 24, col, lw, true)
			draw_arc(c, s * 0.28, 0, TAU, 24, col, lw, true)
			for i in range(6):
				var ang := float(i) * TAU / 6.0
				var dir := Vector2(cos(ang), sin(ang))
				_line_aa(c + dir * s * 0.27, c + dir * s * 0.40, lw * 1.1, col)

		"codex", "book":
			_round_rect_stroke(Rect2(c + Vector2(-s * 0.28, -s * 0.36), Vector2(s * 0.56, s * 0.72)), s * 0.08, lw, col)
			_line_aa(c + Vector2(-s * 0.12, -s * 0.35), c + Vector2(-s * 0.12, s * 0.35), lw, col)
			_line_aa(c + Vector2(-s * 0.01, -s * 0.14), c + Vector2(s * 0.16, -s * 0.14), lw * 0.9, col)
			_line_aa(c + Vector2(-s * 0.01, 0.0), c + Vector2(s * 0.16, 0.0), lw * 0.9, col)
			_line_aa(c + Vector2(-s * 0.01, s * 0.14), c + Vector2(s * 0.10, s * 0.14), lw * 0.9, col)

		"gem", "shard":
			var pts := PackedVector2Array([
				c + Vector2(0, -s * 0.38),
				c + Vector2(s * 0.30, 0),
				c + Vector2(0, s * 0.38),
				c + Vector2(-s * 0.30, 0),
			])
			if filled:
				draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.18))
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, col, lw, true)
			_line_aa(c + Vector2(-s * 0.27, 0), c + Vector2(s * 0.27, 0), lw * 0.75, col)
			_line_aa(c + Vector2(0, -s * 0.36), c + Vector2(0, s * 0.36), lw * 0.75, col)

		"shield":
			var pts := PackedVector2Array([
				c + Vector2(0, -s * 0.40),
				c + Vector2(s * 0.30, -s * 0.26),
				c + Vector2(s * 0.26, s * 0.08),
				c + Vector2(0, s * 0.39),
				c + Vector2(-s * 0.26, s * 0.08),
				c + Vector2(-s * 0.30, -s * 0.26),
				c + Vector2(0, -s * 0.40),
			])
			if filled:
				draw_colored_polygon(pts.slice(0, pts.size() - 1), Color(col.r, col.g, col.b, 0.22))
			draw_polyline(pts, col, lw, true)

		"heart":
			var pts := PackedVector2Array()
			for i in range(28):
				var t := float(i) / 28.0 * TAU
				var hx := 16.0 * pow(sin(t), 3.0)
				var hy := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(c + Vector2(hx, hy) * (s * 0.023))
			if filled:
				draw_colored_polygon(pts, col)
			pts.append(pts[0])
			draw_polyline(pts, col, lw, true)

		"speaker", "audio":
			var poly := PackedVector2Array([
				c + Vector2(-s * 0.34, -s * 0.13),
				c + Vector2(-s * 0.14, -s * 0.13),
				c + Vector2(s * 0.08, -s * 0.31),
				c + Vector2(s * 0.08, s * 0.31),
				c + Vector2(-s * 0.14, s * 0.13),
				c + Vector2(-s * 0.34, s * 0.13),
				c + Vector2(-s * 0.34, -s * 0.13),
			])
			draw_polyline(poly, col, lw, true)
			draw_arc(c + Vector2(s * 0.12, 0), s * 0.16, -0.78, 0.78, 16, col, lw, true)
			draw_arc(c + Vector2(s * 0.12, 0), s * 0.29, -0.72, 0.72, 18, col, lw, true)

		"star":
			_draw_star(c, s * 0.39, s * 0.17, lw, filled, col)

		"pause":
			var dx := s * 0.14
			_line_aa(c + Vector2(-dx, -s * 0.26), c + Vector2(-dx, s * 0.26), lw * 1.25, col)
			_line_aa(c + Vector2(dx, -s * 0.26), c + Vector2(dx, s * 0.26), lw * 1.25, col)

		"bolt":
			var pts := PackedVector2Array([
				c + Vector2(s * 0.06, -s * 0.39),
				c + Vector2(-s * 0.24, s * 0.04),
				c + Vector2(0.0, s * 0.04),
				c + Vector2(-s * 0.08, s * 0.39),
				c + Vector2(s * 0.24, -s * 0.05),
				c + Vector2(0.0, -s * 0.05),
				c + Vector2(s * 0.06, -s * 0.39),
			])
			if filled:
				draw_colored_polygon(pts.slice(0, pts.size() - 1), col)
			else:
				draw_polyline(pts, col, lw, true)

		"spark":
			var pts := PackedVector2Array([
				c + Vector2(0, -s * 0.38),
				c + Vector2(s * 0.10, -s * 0.10),
				c + Vector2(s * 0.38, 0),
				c + Vector2(s * 0.10, s * 0.10),
				c + Vector2(0, s * 0.38),
				c + Vector2(-s * 0.10, s * 0.10),
				c + Vector2(-s * 0.38, 0),
				c + Vector2(-s * 0.10, -s * 0.10),
			])
			if filled:
				draw_colored_polygon(pts, col)
			else:
				pts.append(pts[0])
				draw_polyline(pts, col, lw, true)

		"lock":
			# 实心锁体 + 上方 U 形镂空锁梁，杜绝小尺寸下误读为数字 8
			var body_r := Rect2(c + Vector2(-s * 0.28, -s * 0.04), Vector2(s * 0.56, s * 0.42))
			var body_sb := StyleBoxFlat.new()
			body_sb.bg_color = col
			body_sb.set_corner_radius_all(maxi(2, int(round(s * 0.10))))
			body_sb.anti_aliasing = true
			draw_style_box(body_sb, body_r)
			var shackle_lw := clampf(lw * 0.92, 1.8, 3.2)
			draw_arc(c + Vector2(0, -s * 0.05), s * 0.17, PI, TAU, 20, col, shackle_lw, true)
			_line_aa(c + Vector2(-s * 0.17, -s * 0.05), c + Vector2(-s * 0.17, 0.0), shackle_lw, col)
			_line_aa(c + Vector2(s * 0.17, -s * 0.05), c + Vector2(s * 0.17, 0.0), shackle_lw, col)

		"check":
			_poly_aa([c + Vector2(-s * 0.28, s * 0.02), c + Vector2(-s * 0.06, s * 0.24), c + Vector2(s * 0.30, -s * 0.20)], lw * 1.1, col)

		"back":
			_poly_aa([c + Vector2(s * 0.12, -s * 0.26), c + Vector2(-s * 0.16, 0), c + Vector2(s * 0.12, s * 0.26)], lw, col)
			_line_aa(c + Vector2(-s * 0.14, 0), c + Vector2(s * 0.30, 0), lw, col)

		"close":
			_line_aa(c + Vector2(-s * 0.22, -s * 0.22), c + Vector2(s * 0.22, s * 0.22), lw, col)
			_line_aa(c + Vector2(s * 0.22, -s * 0.22), c + Vector2(-s * 0.22, s * 0.22), lw, col)

		"chevron_down":
			_poly_aa([c + Vector2(-s * 0.22, -s * 0.10), c + Vector2(0, s * 0.12), c + Vector2(s * 0.22, -s * 0.10)], lw, col)

		"campfire":
			_line_aa(c + Vector2(-s * 0.30, s * 0.30), c + Vector2(s * 0.30, s * 0.16), lw, col)
			_line_aa(c + Vector2(-s * 0.30, s * 0.16), c + Vector2(s * 0.30, s * 0.30), lw, col)
			var pts := PackedVector2Array([
				c + Vector2(0, -s * 0.34),
				c + Vector2(s * 0.20, -s * 0.02),
				c + Vector2(s * 0.14, s * 0.16),
				c + Vector2(0, s * 0.18),
				c + Vector2(-s * 0.14, s * 0.16),
				c + Vector2(-s * 0.20, -s * 0.02),
			])
			if filled:
				draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.25))
			pts.append(pts[0])
			draw_polyline(pts, col, lw, true)

		"shop":
			_round_rect_stroke(Rect2(c + Vector2(-s * 0.30, -s * 0.12), Vector2(s * 0.60, s * 0.46)), s * 0.06, lw, col)
			_poly_aa([c + Vector2(-s * 0.36, -s * 0.12), c + Vector2(-s * 0.22, -s * 0.34), c + Vector2(s * 0.22, -s * 0.34), c + Vector2(s * 0.36, -s * 0.12)], lw, col)

		"hanko":
			var sb := StyleBoxFlat.new()
			sb.bg_color = col
			sb.set_corner_radius_all(int(s * 0.18))
			sb.anti_aliasing = true
			draw_style_box(sb, Rect2(c + Vector2(-s * 0.38, -s * 0.38), Vector2(s * 0.76, s * 0.76)))
			draw_line(c + Vector2(-s * 0.16, 0), c + Vector2(s * 0.16, 0), Color("#FFFDFA"), maxf(2.0, lw * 0.75), true)

		"skull", "boss":
			var pts := PackedVector2Array([
				c + Vector2(-s * 0.32, s * 0.22),
				c + Vector2(-s * 0.36, -s * 0.18),
				c + Vector2(-s * 0.14, -s * 0.02),
				c + Vector2(0, -s * 0.32),
				c + Vector2(s * 0.14, -s * 0.02),
				c + Vector2(s * 0.36, -s * 0.18),
				c + Vector2(s * 0.32, s * 0.22),
			])
			if filled:
				draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.22))
			pts.append(pts[0])
			draw_polyline(pts, col, lw, true)
			_line_aa(c + Vector2(-s * 0.28, s * 0.32), c + Vector2(s * 0.28, s * 0.32), lw, col)

		"event", "question":
			draw_arc(c, s * 0.34, 0, TAU, 28, col, lw, true)
			draw_arc(c + Vector2(0, -s * 0.08), s * 0.10, -PI * 0.9, PI * 0.28, 16, col, lw, true)
			draw_circle(c + Vector2(0, s * 0.17), lw * 0.55, col)

		"map", "compass":
			draw_arc(c, s * 0.34, 0, TAU, 28, col, lw, true)
			var pts := PackedVector2Array([
				c + Vector2(0, -s * 0.20),
				c + Vector2(s * 0.10, 0),
				c + Vector2(0, s * 0.20),
				c + Vector2(-s * 0.10, 0),
			])
			if filled:
				draw_colored_polygon(pts, col)
			else:
				pts.append(pts[0])
				draw_polyline(pts, col, lw, true)

		_:
			draw_arc(c, s * 0.28, 0, TAU, 24, col, lw, true)


func _draw_star(center: Vector2, outer_r: float, inner_r: float, lw: float, is_fill: bool, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * PI / 5.0
		var r := outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	if is_fill:
		draw_colored_polygon(pts, col)
		var cl := pts.duplicate()
		cl.append(pts[0])
		draw_polyline(cl, col, maxf(1.2, lw * 0.45), true)
	else:
		var cl := pts.duplicate()
		cl.append(pts[0])
		draw_polyline(cl, col, lw, true)


func _line_aa(a: Vector2, b: Vector2, lw: float, col: Color) -> void:
	draw_line(a, b, col, lw, true)
	draw_circle(a, lw * 0.44, col)
	draw_circle(b, lw * 0.44, col)


func _poly_aa(pts: Array, lw: float, col: Color) -> void:
	draw_polyline(PackedVector2Array(pts), col, lw, true)
	for pt in pts:
		draw_circle(pt, lw * 0.44, col)


func _round_rect_stroke(r: Rect2, rad: float, lw: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = col
	sb.set_border_width_all(maxi(1, int(round(lw))))
	sb.set_corner_radius_all(maxi(1, int(round(rad))))
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	draw_style_box(sb, r)
