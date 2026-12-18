extends SceneTree
func _initialize():call_deferred("run")
func run():
	var url:=OS.get_environment("TYAGA_TEST_API")
	if url.is_empty():print("OFFICE ONLINE SKIPPED (TYAGA_TEST_API)");quit();return
	root.get_node("PlayerData").token="stage-test"
	set_meta("office_training",false)
	var game=load("res://tests/office/office_fixture.gd").create()
	game.get_node("Interactions/API").base_url=url
	root.add_child(game)
	var controller=game.get_node("Interactions")
	while not controller.available:await process_frame
	game.get_node("Composition").part=1
	await create_timer(1.5).timeout
	await controller.interact(controller.npcs.coffee_clerk)
	assert(not controller.dialogue_id.is_empty())
	await controller.advance()
	assert("coconut_raf" in controller.state.accepted)
	await controller.interact(controller.npcs.coffee_clerk)
	assert(int(controller.state.money)==0)
	assert("coconut_raf" in controller.state.completed)
	await controller.advance()
	await controller.refresh()
	assert(int(controller.state.money)==0)
	game.queue_free();await process_frame
	print("OFFICE ONLINE PASS");quit()
