extends Node

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("shift_pause") and not event.echo:
		get_parent().set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
