extends SceneTree
var game
func _initialize():call_deferred("run")
func wait_idle():
	for i in 200:
		await process_frame
		if not game.get_node("GameAPI").busy:return
func run():
	if OS.get_environment("TYAGA_TEST_API").is_empty():
		print("ONLINE TEST SKIPPED: set TYAGA_TEST_API to isolated fixture server");quit();return
	root.get_node("PlayerData").token="stage-test"
	game=load("res://scenes/shift/shift.tscn").instantiate()
	game.pause_when_unfocused=false
	game.get_node("GameAPI").base_url=OS.get_environment("TYAGA_TEST_API")
	game.get_node("GameAPI").persist_cache=false
	root.add_child(game)
	await wait_idle()
	await game._begin_from_start()
	for i in 50:
		await create_timer(.2).timeout
		if game.session.mode==CounterShiftSession.Mode.COUNTER:break
	assert(game.session.mode==CounterShiftSession.Mode.COUNTER,"Counter from real API")
	game.get_node("OnlinePoll").stop()
	await wait_idle()
	var gestures=game.get_node("Gestures")
	gestures._begin("touch",21,Vector2(850,360))
	gestures._move(Vector2(900,360))
	await game._send("heartbeat")
	assert(gestures.pointer_source=="touch","Heartbeat must not cancel swipe")
	gestures.cancel()
	game.get_node("OnlinePoll").start()
	await game._on_document()
	for i in 20:
		await create_timer(.2).timeout
		if game.session.mode==CounterShiftSession.Mode.DESK:break
	assert(game.session.mode==CounterShiftSession.Mode.DESK,"Desk from real API")
	await wait_idle()
	await game._send("open")
	await create_timer(.7).timeout
	assert(game.get_node("Inspection/DeskLayer/Items/Passport").is_open,"Server-approved passport opens")
	await wait_idle()
	await game._send("return")
	await create_timer(.8).timeout
	await wait_idle()
	await game._send("sell")
	assert(game.session.sales==1,"Server sale reaches client")
	assert(game.session.gross_income>=100&&game.session.gross_income<=500,"Variable server sale")
	await game._show_progress()
	assert(game.get_node("UI/Shell/Progress/Tabs/Quests").text.contains("Раф"),"Quest visible")
	await wait_idle()
	await game._abandon()
	print("GODOT ONLINE INTEGRATION PASS")
	game.queue_free();await process_frame;quit()
