extends SceneTree
func _initialize():call_deferred("run")
func run():
	if OS.get_environment("TYAGA_TEST_API").is_empty():
		print("ONLINE SOAK SKIPPED: isolated API required");quit();return
	root.get_node("PlayerData").token="stage-test"
	root.get_node("PlayerData").player_id=1
	var game=load("res://tests/shift/shift_fixture.gd").create()
	game.pause_when_unfocused=false
	game.get_node("GameAPI").base_url=OS.get_environment("TYAGA_TEST_API")
	game.get_node("GameAPI").persist_cache=false
	root.add_child(game)
	for frame in 200:
		await process_frame
		if not game.get_node("GameAPI").busy:break
	await game._begin_from_start()
	for second in 220:
		await create_timer(1).timeout
		if second%30==0:print("ONLINE SOAK ",second," elapsed=",game.session.elapsed," mode=",game.session.mode)
		if not game.online_started:
			var p:Dictionary=game.get_node("GameAPI").progression
			if int(p.get("completed_shifts",0))<1:push_error("Completed shift missing");quit(1);return
			print("ONLINE FULL SHIFT PASS: ",p.completed_shifts," completed, achievements=",p.achievements.size())
			game.queue_free();await process_frame;quit();return
	push_error("Online shift did not finish");quit(1)
