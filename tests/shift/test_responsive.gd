extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	run.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func run() -> void:
	root.get_node("PlayerData").token = ""
	set_meta("office_training", true)
	var office = load("res://tests/office/office_fixture.gd").create()
	root.add_child(office)
	var game = load("res://tests/shift/shift_fixture.gd").create()
	game.auto_start = false
	game.progress_path = ""
	game.pause_when_unfocused = false
	root.add_child(game)
	var desk = game.get_node("Inspection")
	var passport = desk.get_node("DeskLayer/Items/Passport")
	var customer = load("res://data/shift/case_01.tres")
	var returns: Array = []
	desk.document_returned.connect(func(): returns.append(true))
	for physical in [Vector2i(1280,720), Vector2i(2400,1080), Vector2i(2712,1220), Vector2i(2560,1080), Vector2i(1920,720)]:
		root.size = physical
		await process_frame
		await process_frame
		var available := root.get_visible_rect().size
		var stage = game.get_node("Shop")
		check(stage.size == Vector2(1280,720), "Authored world coordinates stay fixed")
		check(stage.scale.x == stage.scale.y, "Characters are never stretched")
		check(stage.position.is_equal_approx((available-stage.size*stage.scale)*0.5), "Shop is centered")
		check(desk.get_node("DeskLayer").transform.is_equal_approx(desk.get_global_transform()), "Desk shares world transform")
		check(stage.get_node("DialogueLayer").transform.is_equal_approx(stage.get_global_transform()), "Shop dialogue shares world transform")
		check(game.get_node("Environment").transform.is_equal_approx(stage.get_transform()), "Lighting follows composition")
		check(available.x <= (1920 * stage.scale.x) + 1, "Background covers target width")
		for path in ["UI/Shell/MoneyPaper", "UI/Shell/PauseButton", "UI/Shell/Mood"]:
			check(Rect2(Vector2.ZERO, available).encloses(game.get_node(path).get_global_rect()), "HUD stays on screen: " + path)
		check(game.get_node("UI/Shell/MoneyPaper").get_global_rect().encloses(game.get_node("UI/Shell/Money").get_global_rect()), "Money label follows its panel")
		check(game.get_node("UI/Shell/MoneyPaper").get_global_rect().encloses(game.get_node("UI/Shell/CashIcon").get_global_rect()), "Cash icon follows its panel")
		var composition = office.get_node("Composition")
		composition.disappearance_seconds = 0
		composition.slide_seconds = 0
		composition.appearance_seconds = 0
		for part in 3:
			composition.part = part
			await process_frame
			await process_frame
			var crop: Rect2 = composition.get_node("TextureRect").texture.region
			var group = composition.get_node(["Control", "Control2", "Control3"][part])
			check(crop.position.x >= 0 and crop.end.x <= 5760, "Office crop remains inside atlas")
			check(is_equal_approx(group.position.x*1.5+crop.position.x,part*1920), "NPC positions match panorama features")
			check(is_equal_approx(composition.size.x*composition.scale.x,available.x), "Office fills available width")
		desk.show()
		desk.prepare_customer(customer, 1)
		desk.enter({"year":2026,"month":10,"day":28,"hour":12,"minute":0})
		desk.get_node("Presentation").advance(0.35)
		passport._tap(Vector2(200,400))
		passport.get_node("Fold").advance(passport.opening_seconds+0.01)
		check(passport.is_open, "Passport opens at every aspect ratio")
		var grab: Vector2 = passport.get_global_transform_with_canvas()*Vector2(220,400)
		check(desk.item_at(grab) == passport, "Passport hit testing uses translated canvas")
		var target: Vector2 = passport.get_parent_control().get_global_transform_with_canvas()*Vector2(170,390)
		var previous := returns.size()
		passport.begin_drag(grab)
		passport.drag_to(target)
		passport.end_drag(false,target)
		check(returns.size() == previous+1, "Drag to buyer returns document at every aspect")
		var gestures = game.get_node("Gestures")
		gestures.set_context(1)
		gestures._begin("touch",7,Vector2(20,300))
		check(gestures.pointer_source == "touch", "Expanded sides accept gestures")
		root.size = physical + Vector2i(20,0)
		await process_frame
		await process_frame
		check(gestures.pointer_source.is_empty(), "Resize cancels captured gesture")
		check(passport.is_open, "Resize keeps passport opening state")
	game.queue_free()
	office.queue_free()
	await process_frame
	root.get_node("AudioManager").stop_music()
	await create_timer(0.3).timeout
	print("RESPONSIVE CHECKS: ",checks-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
