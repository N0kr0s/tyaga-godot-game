extends SceneTree
func _initialize():run.call_deferred()
func press(controller):
	var event=InputEventKey.new()
	event.physical_keycode=KEY_BRACKETRIGHT;event.pressed=true
	root.push_input(event,true)
func run():
	root.get_node("PlayerData").token=""
	set_meta("office_training",true)
	var scene=load("res://tests/office/office_fixture.gd").create()
	root.add_child(scene)
	await create_timer(0.5).timeout
	var controller=scene.get_node("Interactions")
	for repetition in 2:
		if repetition==0:
			press(controller)
		else:
			var event=InputEventKey.new();event.pressed=true;event.unicode=1098
			root.push_input(event,true)
		await create_timer(1.3).timeout
		assert(controller.debug_hr_unlocked)
		assert(controller.state.completed_shifts==0)
		await controller.interact(controller.npcs.hr)
		assert(controller.current_event_id=="hr_new_year_points_v1")
		while not controller.lines.is_empty():await controller.advance()
		assert(not controller.debug_hr_unlocked)
		assert(controller.state.money==350 and controller.state.completed_shifts==0)
	controller.online=true
	press(controller)
	assert(not controller.debug_hr_unlocked)
	controller.online=false;set_meta("office_training",false)
	press(controller)
	assert(not controller.debug_hr_unlocked)
	scene.queue_free();await process_frame
	root.get_node("AudioManager").stop_music()
	print("HR TRAINING PREVIEW PASS: repeat, no ranked shifts/rewards, online disabled")
	quit()
