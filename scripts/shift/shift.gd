extends Control

const GameNumbers = preload("res://scripts/ui/game_numbers.gd")

@export_group("Смена")
@export_range(15, 600) var shift_seconds := 180.0
@export_range(1, 10000) var sale_income := 150
@export_range(0, 50000) var minor_fine := 3000
@export_range(1, 99) var minimum_age := 18
@export var shuffle_customers := true
@export_range(0, 1) var birthday_case_chance := 0.12
@export_range(1, 20) var birthday_case_gap := 4
@export_range(0, 1) var fine_chance := 0.45
@export_group("Покупатели")
@export_file("*.cfg") var customer_catalog_path := "res://data/shift/customers.cfg"
# Empty catalog path enables manually assigned legacy resources (also used by tests).
@export var customers: Array[ShiftCustomer] = []
@export_group("Ритм")
@export_range(0.1, 2.0) var arrival_seconds := 1.2
@export_range(0.1, 2.0) var departure_seconds := 1.2
@export var gap_seconds := Vector2(0.3, 1.2)
@export var reaction_seconds := 1.15
@export var fine_seconds := 3.8
@export var transfer_seconds := 0.35
@export_range(0.1, 5) var angry_hold_seconds := 0.6
@export_range(1, 10) var low_popularity_gap_multiplier := 3.0
@export_range(0.1, 1) var high_popularity_gap_multiplier := 0.6
@export_group("Рейтинг магазина")
@export_range(0, 1) var initial_shop_rate := 0.8
@export_range(0, 1) var sale_rate_gain := 0.003
@export_range(0, 1) var violation_rate_cost := 0.08
@export_range(0, 1) var abandonment_rate_cost := 0.02
@export var progress_path := "user://shift_progress.cfg"
@export_group("Игровое время")
@export var start_year := 2026
@export_range(1, 12) var start_month := 10
@export_range(1, 31) var start_day := 28
@export_range(0, 23) var start_hour := 16
@export_range(0.1, 12) var game_hours := 6.0
@export_group("Тестирование")
@export var auto_start := false
@export var show_exact_timer := false
@export var pause_when_unfocused := true

var progress_store := ShiftProgress.new()
var catalog := CustomerCatalog.new()
var session := CounterShiftSession.new()
var last_phase := -1
var paused_by_minigame := false
var abandonment_started := false
var angry_line_done := false
var angry_document_done := false
var abandonment_serial := 0
var angry_feedback_delta := 0.0
var angry_dialogue: Control

func _ready() -> void:
	AudioManager.play_shop()
	$Shop/Layout.changed.connect(_fit_layout)
	$Inspection/Layout.changed.connect(_fit_layout)
	_fit_layout()
	$Inspection/DeskLayer/Items/Passport.opened_changed.connect(func(opened: bool):
		if opened and session.mode in [CounterShiftSession.Mode.DESK, CounterShiftSession.Mode.TO_DESK]:
			session.inspected_current = true)
	$Shop.arrived.connect(_arrival_done)
	$Shop.departed.connect(_departure_done)
	$Shop.walking_changed.connect($Audio.set_walking)
	$Inspection.document_returned.connect(_on_return)
	$Inspection.examined_photo.connect(_photo_examined)
	$Inspection.sound_requested.connect(func(event: StringName): $Audio.play_event(event))
	$Gestures.desk = $Inspection
	$Gestures.preview.connect(_swipe_preview)
	$Gestures.cancelled.connect(_cancel_swipe)
	$Gestures.committed.connect(_action)
	$GapTimer.timeout.connect(_begin_arrival)
	$ReactionTimer.timeout.connect(_finish_reaction)
	$TransferTimer.timeout.connect(_finish_transfer)
	$AngryHoldTimer.timeout.connect(_finish_anger)
	for dialogue in [$Shop/DialogueLayer/Dialogue, $Inspection/DialogueLayer/Dialogue]:
		dialogue.line_finished.connect(_angry_line_finished.bind(dialogue))
	session.shop_rate = progress_store.load_rate(progress_path, initial_shop_rate)
	if not progress_store.last_error.is_empty():
		push_warning(progress_store.last_error)
	session.shop_rate_changed.connect(_save_shop_rate)
	$HintTimer.timeout.connect(func(): $UI/Shell/Hint.hide())
	$UI/Shell/PauseButton.pressed.connect(func(): set_paused(true))
	$UI/Shell/Pause/Exit.pressed.connect(_exit_game)
	$UI/Shell/Pause/Resume.pressed.connect(func(): set_paused(false))
	$UI/Shell/Results/Receipt/Restart.pressed.connect(_restart)
	session.clock.minute_changed.connect(_minute_changed)
	session.clock.closing_started.connect(func(): $Audio.play_event(&"closing"))
	get_viewport().size_changed.connect(_check_orientation)
	$Inspection.hide()
	$Shop/Customer.hide()
	$Shop.stop_presentation()
	_check_orientation()
	_load_customers()
	if auto_start:
		_begin_from_start()

func _load_customers() -> void:
	if customer_catalog_path.is_empty():
		return
	if catalog.load_file(customer_catalog_path):
		customers = catalog.customers
	else:
		customers.clear()
		$UI/Shell/Start/Subtitle.text = "Исправь каталог покупателей и перезапусти сцену."
		$UI/Shell/Start/CatalogError.text = "\n".join(catalog.errors.slice(0, 3))
		$UI/Shell/Start/CatalogError.show()
		for message in catalog.errors:
			push_error(message)

func _begin_from_start() -> void:
	if not $UI/Shell/Portrait.visible:
		_start({"year": start_year, "month": start_month, "day": start_day})

func _start(day: Dictionary) -> void:
	if not catalog.errors.is_empty():
		return
	$Gestures.set_context(0)
	abandonment_serial += 1
	abandonment_started = false
	angry_dialogue = null
	$Inspection.cancel_interactions()
	for timer in [$GapTimer, $ReactionTimer, $TransferTimer, $HintTimer, $AngryHoldTimer]:
		timer.stop()
	$Shop.stop_presentation()
	$Inspection/DialogueLayer/Dialogue.stop()
	session.duration = shift_seconds
	session.sale_income = sale_income
	session.minor_fine = minor_fine
	session.fine_chance = fine_chance
	session.minimum_age = minimum_age
	session.birthday_case_chance = birthday_case_chance
	session.birthday_case_gap = birthday_case_gap
	session.sale_rate_gain = sale_rate_gain
	session.violation_rate_cost = violation_rate_cost
	session.abandonment_rate_cost = abandonment_rate_cost
	session.start(customers, day, shuffle_customers, start_hour, game_hours)
	last_phase = -1
	$UI/Shell/Start.hide()
	$UI/Shell/Results.hide()
	$UI/Shell/Notice.hide()
	$Inspection.hide()
	$Shop.show()
	$Shop/Customer.hide()
	$UI/Shell/Hint.show()
	$HintTimer.start(9)
	$Audio.start_ambience()
	_schedule_gap()
	_update_hud()

func _process(delta: float) -> void:
	if session.mode in [CounterShiftSession.Mode.READY, CounterShiftSession.Mode.FINISHED]:
		return
	var previous_rate := session.shop_rate
	session.tick(delta)
	var progress := session.clock.progress()
	$Environment.apply_progress(progress)
	$Audio.set_progress(progress)
	_update_phase(progress)
	_update_customer_mood()
	if session.mode == CounterShiftSession.Mode.FINISHED:
		_show_results()
	elif session.mode == CounterShiftSession.Mode.ANGRY and not abandonment_started:
		angry_feedback_delta = session.shop_rate - previous_rate
		_begin_abandonment()
	elif session.mode in [CounterShiftSession.Mode.COUNTER, CounterShiftSession.Mode.DESK] and session.patience <= 0.5 and not session.waiting_spoken:
		var dialogue: Control = $Inspection/DialogueLayer/Dialogue if $Inspection.visible else $Shop/DialogueLayer/Dialogue
		if not dialogue.typing:
			session.waiting_spoken = true
			dialogue.say(session.current.line(&"waiting_reply"), session.current.appearance)

func _save_shop_rate(value: float) -> void:
	if progress_store.save_rate(progress_path, value) != OK:
		push_warning(progress_store.last_error)

func _update_customer_mood() -> void:
	var serving := session.mode in CounterShiftSession.SERVICE_MODES
	$UI/Shell/Mood.visible = serving or session.mode == CounterShiftSession.Mode.ANGRY
	$UI/Shell/Mood.set_patience(session.patience)
	$Shop/Customer.set_patience(session.patience, serving and $Shop.visible)
	$Inspection/Customer.set_patience(session.patience, serving and $Inspection.visible)

func _begin_abandonment() -> void:
	abandonment_started = true
	abandonment_serial += 1
	var serial := abandonment_serial
	$Gestures.set_context(0)
	$TransferTimer.stop()
	$ReactionTimer.stop()
	$UI/Shell/Hint.hide()
	$UI/Shell/SwipeHint.hide()
	$Shop/Customer.reset_gesture(true)
	$Inspection.cancel_interactions()
	angry_line_done = false
	angry_document_done = not $Inspection.visible
	angry_dialogue = $Inspection/DialogueLayer/Dialogue if $Inspection.visible else $Shop/DialogueLayer/Dialogue
	if $Inspection.visible:
		$Inspection.returning()
		$Inspection.return_tween.finished.connect(_angry_document_returned.bind(serial), CONNECT_ONE_SHOT)
	angry_dialogue.say(session.current.line(&"angry_reply"), session.current.appearance)
	if not angry_dialogue.typing:
		_angry_line_finished(angry_dialogue)

func _angry_document_returned(serial: int) -> void:
	if serial != abandonment_serial or session.mode != CounterShiftSession.Mode.ANGRY:
		return
	angry_document_done = true
	_maybe_start_angry_hold()

func _angry_line_finished(dialogue: Control) -> void:
	if session.mode != CounterShiftSession.Mode.ANGRY or dialogue != angry_dialogue:
		return
	angry_line_done = true
	_maybe_start_angry_hold()

func _maybe_start_angry_hold() -> void:
	if angry_line_done and angry_document_done and $AngryHoldTimer.is_stopped():
		$AngryHoldTimer.start(angry_hold_seconds)

func _finish_anger() -> void:
	if session.mode != CounterShiftSession.Mode.ANGRY:
		return
	session.finish_anger()
	$Shop/Feedback.notify(angry_feedback_delta, false)
	$Inspection.hide()
	$Shop.show()
	$Shop.leave(departure_seconds)
	_update_customer_mood()

func _schedule_gap() -> void:
	if session.mode == CounterShiftSession.Mode.FINISHED:
		_show_results()
	else:
		$GapTimer.start(randf_range(gap_seconds.x, maxf(gap_seconds.x, gap_seconds.y)) * session.gap_multiplier(low_popularity_gap_multiplier, high_popularity_gap_multiplier))

func _begin_arrival() -> void:
	if not session.begin_arrival():
		if session.mode == CounterShiftSession.Mode.FINISHED:
			_show_results()
		return
	$Inspection.prepare_customer(session.current, session.customer_number)
	abandonment_started = false
	$Shop.arrive(session.current, arrival_seconds)
	$Audio.play_event(&"door")

func _arrival_done() -> void:
	if session.mode != CounterShiftSession.Mode.ARRIVING:
		return
	session.finish_arrival()
	$Shop.speak(session.current.line(&"greeting"), session.current.appearance)
	$Gestures.set_context(1)
	_update_customer_mood()

func _cancel_swipe() -> void:
	$Shop/Customer.reset_gesture()
	$UI/Shell/SwipeHint.hide()

func _action(action: StringName) -> void:
	$UI/Shell/SwipeHint.hide()
	if action == &"document":
		_on_document()
	else:
		_on_decision(action == &"sell")

func _swipe_preview(direction: Vector2, progress: float) -> void:
	$Shop/Customer.preview_swipe(direction, progress)
	var hint: Label = $UI/Shell/SwipeHint
	hint.visible = progress > 0.15
	hint.text = "ПАСПОРТ" if direction.y > 0 else ("ПРОДАТЬ →" if direction.x > 0 else "← ОТКАЗАТЬ")
	hint.modulate.a = minf(progress, 1)

func _on_document() -> void:
	if not session.request_document():
		return
	$Gestures.set_context(0)
	$UI/Shell/SwipeHint.hide()
	$UI/Shell/Hint.hide()
	$Shop/DialogueLayer/Dialogue.stop()
	$Shop.hide()
	$Inspection.show()
	$Inspection.enter(session.clock.datetime())
	$Audio.play_event(&"paper_pickup")
	$TransferTimer.start(transfer_seconds)

func _on_return() -> void:
	if $Inspection/DeskLayer/Items/Passport.busy or not session.return_document():
		return
	$Gestures.set_context(0)
	$Inspection.returning()
	$Audio.play_event(&"paper_return")
	$TransferTimer.start(transfer_seconds)

func _finish_transfer() -> void:
	var was_returning := session.mode == CounterShiftSession.Mode.TO_COUNTER
	if session.mode not in [CounterShiftSession.Mode.TO_COUNTER, CounterShiftSession.Mode.TO_DESK]:
		return
	session.finish_transfer()
	if was_returning:
		$Inspection.hide()
		$Shop.show()
		$Shop/Customer.reset_gesture(true)
		$Shop.speak(session.current.line(&"return_reply"), session.current.appearance)
		$Gestures.set_context(1)
	else:
		$Gestures.set_context(2)

func _on_decision(sell: bool) -> void:
	var previous_rate := session.shop_rate
	var result := session.decide(sell)
	if result.is_empty():
		return
	$Gestures.set_context(0)
	$UI/Shell/SwipeHint.hide()
	$Shop/Customer.reset_gesture()
	$Shop/Feedback.notify(session.shop_rate - previous_rate, result.violation or result.fine > 0)
	$Shop.speak(result.npc_reply, session.current.appearance)
	$UI/Shell/Notice/Title.text = "ШТРАФ" if result.fine > 0 else ("ПРОДАЖА" if sell else "ОТКАЗ")
	$UI/Shell/Notice/Text.text = result.reply if result.fine > 0 else ("+%d ₽" % int(result.amount) if sell else "Без продажи")
	$UI/Shell/Notice.show()
	$Audio.play_event(&"sale" if sell else &"swipe")
	if result.fine > 0:$Audio.play_event(&"fine")
	_update_customer_mood()
	$ReactionTimer.start(fine_seconds if result.fine > 0 else reaction_seconds)
	_update_hud()

func _finish_reaction() -> void:
	if session.mode != CounterShiftSession.Mode.REACTION:
		return
	$UI/Shell/Notice.hide()
	session.finish_reaction()
	$Shop.leave(departure_seconds)

func _departure_done() -> void:
	if session.mode != CounterShiftSession.Mode.LEAVING:
		return
	session.finish_departure()
	_schedule_gap()

func _photo_examined() -> void:
	if session.mode == CounterShiftSession.Mode.DESK and not session.photo_spoken:
		session.photo_spoken = true
		$Inspection.speak(session.current.line(&"photo_reply"))

func _minute_changed(datetime: Dictionary) -> void:
	$Inspection/DeskLayer/Items/Phone.set_datetime(datetime)

func _update_hud() -> void:
	$UI/Shell/Money.text = "%s ₽" % GameNumbers.short(session.gross_income - session.fines)

func _update_phase(progress: float) -> void:
	var phase := 3 if session.closing() else (2 if progress >= 0.8 else (1 if progress >= 0.45 else 0))
	if show_exact_timer:
		$UI/Shell/Status.text = "ОСТАЛОСЬ %d С" % maxi(0, int(ceil(session.duration - session.elapsed)))
	elif phase != last_phase:
		$UI/Shell/Status.text = ["", "", "Скоро закрываем кассу.", "Закрыто. Закончи обслуживание."][phase]
	last_phase = phase

func _show_results() -> void:
	$GapTimer.stop()
	$UI/Shell/Hint.hide()
	$Gestures.set_context(0)
	$Inspection.hide()
	$Shop/DialogueLayer/Dialogue.stop()
	var receipt := $UI/Shell/Results/Receipt
	receipt.get_node("Served").text = "Обслужено: %d    Продаж: %d" % [session.served, session.sales]
	receipt.get_node("RatingStars").set_rating(session.shop_rate)
	receipt.get_node("Lost").text = "Ушли, не дождавшись: %d" % session.lost_customers
	receipt.get_node("Rating").text = "Рейтинг: %.2f / 5" % (session.shop_rate * 5.0)
	receipt.get_node("Earnings").text = "%s ₽" % GameNumbers.short(session.gross_income - session.fines)
	receipt.get_node("Breakdown").text = "Выручка %s ₽  /  Штрафы %s ₽" % [GameNumbers.short(session.gross_income), GameNumbers.short(session.fines)]
	receipt.get_node("Points").text = "Тренировка — 0 постоянных очков"
	receipt.get_node("Reviews").text = "\n\n".join(session.reviews.slice(maxi(0, session.reviews.size() - 2)))
	_update_customer_mood()
	$UI/Shell/Results/Receipt/Restart.text = "В офис"
	$UI/Shell/Results.show()

func _restart() -> void:
	_start(ShiftCalendar.next_day(session.date))

func set_paused(value: bool) -> void:
	if value and session.mode in [CounterShiftSession.Mode.READY, CounterShiftSession.Mode.FINISHED]:
		return
	$Gestures.cancel()
	$UI/Shell/SwipeHint.hide()
	paused_by_minigame = value
	$UI/Shell/Pause.visible = value
	get_tree().paused = value

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and pause_when_unfocused:
		set_paused(true)

func _check_orientation() -> void:
	var dimensions := get_viewport().get_visible_rect().size
	$UI/Shell/Portrait.visible = dimensions.y > dimensions.x
	if dimensions.y > dimensions.x:
		set_paused(true)

func _fit_layout() -> void:
	$Gestures.cancel()
	$Environment.transform = $Shop.get_transform()
	# The stage keeps its authored coordinates; gestures use viewport coordinates.
	var rect := Rect2(Vector2(0, 70), Vector2(1280, 650))
	$Gestures.counter_rect = $Shop.get_global_transform() * rect
	$Gestures.counter_rect.position.x = 0
	$Gestures.counter_rect.size.x = get_viewport_rect().size.x
	$Shop.fit_routes()

func _exit_tree() -> void:
	if paused_by_minigame:
		get_tree().paused = false

func _exit_game() -> void:
	GameExit.leave(get_tree())
