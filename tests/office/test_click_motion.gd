extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.get_node("PlayerData").token=""
	set_meta("office_training",true)
	var scene=load("res://tests/office/office_fixture.gd").create()
	root.add_child(scene)
	await create_timer(0.4).timeout
	var npc=scene.get_node("Interactions").npcs.guard
	var initial: Transform2D=npc.transform
	var foot:=Vector2(0,npc.body_rect.end.y-npc.texture.get_height()*0.5)
	var baseline: Vector2=npc.to_global(foot)
	npc.react_to_click()
	await create_timer(0.06).timeout
	assert(npc.scale.y<initial.get_scale().y and npc.position.y>initial.origin.y)
	assert(npc.to_global(foot).distance_to(baseline)<0.01,"Feet stay planted during squash")
	npc.react_to_click()
	await create_timer(0.17).timeout
	assert(npc.to_global(foot).distance_to(baseline)<0.01,"Feet stay planted during rebound")
	await create_timer(0.2).timeout
	assert(npc.transform.is_equal_approx(initial),"Repeated clicks do not drift")
	assert(not npc.is_processing(),"No processing cost while idle")
	scene.queue_free();await process_frame
	print("OFFICE CLICK MOTION PASS");quit()
