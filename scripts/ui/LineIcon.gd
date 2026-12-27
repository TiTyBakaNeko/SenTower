class_name LineIcon
extends Control

## V9.0 统一极细矢量线稿图标库（540x960 渲染下约 1.75px 抗锯齿线宽）
@export var icon_name: String = "home":
	set(v):
		icon_name = v
		queue_redraw()

@export var line_color: Color = Color("#64748B"):
	set(v):
		line_color = v
		queue_redraw()

@export var stroke_width: float = 0.0:
	set(v):
		stroke_width = v
		queue_redraw()

@export var filled: bool = false:
	set(v):
		filled = v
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
	return ic


func _ready() -> void:
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var s := minf(w, h)
	if s <= 1.0:
		return
	var c := Vector2(w * 0.5, h * 0.5)
	var lw := stroke_width if stroke_width > 0.1 else clampf(s * 0.075, 2.2, 3.8)
	var col := line_color

	match icon_name:
		"home", "campaign":
			# 极简三层日式宝塔线稿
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
			# 极简交叉双剑
			_line_aa(c + Vector2(-s * 0.32, s * 0.32), c + Vector2(s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(-s * 0.22, s * 0.06), c + Vector2(-s * 0.06, s * 0.22), lw, col)
			_line_aa(c + Vector2(s * 0.32, s * 0.32), c + Vector2(-s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(s * 0.22, s * 0.06), c + Vector2(s * 0.06, s * 0.22), lw, col)
			_line_aa(c + Vector2(s * 0.22, -s * 0.30), c + Vector2(s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(s * 0.30, -s * 0.22), c + Vector2(s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(-s * 0.22, -s * 0.30), c + Vector2(-s * 0.30, -s * 0.30), lw, col)
			_line_aa(c + Vector2(-s * 0.30, -s * 0.22), c + Vector2(-s * 0.30, -s * 0.30), lw, col)

		"gear", "bag":
			# 极简行囊/备战包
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
			# 极简纯粹珊瑚朱印（实心柔圆角小方章 + 极克制单细横/点）
			var sb := StyleBoxFlat.new()
			sb.bg_color = col
			sb.set_corner_radius_all(int(s * 0.18))
			sb.anti_aliasing = true
			draw_style_box(sb, Rect2(c + Vector2(-s * 0.38, -s * 0.38), Vector2(s * 0.76, s * 0.76)))
			draw_line(c + Vector2(-s * 0.16, 0), c + Vector2(s * 0.16, 0), Color("#FFFDFA"), maxf(2.0, lw * 0.75), true)

		"skull", "boss":
			# 极简皇冠/Boss 徽标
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
