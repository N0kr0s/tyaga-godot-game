extends SceneTree

var checks := 0
var failures: PackedStringArray = []
var game: Control

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func arrive(model: CounterShiftSession) -> void:
	model.begin_arrival()
	model.finish_arrival()

func next_customer(model: CounterShiftSession) -> void:
	model.finish_reaction()
	model.finish_departure()
	arrive(model)

func make_game() -> Control:
	var scene = load("res://scenes/shift/shift.tscn").instantiate()
	scene.return_to_office = false
	scene.progress_path = ""
	scene.auto_start = true
	scene.pause_when_unfocused = false
	scene.shuffle_customers = false
	root.add_child(scene)
	# Drive the model explicitly; actual animation/timer behavior is tested separately.
	scene.set_process(false)
	for customer in scene.customers:
		customer.patience_seconds = 20.0
	return scene

func arrive_game() -> void:
	game.get_node("GapTimer").stop()
	game._begin_arrival()
	game.get_node("Shop/Customer/Motion").advance(game.arrival_seconds + 0.01)

func transfer() -> void:
	game.get_node("TransferTimer").stop()
	game._finish_transfer()

func expire() -> void:
	game.session.tick(21)
	game._process(0)

func _run() -> void:
	var adult: ShiftCustomer = load("res://data/shift/case_01.tres").duplicate()
	check(adult.patience_seconds == 12.0, "Default patience is twelve seconds")
	adult.patience_seconds = 20.0 # Explicit budget for timing scenarios below.
	var minor: ShiftCustomer = load("res://data/shift/case_02.tres")
	var model := CounterShiftSession.new()
	model.fine_chance = 1.0
	model.start([adult, minor], {"year": 2026, "month": 10, "day": 28}, false)
	check(is_equal_approx(model.shop_rate, 0.8), "Initial shop rate is four stars")
	check(is_equal_approx(model.gap_multiplier(), 1), "Four stars preserves base arrival gap")
	model.shop_rate = 0
	check(is_equal_approx(model.gap_multiplier(), 3), "Unpopular shop has three times the gap")
	model.shop_rate = 1
	check(is_equal_approx(model.gap_multiplier(), 0.6), "Popular shop has shorter gaps")
	var monotonic := true
	var previous := 4.0
	for i in 101:
		model.shop_rate = float(i) / 100
		var gap := model.gap_multiplier()
		monotonic = monotonic and gap <= previous
		previous = gap
	check(monotonic, "Popularity gap varies continuously and monotonically")
	model.shop_rate = 0.8
	arrive(model)
	model.decide(true)
	check(is_equal_approx(model.shop_rate, 0.803), "Legal sale slowly improves reputation")
	var after_sale := model.shop_rate
	model.decide(true)
	check(model.shop_rate == after_sale and model.sales == 1, "Repeated decision cannot apply reputation twice")
	next_customer(model)
	model.inspected_current = true
	model.decide(false)
	check(is_equal_approx(model.shop_rate, after_sale), "Correct refusal does not increase reputation")
	next_customer(model)
	model.inspected_current = true
	var before_refusal := model.shop_rate
	model.decide(false)
	check(is_equal_approx(model.shop_rate, before_refusal - 0.03), "Unjustified refusal loses normalized rate")
	next_customer(model)
	var before_violation := model.shop_rate
	model.decide(true)
	check(is_equal_approx(model.shop_rate, before_violation - 0.08) and model.fines == 3000, "Minor sale loses rate and incurs explicit fine")
	model.shop_rate = 0.99
	model.start([adult], {"year": 2026, "month": 10, "day": 28}, false)
	check(model.shop_rate == 0.99, "Next shift does not reset shop rate")
	model.shop_rate = 1.5
	check(model.shop_rate == 1, "Shop rate clamps at one")
	model.shop_rate = -1
	check(model.shop_rate == 0, "Shop rate clamps at zero")
	model.shop_rate = 0.8
	model.begin_arrival()
	model.tick(2)
	check(model.patience == 1, "Arrival consumes no patience")
	model.finish_arrival()
	model.tick(5)
	check(is_equal_approx(model.patience, 0.75), "Patience is fractional after counter service")
	model.request_document()
	model.tick(1)
	check(is_equal_approx(model.patience, 0.7), "Document handoff consumes patience")
	model.finish_transfer()
	model.tick(4)
	check(is_equal_approx(model.patience, 0.5), "Inspection consumes patience")
	model.return_document()
	model.tick(1)
	check(is_equal_approx(model.patience, 0.45), "Document return consumes patience")
	model.finish_transfer()
	model.tick(8.99)
	check(model.mode == CounterShiftSession.Mode.COUNTER and model.patience > 0, "Customer remains before exact deadline")
	model.tick(0.01)
	check(model.mode == CounterShiftSession.Mode.ANGRY and model.patience == 0, "Exact deadline starts angry reaction")
	check(model.lost_customers == 1 and model.served == 0 and model.sales == 0 and model.fines == 0, "Timeout is a separate lost customer without sale or fine")
	check(is_equal_approx(model.shop_rate, 0.78), "Timeout has one reputation penalty")
	model.tick(10)
	check(not model.abandon_current() and model.decide(true).is_empty() and model.shop_rate == 0.78, "Expired customer cannot be served or penalized twice")
	model.finish_anger()
	model.tick(2)
	check(model.mode == CounterShiftSession.Mode.LEAVING, "Anger ends in normal departure")
	model.finish_departure()
	model.begin_arrival()
	check(model.patience == 1, "New visit resets patience")
	model.finish_arrival()
	model.tick(10)
	model.decide(true)
	var stopped_patience := model.patience
	model.tick(25)
	check(model.mode == CounterShiftSession.Mode.REACTION and model.patience == stopped_patience, "Accepted decision stops patience timer")
	var closing := CounterShiftSession.new()
	closing.duration = 1
	closing.start([adult], {"year": 2026, "month": 10, "day": 28}, false)
	arrive(closing)
	closing.tick(20)
	closing.finish_anger()
	closing.finish_departure()
	check(closing.mode == CounterShiftSession.Mode.FINISHED, "Closing and patience timeout finish shift without another customer")
	# Real file round-trip: no production save is touched.
	var path := "user://test_shop_rate_%d.cfg" % Time.get_ticks_usec()
	var store := ShiftProgress.new()
	check(store.load_rate(path) == 0.8, "Missing save uses initial reputation")
	check(store.save_rate(path, 0.734) == OK, "Atomic save succeeds")
	check(is_equal_approx(ShiftProgress.new().load_rate(path), 0.734), "New store restores fractional reputation")
	check(store.save_rate(path, 0.612) == OK and is_equal_approx(store.load_rate(path), 0.612), "Existing save is safely replaced")
	var bad := ConfigFile.new()
	bad.set_value("shop", "shop_rate", "broken")
	bad.save(path)
	check(store.load_rate(path) == 0.8 and not store.last_error.is_empty(), "Corrupt reputation falls back safely")
	check(store.save_rate("user://missing_%d/rate.cfg" % Time.get_ticks_usec(), 0.5) != OK and not store.last_error.is_empty(), "Write failure is reported")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# New catalog fields and old cost compatibility.
	var config := ConfigFile.new()
	config.load("res://data/shift/customers.cfg")
	config.set_value("type:alex", "patience_seconds", 37.5)
	config.set_value("case:case_07", "patience_seconds", 15.0)
	config.set_value("type:alex", "angry_reply", ["Хватит!", "Ухожу."])
	var catalog := CustomerCatalog.new()
	check(catalog.load_config(config), "Patience and angry dialogue load")
	check(catalog.customers[0].patience_seconds == 37.5 and catalog.customers[6].patience_seconds == 15, "Cases inherit or override individual patience")
	var first := catalog.customers[0].line(&"angry_reply")
	check(first != catalog.customers[6].line(&"angry_reply"), "Angry replies use shared nonrepeating pools")
	config.set_value("type:alex", "refusal_rating_cost", 0.6)
	check(not catalog.load_config(config), "Conflicting old and new reputation costs rejected")
	config.erase_section_key("type:alex", "refusal_shop_rate_cost")
	check(catalog.load_config(config) and is_equal_approx(catalog.customers[0].refusal_cost(), 0.12), "Legacy refusal cost divided by five")
	config.set_value("type:alex", "patience_seconds", 0)
	check(not catalog.load_config(config), "Zero patience duration rejected")
	# Full scene: thresholds, shake, pause, input cancellation and document cleanup.
	game = make_game()
	await process_frame
	arrive_game()
	var mood = game.get_node("UI/Shell/Mood")
	var actor = game.get_node("Shop/Customer")
	var shake = actor.get_node("Gesture/Walk/Idle/Impatience")
	check(game.arrival_seconds == 1.2 and game.departure_seconds == 1.2, "Arrivals and departures slowed to 1.2 seconds")
	check(mood.visible and mood.emotion == 0, "Fresh customer shows green mood")
	game.get_node("Shop/DialogueLayer/Dialogue").finish()
	game.session.tick(10)
	game._process(0)
	check(mood.emotion == 1 and shake.intensity == 0, "Half patience switches yellow before shaking grows")
	check(game.session.waiting_spoken, "Half patience triggers one waiting reply at counter")
	game.session.tick(2)
	game._process(0)
	var middle_intensity: float = shake.intensity
	shake._process(0.01)
	check(middle_intensity > 0 and shake.position.length() > 0, "Impatience starts independent shake")
	var old_elapsed: float = game.session.service_elapsed
	game.set_paused(true)
	await process_frame
	check(game.session.service_elapsed == old_elapsed and paused, "Pause stops service clock")
	game.set_paused(false)
	game.session.tick(5)
	game._process(0)
	check(mood.emotion == 2 and shake.intensity > middle_intensity, "Red mood and stronger shake near timeout")
	game._on_document()
	transfer()
	var passport = game.get_node("Inspection/DeskLayer/Items/Passport")
	passport.toggle_open()
	check(passport.busy, "Fold started before timeout")
	expire()
	check(game.session.mode == CounterShiftSession.Mode.ANGRY and game.get_node("Gestures").context == 0, "Timeout disables all service input")
	check(not passport.busy and not passport.dragging and not passport.zoomed, "Timeout cancels fold and document interaction")
	check(shake.position == Vector2.ZERO and not shake.is_processing(), "Timeout clears shake")
	var income: int = game.session.gross_income
	game._on_decision(true)
	game._on_return()
	game._finish_transfer()
	check(game.session.gross_income == income and game.session.mode == CounterShiftSession.Mode.ANGRY, "Late sale and stale transfer cannot resurrect service")
	game.get_node("Inspection/DialogueLayer/Dialogue").finish()
	await create_timer(0.3).timeout
	check(not game.get_node("AngryHoldTimer").is_stopped(), "Angry hold waits for both dialogue and document return")
	game.get_node("AngryHoldTimer").stop()
	game._finish_anger()
	check(game.get_node("Shop").visible and not game.get_node("Inspection").visible and not mood.visible, "Expired desk customer returns to shop departure")
	game.get_node("Shop/Customer/Motion").advance(game.departure_seconds + 0.01)
	arrive_game()
	check(game.session.patience == 1 and mood.emotion == 0, "Next customer has clean mood and patience")
	# Expire a live pointer drag: capture and items must be released.
	game._on_document()
	transfer()
	var point: Vector2 = passport.get_global_transform_with_canvas() * Vector2(220, 400)
	game.get_node("Gestures")._begin("touch", 4, point)
	game.get_node("Gestures")._move(point + Vector2(30, 20))
	check(passport.dragging, "Live document drag captured")
	expire()
	check(not passport.dragging and game.get_node("Gestures").pointer_source.is_empty(), "Timeout releases pointer capture")
	game.get_node("Inspection/DialogueLayer/Dialogue").finish()
	await create_timer(0.3).timeout
	game.get_node("AngryHoldTimer").stop()
	game._finish_anger()
	game.get_node("Shop/Customer/Motion").advance(game.departure_seconds + 0.01)
	arrive_game()
	game._on_document()
	transfer()
	passport.set_zoom(true)
	expire()
	check(not passport.zoomed and (passport.pose_tween == null or not passport.pose_tween.is_running()), "Timeout cancels document zoom")
	game._restart()
	check(game.session.mode == CounterShiftSession.Mode.GAP and game.get_node("AngryHoldTimer").is_stopped(), "Restart cancels abandonment callbacks and timers")
	arrive_game()
	game._on_document() # Still in TO_DESK when patience expires.
	expire()
	game._finish_transfer()
	check(game.session.mode == CounterShiftSession.Mode.ANGRY, "Expiry during handoff cannot be overridden by transfer callback")
	game._restart()
	arrive_game()
	game._on_document()
	transfer()
	game._on_return()
	expire()
	game._finish_transfer()
	check(game.session.mode == CounterShiftSession.Mode.ANGRY and not passport.dragging, "Expiry during return cannot restore counter input")
	game._restart()
	arrive_game()
	game.session.current.dialogue.add(&"angry_reply", PackedStringArray())
	expire()
	check(not game.get_node("AngryHoldTimer").is_stopped(), "Silent angry event still advances to departure")
	game.queue_free()
	await process_frame
	# Controller-level save round-trip across complete scene instances.
	game = load("res://scenes/shift/shift.tscn").instantiate()
	game.progress_path = path
	game.auto_start = true
	game.shuffle_customers = false
	game.pause_when_unfocused = false
	root.add_child(game)
	await process_frame
	game.set_process(false)
	arrive_game()
	game._on_decision(true)
	check(not FileAccess.file_exists(path), "Training never persists unverified rate")
	game.queue_free()
	await process_frame
	game = load("res://scenes/shift/shift.tscn").instantiate()
	game.progress_path = path
	root.add_child(game)
	await process_frame
	check(is_equal_approx(game.session.shop_rate, 0.8), "Training does not restore unverified rewards")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PATIENCE CHECKS: %d passed, %d failed" % [checks - failures.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)
