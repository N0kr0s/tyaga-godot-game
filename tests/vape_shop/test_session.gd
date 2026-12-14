extends SceneTree

const Data = preload("res://scripts/vape_shop/shop_data.gd")
const Session = preload("res://scripts/vape_shop/shop_session.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	test_content()
	test_sales()
	test_documents()
	test_refusals_and_substitutions()
	test_timing()
	test_abilities()
	print("Vape shop: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func at_case(index: int, hero: String = "yan") -> RefCounted:
	var game := Session.new()
	game.start(hero)
	game.index = index - 1
	game.next_customer()
	return game


func product(game: RefCounted, id: String) -> Dictionary:
	for item in game.products:
		if item.id == id:
			return item
	push_error("Missing product " + id)
	return {}


func test_content() -> void:
	check(Data.catalog().size() == 26, "26 authored products")
	check(Data.catalog(true).size() == 96, "96 positions in stress catalog")
	var ids: Dictionary = {}
	for item in Data.catalog(true):
		check(not ids.has(item.id), "Unique product id " + item.id)
		ids[item.id] = true
	check(Data.age_on_shift("2008-10-21") == 18, "18th birthday is eligible")
	check(Data.age_on_shift("2008-10-22") == 17, "Birthday tomorrow is still underage")
	check(Data.age_on_shift("2008-10-20") == 18, "Birthday yesterday is eligible")
	check(not Data.prohibited({"format": "Жидкость", "flavor": "Манго"}), "Mango liquids are allowed")
	check(Data.prohibited({"format": "Одноразка", "flavor": "Манго"}), "Only mango disposable is restricted")
	for i in Data.cases().size():
		var game = at_case(i)
		game.inspect_document()
		var solvable := false
		for reason in ["age", "document", "rule", "stock"]:
			solvable = solvable or game.refusal_valid(reason)
		if game.current.document and Data.age_on_shift(game.current.birth) >= 18:
			for conditions in game.allowed_conditions():
				for item in game.products:
					solvable = solvable or (Data.matches(item, conditions) and not Data.prohibited(item))
		check(solvable, "Prepared case %d has a legal outcome" % i)
	var fixture: Dictionary = Data.catalog(true).back()
	check(not Data.matches(fixture, {"category": fixture.category}), "Stress fixtures never become valid answers")


func test_sales() -> void:
	var game = at_case(0)
	game.choose(product(game, "liquid_0_2"))
	check(game.score == 0 and game.sales == 0, "Selection alone is not a sale")
	game.sell()
	check(game.sales == 1 and game.score == 130 and game.combo == 1, "First correct sale = 100 + 30 speed")
	game.sell()
	check(game.sales == 1, "Double confirmation cannot duplicate sale")
	game.tick(0.8)
	check(game.index == 1 and game.selected.is_empty(), "New customer clears purchase")
	game.choose(product(game, "liquid_0_2"))
	game.sell()
	check(game.mistakes.size() == 1 and game.combo == 0 and game.score == 130, "Wrong product resets series, no reward")
	game = at_case(8)
	game.inspect_document()
	game.choose(product(game, "cartridge_nova_1"))
	game.sell()
	check(game.sales == 1, "Any compatible cartridge is accepted")
	game = at_case(8)
	game.inspect_document()
	game.choose(product(game, "cartridge_echo_1"))
	game.sell()
	check(game.sales == 0 and game.mistakes.size() == 1, "Incompatible cartridge rejected")


func test_documents() -> void:
	var game = at_case(4)
	game.score = 200
	game.choose(product(game, "liquid_2_2"))
	game.sell()
	check(game.score == 50 and game.sales == 0, "Unverified age costs 150")
	game = at_case(4)
	game.inspect_document()
	game.choose(product(game, "liquid_2_2"))
	game.sell()
	check(game.sales == 1, "Adult after document inspection can buy")
	game = at_case(5)
	game.inspect_document()
	game.choose(product(game, "liquid_4_2"))
	game.sell()
	check(game.score == 0 and game.mistakes.size() == 1, "Underage sale is a violation, score cannot be negative")
	game = at_case(13)
	game.inspect_document()
	game.choose(product(game, "disposable_1"))
	game.sell()
	check(game.sales == 0, "Inspected absent document never verifies age")


func test_refusals_and_substitutions() -> void:
	var game = at_case(5)
	check(not game.refusal_valid("age"), "Age refusal needs an inspected document")
	game.inspect_document()
	game.refuse("age")
	check(game.refusals == 1 and game.combo == 1 and game.score == 110, "Correct age refusal is rewarded")
	game = at_case(13)
	game.inspect_document()
	game.refuse("document")
	check(game.refusals == 1, "Missing-document refusal")
	game = at_case(6)
	game.choose(product(game, "disposable_2"))
	game.sell()
	check(game.sales == 1, "Explicitly accepted mint substitution")
	game = at_case(6)
	game.refuse("rule")
	check(game.refusals == 1, "Can quickly refuse restricted request despite optional substitute")
	game = at_case(7)
	game.choose(product(game, "liquid_0_2"))
	game.sell()
	check(game.sales == 0, "Liquid is not a replacement for a disposable")
	game = at_case(7)
	game.choose(product(game, "disposable_0"))
	game.sell()
	check(game.sales == 0 and game.mistakes.size() == 1, "Prohibited selected item cannot be sold")
	game = at_case(12)
	check(not game.refusal_valid("stock"), "Cannot refuse stock when an explicit substitute exists")
	game.current.alternatives = []
	check(game.refusal_valid("stock"), "Out-of-stock reason is valid if no substitute exists")
	game = at_case(0)
	game.refuse("rule")
	check(game.refusals == 0 and game.mistakes.size() == 1, "Arbitrary refusal is an error")


func test_timing() -> void:
	var game = at_case(0)
	game.paused = true
	game.tick(50)
	check(game.time_left == 90 and game.patience == game.patience_limit, "Pause freezes both timers")
	game.paused = false
	game.inspect_document()
	game.tick(1)
	check(game.time_left == 89 and game.patience == game.patience_limit - 1, "Document inspection does not pause")
	game.tick(22)
	check(game.running and game.mistakes.size() == 1 and game.combo == 0, "Patience timeout is an error, shift continues")
	game = at_case(0)
	game.choose(product(game, "liquid_0_2"))
	game.time_left = 0.2
	game.tick(1)
	check(not game.running and game.sales == 0 and game.mistakes.is_empty(), "Shift ends without penalty for pending purchase")
	game.sell()
	check(game.sales == 0, "No sale after shift closes")
	check(game.report().accuracy == 0, "Empty report never divides by zero")


func test_abilities() -> void:
	var game = at_case(14, "yan")
	game.ability()
	check(game.clarified and game.time_left == 88 and game.allowed_conditions().size() == 2, "Yan reveals declared alternative at 2 second cost")
	game.choose(product(game, "disposable_1"))
	game.sell()
	check(game.sales == 1, "Revealed Yan substitution accepted")
	game = at_case(5, "yan")
	game.ability()
	game.inspect_document()
	game.choose(product(game, "liquid_4_2"))
	game.sell()
	check(game.sales == 0, "Ability does not bypass age")
	game = at_case(0, "nokros")
	game.ability()
	check(game.rush_left == 0, "Rush requires a series")
	game.combo = 3
	game.ability()
	game.next_customer()
	check(game.rush_left == 10 and game.patience_limit == 16.5, "Rush shortens new customer patience by 25 percent")
	game.choose(product(game, "liquid_1_0"))
	game.sell()
	check(game.score == 190, "Rush doubles series bonus")
	game.tick(0.3)
	game.refuse("rule")
	check(game.rush_left == 0 and game.combo == 0, "Mistake stops rush")
	game = at_case(0, "glak")
	game.ability()
	check(game.photos_left == 2, "Photo needs selected purchase")
	game.choose(product(game, "liquid_0_2"))
	game.ability()
	game.ability()
	check(game.photos_left == 1 and game.photo_armed, "Photo cannot consume duplicate frame")
	game.sell()
	check(game.score == 230, "Photo rewards successful service")
	game.tick(0.8)
	game.choose(product(game, "liquid_0_2"))
	game.ability()
	game.sell()
	check(game.score == 155 and game.photos_left == 0, "Photo error incurs extra 75 penalty")
	game = at_case(0, "glak")
	game.choose(product(game, "liquid_0_2"))
	game.ability()
	game.choose(product(game, "liquid_1_2"))
	check(not game.photo_armed and game.photos_left == 1, "Changing prepared purchase cancels consumed photo")
