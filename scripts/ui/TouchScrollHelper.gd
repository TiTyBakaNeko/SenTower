class_name TouchScrollHelper
extends Node

## Lightweight touch scroll + kinetic fling controller for ScrollContainer.
## - Sets scroll_deadzone = 18 and follow_focus = false.
## - Recursively sanitizes child mouse_filter (including dynamically added nodes via
##   child_entered_tree): cards/buttons/containers -> MOUSE_FILTER_PASS (preserving IGNORE),
##   pure display nodes (Label/RichTextLabel/TextureRect/ColorRect/LineIcon) -> MOUSE_FILTER_IGNORE.
## - Tracks screen touch/drag inside the scroll rect so dragging over nested buttons/cards
##   smoothly drives scroll_vertical without swallowing events, suppresses accidental button
##   presses after >18px drag, and sleeps with set_process(false) when idle.

const DEADZONE_PX: float = 18.0
const FLING_FRICTION: float = 6.5
const MIN_FLING_SPEED: float = 15.0
const MAX_FLING_SPEED: float = 4200.0
const STALE_DRAG_USEC: int = 120000
const MOUSE_SUPPRESS_MSEC: int = 120

var _scroll: ScrollContainer = null
var _active_finger: int = -1
var _start_pos: Vector2 = Vector2.ZERO
var _last_y: float = 0.0
var _last_time_usec: int = 0
var _last_drag_usec: int = 0
var _is_dragging: bool = false
var _scroll_pos_f: float = 0.0
var _velocity: float = 0.0
var _suppress_mouse_up_until_msec: int = 0


static func setup_touch_scroll(scroll: ScrollContainer) -> TouchScrollHelper:
	if scroll == null:
		return null
	scroll.scroll_deadzone = int(DEADZONE_PX)
	scroll.follow_focus = false

	var existing: TouchScrollHelper = scroll.get_node_or_null("_TouchScrollFling") as TouchScrollHelper
	if existing != null:
		sanitize_subtree(scroll, scroll)
		return existing

	var helper := TouchScrollHelper.new()
	helper.name = "_TouchScrollFling"
	helper._scroll = scroll
	scroll.add_child(helper)
	_watch_node(scroll, scroll)
	sanitize_subtree(scroll, scroll)
	return helper


static func is_display_only(node: Node) -> bool:
	return (node is Label) or (node is RichTextLabel) or (node is TextureRect) or (node is ColorRect) or (node is LineIcon)


static func is_pass_target(node: Node) -> bool:
	if node is BaseButton:
		return true
	if node is PanelContainer or node is MarginContainer or node is BoxContainer or node is GridContainer or node is CenterContainer or node is Panel:
		return true
	return false


static func sanitize_node(node: Node, root_scroll: ScrollContainer) -> void:
	if node == null or node == root_scroll:
		return
	if not (node is Control):
		return
	var ctrl := node as Control
	if is_display_only(ctrl):
		ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	elif is_pass_target(ctrl):
		# Preserve explicit IGNORE so non-interactive overlays never start intercepting input.
		if ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS


static func sanitize_subtree(node: Node, root_scroll: ScrollContainer = null) -> int:
	if node == null:
		return 0
	var count: int = 0
	if node != root_scroll and node is Control:
		sanitize_node(node, root_scroll)
		count += 1
	# Stop descending into nested ScrollContainers; they install their own helper.
	if node != root_scroll and node is ScrollContainer:
		return count
	for child in node.get_children():
		if child is TouchScrollHelper:
			continue
		if root_scroll != null:
			_watch_node(child, root_scroll)
		count += sanitize_subtree(child, root_scroll)
	return count


static func _watch_node(node: Node, root_scroll: ScrollContainer) -> void:
	if node == null or root_scroll == null or node is TouchScrollHelper:
		return
	if node != root_scroll and node is ScrollContainer:
		return
	if node.has_meta("_ts_watch"):
		return
	node.set_meta("_ts_watch", true)
	var w_scroll: WeakRef = weakref(root_scroll)
	node.child_entered_tree.connect(func(child: Node) -> void:
		var s: ScrollContainer = w_scroll.get_ref() as ScrollContainer
		if s == null or child == null or child is TouchScrollHelper:
			return
		_watch_node(child, s)
		sanitize_subtree(child, s)
		# Deferred pass catches style/filter changes performed right after add_child().
		var w_child: WeakRef = weakref(child)
		Callable(TouchScrollHelper, "_deferred_sanitize").call_deferred(w_scroll, w_child)
	)


static func _deferred_sanitize(w_scroll: WeakRef, w_child: WeakRef) -> void:
	var s: ScrollContainer = w_scroll.get_ref() as ScrollContainer
	var c: Node = w_child.get_ref() as Node
	if s != null and c != null and is_instance_valid(c):
		sanitize_subtree(c, s)


func _ready() -> void:
	if _scroll == null and get_parent() is ScrollContainer:
		_scroll = get_parent() as ScrollContainer
	set_process(false)


func _exit_tree() -> void:
	_active_finger = -1
	_is_dragging = false
	_velocity = 0.0
	set_process(false)


func _input(event: InputEvent) -> void:
	if _scroll == null or not is_instance_valid(_scroll):
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and Time.get_ticks_msec() <= _suppress_mouse_up_until_msec:
			_suppress_mouse_up_until_msec = 0
			_cancel_pressed_buttons(_scroll)
			var vp_m := get_viewport()
			if vp_m != null:
				vp_m.set_input_as_handled()
		return
	if (event is InputEventScreenTouch) or (event is InputEventScreenDrag):
		handle_touch_event(event)


func _process(delta: float) -> void:
	step_fling(delta)


func get_velocity() -> float:
	return _velocity


func is_dragging() -> bool:
	return _is_dragging


func is_fling_active() -> bool:
	return is_processing() and absf(_velocity) >= MIN_FLING_SPEED


func stop_fling() -> void:
	_velocity = 0.0
	set_process(false)


func _get_max_scroll() -> int:
	if _scroll == null or not is_instance_valid(_scroll):
		return 0
	var vb: VScrollBar = _scroll.get_v_scroll_bar()
	if vb == null:
		return 0
	return maxi(0, int(ceil(vb.max_value - vb.page)))


func _effective_z(node: Node) -> int:
	var z: int = 0
	var cur: Node = node
	while cur != null:
		if cur is CanvasItem:
			var ci := cur as CanvasItem
			z += ci.z_index
			if not ci.z_as_relative:
				break
		cur = cur.get_parent()
	return z


func _is_ancestor(maybe_anc: Node, target: Node) -> bool:
	var cur: Node = target
	while cur != null:
		if cur == maybe_anc:
			return true
		cur = cur.get_parent()
	return false


func _has_nested_scrollable_at(node: Node, pos: Vector2) -> bool:
	for ch in node.get_children():
		if ch is ScrollContainer:
			var sc := ch as ScrollContainer
			if sc.is_visible_in_tree() and sc.get_global_rect().has_point(pos):
				var vb: VScrollBar = sc.get_v_scroll_bar()
				if vb != null and (vb.max_value - vb.page) > 0.5:
					return true
		elif ch is Control and (ch as Control).is_visible_in_tree():
			if _has_nested_scrollable_at(ch, pos):
				return true
	return false


func _is_blocked_by_overlay(pos: Vector2) -> bool:
	if _scroll == null or not _scroll.is_inside_tree():
		return true
	if not _scroll.is_visible_in_tree():
		return true
	if not _scroll.get_global_rect().has_point(pos):
		return true

	# Respect clipped ancestor containers (e.g. scroll_wrap).
	var anc: Node = _scroll.get_parent()
	while anc != null:
		if anc is Control:
			var ac := anc as Control
			if ac.clip_contents and not ac.get_global_rect().has_point(pos):
				return true
		anc = anc.get_parent()

	# Prefer inner scrollable containers when nested.
	if _has_nested_scrollable_at(_scroll, pos):
		return true

	# Block interaction when a higher-layer modal overlay covers this scroll area.
	var tree := _scroll.get_tree()
	if tree != null and tree.current_scene != null:
		var my_z: int = _effective_z(_scroll)
		for modal_name in ["_GlobalSettingsModal", "_DailyQuestsModal", "_HotUpdateModal", "_UnitPreviewModal", "_FlashcardModal", "_DailyGoalsModal", "Lesson", "MistakeDetail"]:
			var m: Node = tree.current_scene.find_child(modal_name, true, false)
			if m is Control and (m as Control).is_visible_in_tree() and not _is_ancestor(m, _scroll):
				if _effective_z(m) >= my_z:
					return true
		var cur_sc := tree.current_scene
		for child in cur_sc.get_children():
			if child is Control and (child as Control).visible and child != _scroll and not _is_ancestor(child, _scroll):
				var cn := child.name
				if (cn == "NotebookModal" or str(child.get_script().resource_path if child.get_script() != null else "").ends_with("NotebookModal.gd")) and _effective_z(child) >= my_z:
					return true
		for var_name in ["_overlay_root", "_skip_modal_root"]:
			var ov_v = cur_sc.get(var_name)
			if ov_v is Control and (ov_v as Control).visible and not _is_ancestor(ov_v as Node, _scroll):
				if _effective_z(ov_v as Node) >= my_z:
					return true
	return false


func _cancel_pressed_buttons(node: Node) -> void:
	if node == null:
		return
	if node is BaseButton:
		var bb := node as BaseButton
		if bb.has_focus():
			bb.release_focus()
		if bb.button_pressed and not bb.toggle_mode:
			bb.set_pressed_no_signal(false)
		if bb.scale != Vector2.ONE:
			bb.scale = Vector2.ONE
	for ch in node.get_children():
		if ch is TouchScrollHelper:
			continue
		_cancel_pressed_buttons(ch)


func handle_touch_event(event: InputEvent, timestamp_usec: int = -1, skip_bounds_check: bool = false) -> bool:
	if _scroll == null or not is_instance_valid(_scroll):
		return false
	var now_usec: int = timestamp_usec if timestamp_usec >= 0 else Time.get_ticks_usec()

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _active_finger != -1:
				return false
			if not skip_bounds_check and _is_blocked_by_overlay(st.position):
				return false
			stop_fling()
			_active_finger = st.index
			_start_pos = st.position
			_last_y = st.position.y
			_last_time_usec = now_usec
			_last_drag_usec = now_usec
			_is_dragging = false
			_velocity = 0.0
			_scroll_pos_f = float(_scroll.scroll_vertical)
			return false
		else:
			if st.index != _active_finger:
				return false
			var was_dragging: bool = _is_dragging
			var since_drag: int = now_usec - _last_drag_usec
			_active_finger = -1
			_is_dragging = false
			if was_dragging:
				_suppress_mouse_up_until_msec = Time.get_ticks_msec() + MOUSE_SUPPRESS_MSEC
				_cancel_pressed_buttons(_scroll)
				if since_drag > STALE_DRAG_USEC:
					_velocity = 0.0
				if absf(_velocity) >= MIN_FLING_SPEED and _get_max_scroll() > 0:
					set_process(true)
				else:
					stop_fling()
				var vp_u := get_viewport()
				if vp_u != null:
					vp_u.set_input_as_handled()
				return true
			return false

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index != _active_finger:
			return false
		if not _is_dragging:
			var dx_total: float = absf(sd.position.x - _start_pos.x)
			var dy_total: float = absf(sd.position.y - _start_pos.y)
			if dx_total >= DEADZONE_PX and dx_total > dy_total * 1.35:
				_active_finger = -1
				return false
			if dy_total < DEADZONE_PX:
				return false
			_is_dragging = true
			_last_y = sd.position.y
			_last_time_usec = now_usec
			_last_drag_usec = now_usec
			_scroll_pos_f = float(_scroll.scroll_vertical)
			_cancel_pressed_buttons(_scroll)
			var vp_s := get_viewport()
			if vp_s != null:
				vp_s.set_input_as_handled()
			return true

		var max_scroll: int = _get_max_scroll()
		var dy: float = _last_y - sd.position.y
		var dt_sec: float = clampf(float(now_usec - _last_time_usec) / 1000000.0, 0.004, 0.1)
		_last_y = sd.position.y
		_last_time_usec = now_usec
		_last_drag_usec = now_usec
		if max_scroll > 0:
			_scroll_pos_f = clampf(_scroll_pos_f + dy, 0.0, float(max_scroll))
			_scroll.scroll_vertical = int(round(_scroll_pos_f))
			var inst_v: float = clampf(dy / dt_sec, -MAX_FLING_SPEED, MAX_FLING_SPEED)
			_velocity = lerpf(_velocity, inst_v, 0.55)
		else:
			_velocity = 0.0
		var vp_d := get_viewport()
		if vp_d != null:
			vp_d.set_input_as_handled()
		return true

	return false


func step_fling(delta: float) -> void:
	if _scroll == null or not is_instance_valid(_scroll):
		stop_fling()
		return
	var max_scroll: int = _get_max_scroll()
	if max_scroll <= 0 or absf(_velocity) < MIN_FLING_SPEED:
		stop_fling()
		return
	var dt: float = clampf(delta, 0.0, 0.05)
	_scroll_pos_f += _velocity * dt
	if _scroll_pos_f <= 0.0:
		_scroll_pos_f = 0.0
		_scroll.scroll_vertical = 0
		stop_fling()
		return
	if _scroll_pos_f >= float(max_scroll):
		_scroll_pos_f = float(max_scroll)
		_scroll.scroll_vertical = max_scroll
		stop_fling()
		return
	_scroll.scroll_vertical = int(round(_scroll_pos_f))
	_velocity *= exp(-FLING_FRICTION * dt)
	if absf(_velocity) < MIN_FLING_SPEED:
		stop_fling()
