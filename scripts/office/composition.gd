@tool
extends Control
## Owns the office panorama and its authored 1280 × 720 composition.
@export_enum("1 — Вход", "2 — Сотрудники", "3 — Выход на работу") var part: int = 0:
	set(value):
		part = clampi(value, 0, 2)
		if is_node_ready():
			apply_part()

@export_range(0.0, 1.0, 0.01) var appearance_seconds := 0.28
@export_range(0.0, 2.0, 0.01) var slide_seconds := 0.6
@export_range(0.0, 1.0, 0.01) var disappearance_seconds := 0.22
@export_range(0.0, 5.0, 0.1) var camera_blur_strength := 4.2
@export_range(0.01, 0.4, 0.01) var blur_appearance_seconds := 0.1
var transitioning := false
var appearance_tween: Tween
var displayed_part := -1

signal part_changed(index: int)
signal layout_changed
var camera_x := 0.0

func _ready() -> void:
	get_parent().resized.connect(fit_to_parent)
	fit_to_parent()
	apply_part()

func fit_to_parent() -> void:
	var available: Vector2 = get_parent().size
	var factor := minf(available.x / 1280.0, available.y / 720.0)
	size = Vector2(maxf(1280, available.x / maxf(factor, 0.001)), 720)
	scale = Vector2.ONE * factor
	position = (available - size * factor) / 2.0
	if transitioning:
		appearance_tween.kill()
		transitioning = false
		_set_blur(0)
		_show_part()
	_set_panorama_x(part * 1920.0)
	layout_changed.emit()

func _set_panorama_x(value: float) -> void:
	camera_x = value
	var width := minf(size.x * 1.5, 5760)
	var left := clampf(value - (width - 1920) * 0.5, 0, 5760 - width)
	for layer in [$TextureRect, $TextureRect2]:
		layer.texture.region = Rect2(left, 0, width, 1080)
	for i in 3:
		var group: Control = get_node(["Control", "Control2", "Control3"][i])
		group.set_anchors_preset(Control.PRESET_TOP_LEFT)
		group.size = Vector2(1280, 720)
		group.position.x = (i * 1920.0 - left) / 1.5

func _set_blur(amount: float) -> void:
	$CameraBlur.visible = camera_blur_strength > 0.0 and amount > 0.001
	$CameraBlur.material.set_shader_parameter("blur_lod", camera_blur_strength * amount)

func _departure_frame(progress: float, previous: Control) -> void:
	previous.modulate.a = 1.0 - smoothstep(0.0, 1.0, progress)
	_set_blur(smoothstep(0.0, minf(blur_appearance_seconds, disappearance_seconds), progress * disappearance_seconds))

func _slide_frame(progress: float, from_x: float, to_x: float) -> void:
	_set_panorama_x(lerpf(from_x, to_x, smoothstep(0.0, 1.0, progress)))
	var ramp := 1.0 if disappearance_seconds > 0.0 else smoothstep(0.0, 0.18, progress)
	_set_blur(ramp * (1.0 - smoothstep(0.75, 1.0, progress)))

func _show_part() -> void:
	for i in 3:
		var group: Control = get_node(["Control", "Control2", "Control3"][i])
		group.visible = i == part
		group.modulate.a = 1.0

func _reveal() -> void:
	$CameraBlur.hide()
	_show_part()
	var active: Control = get_node(["Control", "Control2", "Control3"][part])
	if appearance_seconds > 0.0:
		active.modulate.a = 0.0

func _hide_characters() -> void:
	for name in ["Control", "Control2", "Control3"]:
		get_node(name).hide()

func apply_part() -> void:
	var changed := displayed_part != part
	if not changed:
		return
	if appearance_tween != null:
		appearance_tween.kill()
	$CameraBlur.hide()
	var previous_part := displayed_part
	var initial := displayed_part < 0
	displayed_part = part
	if Engine.is_editor_hint():
		_set_panorama_x(part * 1920.0)
		_show_part()
		part_changed.emit(part)
		return
	transitioning = true
	appearance_tween = create_tween()
	if not initial and disappearance_seconds > 0.0:
		var previous: Control = get_node(["Control", "Control2", "Control3"][previous_part])
		appearance_tween.tween_method(_departure_frame.bind(previous), 0.0, 1.0, disappearance_seconds)
	appearance_tween.tween_callback(_hide_characters)
	if not initial and slide_seconds > 0.0:
		var current_x: float = camera_x
		appearance_tween.tween_method(_slide_frame.bind(current_x, part * 1920.0), 0.0, 1.0, slide_seconds)
	else:
		_set_panorama_x(part * 1920.0)
	# Reveal is queued after camera motion, never in parallel with it.
	appearance_tween.tween_callback(_reveal)
	if appearance_seconds > 0.0:
		var active: Control = get_node(["Control", "Control2", "Control3"][part])
		appearance_tween.tween_property(active, "modulate:a", 1.0, appearance_seconds).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	appearance_tween.finished.connect(func(): transitioning = false)
	part_changed.emit(part)
