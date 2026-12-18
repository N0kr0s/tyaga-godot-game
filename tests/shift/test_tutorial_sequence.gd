extends SceneTree

class MemoryProgress extends RefCounted:
	var seen := false
	func is_seen() -> bool:return seen
	func mark_seen() -> bool:seen=true;return true

var failures := 0
func _initialize() -> void:run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:failures+=1;push_error(message)
func pointer(down: bool) -> void:
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT;event.position=Vector2(50,50);event.pressed=down
	root.push_input(event,true)
func make_scene(store: RefCounted):
	var scene=load("res://scenes/shift/shift.tscn").instantiate()
	scene.get_node("Tutorial").progress_store=store
	scene.auto_start=true
	scene.progress_path=""
	scene.pause_when_unfocused=false
	return scene
func wait_unlocked(tutorial: Node) -> void:
	var deadline=Time.get_ticks_msec()+8000
	while tutorial.elapsed<2.0 and Time.get_ticks_msec()<deadline:await process_frame
	check(tutorial.elapsed>=2.0,"Each clip plays for two seconds after fade")
func run() -> void:
	root.get_node("PlayerData").token=""
	var store=MemoryProgress.new()
	var scene=make_scene(store)
	root.add_child(scene)
	await create_timer(0.3).timeout
	var tutorial=scene.get_node("Tutorial")
	for index in 3:
		check(tutorial.clip_index==index and tutorial.video_path.ends_with("tutorial%d.ogv" % (index+2)),"Clips are ordered 2, 3, 4")
		check(tutorial.active and tutorial.running and not store.seen,"No saved completion before final dismissal")
		check(scene.session.mode==CounterShiftSession.Mode.READY,"Shift does not start behind tutorial")
		pointer(true);pointer(false)
		check(tutorial.active and tutorial.clip_index==index,"Early click cannot skip clip")
		await wait_unlocked(tutorial)
		pointer(true)
		if index<2:
			check(tutorial.next_clip and tutorial.clip_index==index+1,"Next clip waits for closing release")
			await process_frame
			check(not tutorial.active,"Holding closing click does not advance through next clip")
		pointer(false)
		await create_timer(0.3).timeout
	check(store.seen and not tutorial.running and not tutorial.blocks_office(),"Full sequence persists and releases input")
	check(scene.session.mode!=CounterShiftSession.Mode.READY,"Training starts after final clip")
	scene.queue_free();await process_frame
	var again=make_scene(store);root.add_child(again)
	await process_frame
	check(not again.get_node("Tutorial").running and not again.get_node("Tutorial").visible,"Seen sequence is skipped on next scene entry")
	again.queue_free();await process_frame
	var interrupted_store=MemoryProgress.new()
	var interrupted=make_scene(interrupted_store);root.add_child(interrupted)
	await create_timer(0.3).timeout
	interrupted.queue_free();await process_frame
	check(not interrupted_store.seen,"Interrupted sequence is not saved")
	var retry=make_scene(interrupted_store);root.add_child(retry)
	await create_timer(0.3).timeout
	check(retry.get_node("Tutorial").running and retry.get_node("Tutorial").clip_index==0,"Interrupted tutorial starts from clip 2 next time")
	retry.queue_free();await process_frame
	# First online visit must not consume server shift time during onboarding either.
	root.get_node("PlayerData").token="fixture"
	var online_scene=make_scene(MemoryProgress.new())
	var api=online_scene.get_node("GameAPI")
	api.set_script(load("res://tests/shift/fake_startup_api.gd"))
	api.persist_cache=false
	root.add_child(online_scene)
	await create_timer(0.3).timeout
	check(online_scene.get_node("Tutorial").running and api.begin_calls==0 and not online_scene.online_started,"Online shift is not created behind tutorial")
	online_scene.queue_free();await process_frame
	root.get_node("PlayerData").token=""
	root.get_node("AudioManager").stop_music()
	print("SHIFT TUTORIAL: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
