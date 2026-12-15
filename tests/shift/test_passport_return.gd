extends SceneTree
func _initialize():call_deferred("run")
func run():
	var desk=load("res://scenes/shift/inspection.tscn").instantiate()
	root.add_child(desk)
	var passport=desk.get_node("DeskLayer/Items/Passport")
	var customer=load("res://data/shift/case_01.tres")
	for i in 3:
		desk.prepare_customer(customer,i)
		desk.enter({"year":2026,"month":10,"day":28,"hour":12,"minute":0})
		await create_timer(0.4).timeout
		passport.toggle_open()
		passport.get_node("Fold").advance(0.7)
		assert(passport.is_open)
		passport.set_zoom(true)
		await create_timer(0.1).timeout
		var scale_before: Vector2=passport.scale
		desk.returning()
		var tween=desk.return_tween
		desk.returning()
		assert(desk.return_tween==tween,"No overlapping returns")
		assert(not passport.input_enabled)
		passport.set_zoom(true)
		assert(not passport.dragging)
		await create_timer(0.3).timeout
		assert(passport.scale.is_equal_approx(Vector2.ONE*0.35))
		assert(passport.scale.x<=scale_before.x,"Return shrinks passport")
		passport.present_closed()
		assert(passport.scale==passport.home_scale and not passport.is_open)
	print("PASSPORT RETURN PASS")
	quit()
