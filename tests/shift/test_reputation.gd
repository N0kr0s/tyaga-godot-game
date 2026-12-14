extends SceneTree
var checks := 0
var failed := 0
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failed += 1
		push_error(message)
func buyer(minor: bool, inspected: bool) -> CounterShiftSession:
	var model := CounterShiftSession.new()
	var customer: ShiftCustomer = load("res://data/shift/case_02.tres" if minor else "res://data/shift/case_01.tres")
	model.start([customer], {"year":2026,"month":10,"day":28}, false)
	model.begin_arrival()
	model.finish_arrival()
	model.inspected_current = inspected
	return model
func _initialize(): call_deferred("run")
func run():
	for minor in [true, false]:
		var m := buyer(minor, false)
		m.decide(false)
		check(is_equal_approx(m.shop_rate, 0.77), "Uninspected refusal loses reputation regardless of hidden age")
	var m := buyer(false, true)
	m.decide(false)
	check(is_equal_approx(m.shop_rate,0.77), "Adult refusal after inspection loses reputation")
	m = buyer(true, true)
	m.decide(false)
	check(is_equal_approx(m.shop_rate,0.8), "Verified minor refusal remains justified")
	m = buyer(true, false)
	m.fine_chance = 0
	var result := m.decide(true)
	check(result.fine == 0 and m.fines == 0, "Zero probability never charges fine")
	check(result.violation and is_equal_approx(m.shop_rate,0.72), "Unfined violation still attracts police and loses reputation")
	m = buyer(true, false)
	m.fine_chance = 1
	result = m.decide(true)
	check(result.fine == 3000 and m.fines == 3000, "Certain fine charged exactly once")
	check(m.decide(true).is_empty() and m.fines == 3000, "Repeated input cannot roll another fine")
	var rare := CounterShiftSession.new()
	rare.rng.seed = 817
	rare.birthday_case_chance = 1.0
	var original: ShiftCustomer = load("res://data/shift/case_01.tres")
	rare.start([original], {"year":2026,"month":10,"day":28}, true)
	var last := -10
	var spaced := true
	var dates: Dictionary = {}
	for visit in 100:
		rare.begin_arrival()
		if rare.current.case_id.ends_with("_birthday"):
			spaced = spaced and visit - last >= 5
			last = visit
			dates[rare.current.birth_day] = true
			rare.inspected_current = true
			var expected := 18 if rare.current.birth_day <= 28 else 17
			check(ShiftCalendar.age_on(rare.current.birth_year, rare.current.birth_month, rare.current.birth_day, rare.date) == expected, "Birthday trap has fair exact age")
		rare.finish_arrival()
		rare.decide(false)
		rare.finish_reaction()
		rare.finish_departure()
	check(spaced and dates.has(27) and dates.has(28) and dates.has(29), "Rare birthdays include yesterday, today, tomorrow and respect cooldown")
	check(original.birth_year == 2005, "Birthday variants never mutate source identity")
	var environment = load("res://scenes/shift/environment.tscn").instantiate()
	root.add_child(environment)
	environment.apply_progress(0.0)
	check(not environment.get_node("Lamp").enabled and not environment.get_node("Window").enabled, "Daytime customer lights disabled")
	environment.apply_progress(0.8)
	check(environment.get_node("Lamp").energy > 0 and environment.get_node("Lamp").energy < environment.lamp_energy, "Night light fades in smoothly")
	environment.apply_progress(1.0)
	check(is_equal_approx(environment.get_node("Lamp").energy, environment.lamp_energy), "Night lighting reaches target")
	environment.free()
	print("REPUTATION CHECKS: %d passed, %d failed" % [checks-failed,failed])
	quit(failed)
