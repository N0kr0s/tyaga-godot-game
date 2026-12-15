extends Control
func _ready() -> void:
	$Center/Return.pressed.connect(func():get_tree().change_scene_to_file("res://scenes/auth.tscn"))
