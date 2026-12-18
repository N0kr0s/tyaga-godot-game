extends SceneTree
func _initialize():call_deferred("run")
func pointer(down: bool, point: Vector2, touch: bool):
	var e: InputEvent
	if touch:
		e=InputEventScreenTouch.new()
		e.index=3
	else:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
	e.position=point
	e.pressed=down
	root.push_input(e,true)
	await process_frame
func run():
	set_meta("office_training",true)
	var office=load("res://tests/office/office_fixture.gd").create()
	office.get_node("Composition").part=1
	root.add_child(office)
	await create_timer(0.5).timeout
	await pointer(true,Vector2(700,360),false)
	await pointer(false,office.get_node("UI/Right").get_global_rect().get_center(),false)
	assert(office.screen_index==0,"Release over UI preserves captured swipe")
	await create_timer(1.3).timeout
	await pointer(true,Vector2(400,360),true)
	await pointer(false,Vector2(100,360),true)
	assert(office.screen_index==1)
	await create_timer(1.3).timeout
	await pointer(true,Vector2(400,360),true)
	await pointer(false,Vector2(100,360),true)
	assert(office.screen_index==2)
	assert(not get_meta("office_start_work",false),"Swipe never starts work")
	print("OFFICE SWIPES PASS")
	quit()
