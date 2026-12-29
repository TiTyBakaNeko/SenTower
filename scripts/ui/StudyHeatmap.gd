class_name StudyHeatmap
extends Control

## Lightweight single-node canvas heatmap for 28-day and 90-day learning logs.
## Zero ShaderMaterial, zero _process idle loop; redraws only when data changes.

const LEVEL_COLORS: Array[Color] = [
	Color("#EFE9DD"), # 0: empty warm sand
	Color("#D2E5E2"), # 1: 1-4 items
	Color("#9AC2BC"), # 2: 5-14 items
	Color("#5D8B86"), # 3: 15-29 items (ThemeFactory.SAGE)
	Color("#355F5B"), # 4: 30+ items
]
const TODAY_RING_COLOR: Color = Color("#D9625B") # ThemeFactory.CORAL

var _cells: Array[Dictionary] = []
var _window_days: int = 28
var _cols: int = 7
var _rows: int = 4
var _gap: float = 10.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_data(cells: Array[Dictionary], window_days: int = 28) -> void:
	_cells = cells
	_window_days = window_days
	if window_days <= 28:
		_cols = 7
		_rows = maxi(1, int(ceil(float(cells.size()) / 7.0)))
		_gap = 10.0
		custom_minimum_size = Vector2(0, 212)
	else:
		_cols = 18
		_rows = maxi(1, int(ceil(float(cells.size()) / 18.0)))
		_gap = 6.0
		custom_minimum_size = Vector2(0, 212)
	queue_redraw()


func get_cell_count() -> int:
	return _cells.size()


func get_window_days() -> int:
	return _window_days


static func get_level_color(level: int) -> Color:
	return LEVEL_COLORS[clampi(level, 0, LEVEL_COLORS.size() - 1)]


func _draw() -> void:
	if _cells.is_empty() or size.x <= 10.0 or size.y <= 10.0:
		return
	var cw: float = (size.x - _gap * float(_cols - 1)) / float(_cols)
	var ch: float = (size.y - _gap * float(_rows - 1)) / float(_rows)
	var cell_sz: float = maxf(6.0, minf(cw, ch))
	if _window_days <= 28:
		# Stretch slightly wide on 28-day view so 4x7 cards fill width cleanly.
		var w28: float = maxf(18.0, cw)
		var h28: float = maxf(18.0, ch)
		var rad28: float = minf(12.0, minf(w28, h28) * 0.24)
		for i in range(_cells.size()):
			var col: int = i % _cols
			var row: int = i / _cols
			var rect := Rect2(float(col) * (w28 + _gap), float(row) * (h28 + _gap), w28, h28)
			var cell: Dictionary = _cells[i]
			var lv: int = clampi(int(cell.get("level", 0)), 0, 4)
			var sb := StyleBoxFlat.new()
			sb.bg_color = LEVEL_COLORS[lv]
			sb.set_corner_radius_all(int(rad28))
			if bool(cell.get("is_today", false)):
				sb.border_color = TODAY_RING_COLOR
				sb.set_border_width_all(3)
			draw_style_box(sb, rect)
		return

	# 90-day compact rounded square grid centered horizontally.
	var grid_w: float = cell_sz * float(_cols) + _gap * float(_cols - 1)
	var grid_h: float = cell_sz * float(_rows) + _gap * float(_rows - 1)
	var ox: float = maxf(0.0, (size.x - grid_w) * 0.5)
	var oy: float = maxf(0.0, (size.y - grid_h) * 0.5)
	var rad: int = maxi(4, int(round(cell_sz * 0.24)))
	var sb_pool: Array[StyleBoxFlat] = []
	for li in range(5):
		var s := StyleBoxFlat.new()
		s.bg_color = LEVEL_COLORS[li]
		s.set_corner_radius_all(rad)
		sb_pool.append(s)
	for i in range(_cells.size()):
		var col: int = i % _cols
		var row: int = i / _cols
		var rect := Rect2(ox + float(col) * (cell_sz + _gap), oy + float(row) * (cell_sz + _gap), cell_sz, cell_sz)
		var cell: Dictionary = _cells[i]
		var lv: int = clampi(int(cell.get("level", 0)), 0, 4)
		if bool(cell.get("is_today", false)):
			var st := sb_pool[lv].duplicate() as StyleBoxFlat
			st.border_color = TODAY_RING_COLOR
			st.set_border_width_all(3)
			draw_style_box(st, rect)
		else:
			draw_style_box(sb_pool[lv], rect)
