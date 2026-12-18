extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
	root.get_node("PlayerData").token=""
	set_meta("office_training",true)
	var scene=load("res://tests/office/office_fixture.gd").create()
	root.add_child(scene)
	await process_frame
	var controller=scene.get_node("Interactions")
	var composition=scene.get_node("Composition")
	composition.part=1
	await create_timer(1.5).timeout
	var npc=controller.npcs.coffee_clerk
	assert(controller.catalog.choose("coffee_clerk",controller.state).id=="coffee_offer")
	controller.interact(npc)
	assert(controller.lines.size()>0)
	var emulated := InputEventMouseButton.new()
	emulated.device=InputEvent.DEVICE_ID_EMULATION
	emulated.button_index=MOUSE_BUTTON_LEFT
	emulated.pressed=true
	controller.bubble.finish()
	controller.bubble._skip_input(emulated)
	assert(controller.lines.size()>0 and controller.line_index==0, "Emulated mouse must not duplicate touch dialogue advance")
	controller.lines=[{"speaker":"coffee_clerk","text":"Реплика NPC"},{"speaker":"player","text":"Ответ игрока"}]
	controller.line_index=0
	controller.show_line()
	var npc_bubble_position: Vector2 = controller.bubble.position
	controller.line_index=1
	controller.show_line()
	assert(controller.bubble.position != npc_bubble_position, "Player reply anchors to player")
	var player=npc.get_parent().get_node("player")
	var tail: Vector2 = controller.bubble.get_node("Paper").polygon[1]
	assert(absf(controller.bubble.position.x+tail.x-player.global_position.x)<1.0,"Tail points to current player speaker")
	controller.close()
	assert(controller.state.accepted.is_empty(),"Cancelled offer not accepted")
	controller.interact(npc)
	while not controller.lines.is_empty():controller.advance()
	assert("coconut_raf" in controller.state.accepted)
	assert(npc.get_node("Marker/Price").text=="350 ₽")
	controller.state.money=349
	controller.interact(npc)
	assert(controller.lines==controller.catalog.choose("coffee_clerk",controller.state).failure_replies.money,"Insufficient funds use the configured refusal dialogue")
	while not controller.lines.is_empty():controller.advance()
	assert(controller.state.money==349 and controller.state.completed.is_empty())
	controller.state.money=350
	controller.interact(npc)
	assert(controller.state.money==0)
	assert("coconut_raf" in controller.state.completed)
	while not controller.lines.is_empty():controller.advance()
	controller.interact(npc)
	assert(controller.state.money==0)
	assert(not npc.get_node("Marker").visible)
	assert("coffee_for_clerk" in controller.state.achievements)
	await controller.reset_achievements()
	controller.get_node("../UI/Achievements").hide()
	assert(controller.state.achievements.is_empty())
	assert(controller.state.money==0 and "coffee_buy" in controller.state.events)
	controller.interact(npc)
	while not controller.lines.is_empty():controller.advance()
	assert("coffee_for_clerk" in controller.state.achievements)
	assert(controller.state.money==0,"Recovered achievement never charges again")
	controller.interact(controller.npcs.boss)
	var speakers: Dictionary={}
	for i in controller.lines.size():
		controller.line_index=i
		controller.show_line()
		speakers[controller.lines[i].speaker]=controller.bubble.position
	assert(speakers.has("boss") and speakers.has("player") and speakers.has("coffee_clerk"))
	assert(speakers.boss!=speakers.player and speakers.boss!=speakers.coffee_clerk,"Each speaker has its own bubble anchor")
	controller.close()
	assert(OfficeCatalog.matches({"all":[{"shifts_gte":2},{"any":[{"achievement":"first_shift"},{"money_gte":350}]}]}, {"completed_shifts":2,"achievements":["first_shift"],"money":0}))
	scene.queue_free()
	await process_frame
	print("OFFICE INTERACTIONS PASS")
	quit()
