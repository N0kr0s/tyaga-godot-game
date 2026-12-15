extends Control

signal examined
signal return_requested
signal sound_requested(event: StringName)

@export var can_return_to_customer := false
@export var drag_bounds := Rect2(465, 62, 800, 598)
@export var return_zone := Rect2(0, 100, 435, 580)
@export var focus_position := Vector2(510, -390)
@export var focus_scale := Vector2.ONE * 1.35
var home_position := Vector2.ZERO
var home_scale := Vector2.ONE
var dragging := false
var moved := false
var zoomed := false
var pointer_start := Vector2.ZERO
var pose_start := Vector2.ZERO
var pose_tween: Tween
var last_slide_time := 0
var input_enabled := true

func suspend_input() -> void:
	input_enabled=false
	dragging=false
	if pose_tween != null:pose_tween.kill()

func _ready() -> void:
	home_position = position
	home_scale = scale

func reset_pose() -> void:
	input_enabled=true
	if pose_tween != null:
		pose_tween.kill()
	position = home_position
	scale = home_scale
	zoomed = false
	dragging = false
	moved = false

func cancel_interaction() -> void:
	reset_pose()

func visual_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size)

func contains_point(viewport_point: Vector2) -> bool:
	return visual_rect().has_point(get_global_transform_with_canvas().affine_inverse() * viewport_point)

func begin_drag(viewport_point: Vector2) -> void:
	if not input_enabled:return
	if pose_tween != null:
		pose_tween.kill()
	dragging = true
	moved = false
	pointer_start = _desk_point(viewport_point)
	pose_start = position
	move_to_front()
	sound_requested.emit(&"paper_pickup" if can_return_to_customer else &"phone")

func drag_to(viewport_point: Vector2) -> void:
	if not dragging:
		return
	var delta := _desk_point(viewport_point) - pointer_start
	if delta.length() >= 12.0:
		moved = true
	if not moved:
		return
	position = pose_start + delta
	if zoomed:
		position.x = clampf(position.x, 460 - size.x * scale.x * 0.4, 800)
		position.y = clampf(position.y, 70 - size.y * scale.y + 220, 260)
	else:
		_clamp_to_desk()
	if Time.get_ticks_msec() - last_slide_time > 250:
		last_slide_time = Time.get_ticks_msec()
		sound_requested.emit(&"paper_slide" if can_return_to_customer else &"phone")

func end_drag(cancelled: bool = false, viewport_point := Vector2.ZERO) -> void:
	if not dragging:
		return
	dragging = false
	if cancelled:
		position = pose_start
		return
	if moved:
		if can_return_to_customer and not zoomed and return_zone.has_point(_desk_point(viewport_point)):
			return_requested.emit()
		return
	_tap(get_global_transform_with_canvas().affine_inverse() * viewport_point)

func _tap(_local_point: Vector2) -> void:
	set_zoom(not zoomed)

func set_zoom(value: bool) -> void:
	if not input_enabled:return
	if pose_tween != null:
		pose_tween.kill()
	zoomed = value
	pose_tween = create_tween().set_parallel(true)
	pose_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pose_tween.tween_property(self, "position", focus_position if value else home_position, 0.2)
	pose_tween.tween_property(self, "scale", focus_scale if value else home_scale, 0.2)
	if value:
		examined.emit()

func _desk_point(viewport_point: Vector2) -> Vector2:
	return get_parent_control().get_global_transform_with_canvas().affine_inverse() * viewport_point

func _clamp_to_desk() -> void:
	var visible_area := visual_rect()
	var left := 12.0 if can_return_to_customer else drag_bounds.position.x
	var minimum := Vector2(left, drag_bounds.position.y) - visible_area.position * scale
	var maximum := drag_bounds.end - visible_area.end * scale
	position = position.clamp(minimum, maximum.max(minimum))
