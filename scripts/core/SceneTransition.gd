extends CanvasLayer

## V9.0 温润象牙水彩纸淡入淡出过场

var _curtain: ColorRect = null
var _busy: bool = false
var _fps_pill: PanelContainer = null
var _fps_label: Label = null
var _fps_acc: float = 0.0
var _renderer_short: String = "GL3"


func _ready() -> void:
	layer = 100
	_curtain = ColorRect.new()
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.color = Color("#F6F2EA")
	_curtain.modulate.a = 0.0
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)

	_renderer_short = _detect_renderer_short()
	_build_fps_overlay()
	var sm := get_node_or_null("/root/SaveManager")
	var initial_on: bool = (sm != null and sm.has_method("is_show_fps") and bool(sm.call("is_show_fps")))
	set_fps_overlay_enabled(initial_on)


func _detect_renderer_short() -> String:
	var m: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")).to_lower()
	if OS.has_feature("mobile"):
		var mm: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", "")).to_lower()
		if mm != "":
			m = mm
	if m == "gl_compatibility":
		return "GL3"
	if m == "mobile" or m == "forward_plus":
		return "VK"
	return "GL3"


func _build_fps_overlay() -> void:
	_fps_pill = PanelContainer.new()
	_fps_pill.name = "_FpsDiagnosticPill"
	_fps_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_safe: float = float(MobileShell.get_safe_insets()["top"])
	_fps_pill.position = Vector2(22, 10 + top_safe)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.992, 0.980, 0.78)
	sb.border_color = Color(0.886, 0.855, 0.796, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	_fps_pill.add_theme_stylebox_override("panel", sb)

	_fps_label = Label.new()
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.text = "-- FPS · " + _renderer_short
	_fps_label.add_theme_font_override("font", ThemeFactory.get_font(true))
	_fps_label.add_theme_font_size_override("font_size", 18)
	_fps_label.add_theme_color_override("font_color", ThemeFactory.INK_SECONDARY)
	_fps_pill.add_child(_fps_label)
	_fps_pill.visible = false
	add_child(_fps_pill)


func set_fps_overlay_enabled(enabled: bool) -> void:
	if _fps_pill != null:
		_fps_pill.visible = enabled
		if enabled:
			var top_safe: float = float(MobileShell.get_safe_insets()["top"])
			_fps_pill.position = Vector2(22, 10 + top_safe)
			_fps_acc = 0.5
			_update_fps_text()
	set_process(enabled)


func is_fps_overlay_enabled() -> bool:
	return _fps_pill != null and _fps_pill.visible


func _process(delta: float) -> void:
	_fps_acc += delta
	if _fps_acc >= 0.5:
		_fps_acc = 0.0
		_update_fps_text()


func _update_fps_text() -> void:
	if _fps_label != null:
		_fps_label.text = "%d FPS · %s" % [int(Engine.get_frames_per_second()), _renderer_short]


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
