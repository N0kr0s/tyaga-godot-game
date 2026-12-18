extends SceneTree
func _initialize():call_deferred("run")
func click(button: Control, touch := false):
	var point:=button.get_global_rect().get_center()
	for down in [true,false]:
		if touch:
			var event:=InputEventScreenTouch.new()
			event.index=5
			event.position=point
			event.pressed=down
			root.push_input(event,true)
		else:
			var event:=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT
			event.position=point
			event.pressed=down
			root.push_input(event,true)
		await process_frame
func run():
	root.get_node("PlayerData").token=""
	set_meta("office_training",true)
	var scene=load("res://tests/office/office_fixture.gd").create()
	root.add_child(scene)
	await create_timer(0.4).timeout
	var npc=scene.get_node("Interactions").npcs.guard
	npc.react_to_click()
	await click(scene.get_node("UI/MenuButton"))
	assert(paused and scene.get_node("UI/Menu").visible)
	var elapsed: float=npc.click_elapsed
	await create_timer(0.12,true).timeout
	assert(npc.click_elapsed==elapsed,"Office pause freezes NPC animation")
	for touch in [false,true]:
		await click(scene.get_node("UI/MenuButton"),touch)
		assert(not paused)
		await scene.get_node("UI/Profile").open(true,scene.get_node("Interactions").state)
		scene.get_node("UI/Profile").tabs.current_tab=1
		await process_frame
		await click(scene.get_node("UI/Profile/Margin/Page/Tabs/Достижения/Reset"),touch)
		assert(scene.get_node("UI/Profile/ConfirmReset").visible)
		scene.get_node("UI/Profile/ConfirmReset").hide()
		await process_frame
		await click(scene.get_node("UI/Profile/Margin/Page/Header/Close"),touch)
		assert(not paused)
		await click(scene.get_node("UI/MenuButton"),touch)
		assert(paused)
		# Retain pointer coverage of the legacy modal used by reset handlers.
		await scene.get_node("Interactions").show_achievements(true)
		assert(scene.get_node("UI/Achievements").visible and paused,"Real click opens achievements")
		await click(scene.get_node("UI/Achievements/Reset"),touch)
		assert(scene.get_node("UI/ConfirmReset").visible,"Reset receives real GUI input")
		scene.get_node("UI/ConfirmReset").hide()
		await process_frame
		await click(scene.get_node("UI/Achievements/Close"),touch)
		assert(not scene.get_node("UI/Achievements").visible,"Modal close receives real input, not menu dim")
		assert(scene.get_node("UI/Menu").visible and paused)
		assert(scene.get_node("UI/Menu/Buttons").get_child_count()==4)
		assert(not scene.get_node("UI/Menu/Buttons/Fullscreen").visible,"Native menu hides browser-only fullscreen control")
	await click(scene.get_node("UI/Menu/Buttons/Resume"))
	assert(not paused,"Real resume click unpauses scene")
	await click(scene.get_node("UI/MenuButton"),true)
	await click(scene.get_node("UI/Menu/Buttons/Resume"),true)
	assert(not paused,"Touch resume unpauses scene")
	await create_timer(0.4).timeout
	assert(not npc.click_active)
	assert(scene.get_node("UI/Menu/Buttons/Exit").text=="Выйти из игры")
	scene.queue_free();await process_frame
	var shop=load("res://tests/shift/shift_fixture.gd").create()
	assert(shop.has_node("UI/Shell/Pause/Exit"))
	assert(not shop.has_node("UI/Shell/Pause/Progress"))
	shop.free()
	root.get_node("AudioManager").stop_music()
	await create_timer(0.3).timeout
	print("OFFICE MENU POINTER PASS");quit()
