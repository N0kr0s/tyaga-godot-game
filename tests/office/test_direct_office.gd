extends SceneTree
func _initialize():run.call_deferred()
func run():
	root.get_node("PlayerData").token="must-not-connect"
	var scene=load("res://tests/office/office_fixture.gd").create()
	root.add_child(scene)
	await create_timer(0.5).timeout
	var controller=scene.get_node("Interactions")
	assert(get_meta("office_training",false) and not controller.online)
	assert(not scene.has_node("UI/HRPreview"))
	var event=InputEventKey.new()
	event.physical_keycode=KEY_BRACKETRIGHT;event.pressed=true
	root.push_input(event,true)
	await create_timer(1.5).timeout
	assert(controller.current_event_id=="hr_new_year_points_v1")
	assert(controller.state.completed_shifts==0)
	scene.queue_free();await process_frame
	root.get_node("AudioManager").stop_music()
	print("DIRECT OFFICE F6 PASS: existing token ignored, training enabled, HR preview opened")
	quit()
