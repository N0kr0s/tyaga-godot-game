extends Control

func _ready() -> void:
	set_rating(0.8)

func set_rating(rate: float) -> void:
	var stars := clampf(rate, 0.0, 1.0) * 5.0
	for i in get_child_count():
		get_child(i).value = clampf(stars - i, 0.0, 1.0)
