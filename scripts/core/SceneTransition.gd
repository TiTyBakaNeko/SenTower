extends CanvasLayer

## V9.0 温润象牙水彩纸淡入淡出过场

var _curtain: ColorRect = null
var _busy: bool = false


func _ready() -> void:
	layer = 100
	_curtain = ColorRect.new()
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.color = Color("#F6F2EA")
	_curtain.modulate.a = 0.0
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)


func go_to(scene_path: String) -> void:
	if _busy:
		return
	_busy = true
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_curtain, "modulate:a", 1.0, 0.14)
	await tw.finished
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_curtain, "modulate:a", 0.0, 0.18)
	await tw2.finished
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
