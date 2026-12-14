extends Node2D

@export_range(0, 20) var maximum_amplitude := 6.0
@export var frequency_range := Vector2(2.0, 12.0)
var intensity := 0.0
var phase := 0.0

func _ready() -> void:
	visibility_changed.connect(_refresh_processing)
	set_process(false)

func set_patience(value: float, serving: bool) -> void:
	intensity = smoothstep(0.0, 1.0, clampf(1.0 - value / 0.5, 0.0, 1.0)) if serving else 0.0
	_refresh_processing()

func _refresh_processing() -> void:
	var active := intensity > 0 and is_visible_in_tree()
	set_process(active)
	if not active:
		position = Vector2.ZERO
		phase = 0.0

func _process(delta: float) -> void:
	phase = fmod(phase + delta * TAU * lerpf(frequency_range.x, frequency_range.y, intensity), TAU * 10.0)
	position = Vector2(sin(phase), sin(phase * 1.7) * 0.45) * maximum_amplitude * intensity
