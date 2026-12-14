extends Node

signal preview(direction: Vector2, progress: float)
signal cancelled
signal committed(action: StringName)

enum Context { NONE, COUNTER, DESK }
@export_range(0.06, 0.3) var threshold_fraction := 0.14
@export var dead_zone := 14.0
@export var axis_ratio := 1.25
var context := Context.NONE
var pointer_id := -100
var pointer_source := ""
var start := Vector2.ZERO
var last := Vector2.ZERO
var axis := Vector2.ZERO
var horizontal_locked := false
var item: Control
var desk: Control
var counter_rect := Rect2(0, 70, 1280, 650)

func set_context(value: Context) -> void:
	if context == value:return
	cancel()
	context = value

func _input(event: InputEvent) -> void:
	if pointer_source.is_empty():
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouse:
			get_viewport().set_input_as_handled()
		return
	if _matches(event):
		if event is InputEventScreenDrag or event is InputEventMouseMotion:
			_move(event.position)
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch or event is InputEventMouseButton:
			if not event.pressed:
				_release(event.position, event.is_canceled())
				get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if context == Context.NONE or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var action: StringName
		if event.is_action_pressed("shift_sell"):
			action = &"sell"
		elif event.is_action_pressed("shift_refuse"):
			action = &"refuse"
		elif event.is_action_pressed("shift_document"):
			action = &"document"
		if context == Context.COUNTER and not action.is_empty():
			cancel()
			committed.emit(action)
			get_viewport().set_input_as_handled()
		elif context == Context.DESK and desk != null:
			desk.handle_key(event)
	elif event is InputEventMouseButton and event.pressed:
		if context == Context.DESK and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT]:
			var hit: Control = desk.item_at(event.position)
			if hit != null:
				hit.set_zoom(not hit.zoomed if event.button_index == MOUSE_BUTTON_RIGHT else event.button_index == MOUSE_BUTTON_WHEEL_UP)
				get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_begin("mouse", 0, event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_begin("touch", event.index, event.position)

func _begin(source: String, id: int, point: Vector2) -> void:
	if not pointer_source.is_empty():
		return
	if context == Context.COUNTER and not counter_rect.has_point(point):
		return
	if context == Context.DESK:
		item = desk.item_at(point)
		if item == null or item.get("busy") == true:
			return
		item.begin_drag(point)
	pointer_source = source
	pointer_id = id
	start = point
	last = point
	axis = Vector2.ZERO
	horizontal_locked = false
	get_viewport().set_input_as_handled()

func _matches(event: InputEvent) -> bool:
	if pointer_source == "touch":
		return (event is InputEventScreenTouch or event is InputEventScreenDrag) and event.index == pointer_id
	return (event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)) and pointer_source == "mouse"

func _move(point: Vector2) -> void:
	last = point
	if context == Context.DESK:
		item.drag_to(point)
		return
	var delta := point - start
	# Horizontal intent may reverse during the same captured gesture.
	# Keep vertical requests locked so a sideways correction cannot sell.
	if horizontal_locked:
		axis = Vector2(signf(delta.x), 0)
	elif axis == Vector2.ZERO and delta.length() >= dead_zone:
		if absf(delta.x) > absf(delta.y) * axis_ratio:
			axis = Vector2(signf(delta.x), 0)
			horizontal_locked = true
		elif delta.y > absf(delta.x) * axis_ratio:
			axis = Vector2.DOWN
	var threshold := get_viewport().get_visible_rect().size.y * threshold_fraction
	preview.emit(axis, clampf(delta.dot(axis) / maxf(threshold, 1), 0, 1.25))

func _release(point: Vector2, was_cancelled: bool) -> void:
	var old_item := item
	var old_context := context
	var old_start := start
	var old_axis := axis
	_clear_capture()
	if old_context == Context.DESK:
		if old_item != null:
			old_item.end_drag(was_cancelled, point)
		return
	var threshold := get_viewport().get_visible_rect().size.y * threshold_fraction
	if not was_cancelled and (point - old_start).dot(old_axis) >= threshold:
		committed.emit(&"document" if old_axis == Vector2.DOWN else (&"sell" if old_axis.x > 0 else &"refuse"))
	else:
		cancelled.emit()

func cancel() -> void:
	if item != null:
		item.end_drag(true, last)
	_clear_capture()
	cancelled.emit()

func _clear_capture() -> void:
	horizontal_locked = false
	pointer_source = ""
	pointer_id = -100
	item = null
	axis = Vector2.ZERO
