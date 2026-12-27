class_name PlayerController
extends CharacterBody2D

## Crisp 4-direction 3-frame pixel character controller with virtual joystick, keyboard & tap-to-walk.

@export var move_speed: float = 215.0

var sprite: Sprite2D = null
var external_dir: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var has_target: bool = false
var locked: bool = false

var _facing: int = 0 # 0=down, 1=up, 2=left, 3=right
var _anim_t: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	y_sort_enabled = false

	# Body collision circle at feet so hero smoothly slides around walls & buildings
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10.0
	col.shape = shape
	col.position = Vector2(0, 6)
	add_child(col)

	sprite = Sprite2D.new()
	sprite.texture = ThemeFactory.get_chars_tex()
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, 32, 32)
	sprite.offset = Vector2(0, -10)
	sprite.scale = Vector2(1.45, 1.45)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func set_move_target(world_pos: Vector2) -> void:
	target_pos = world_pos
	has_target = true


func clear_target() -> void:
	has_target = false


func _physics_process(delta: float) -> void:
	if locked:
		velocity = Vector2.ZERO
		_update_anim(false, delta)
		return

	var input_vec: Vector2 = Vector2.ZERO
	if external_dir.length() > 0.12:
		input_vec = external_dir.normalized() * minf(1.0, external_dir.length())
		has_target = false
	else:
		var kb: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if kb.length() > 0.1:
			input_vec = kb
			has_target = false
		elif has_target:
			var diff: Vector2 = target_pos - global_position
			if diff.length() < 12.0:
				has_target = false
			else:
				input_vec = diff.normalized()

	velocity = input_vec * move_speed
	move_and_slide()

	if has_target and get_slide_collision_count() > 0:
		# Avoid rubbing indefinitely against a wall during tap-to-walk
		var moved: float = velocity.length()
		if moved < 20.0:
			has_target = false

	if input_vec.length() > 0.08:
		if absf(input_vec.x) > absf(input_vec.y):
			_facing = 3 if input_vec.x > 0.0 else 2
		else:
			_facing = 0 if input_vec.y > 0.0 else 1
		_update_anim(true, delta)
	else:
		_update_anim(false, delta)


func _update_anim(moving: bool, delta: float) -> void:
	if sprite == null:
		return
	var frame: int = 0
	if moving:
		_anim_t += delta * 9.0
		var seq: Array[int] = [1, 0, 2, 0]
		frame = seq[int(_anim_t) % seq.size()]
	else:
		_anim_t = 0.0
	sprite.region_rect = Rect2(frame * 32, _facing * 32, 32, 32)
