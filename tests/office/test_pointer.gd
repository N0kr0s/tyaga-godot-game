extends SceneTree
func _initialize():call_deferred("run")
func mouse(pressed: bool, point: Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=point
	event.pressed=pressed
	root.push_input(event,true)
func touch(pressed: bool, point: Vector2):
	var event:=InputEventScreenTouch.new()
	event.index=4
	event.position=point
	event.pressed=pressed
	root.push_input(event,true)
func run():
	root.get_node("PlayerData").token=""
	set_meta("office_training",true)
	var scene=load("res://tests/office/office_fixture.gd").create()
	scene.get_node("Composition").part=0
	root.add_child(scene)
	await create_timer(0.5).timeout
	var controller=scene.get_node("Interactions")
	var npc=controller.npcs.guard
	var initial_player=npc.get_parent().get_node("player")
	var initial_transform: Transform2D=initial_player.transform
	var initial_flip: bool=initial_player.flip_h
	mouse(true,npc.global_position)
	await process_frame
	mouse(false,npc.global_position)
	await process_frame
	assert(not controller.lines.is_empty(),"Mouse must reach NPC through Control layout")
	var player=npc.get_parent().get_node("player")
	assert(is_equal_approx(player.global_position.y+(npc.player_foot_uv.y-0.5)*player.texture.get_height()*player.global_scale.y,npc.get_node("PlayerSpot").global_position.y),"Player feet match NPC baseline")
	assert(is_equal_approx(player.scale.y, (npc.rest_scale.y if npc.click_active else npc.scale.y)*npc.body_rect.size.y/(player.texture.get_height()*npc.player_visible_fraction)),"Player scale follows visible NPC height")
	assert(player.global_position.x > npc.global_position.x and not player.flip_h,"Player stands right of guard and faces him")
	controller.bubble.finish()
	var arrow_point: Vector2=scene.get_node("UI/Right").get_global_rect().get_center()
	mouse(true,arrow_point)
	await process_frame
	mouse(false,arrow_point)
	await process_frame
	assert(controller.line_index==1,"Arrow click advances to player reply")
	assert(scene.screen_index==0)
	controller.bubble.finish()
	mouse(true,arrow_point)
	mouse(false,arrow_point)
	await process_frame
	assert(controller.lines.is_empty(),"Second arrow click ends dialogue")
	assert(scene.screen_index==0,"Dialogue arrow click must not also navigate")
	assert(player.transform.is_equal_approx(initial_transform) and player.flip_h==initial_flip,"Player returns to original transform after conversation")
	scene.get_node("Composition").part=1
	await create_timer(1.5).timeout
	npc=controller.npcs.coffee_clerk
	var touch_player=npc.get_parent().get_node("player")
	var touch_origin: Transform2D=touch_player.transform
	touch(true,npc.global_position)
	await process_frame
	touch(false,npc.global_position)
	await process_frame
	assert(not controller.lines.is_empty(),"Touch must start interaction")
	assert(controller.current_npc==npc)
	controller.bubble.finish()
	touch(true,Vector2(1100,400))
	await process_frame
	touch(false,Vector2(1100,400))
	await process_frame
	assert(controller.line_index==1,"Touch anywhere advances to player reply")
	controller.bubble.finish()
	touch(true,Vector2(1100,400))
	touch(false,Vector2(1100,400))
	await process_frame
	assert(controller.lines.is_empty(),"Touch anywhere ends final reply")
	assert(touch_player.transform.is_equal_approx(touch_origin),"Touch dialogue also restores player")
	scene.queue_free();await process_frame
	print("OFFICE POINTER PASS");quit()
