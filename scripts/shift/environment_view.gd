@tool
extends Node2D

@export_range(0, 1) var preview_progress := 0.0:
	set(value):
		preview_progress = value
		if is_node_ready():
			apply_progress(value)
@export var ambient_curve: Gradient
@export_range(0, 2) var lamp_energy := 0.55
@export_range(0, 2) var window_energy := 0.4
@export var second_light_enabled := true
@export_range(0, 1) var lights_start := 0.65
@export_range(0, 1) var lights_full := 0.95

func _ready() -> void:
	apply_progress(preview_progress)

func apply_progress(value: float) -> void:
	if ambient_curve != null:
		$Ambient.color = ambient_curve.sample(clampf(value, 0, 1))
	var night := smoothstep(lights_start, maxf(lights_full, lights_start + 0.001), value)
	$Lamp.energy = lamp_energy * night
	$Window.energy = window_energy * night
	$Window.enabled = second_light_enabled and night > 0.0
	$Lamp.enabled = night > 0.0
	$LampGlow.modulate.a = 0.65 * night
