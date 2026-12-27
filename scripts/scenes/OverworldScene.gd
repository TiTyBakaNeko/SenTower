extends Node2D

## OverworldScene: Playable multi-layer TileMapLayer Japanese pixel diorama (00 Starter Island & 01 Asatsuyu Town).
## Crisp Y-sorted houses, sakura trees, torii, shrine, animated water, NPCs, floating bubbles,
## one-handed lower-screen virtual joystick + interact button + tap-to-walk.

const TILE_SIZE: int = 32
const MAP_W: int = 20
const MAP_H: int = 16

var _overworld_id: String = "starter_island"
var _ground_layer: TileMapLayer = null
var _water_layer: TileMapLayer = null
var _decor_layer: TileMapLayer = null
var _ysort_root: Node2D = null
var _player: PlayerController = null
var _camera: Camera2D = null
var _tile_set: TileSet = null

var _interactables: Array[Dictionary] = []
var _water_cells: Array[Vector2i] = []
var _npc_sprites: Array[Dictionary] = []
var _water_timer: float = 0.0
var _water_frame: int = 0
var _idle_timer: float = 0.0
var _last_npc_frame: int = -1
var _nearest: Dictionary = {}

# UI controls
var _ui_layer: CanvasLayer = null
var _joy_base: Control = null
var _joy_knob: TextureRect = null
var _joy_active: bool = false
var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_radius: float = 78.0
var _interact_btn: Button = null
var _hint_bubble: PanelContainer = null
var _hint_label: Label = null
var _dlg_panel: Control = null
var _dlg_portrait: TextureRect = null
var _dlg_name: Label = null
var _dlg_text: Label = null
var _dlg_action_btn: Button = null
var _dlg_stage: Dictionary = {}
var _notebook_instance: Control = null
var _switch_btn: Button = null
var _hud_title: Label = null


func _ready() -> void:
	_overworld_id = SaveManager.current_overworld
	if _overworld_id != "starter_island" and _overworld_id != "asatsuyu_town":
		_overworld_id = "starter_island"

	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tile_set = _create_runtime_tileset()

	# Warm sunlit sky/water void outside map border
	var bg_canvas := CanvasLayer.new()
	bg_canvas.layer = -10
	var bg_rect := ColorRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.color = Color("#52A5D6")
	bg_canvas.add_child(bg_rect)
	add_child(bg_canvas)

	_ground_layer = TileMapLayer.new()
	_ground_layer.tile_set = _tile_set
	_ground_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_ground_layer)

	_water_layer = TileMapLayer.new()
	_water_layer.tile_set = _tile_set
	_water_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_water_layer)

	_decor_layer = TileMapLayer.new()
	_decor_layer.tile_set = _tile_set
	_decor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_decor_layer)

	_ysort_root = Node2D.new()
	_ysort_root.y_sort_enabled = true
	add_child(_ysort_root)

	_player = PlayerController.new()
	_ysort_root.add_child(_player)

	_camera = Camera2D.new()
	_camera.zoom = Vector2(1.88, 1.88)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 7.0
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = MAP_W * TILE_SIZE
	_camera.limit_bottom = MAP_H * TILE_SIZE
	_player.add_child(_camera)
	_camera.make_current()

	# Falling sakura petals in world space
	var petals := PixelWidgets.make_sakura_particles(20, MAP_W * TILE_SIZE, MAP_H * TILE_SIZE)
	petals.position = Vector2(MAP_W * TILE_SIZE * 0.5, 0)
	add_child(petals)

	_build_ui()
	_load_map(_overworld_id)


func _create_runtime_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 1)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://assets/art/bg_kyoto_sanctum.png") as Texture2D
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_source(atlas, 0)

	# Create all used 8x6 tiles
	for row in range(6):
		for col in range(8):
			atlas.create_tile(Vector2i(col, row))
			var td: TileData = atlas.get_tile_data(Vector2i(col, row), 0)
			# Solid collision on deep water frames, stone embankments, cliffs, hedges & fences
			var is_solid: bool = (row == 1 and col in [0, 1, 2, 7]) or (row == 4 and col in [0, 1, 2, 3]) or (row == 5 and col == 0)
			if is_solid:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)
				]))
	return ts


func _clear_map() -> void:
	_ground_layer.clear()
	_water_layer.clear()
	_decor_layer.clear()
	_water_cells.clear()
	_interactables.clear()
	_npc_sprites.clear()
	for child in _ysort_root.get_children():
		if child != _player:
			child.queue_free()


func _load_map(map_id: String) -> void:
	_clear_map()
	_overworld_id = map_id
	SaveManager.current_overworld = map_id

	var is_island: bool = (map_id == "starter_island")
	if _hud_title != null:
		_hud_title.text = "00 启程岛" if is_island else "01 朝露镇"
	if _switch_btn != null:
		_switch_btn.text = "朝露镇 →" if is_island else "→ 启程岛"

	var rng := RandomNumberGenerator.new()
	rng.seed = 1001 if is_island else 2002

	# 1) Ground & Water layout (plus outer ocean tiles for seamless edge-to-edge water!)
	if is_island:
		for wy in range(-6, MAP_H + 6):
			for wx in range(-4, MAP_W + 4):
				if wx < 0 or wx >= MAP_W or wy < 0 or wy >= MAP_H:
					_water_layer.set_cell(Vector2i(wx, wy), 0, Vector2i(0, 1))
					_water_cells.append(Vector2i(wx, wy))
	for y in range(MAP_H):
		for x in range(MAP_W):
			if is_island:
				# Bright island surrounded by sparkling coastal water
				var border_w: bool = (x <= 1 or x >= MAP_W - 2 or y <= 0 or y >= MAP_H - 1)
				if border_w:
					_water_layer.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))
					_water_cells.append(Vector2i(x, y))
				elif y == MAP_H - 2 and x > 1 and x < MAP_W - 2:
					_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(7, 0)) # Sand beach
				elif (x == 2 or x == MAP_W - 3) and y >= 1 and y <= MAP_H - 2:
					_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(7, 0))
				else:
					var gv: int = rng.randi_range(0, 3)
					_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(gv, 0))
			else:
				# Asatsuyu Town with horizontal canal river at y=9 and wooden arched bridges
				if y == 9 and not (x in [5, 6, 13, 14]):
					_water_layer.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))
					_water_cells.append(Vector2i(x, y))
				elif y == 9 and x in [5, 6, 13, 14]:
					var bcol: int = 0 if x in [5, 13] else 2
					_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(bcol, 2))
				elif y == 8 and x not in [5, 6, 13, 14]:
					_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(3, 1)) # embankment top
				else:
					var gv: int = rng.randi_range(0, 3)
					_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(gv, 0))

	# 2) Cobblestone paths, shrine terrace & sakura carpets
	if is_island:
		for x in range(4, 16):
			_ground_layer.set_cell(Vector2i(x, 8), 0, Vector2i(4 + (x % 2), 0))
		for y in range(4, 13):
			_ground_layer.set_cell(Vector2i(9, y), 0, Vector2i(4 + (y % 2), 0))
			_ground_layer.set_cell(Vector2i(10, y), 0, Vector2i(4 + (y % 2), 0))
		for x in range(7, 13):
			for y in range(2, 5):
				_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(4, 2)) # shrine floor
		# Stone stairs
		_ground_layer.set_cell(Vector2i(9, 5), 0, Vector2i(3, 2))
		_ground_layer.set_cell(Vector2i(10, 5), 0, Vector2i(3, 2))
		# Sakura petal clusters
		for pt in [Vector2i(5, 6), Vector2i(14, 6), Vector2i(6, 11), Vector2i(13, 11)]:
			_ground_layer.set_cell(pt, 0, Vector2i(6, 2))
	else:
		for x in range(1, MAP_W - 1):
			_ground_layer.set_cell(Vector2i(x, 6), 0, Vector2i(4 + (x % 2), 0))
			_ground_layer.set_cell(Vector2i(x, 11), 0, Vector2i(4 + (x % 2), 0))
		for y in range(3, 14):
			_ground_layer.set_cell(Vector2i(5, y), 0, Vector2i(4, 0))
			_ground_layer.set_cell(Vector2i(6, y), 0, Vector2i(5, 0))
			_ground_layer.set_cell(Vector2i(13, y), 0, Vector2i(4, 0))
			_ground_layer.set_cell(Vector2i(14, y), 0, Vector2i(5, 0))
		# Plaza stone floor
		for x in range(8, 12):
			for y in range(5, 8):
				_ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(4, 2))
		for pt in [Vector2i(3, 4), Vector2i(16, 4), Vector2i(3, 12), Vector2i(16, 12)]:
			_ground_layer.set_cell(pt, 0, Vector2i(6, 2))

	# 3) Decorative props on decor layer (stone lanterns, signposts, flower pots, crates)
	var lanterns: Array[Vector2i] = []
	var pots: Array[Vector2i] = []
	if is_island:
		lanterns = [Vector2i(8, 6), Vector2i(11, 6), Vector2i(8, 11), Vector2i(11, 11)]
		pots = [Vector2i(6, 8), Vector2i(13, 8)]
	else:
		lanterns = [Vector2i(4, 5), Vector2i(7, 5), Vector2i(12, 5), Vector2i(15, 5), Vector2i(4, 10), Vector2i(15, 10)]
		pots = [Vector2i(8, 12), Vector2i(11, 12)]
	for lp in lanterns:
		_decor_layer.set_cell(lp, 0, Vector2i(0, 3))
	for fp in pots:
		_decor_layer.set_cell(fp, 0, Vector2i(6, 3))
	_decor_layer.set_cell(Vector2i(8, 10) if is_island else Vector2i(10, 10), 0, Vector2i(1, 3)) # signpost

	# Lily pads in water
	if not is_island:
		for x in [2, 9, 17]:
			_decor_layer.set_cell(Vector2i(x, 9), 0, Vector2i(4, 4))

	# 4) Y-sorted multi-tile Japanese architecture & lush trees
	if is_island:
		_add_prop("shrine", Vector2(10 * TILE_SIZE, 3.3 * TILE_SIZE), Vector2(88, 34))
		_add_prop("torii", Vector2(10 * TILE_SIZE, 6.8 * TILE_SIZE), Vector2(0, 0), false)
		_add_prop("sakura_big", Vector2(4.6 * TILE_SIZE, 5.2 * TILE_SIZE))
		_add_prop("sakura_big", Vector2(15.2 * TILE_SIZE, 5.2 * TILE_SIZE))
		_add_prop("sakura_small", Vector2(4.4 * TILE_SIZE, 11.4 * TILE_SIZE))
		_add_prop("pine", Vector2(15.6 * TILE_SIZE, 11.5 * TILE_SIZE))
		_add_prop("bamboo", Vector2(6.5 * TILE_SIZE, 3.8 * TILE_SIZE))
		_add_prop("bamboo", Vector2(13.6 * TILE_SIZE, 3.8 * TILE_SIZE))
		_add_prop("chaya", Vector2(5.6 * TILE_SIZE, 9.6 * TILE_SIZE), Vector2(64, 34))
		_add_prop("forge", Vector2(14.3 * TILE_SIZE, 9.6 * TILE_SIZE), Vector2(64, 34))

		# Player spawn (centered on stone path)
		_player.position = Vector2(9.5 * TILE_SIZE, 10.6 * TILE_SIZE)

		# NPCs + Stage Stele landmarks with clean horizontal/vertical separation
		_add_npc("miko", "假名巧女", Vector2(7.6 * TILE_SIZE, 7.6 * TILE_SIZE),
			"欢迎来到启程岛！先从五十音清浊音与高低音调开始吧。点击下面的开始就能进入盲听音调共振关。",
			DataManager.find_stage("st-0-1"))
		_add_npc("smith", "锻造大叔", Vector2(14.0 * TILE_SIZE, 12.6 * TILE_SIZE),
			"哈哈哈！浅浊点、半浊点和小拗音就像铁匠敲出的火花一样干脆，来试一试吧！",
			DataManager.find_stage("st-0-3"))
		_add_npc("scholar", "京都学者", Vector2(12.5 * TILE_SIZE, 7.6 * TILE_SIZE),
			"雨（あめ）与糖（あめ），只差一个音高跌落，意思便截然不同哦。来听辨试试！",
			DataManager.find_stage("st-0-5"))
		_add_stage_stele(Vector2(10.0 * TILE_SIZE, 4.9 * TILE_SIZE), DataManager.find_stage("st-0-6"), true)
		_add_stage_stele(Vector2(6.2 * TILE_SIZE, 11.8 * TILE_SIZE), DataManager.find_stage("st-0-2"), false)
		_add_stage_stele(Vector2(12.2 * TILE_SIZE, 11.8 * TILE_SIZE), DataManager.find_stage("st-0-4"), false)
	else:
		_add_prop("machiya", Vector2(3.0 * TILE_SIZE, 4.8 * TILE_SIZE), Vector2(64, 32))
		_add_prop("chaya", Vector2(8.2 * TILE_SIZE, 4.6 * TILE_SIZE), Vector2(64, 32))
		_add_prop("bookstore", Vector2(12.2 * TILE_SIZE, 4.6 * TILE_SIZE), Vector2(64, 32))
		_add_prop("forge", Vector2(16.6 * TILE_SIZE, 4.8 * TILE_SIZE), Vector2(64, 32))
		_add_prop("torii", Vector2(10.0 * TILE_SIZE, 12.6 * TILE_SIZE), Vector2(0, 0), false)
		_add_prop("sakura_big", Vector2(1.8 * TILE_SIZE, 7.2 * TILE_SIZE))
		_add_prop("sakura_big", Vector2(18.2 * TILE_SIZE, 7.2 * TILE_SIZE))
		_add_prop("pine", Vector2(2.6 * TILE_SIZE, 13.0 * TILE_SIZE))
		_add_prop("sakura_small", Vector2(17.4 * TILE_SIZE, 12.8 * TILE_SIZE))
		_add_prop("bamboo", Vector2(10.2 * TILE_SIZE, 2.2 * TILE_SIZE))
		_add_prop("machiya", Vector2(6.5 * TILE_SIZE, 14.0 * TILE_SIZE), Vector2(64, 32))
		_add_prop("machiya", Vector2(13.6 * TILE_SIZE, 14.0 * TILE_SIZE), Vector2(64, 32))

		_player.position = Vector2(10.0 * TILE_SIZE, 7.5 * TILE_SIZE)

		_add_npc("tea_lady", "茶屋老板娘", Vector2(7.6 * TILE_SIZE, 5.9 * TILE_SIZE),
			"いらっしゃいませ！来杯宇治抹茶吗？先帮我看看客人们的 N5 句型接续怎么说最自然吧！",
			DataManager.find_stage("st-1-4"))
		_add_npc("smith", "锻造大叔", Vector2(15.6 * TILE_SIZE, 6.4 * TILE_SIZE),
			"N5 最关键的就是动词。ます形、ない形与て形活用，行く的促音变化可别忘了！",
			DataManager.find_stage("st-1-3"))
		_add_npc("scholar", "京都学者", Vector2(11.6 * TILE_SIZE, 5.9 * TILE_SIZE),
			"墨林书社还收着 N3–N1 的长难句斩切试炼哦，先来通关朝露镇初级试点吧！",
			DataManager.find_stage("st-1-6"))
		_add_stage_stele(Vector2(5.6 * TILE_SIZE, 11.4 * TILE_SIZE), DataManager.find_stage("st-1-1"), false)
		_add_stage_stele(Vector2(14.0 * TILE_SIZE, 11.4 * TILE_SIZE), DataManager.find_stage("st-1-2"), false)
		_add_stage_stele(Vector2(10.0 * TILE_SIZE, 11.2 * TILE_SIZE), DataManager.find_stage("st-1-5"), false)

	_camera.reset_smoothing()


func _add_prop(kind: String, pos: Vector2, col_size: Vector2 = Vector2.ZERO, has_col: bool = true) -> void:
	var regions: Dictionary = {
		"machiya": Rect2(0, 0, 96, 96),
		"chaya": Rect2(96, 0, 96, 96),
		"bookstore": Rect2(192, 0, 96, 96),
		"forge": Rect2(288, 0, 96, 96),
		"torii": Rect2(384, 0, 96, 96),
		"shrine": Rect2(0, 104, 128, 112),
		"sakura_big": Rect2(136, 120, 64, 80),
		"pine": Rect2(208, 120, 64, 80),
		"sakura_small": Rect2(280, 136, 48, 64),
		"bamboo": Rect2(336, 136, 48, 64),
	}
	var reg: Rect2 = regions.get(kind, Rect2(0, 0, 96, 96))
	var root := Node2D.new()
	root.position = pos
	_ysort_root.add_child(root)

	var sp := Sprite2D.new()
	sp.texture = ThemeFactory.get_props_tex()
	sp.region_enabled = true
	sp.region_rect = reg
	sp.offset = Vector2(0, -reg.size.y * 0.42)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(sp)

	if has_col and col_size != Vector2.ZERO:
		var sb := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = col_size
		cs.shape = rs
		cs.position = Vector2(0, -10)
		sb.add_child(cs)
		root.add_child(sb)
	elif has_col and kind in ["sakura_big", "pine", "sakura_small"]:
		var sb := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 10.0
		cs.shape = circ
		cs.position = Vector2(0, -4)
		sb.add_child(cs)
		root.add_child(sb)


func _add_npc(npc_id: String, npc_name: String, pos: Vector2, line: String, stage: Dictionary) -> void:
	var row_map: Dictionary = {"miko": 4, "smith": 5, "tea_lady": 6, "scholar": 7}
	var row: int = int(row_map.get(npc_id, 4))
	var root := Node2D.new()
	root.position = pos
	_ysort_root.add_child(root)

	var sp := Sprite2D.new()
	sp.texture = ThemeFactory.get_chars_tex()
	sp.region_enabled = true
	sp.region_rect = Rect2(0, row * 32, 32, 32)
	sp.offset = Vector2(0, -10)
	sp.scale = Vector2(1.42, 1.42)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(sp)

	var tag_bg := PanelContainer.new()
	tag_bg.z_index = 20
	tag_bg.scale = Vector2(0.5, 0.5)
	var tag_sb := StyleBoxFlat.new()
	tag_sb.bg_color = Color(0.18, 0.12, 0.09, 0.90)
	tag_sb.border_color = Color(0.96, 0.89, 0.72, 0.92)
	tag_sb.set_border_width_all(2)
	tag_sb.set_corner_radius_all(12)
	tag_sb.content_margin_left = 14.0
	tag_sb.content_margin_right = 14.0
	tag_sb.content_margin_top = 4.0
	tag_sb.content_margin_bottom = 4.0
	tag_bg.add_theme_stylebox_override("panel", tag_sb)
	var tag := Label.new()
	tag.text = npc_name
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_override("font", ThemeFactory.get_font(true))
	tag.add_theme_font_size_override("font_size", 22)
	tag.add_theme_color_override("font_color", Color("#FCF8EE"))
	tag_bg.add_child(tag)
	root.add_child(tag_bg)
	var tsz: Vector2 = tag_bg.get_combined_minimum_size()
	tag_bg.position = Vector2(-tsz.x * 0.25, -52.0)

	_npc_sprites.append({"sprite": sp, "row": row})
	_interactables.append({
		"pos": pos, "kind": "npc", "npc_id": npc_id, "name": npc_name,
		"line": line, "stage": stage, "label": "对话 · " + npc_name
	})


func _add_stage_stele(pos: Vector2, stage: Dictionary, is_boss: bool) -> void:
	if stage.is_empty():
		return
	var root := Node2D.new()
	root.position = pos
	_ysort_root.add_child(root)

	var ring := Sprite2D.new()
	ring.texture = load("res://assets/art/bg_kyoto_sanctum.png") as Texture2D
	ring.region_enabled = true
	ring.region_rect = Rect2(5 * 32 + 1, 4 * 32 + 1, 30, 30)
	ring.position = Vector2(0, 6)
	ring.scale = Vector2(1.25, 1.25)
	ring.modulate = Color("#FFD56B") if is_boss else Color("#A9DEF5")
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ring)

	var sp := Sprite2D.new()
	sp.texture = load("res://assets/art/bg_kyoto_sanctum.png") as Texture2D
	sp.region_enabled = true
	var col: int = 4 if is_boss else 3
	sp.region_rect = Rect2(col * 32, 3 * 32, 32, 32)
	sp.offset = Vector2(0, -10)
	sp.scale = Vector2(1.25, 1.25)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(sp)

	var lbl_bg := PanelContainer.new()
	lbl_bg.z_index = 20
	lbl_bg.scale = Vector2(0.5, 0.5)
	var b_col: Color = Color("#8E2520") if is_boss else Color("#245573")
	var lbl_sb := StyleBoxFlat.new()
	lbl_sb.bg_color = Color(b_col.r, b_col.g, b_col.b, 0.92)
	lbl_sb.border_color = Color("#FFD76E") if is_boss else Color("#DDF2FA")
	lbl_sb.set_border_width_all(2)
	lbl_sb.set_corner_radius_all(12)
	lbl_sb.content_margin_left = 14.0
	lbl_sb.content_margin_right = 14.0
	lbl_sb.content_margin_top = 4.0
	lbl_sb.content_margin_bottom = 4.0
	lbl_bg.add_theme_stylebox_override("panel", lbl_sb)
	var lbl := Label.new()
	lbl.text = str(stage.get("title", "关卡"))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", ThemeFactory.get_font(true))
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color("#FFF8E1") if is_boss else Color("#FCF8EE"))
	lbl_bg.add_child(lbl)
	root.add_child(lbl_bg)
	var lsz: Vector2 = lbl_bg.get_combined_minimum_size()
	lbl_bg.position = Vector2(-lsz.x * 0.25, -48.0)

	_interactables.append({
		"pos": pos, "kind": "stele", "npc_id": "scholar", "name": str(stage.get("title", "试炼石碑")),
		"line": "石碑上刻着《%s》（%s），准备好接受挑战了吗？" % [str(stage.get("title", "")), str(stage.get("level", ""))],
		"stage": stage, "label": "挑战 · " + str(stage.get("title", ""))
	})


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(root)

	var hud := PixelWidgets.make_top_hud(
		root,
		"00 启程岛",
		func() -> void: SceneTransition.go_to("res://scenes/WorldMapScene.tscn"),
		func() -> void: _open_notebook(root)
	)
	_hud_title = hud["title"] as Label

	# Integrate map switcher cleanly inside the top HUD bar (no floating orphan pill!)
	var hud_bar: PanelContainer = hud["bar"] as PanelContainer
	var hud_hbox: HBoxContainer = hud_bar.get_child(0) as HBoxContainer
	_switch_btn = Button.new()
	_switch_btn.text = "朝露镇 →"
	_switch_btn.custom_minimum_size = Vector2(158, 66)
	ThemeFactory.style_button(_switch_btn, "primary", 23, true)
	_switch_btn.pressed.connect(func() -> void:
		SynthAudio.play_ok()
		_load_map("asatsuyu_town" if _overworld_id == "starter_island" else "starter_island")
	)
	hud_hbox.add_child(_switch_btn)
	hud_hbox.move_child(_switch_btn, 2)

	# Floating interaction hint bubble above lower controls
	_hint_bubble = PanelContainer.new()
	_hint_bubble.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_bubble.offset_left = -310
	_hint_bubble.offset_right = 310
	_hint_bubble.offset_top = -475
	_hint_bubble.offset_bottom = -402
	_hint_bubble.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 22, 12))
	_hint_bubble.visible = false
	root.add_child(_hint_bubble)
	_hint_label = ThemeFactory.make_label("", 26, ThemeFactory.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_bubble.add_child(_hint_label)

	# Lower-left Virtual Joystick (one-handed thumb friendly)
	_joy_base = Control.new()
	_joy_base.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 54
	_joy_base.offset_top = -340
	_joy_base.offset_right = 274
	_joy_base.offset_bottom = -120
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_joy_base)

	var base_tex := TextureRect.new()
	base_tex.texture = ThemeFactory.get_joystick_tex(false)
	base_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(base_tex)

	_joy_knob = TextureRect.new()
	_joy_knob.texture = ThemeFactory.get_joystick_tex(true)
	_joy_knob.size = Vector2(96, 96)
	_joy_knob.position = Vector2(62, 62)
	_joy_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)

	# Lower-right large Interact / Challenge Button
	_interact_btn = Button.new()
	_interact_btn.text = "交互"
	_interact_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_btn.offset_left = -280
	_interact_btn.offset_right = -54
	_interact_btn.offset_top = -310
	_interact_btn.offset_bottom = -140
	ThemeFactory.style_button(_interact_btn, "primary", 38, false)
	_interact_btn.pressed.connect(func() -> void:
		_trigger_nearest()
	)
	root.add_child(_interact_btn)

	var hint_bg := PanelContainer.new()
	hint_bg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_bg.offset_left = -380
	hint_bg.offset_right = 380
	hint_bg.offset_top = -78
	hint_bg.offset_bottom = -20
	hint_bg.add_theme_stylebox_override("panel", ThemeFactory.make_flat_badge(Color(0.18, 0.12, 0.09, 0.78), Color(0.96, 0.89, 0.72, 0.65), 18, 22, 6))
	root.add_child(hint_bg)
	var hint_ctrl := ThemeFactory.make_label("左下摇杆 / 点地行走 / WASD · Space 交互", 26, Color("#FCF8EE"), true, HORIZONTAL_ALIGNMENT_CENTER)
	hint_bg.add_child(hint_ctrl)

	# Dialogue popup with pixel bust portrait (100% opaque Washi card)
	_dlg_panel = Control.new()
	_dlg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dlg_panel.visible = false
	root.add_child(_dlg_panel)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_left = 24
	card.offset_right = -24
	card.offset_top = -540
	card.offset_bottom = -80
	card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style("washi", 26, 24))
	_dlg_panel.add_child(card)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 18)
	card.add_child(dv)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 22)
	dv.add_child(top_h)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.custom_minimum_size = Vector2(168, 168)
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_h.add_child(_dlg_portrait)

	var text_v := VBoxContainer.new()
	text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_v.add_theme_constant_override("separation", 10)
	top_h.add_child(text_v)
	_dlg_name = ThemeFactory.make_label("", 32, ThemeFactory.VERMILION, true)
	_dlg_text = ThemeFactory.make_label("", 28, ThemeFactory.INK, false)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_v.add_child(_dlg_name)
	text_v.add_child(_dlg_text)

	var btn_h := HBoxContainer.new()
	btn_h.add_theme_constant_override("separation", 18)
	dv.add_child(btn_h)

	var close_b := Button.new()
	close_b.text = "再逛逛"
	close_b.custom_minimum_size = Vector2(220, 88)
	ThemeFactory.style_button(close_b, "secondary", 30, true)
	close_b.pressed.connect(func() -> void:
		SynthAudio.play_tap()
		_dlg_panel.visible = false
		_player.locked = false
	)
	btn_h.add_child(close_b)

	_dlg_action_btn = Button.new()
	_dlg_action_btn.text = "开始挑战！"
	_dlg_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_action_btn.custom_minimum_size = Vector2(0, 88)
	ThemeFactory.style_button(_dlg_action_btn, "primary", 32, false)
	_dlg_action_btn.pressed.connect(func() -> void:
		if not _dlg_stage.is_empty():
			SynthAudio.play_ok()
			SaveManager.launch_stage(_dlg_stage)
	)
	btn_h.add_child(_dlg_action_btn)


func _process(delta: float) -> void:
	# Animate shimmering water tiles
	_water_timer += delta
	if _water_timer >= 0.42:
		_water_timer = 0.0
		_water_frame = (_water_frame + 1) % 3
		for c in _water_cells:
			_water_layer.set_cell(c, 0, Vector2i(_water_frame, 1))

	# Animate NPC 2-frame idle breathing (only mutate region_rect on frame change)
	_idle_timer += delta
	var nframe: int = 0 if fmod(_idle_timer, 1.4) < 0.7 else 1
	if nframe != _last_npc_frame:
		_last_npc_frame = nframe
		for item in _npc_sprites:
			var sp: Sprite2D = item["sprite"]
			var row: int = int(item["row"])
			sp.region_rect = Rect2(nframe * 32, row * 32, 32, 32)

	# Nearest interactable prompt
	var best: Dictionary = {}
	var best_d: float = 96.0
	for it in _interactables:
		var d: float = _player.position.distance_to(it["pos"])
		if d < best_d:
			best_d = d
			best = it
	_nearest = best
	if _hint_bubble != null and not _dlg_panel.visible:
		if not _nearest.is_empty():
			_hint_bubble.visible = true
			_hint_label.text = str(_nearest["label"])
			_interact_btn.text = "对话" if str(_nearest["kind"]) == "npc" else "挑战"
		else:
			_hint_bubble.visible = false
			_interact_btn.text = "交互"


func _unhandled_input(event: InputEvent) -> void:
	if _dlg_panel.visible:
		if event.is_action_pressed("interact"):
			if not _dlg_stage.is_empty():
				SaveManager.launch_stage(_dlg_stage)
		return

	if event.is_action_pressed("interact"):
		_trigger_nearest()
		return

	# Virtual joystick touch & mouse drag in bottom-left zone
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		var center: Vector2 = _joy_base.get_global_rect().get_center()
		if te.pressed and te.position.distance_to(center) < 160.0 and not _joy_active:
			_joy_active = true
			_joy_touch_id = te.index
			_joy_origin = center
			_update_joystick(te.position)
		elif not te.pressed and te.index == _joy_touch_id:
			_reset_joystick()
		elif te.pressed and te.position.y < get_viewport().get_visible_rect().size.y - 380.0:
			# Tap-to-walk on upper playfield
			_player.set_move_target(get_global_mouse_position())
	elif event is InputEventScreenDrag and _joy_active:
		var dr := event as InputEventScreenDrag
		if dr.index == _joy_touch_id:
			_update_joystick(dr.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var center: Vector2 = _joy_base.get_global_rect().get_center()
			if mb.pressed and mb.position.distance_to(center) < 150.0:
				_joy_active = true
				_joy_origin = center
				_update_joystick(mb.position)
			elif not mb.pressed and _joy_active:
				_reset_joystick()
			elif mb.pressed and mb.position.y > 140.0 and mb.position.y < get_viewport().get_visible_rect().size.y - 380.0:
				_player.set_move_target(get_global_mouse_position())
	elif event is InputEventMouseMotion and _joy_active:
		_update_joystick((event as InputEventMouseMotion).position)


func _update_joystick(pos: Vector2) -> void:
	var diff: Vector2 = pos - _joy_origin
	var clamped: Vector2 = diff.limit_length(_joy_radius)
	_joy_knob.position = Vector2(62, 62) + clamped * 0.72
	_player.external_dir = clamped / _joy_radius


func _reset_joystick() -> void:
	_joy_active = false
	_joy_touch_id = -1
	_joy_knob.position = Vector2(62, 62)
	_player.external_dir = Vector2.ZERO


func _trigger_nearest() -> void:
	if _nearest.is_empty():
		return
	SynthAudio.play_tap()
	_reset_joystick()
	_player.locked = true
	_dlg_portrait.texture = ThemeFactory.get_portrait_tex(str(_nearest.get("npc_id", "miko")))
	_dlg_name.text = str(_nearest.get("name", ""))
	_dlg_text.text = str(_nearest.get("line", ""))
	_dlg_stage = _nearest.get("stage", {})
	_dlg_action_btn.text = "进入：%s" % str(_dlg_stage.get("title", "开始")) if not _dlg_stage.is_empty() else "确定"
	_dlg_panel.visible = true


func _open_notebook(parent: Control) -> void:
	if _notebook_instance != null and is_instance_valid(_notebook_instance):
		_notebook_instance.visible = true
		return
	var packed: PackedScene = load("res://scenes/NotebookModal.tscn") as PackedScene
	if packed != null:
		_notebook_instance = packed.instantiate() as Control
		parent.add_child(_notebook_instance)
