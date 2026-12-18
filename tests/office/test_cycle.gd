extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.get_node("PlayerData").token="test-token-no-network"
	set_meta("office_training",true)
	# This test covers scene transitions; onboarding has its own full-sequence test.
	var progress=load("res://scripts/office/tutorial_progress.gd")
	var store=progress.new()
	progress.seen_in_session[store._session_key()]=true
	var office=load("res://tests/office/office_fixture.gd").create()
	root.add_child(office)
	current_scene=office
	await create_timer(0.5).timeout
	office.work()
	await create_timer(0.5).timeout
	assert(current_scene.scene_file_path=="res://scenes/shift/shift.tscn")
	assert(not current_scene.online and current_scene.force_training)
	assert(current_scene.session.mode!=CounterShiftSession.Mode.READY)
	await current_scene._return_to_office()
	await create_timer(0.5).timeout
	assert(current_scene.scene_file_path=="res://scenes/office/main.tscn")
	assert(not current_scene.get_node("Interactions").online)
	assert(current_scene.get_node("Interactions").state.money==350)
	current_scene.queue_free()
	await process_frame
	print("OFFICE CYCLE PASS")
	quit()
