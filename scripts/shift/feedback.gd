extends Node2D

@export var lift_pixels := 22.0
@export var lifetime := 1.15
@export var opacity := 0.55
@export var shake_amplitude := 0.2
@export var shake_frequency := 6.0
var elapsed := 0.0

func _ready() -> void:
	hide()
	set_process(false)

func notify(rate_delta: float, police: bool) -> void:
	$Reputation.text = "+ реп" if rate_delta > 0 else "− реп"
	$Reputation.visible = not is_zero_approx(rate_delta)
	$Police.visible = police
	elapsed = 0
	position.y = 185
	show()
	set_process(true)

func _process(delta: float) -> void:
	elapsed += delta
	var t := clampf(elapsed / lifetime, 0, 1)
	position.y = 185 - lift_pixels * sin(t * PI * 0.5)
	$Reputation.position.x = sin(elapsed * shake_frequency) * shake_amplitude
	$Police.position.x = sin(elapsed * shake_frequency + 1) * shake_amplitude
	modulate.a = opacity * smoothstep(0, 0.12, t) * (1 - smoothstep(0.45, 1, t))
	if t >= 1:
		hide()
		set_process(false)
