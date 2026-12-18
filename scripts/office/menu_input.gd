extends Node
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	if not event.is_action_pressed("shift_pause") and event.physical_keycode!=KEY_ESCAPE:return
	var office=get_parent()
	if office.tutorial_blocked():
		get_viewport().set_input_as_handled()
		return
	if office.get_node("UI/Profile").visible:return
	if office.get_node("UI/ConfirmReset").visible:return
	if office.get_node("UI/Achievements").visible:
		office.get_node("UI/Achievements").hide()
	else:office.set_menu(not office.get_node("UI/Menu").visible)
	get_viewport().set_input_as_handled()
