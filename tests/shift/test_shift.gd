extends SceneTree

var failures: Array[String] = []
var checks := 0
var game: Control

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var day := {"year": 2026, "month": 10, "day": 28}
	check(ShiftCalendar.age_on(2008, 10, 28, day) == 18, "18th birthday is eligible")
	check(ShiftCalendar.age_on(2008, 10, 29, day) == 17, "Tomorrow's birthday is underage")
	check(ShiftCalendar.age_on(2008, 10, 27, day) == 18, "Yesterday's birthday is eligible")
	check(ShiftCalendar.numeric_date(ShiftCalendar.next_day({"year": 2024, "month": 2, "day": 28})) == "29.02.2024", "Leap year")
	check(ShiftCalendar.numeric_date(ShiftCalendar.next_day({"year": 2026, "month": 12, "day": 31})) == "01.01.2027", "Year rollover")
	var adult: ShiftCustomer = load("res://data/shift/case_01.tres")
	var minor: ShiftCustomer = load("res://data/shift/case_02.tres")
	var model := CounterShiftSession.new()
	model.dynamic_sales = false
	model.fine_chance = 1.0
	model.duration = 20
	var patient_adult: ShiftCustomer = adult.duplicate()
	patient_adult.patience_seconds = 60.0
	model.start([patient_adult, minor], day, false)
	check(model.mode == CounterShiftSession.Mode.GAP, "Shift begins between visitors")
	check(model.decide(true).is_empty(), "No sale in gap")
	model.begin_arrival()
	check(model.decide(true).is_empty(), "No sale during arrival")
	model.finish_arrival()
	check(model.request_document(), "Counter requests document")
	check(model.decide(true).is_empty(), "No sale during transfer")
	model.finish_transfer()
	check(model.decide(true).is_empty(), "Desk rejects sale")
	check(model.decide(false).is_empty(), "Desk rejects refusal")
	check(model.served == 0, "Desk cannot serve customer")
	model.tick(21)
	check(model.mode == CounterShiftSession.Mode.DESK and model.current == patient_adult, "Closing preserves current inspection")
	check(model.return_document(), "Return allowed after closing")
	model.finish_transfer()
	model.decide(true)
	check(model.fines == 0 and model.gross_income == 150, "Adult sale earns income without fine")
	check(model.decide(true).is_empty() and model.served == 1, "Repeated decision rejected")
	model.finish_reaction()
	check(model.mode == CounterShiftSession.Mode.LEAVING, "Reaction followed by departure")
	model.finish_departure()
	check(model.mode == CounterShiftSession.Mode.FINISHED and model.customer_number == 1, "No arrival after closing")
	model.start([minor], day, false)
	model.begin_arrival()
	model.finish_arrival()
	var result := model.decide(true)
	check(result.fine == model.minor_fine and model.fines == 3000, "Minor sale always fined")
	model.start([minor], day, false)
	model.begin_arrival()
	model.finish_arrival()
	model.inspected_current = true
	var before_refusal := model.shop_rate
	model.decide(false)
	check(model.fines == 0 and is_equal_approx(model.shop_rate, before_refusal), "Correct refusal leaves reputation unchanged")
	game = load("res://tests/shift/shift_fixture.gd").create()
	game.return_to_office = false
	game.customer_catalog_path = "" # Exercise legacy authored fixtures independently of catalog content.
	game.fine_chance = 1.0
	game.progress_path = ""
	game.auto_start = true
	game.pause_when_unfocused = false
	game.shuffle_customers = false
	root.add_child(game)
	await process_frame
	check(game.customers.size() == 12, "Twelve cases loaded")
	check(game.get_node("Inspection/DeskLayer/Items/Passport").home_position.x > 435, "Passport starts on the desk, clear of the buyer")
	for dialogue_path in ["Shop/DialogueLayer/Dialogue", "Inspection/DialogueLayer/Dialogue"]:
		var dialogue: Control = game.get_node(dialogue_path)
		check(dialogue.position.y > 0, "Dialogue keeps subscene placement: " + dialogue_path)
		var label: Label = dialogue.get_node("Text")
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		var fits := true
		for customer in game.customers:
			for field in ["greeting", "document_reply", "waiting_reply", "photo_reply", "sale_reply", "refusal_reply", "return_reply"]:
				var measured := font.get_multiline_string_size(customer.get(field), HORIZONTAL_ALIGNMENT_LEFT, label.size.x, font_size)
				fits = fits and measured.y <= label.size.y
		check(fits, "All current dialogue fits its bubble: " + dialogue_path)
	for customer in game.customers:
		check(customer.appearance != null and customer.appearance.texture != null and customer.appearance.photo != null, "Appearance and photo for " + customer.case_id)
	_arrive()
	check(game.session.mode == CounterShiftSession.Mode.COUNTER, "Arrival unlocks counter")
	game._on_document()
	_transfer()
	check(game.get_node("Inspection").visible and not game.get_node("Shop").visible, "Desk transition")
	var passport = game.get_node("Inspection/DeskLayer/Items/Passport")
	var phone = game.get_node("Inspection/DeskLayer/Items/Phone")
	check(passport.get_node("Open/Fields/BirthDate").text == "28.10.2005", "Passport data")
	check(not passport.is_open and passport.get_node("Closed").visible and not passport.get_node("Open").visible, "Inspection always presents closed cover")
	passport._tap(Vector2(200, 400))
	passport.get_node("Fold").advance(passport.opening_seconds + 0.01)
	check(passport.is_open, "Cover click opens passport before checking")
	check(phone.get_node("Screen/Date").text.contains("2026"), "Phone shows year")
	key(KEY_D)
	check(game.session.served == 0, "Sale key ignored at desk")
	game._on_return()
	_transfer()
	check(game.session.current == adult and game.session.checked_current, "Return preserves buyer")
	game._on_document()
	_transfer()
	check(not passport.is_open, "Repeated request presents closed cover again")
	# Dragging toward buyer only returns the document.
	var grab: Vector2 = passport.get_global_transform_with_canvas() * Vector2(220, 400)
	passport.begin_drag(grab)
	passport.drag_to(Vector2(170, 390))
	passport.end_drag(false, Vector2(170, 390))
	_transfer()
	check(game.session.mode == CounterShiftSession.Mode.COUNTER and game.session.served == 0, "Drag return is not a decision")
	game._on_decision(true)
	_depart()
	_arrive()
	game._on_document()
	_transfer()
	check(passport.get_node("Open/Fields/BirthDate").text == "12.04.2009", "Next passport updated")
	game._on_return()
	_transfer()
	game._on_decision(true)
	check(game.get_node("UI/Shell/Notice/Title").text == "ШТРАФ", "Fine displayed")
	game.session.tick(game.session.duration)
	_depart()
	check(game.get_node("UI/Shell/Results").visible, "Results displayed after closing")
	game._restart()
	check(ShiftCalendar.numeric_date(game.session.date) == "29.10.2026", "Next shift date")
	_arrive()
	# Full viewport routing, with touch movement and nonzero touch index.
	var base_served: int = game.session.served
	touch(7, true, Vector2(800, 360))
	drag_touch(7, Vector2(800, 550))
	check(absf(game.get_node("Shop/Customer/Gesture").position.y + 330) > 0, "Live swipe preview")
	touch(7, false, Vector2(800, 550))
	_transfer()
	check(game.session.mode == CounterShiftSession.Mode.DESK, "Touch down swipe opens desk")
	key(KEY_D)
	check(game.session.served == base_served, "Touch mode cannot sell at desk")
	check(phone.get_node("Screen/Date").text.contains("29 октября"), "Phone follows next shift date")
	game._on_return()
	_transfer()
	# Reverse gesture cancels; emulated events and a second finger do not commit.
	touch(2, true, Vector2(800, 360))
	drag_touch(2, Vector2(1000, 360))
	touch(3, false, Vector2(1100, 360))
	drag_touch(2, Vector2(812, 360))
	touch(2, false, Vector2(812, 360))
	check(game.session.served == base_served, "Reversed swipe and secondary touch cannot decide")
	# Reversal must cross through neutral into the opposite tilt without lifting.
	touch(9, true, Vector2(800, 360))
	drag_touch(9, Vector2(1000, 360))
	check(game.get_node("Shop/Customer/Gesture").rotation > 0, "Touch tilts right")
	drag_touch(9, Vector2(800, 480))
	check(is_zero_approx(game.get_node("Shop/Customer/Gesture").rotation), "Touch returns to neutral")
	drag_touch(9, Vector2(600, 360))
	check(game.get_node("Shop/Customer/Gesture").rotation < 0, "Same touch tilts left after reversal")
	touch(9, false, Vector2(600, 360))
	check(game.session.served == base_served + 1 and game.session.sales == 0, "Reversed touch commits refusal exactly once")
	_depart()
	_arrive()
	mouse_button(true, Vector2(800, 360))
	mouse_move(Vector2(600, 360))
	check(game.get_node("Shop/Customer/Gesture").rotation < 0, "Mouse tilts left")
	mouse_move(Vector2(1000, 360))
	check(game.get_node("Shop/Customer/Gesture").rotation > 0, "Same mouse drag tilts right after reversal")
	mouse_button(false, Vector2(1000, 360))
	check(game.session.served == base_served + 2 and game.session.sales == 1, "Reversed mouse drag commits sale exactly once")
	_depart()
	_arrive()
	game.set_paused(true)
	var paused_elapsed: float = game.session.elapsed
	await process_frame
	check(game.session.elapsed == paused_elapsed and paused, "Pause stops shift")
	game.set_paused(false)
	check(not paused, "Resume works")
	key(KEY_P)
	check(paused, "Pause key works")
	key(KEY_P)
	check(not paused, "Pause key resumes while paused")
	# Original portrait cover, realistic closed aspect, reversible animation.
	game._on_document()
	_transfer()
	passport.is_open = true
	passport._apply_endpoint()
	passport.toggle_open()
	passport.get_node("Fold").advance(passport.opening_seconds + 0.1)
	check(not passport.is_open and not passport.busy, "Passport closes")
	check(passport.visual_rect().size.x < passport.visual_rect().size.y, "Closed cover remains portrait")
	passport.toggle_open()
	passport.get_node("Fold").advance(passport.opening_seconds * 0.8)
	check(passport.busy and passport.get_node("Open").visible, "Passport remains visible while unfolding")
	check(passport.get_node("Open/UpperPage").scale.y < 1 and passport.get_node("Open/LowerPage").scale == Vector2.ONE, "Only upper page unfolds around seam")
	passport.get_node("Fold").advance(passport.opening_seconds)
	check(passport.is_open and not passport.busy, "Passport opens again")
	var actor = load("res://scenes/shift/character_actor.tscn").instantiate()
	root.add_child(actor)
	actor.travel(Vector2(210, 840), Vector2(-270, 840), 0.75, &"leave", true)
	actor.get_node("Motion").seek(0.13, true)
	check(actor.position.x > 210, "Departure anticipates before moving toward exit")
	actor.get_node("Motion").seek(0.4, true)
	var early_brightness: float = actor.get_node("Gesture/Walk/Idle/Impatience/Sprite").self_modulate.r
	actor.get_node("Motion").seek(0.7, true)
	var late_brightness: float = actor.get_node("Gesture/Walk/Idle/Impatience/Sprite").self_modulate.r
	check(late_brightness < early_brightness and late_brightness < 0.6, "Departure darkens toward screen edge")
	check(actor.get_node("Gesture/Walk/Idle/Impatience/Sprite").self_modulate.a == 1, "Shadow darkens texture without fading transparency")
	actor.travel(Vector2(-270, 840), Vector2(210, 840), 0.75, &"arrive", false)
	check(actor.get_node("Gesture/Walk/Idle/Impatience/Sprite").self_modulate == Color.WHITE, "Next arrival clears departure tint")
	actor.stop_motion()
	actor.queue_free()
	if "--capture" in OS.get_cmdline_user_args():
		game._on_return()
		_transfer()
		game.set_process(false)
		game.get_node("Shop/DialogueLayer/Dialogue").finish()
		await capture("shop")
		touch(8, true, Vector2(800, 360))
		drag_touch(8, Vector2(1000, 360))
		await capture("swipe")
		game.get_node("Gestures").cancel()
		game._on_document()
		_transfer()
		game.get_node("Inspection/DialogueLayer/Dialogue").finish()
		await capture("inspection")
		passport.toggle_open()
		passport.get_node("Fold").advance(1)
		await capture("closed")
		passport.toggle_open()
		passport.get_node("Fold").advance(1)
		passport.set_zoom(true)
		await capture("zoom")
		passport.set_zoom(false)
		await create_timer(0.25).timeout
		game._on_return()
		_transfer()
		game._on_decision(true)
		game.session.tick(game.session.duration)
		_depart()
		await capture("results")
	game.queue_free()
	await process_frame
	root.get_node("AudioManager").stop_music()
	await create_timer(0.3).timeout
	print("SHIFT CHECKS: %d passed, %d failed" % [checks - failures.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)

func _arrive() -> void:
	game.get_node("GapTimer").stop()
	game._begin_arrival()
	game.get_node("Shop/Customer/Motion").advance(game.arrival_seconds + 0.01)

func _transfer() -> void:
	game.get_node("TransferTimer").stop()
	game._finish_transfer()

func _depart() -> void:
	game.get_node("ReactionTimer").stop()
	game._finish_reaction()
	game.get_node("Shop/Customer/Motion").advance(game.departure_seconds + 0.01)

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)

func mouse_button(pressed: bool, position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	root.push_input(event, true)

func mouse_move(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	root.push_input(event, true)

func touch(id: int, pressed: bool, position: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.pressed = pressed
	event.position = position
	root.push_input(event, true)

func drag_touch(id: int, position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = position
	root.push_input(event, true)

func capture(name: String) -> void:
	await create_timer(0.3).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var path := "/tmp/tyaga-playable-%s.png" % name
	root.get_texture().get_image().save_png(path)
	print("CAPTURE: " + path)
