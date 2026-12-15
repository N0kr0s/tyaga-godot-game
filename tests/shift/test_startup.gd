extends SceneTree
func _initialize():call_deferred("run")
func make_game(unavailable: bool):
	var game=load("res://scenes/shift/shift.tscn").instantiate()
	game.pause_when_unfocused=false
	game.progress_path=""
	var api=game.get_node("GameAPI")
	api.set_script(load("res://tests/shift/fake_startup_api.gd"))
	api.unavailable=unavailable
	api.persist_cache=false
	root.add_child(game)
	return game
func run():
	root.get_node("PlayerData").token="fixture"
	var game=make_game(false)
	assert(not game.get_node("Shop/DialogueLayer/Dialogue").visible,"No ghost speech before startup")
	await game._begin_from_start()
	game.get_node("OnlinePoll").stop()
	assert(game.online_started)
	assert(game.get_node("Shop/Customer").visible,"Resumed counter restores buyer sprite")
	assert(game.get_node("Shop/Customer").position==game.get_node("Shop/Stop").position)
	assert(game.get_node("Gestures").context==1,"Resumed buyer accepts input")
	assert(not game.get_node("UI/Shell/Start").visible)
	assert(not game.has_node("UI/Shell/Start/Begin") and not game.has_node("UI/Shell/Start/Training"))
	game.queue_free()
	await process_frame
	game=make_game(true)
	await game._begin_from_start()
	assert(not game.online and game.offline_fallback)
	assert(game.get_node("UI/Shell/Offline").visible)
	assert(not game.get_node("UI/Shell/Start").visible)
	assert(not game.get_node("Shop/DialogueLayer/Dialogue").visible,"Offline gap has no buyer speech")
	assert(game.get_node("GameAPI").begin_calls==0,"Unavailable server never receives offline rewards")
	game.queue_free()
	await process_frame
	set_meta("office_start_work",true)
	game=make_game(true)
	await process_frame
	assert(not game.get_node("UI/Shell/Start").visible,"Entering from office starts without a choice screen")
	game.queue_free()
	await process_frame
	print("SHIFT STARTUP PASS")
	quit()
