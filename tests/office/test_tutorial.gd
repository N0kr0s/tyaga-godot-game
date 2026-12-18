extends SceneTree

var failures := 0
func _initialize() -> void:run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures+=1;push_error(message)
func pointer(down: bool, point: Vector2, touch := false, index := 0) -> void:
	var event: InputEvent
	if touch:
		event=InputEventScreenTouch.new();event.index=index
	else:
		event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT
	event.position=point;event.pressed=down
	root.push_input(event,true)
func key(code: Key) -> void:
	var event=InputEventKey.new();event.physical_keycode=code;event.pressed=true
	root.push_input(event,true)
func wait_unlocked(tutorial: Node) -> void:
	var deadline := Time.get_ticks_msec()+6000
	while tutorial.active and tutorial.elapsed<2.0 and Time.get_ticks_msec()<deadline:await process_frame
	check(tutorial.elapsed>=2.0,"Video must decode and play for two seconds")
func run() -> void:
	root.get_node("PlayerData").token=""
	set_meta("office_training",true)
	var scene=load("res://scenes/office/main.tscn").instantiate()
	var tutorial=scene.get_node("Tutorial")
	var Progress=load("res://scripts/office/tutorial_progress.gd")
	var original_marks: Dictionary=Progress.seen_in_session.duplicate()
	var previous=Progress.new()
	Progress.seen_in_session[previous._session_key()]=true
	root.add_child(scene)
	await create_timer(0.3).timeout
	check(not tutorial.active and not tutorial.visible,"Office entry waits for archivist introduction")
	var controller=scene.get_node("Interactions")
	controller.interact(controller.npcs.guard)
	while not controller.lines.is_empty():controller.advance()
	check(not tutorial.active,"Other completed events do not show tutorial")
	controller.interact(controller.npcs.archivist)
	check(not tutorial.active and not controller.lines.is_empty(),"Introduction is shown before tutorial")
	controller.close()
	check(not tutorial.active,"Cancelled introduction does not show tutorial")
	controller.interact(controller.npcs.archivist)
	while controller.line_index < controller.lines.size()-1:controller.advance()
	check(not tutorial.active,"Tutorial waits for the last reply")
	controller.advance()
	check(tutorial.active and tutorial.visible and controller.lines.is_empty(),"Completed archivist introduction starts tutorial")
	check(tutorial.get_node("Cover").modulate.a==0.0,"Appearance begins transparent")
	await create_timer(0.2).timeout
	check(tutorial.get_node("Cover").modulate.a>0.0 and tutorial.get_node("Cover").modulate.a<1.0,"Video and dimming fade in together")
	check(tutorial.elapsed==0.0,"Two-second guard starts after fade")
	check(not paused,"Network and scene tree are not paused")
	check(tutorial.get_node("Cover/Video").loop,"One-second clip loops")
	var original_index: int=scene.screen_index
	var point: Vector2=scene.get_node("UI/MenuButton").get_global_rect().get_center()
	pointer(true,point);pointer(false,point)
	pointer(true,point,true);pointer(false,point,true)
	key(KEY_ESCAPE);key(KEY_D);scene.move(1);scene.work();scene.set_menu(true)
	check(tutorial.active,"Early clicks, touch, menu and work cannot skip")
	check(not scene.get_node("UI/Menu").visible and scene.screen_index==original_index,"Office actions are blocked")
	# A press BEFORE unlock cannot be buffered into a dismissal at release.
	pointer(true,point,true)
	await wait_unlocked(tutorial)
	pointer(false,point,true)
	check(tutorial.active,"Releasing an old press does not dismiss")
	pointer(true,point)
	check(not tutorial.active and not tutorial.visible,"Fresh press dismisses after two seconds")
	check(tutorial.blocks_office(),"Closing gesture is still consumed")
	pointer(false,point)
	check(not tutorial.blocks_office() and not scene.get_node("UI/Menu").visible,"Closing release does not press menu underneath")
	var emulated=InputEventMouseButton.new();emulated.device=InputEvent.DEVICE_ID_EMULATION;emulated.position=point;emulated.button_index=MOUSE_BUTTON_LEFT
	emulated.pressed=true;root.push_input(emulated,true);emulated.pressed=false;root.push_input(emulated,true)
	check(not scene.get_node("UI/Menu").visible,"Emulated trailing click cannot leak")
	# Normal input works immediately after the completed gesture.
	pointer(true,point);pointer(false,point)
	await process_frame
	check(scene.get_node("UI/Menu").visible,"Next real click operates the office")
	scene.set_menu(false);scene.queue_free();await process_frame
	var again=load("res://scenes/office/main.tscn").instantiate()
	root.add_child(again)
	await create_timer(0.3).timeout
	check(not again.get_node("Tutorial").active,"New office still waits for dialogue")
	var again_controller=again.get_node("Interactions")
	again_controller.interact(again_controller.npcs.archivist)
	while not again_controller.lines.is_empty():again_controller.advance()
	check(again.get_node("Tutorial").active,"New training introduction shows tutorial again")
	again.queue_free();await process_frame
	# The online dialogue must be confirmed before showing tutorial; retries keep its event ID.
	var network_scene=load("res://scenes/office/main.tscn").instantiate()
	var network_tutorial=network_scene.get_node("Tutorial")
	var transport=network_scene.get_node("Interactions/API")
	transport.set_script(load("res://tests/shift/fake_recovery_api.gd"))
	transport.persist_cache=false
	root.add_child(network_scene)
	await create_timer(1.5).timeout
	var network=network_scene.get_node("Interactions")
	network.online=true
	var response={"state":network.state.duplicate(true),"interactions":[{"npc_id":"archivist","event_id":"archivist_intro","marker":"!"}]}
	network.apply_response(response)
	var intro=network.catalog.choose("archivist",network.state)
	var opened=response.duplicate(true)
	opened.dialogue_id="test-introduction"
	opened.dialogue=intro.dialogue
	transport.replies=[{"data":opened},{"http":500,"error":"connection_lost"}]
	await network.interact(network.npcs.archivist)
	while network.line_index<network.lines.size()-1:await network.advance()
	await network.advance()
	check(not network_tutorial.active and not network.pending.is_empty(),"Unconfirmed online finish cannot start tutorial")
	var confirmed=response.duplicate(true)
	confirmed.state.events.append("archivist_intro")
	confirmed.interactions=[]
	transport.replies=[{"data":confirmed}]
	await network.retry()
	check(network_tutorial.active and network.pending.is_empty(),"Confirmed finish retry starts tutorial")
	check(transport.sent[1].body.request_id==transport.sent[2].body.request_id,"Finish retry retains its UUID")
	network_scene.queue_free();await process_frame
	# Missing assets fail open, without falsely recording a completed tutorial.
	var broken=load("res://scenes/office/tutorial_overlay.tscn").instantiate()
	broken.video_path="res://videos/missing-test.ogv"
	root.add_child(broken)
	broken.start()
	check(not broken.blocks_office(),"Missing video does not trap the player")
	broken.queue_free();await process_frame
	# Native persistence is independent from PlayerData and isolated from real preferences.
	Progress.seen_in_session=original_marks
	var path := "user://test_tutorial_progress_%d.cfg" % Time.get_ticks_usec()
	var first=Progress.new(path,"test_tutorial");first.browser_storage=false
	check(not first.is_seen() and first.mark_seen(),"First close persists locally")
	Progress.seen_in_session.clear()
	var restored=Progress.new(path,"test_tutorial");restored.browser_storage=false
	check(restored.is_seen(),"Another store reads the persisted mark")
	DirAccess.remove_absolute(path)
	root.get_node("AudioManager").stop_music()
	await create_timer(0.2).timeout
	print("OFFICE TUTORIAL: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
