extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.get_node("PlayerData").token="fake"
	var game=load("res://tests/shift/shift_fixture.gd").create()
	game.pause_when_unfocused=false
	game.get_node("GameAPI").set_script(load("res://tests/shift/fake_game_api.gd"))
	game.get_node("GameAPI").persist_cache=false
	root.add_child(game)
	await process_frame
	await game._begin_from_start()
	assert(game.finish_pending,"Lost completion response must remain pending")
	assert(game.get_node("GameAPI").attempts==1,"First completion request")
	await game._poll()
	assert(not game.finish_pending and not game.online_started,"Completion retries without replaying gameplay")
	assert(game.get_node("GameAPI").attempts==2,"Retry sent to completion endpoint")
	assert(game.get_node("UI/Shell/Results").visible,"Confirmed results displayed")
	game.queue_free();await process_frame
	print("ONLINE RECOVERY PASS");quit()
