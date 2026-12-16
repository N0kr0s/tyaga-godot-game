@tool
extends Node2D

signal motion_finished(kind: StringName)
signal footstep

@export var appearance: CharacterAppearance:
	set(value):
		appearance = value
		if is_node_ready():
			_apply_appearance()
@export_range(100, 1000) var body_height := 620.0:
	set(value):
		body_height = value
		if is_node_ready():
			_apply_appearance()
@export var gesture_pivot_height := 330.0
@export var max_swipe_offset := Vector2(48, 22)
@export_range(0, 12) var max_tilt_degrees := 8.0
@export var walk_bob := 6.0
@export_group("Уход в тень")
@export var departure_shadow_color := Color(0.18, 0.16, 0.22, 1.0)
@export_range(0, 400) var shadow_start_distance := 180.0
@export_range(1, 400) var shadow_outside_distance := 120.0
@export_group("Движение")
@export var travel_lean := 0.0:
	set(value):
		travel_lean = value
		if is_node_ready():
			$Gesture/Walk.rotation = deg_to_rad(value * signf(route_end.x - route_start.x))
@export var travel_progress := 0.0:
	set(value):
		travel_progress = value
		if is_node_ready():
			position = route_start.lerp(route_end, value)
			_apply_departure_shadow()
@export var gait_phase := 0.0:
	set(value):
		gait_phase = value
		if is_node_ready():
			$Gesture/Walk.position.y = -absf(sin(value * TAU * 2.0)) * walk_bob
@export var idle_phase := 0.0:
	set(value):
		idle_phase = value
		if is_node_ready() and appearance != null:
			var wave := sin(value * TAU)
			$Gesture/Walk/Idle.position.y = wave * appearance.idle_bob
			$Gesture/Walk/Idle.rotation = deg_to_rad(wave * appearance.idle_degrees)
			$Gesture/Walk/Idle.scale.y = 1.0 + wave * appearance.breath_amount

var route_start := Vector2.ZERO
var route_end := Vector2.ZERO
var motion_kind: StringName
var settle: Tween

func _ready() -> void:
	_apply_appearance()
	$Motion.animation_finished.connect(_motion_done)
	if not Engine.is_editor_hint():
		start_idle()

func _apply_appearance() -> void:
	if appearance == null or appearance.texture == null:
		return
	var sprite: Sprite2D = $Gesture/Walk/Idle/Impatience/Sprite
	sprite.texture = appearance.texture
	var dimensions := appearance.texture.get_size()
	var factor := body_height / (dimensions.y * appearance.visible_height_fraction)
	sprite.scale = Vector2.ONE * factor
	sprite.position = -dimensions * appearance.foot_uv * factor + Vector2(0, gesture_pivot_height)
	$Gesture.position.y = -gesture_pivot_height
	$Shadow.position.y = -4

func set_appearance(value: CharacterAppearance) -> void:
	appearance = value
	start_idle()

func start_idle() -> void:
	if appearance == null or Engine.is_editor_hint():
		return
	$Idle.speed_scale = 1.0 / appearance.idle_period * randf_range(0.92, 1.08)
	$Idle.play("idle")
	$Idle.seek(randf(), true)

func travel(from: Vector2, to: Vector2, seconds: float, kind: StringName, facing_left: bool) -> void:
	set_patience(1.0, false)
	reset_gesture(true)
	$Idle.pause()
	route_start = from
	route_end = to
	position = from
	motion_kind = kind
	$Gesture/Walk/Idle/Impatience/Sprite.flip_h = facing_left
	$Gesture/Walk/Idle/Impatience/Sprite.self_modulate = Color.WHITE
	$Motion.play("arrive" if kind == &"arrive" else "leave", -1, 1.0 / maxf(seconds, 0.01))
	$Motion.advance(0)

func _apply_departure_shadow() -> void:
	if motion_kind != &"leave":
		return
	var bounds: Rect2 = get_viewport_rect()
	if get_parent() is CanvasItem:
		bounds = get_parent().get_global_transform_with_canvas().affine_inverse() * bounds
	var edge_distance: float = position.x - bounds.position.x if route_end.x < route_start.x else bounds.end.x - position.x
	var amount := 1.0 - smoothstep(-shadow_outside_distance, shadow_start_distance, edge_distance)
	$Gesture/Walk/Idle/Impatience/Sprite.self_modulate = Color.WHITE.lerp(departure_shadow_color, amount)

func preview_swipe(direction: Vector2, progress: float) -> void:
	if settle != null:
		settle.kill()
	progress = 1.0 - pow(1.0 - clampf(progress / 1.25, 0.0, 1.0), 2.0)
	$Gesture.position = Vector2(direction.x * max_swipe_offset.x * progress, -gesture_pivot_height + maxf(direction.y, 0) * max_swipe_offset.y * progress)
	$Gesture.rotation = deg_to_rad(direction.x * max_tilt_degrees * progress)
	$Gesture.scale.y = 1.0 - maxf(direction.y, 0) * progress * 0.025

func reset_gesture(immediate: bool = false) -> void:
	if settle != null:
		settle.kill()
	if immediate:
		$Gesture.position = Vector2(0, -gesture_pivot_height)
		$Gesture.rotation = 0
		$Gesture.scale = Vector2.ONE
	else:
		settle = create_tween().set_parallel(true)
		settle.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		settle.tween_property($Gesture, "position", Vector2(0, -gesture_pivot_height), 0.28)
		settle.tween_property($Gesture, "rotation", 0.0, 0.28)
		settle.tween_property($Gesture, "scale", Vector2.ONE, 0.28)

func stop_motion() -> void:
	$Motion.stop()
	set_patience(1.0, false)
	$Gesture/Walk/Idle/Impatience/Sprite.self_modulate = Color.WHITE
	reset_gesture(true)
	$Gesture/Walk.position = Vector2.ZERO
	$Gesture/Walk.rotation = 0
	$Gesture/Walk.scale = Vector2.ONE

func set_patience(value: float, serving: bool) -> void:
	$Gesture/Walk/Idle/Impatience.set_patience(value, serving)

func step() -> void:
	footstep.emit()

func _motion_done(_animation: StringName) -> void:
	$Gesture/Walk.position = Vector2.ZERO
	$Gesture/Walk.rotation = 0
	$Gesture/Walk.scale = Vector2.ONE
	if motion_kind == &"arrive":
		start_idle()
	motion_finished.emit(motion_kind)
