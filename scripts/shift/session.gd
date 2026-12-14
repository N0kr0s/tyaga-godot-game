class_name CounterShiftSession
extends RefCounted

enum Mode { READY, GAP, ARRIVING, COUNTER, TO_DESK, DESK, TO_COUNTER, REACTION, LEAVING, FINISHED, ANGRY }

signal shop_rate_changed(value: float)

const SERVICE_MODES := [Mode.COUNTER, Mode.TO_DESK, Mode.DESK, Mode.TO_COUNTER]
var mode := Mode.READY
var clock := ShiftClock.new()
var service_elapsed := 0.0
var waiting_spoken := false
var photo_spoken := false
var date: Dictionary = {"year": 2026, "month": 10, "day": 28}
var minimum_age := 18
var sale_income := 150
var dynamic_sales := true
var minor_fine := 3000
var fine_chance := 0.45
var rng := RandomNumberGenerator.new()
var inspected_current := false
var birthday_case_chance := 0.12
var birthday_case_gap := 4
var random_cases := true
var last_birthday_case := -4
var duration := 180.0
var elapsed := 0.0
var served := 0
var sales := 0
var fines := 0
var gross_income := 0
var shop_rate := 0.8:
	set(value):
		var bounded := clampf(value, 0.0, 1.0) if is_finite(value) else 0.8
		if shop_rate != bounded:
			shop_rate = bounded
			shop_rate_changed.emit(shop_rate)
var sale_rate_gain := 0.003
var violation_rate_cost := 0.08
var abandonment_rate_cost := 0.02
var lost_customers := 0
var patience: float:
	get:
		return clampf(1.0 - service_elapsed / maxf(current.patience_seconds, 0.01), 0.0, 1.0) if current != null else 1.0
var checks := 0
var current: ShiftCustomer
var checked_current := false
var queue: Array[ShiftCustomer] = []
var customer_number := 0
var reviews: Array[String] = []

func _init() -> void:
	rng.randomize()

func start(cases: Array[ShiftCustomer], day: Dictionary, shuffle_queue: bool = true, game_hour: int = 16, game_hours: float = 6.0) -> void:
	random_cases = shuffle_queue
	last_birthday_case = -birthday_case_gap
	date = day.duplicate()
	queue = cases.duplicate()
	if shuffle_queue:
		queue.shuffle()
	elapsed = 0.0
	served = 0
	sales = 0
	fines = 0
	gross_income = 0
	lost_customers = 0
	checks = 0
	customer_number = 0
	reviews.clear()
	clock.start(day, duration, game_hour, game_hours)
	current = null
	mode = Mode.GAP if not queue.is_empty() else Mode.FINISHED

func tick(delta: float) -> void:
	if mode not in [Mode.READY, Mode.FINISHED]:
		clock.tick(delta)
		elapsed = clock.elapsed
		date = clock.datetime()
		if mode in SERVICE_MODES:
			service_elapsed += maxf(delta, 0.0)
			if patience <= 0.0:
				abandon_current()
		if closing() and mode == Mode.GAP:
			mode = Mode.FINISHED

func closing() -> bool:
	return elapsed >= duration

func request_document() -> bool:
	if mode != Mode.COUNTER or current == null:
		return false
	mode = Mode.TO_DESK
	if not checked_current:
		checks += 1
	checked_current = true
	return true

func return_document() -> bool:
	if mode != Mode.DESK:
		return false
	mode = Mode.TO_COUNTER
	return true

func decide(sell: bool) -> Dictionary:
	if mode != Mode.COUNTER or current == null:
		return {}
	var underage := ShiftCalendar.age_on(current.birth_year, current.birth_month, current.birth_day, date) < minimum_age
	var npc_reply := current.line(&"sale_reply" if sell else &"refusal_reply")
	var result := {"amount": 0, "fine": 0, "sold": sell, "reply": npc_reply, "npc_reply": npc_reply, "customer": customer_number, "violation": underage and sell}
	served += 1
	if sell:
		sales += 1
		result.amount = rng.randi_range(100, int(floor(200+300*shop_rate))) if dynamic_sales else sale_income
		gross_income += int(result.amount)
		if underage:
			if rng.randf() < fine_chance:
				fines += minor_fine
				result.fine = minor_fine
			shop_rate -= violation_rate_cost
			result.reply = "Продажа несовершеннолетнему. Штраф: %d ₽.\nПокупатель №%d · дата рождения %02d.%02d.%04d" % [minor_fine, customer_number, current.birth_day, current.birth_month, current.birth_year]
			reviews.append("Контроль продаж: зафиксирована продажа несовершеннолетнему.")
		else:
			shop_rate += sale_rate_gain
			reviews.append("«Обслужили спокойно. Спасибо!»")
	elif not inspected_current or not underage:
		shop_rate -= current.refusal_cost()
		reviews.append("«В продаже отказали, хотя с возрастом всё в порядке».")
	else:
		reviews.append("«Без подтверждения возраста продажу не провели».")
	mode = Mode.REACTION
	return result

func abandon_current() -> bool:
	if mode not in SERVICE_MODES or current == null:
		return false
	mode = Mode.ANGRY
	lost_customers += 1
	shop_rate -= abandonment_rate_cost
	reviews.append("«Не дождался обслуживания и ушёл».")
	return true

func finish_anger() -> void:
	if mode == Mode.ANGRY:
		mode = Mode.LEAVING

func gap_multiplier(low: float = 3.0, high: float = 0.6) -> float:
	if shop_rate <= 0.8:
		return lerpf(low, 1.0, smoothstep(0.0, 0.8, shop_rate))
	return lerpf(1.0, high, smoothstep(0.8, 1.0, shop_rate))

func finish_reaction() -> void:
	if mode == Mode.REACTION:
		mode = Mode.LEAVING

func finish_departure() -> void:
	if mode != Mode.LEAVING:
		return
	current = null
	mode = Mode.FINISHED if closing() else Mode.GAP

func begin_arrival() -> bool:
	if mode != Mode.GAP or closing() or queue.is_empty():
		if mode == Mode.GAP and closing():
			mode = Mode.FINISHED
		return false
	current = queue[customer_number % queue.size()]
	customer_number += 1
	_maybe_birthday_case()
	checked_current = false
	inspected_current = false
	service_elapsed = 0.0
	waiting_spoken = false
	photo_spoken = false
	mode = Mode.ARRIVING
	return true

func finish_arrival() -> void:
	if mode == Mode.ARRIVING:
		mode = Mode.COUNTER

func finish_transfer() -> void:
	if mode == Mode.TO_DESK:
		mode = Mode.DESK
	elif mode == Mode.TO_COUNTER:
		mode = Mode.COUNTER

func _maybe_birthday_case() -> void:
	if not random_cases or customer_number - last_birthday_case <= birthday_case_gap:
		return
	var age := ShiftCalendar.age_on(current.birth_year, current.birth_month, current.birth_day, date)
	if age < 15 or age > 30 or rng.randf() >= birthday_case_chance:
		return
	var offsets := [-1, -1, 0, 1]
	var day_offset: int = offsets[rng.randi_range(0, offsets.size() - 1)]
	var today := {"year": date.year, "month": date.month, "day": date.day, "hour": 12, "minute": 0, "second": 0}
	var birthday := Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_dict(today) + day_offset * 86400)
	var variant: ShiftCustomer = current.duplicate()
	variant.dialogue = current.dialogue
	variant.type_id = current.type_id
	variant.birth_year = int(birthday.year) - minimum_age
	variant.birth_month = birthday.month
	variant.birth_day = birthday.day
	if variant.birth_month == 2 and variant.birth_day == 29 and not (variant.birth_year % 4 == 0 and (variant.birth_year % 100 != 0 or variant.birth_year % 400 == 0)):
		variant.birth_day = 28
	variant.case_id += "_birthday"
	current = variant
	last_birthday_case = customer_number
