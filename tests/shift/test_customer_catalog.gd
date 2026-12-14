extends SceneTree

var checks := 0
var failures: PackedStringArray = []

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func example_config() -> ConfigFile:
	var config := ConfigFile.new()
	var section := "type:new_buyer"
	config.set_value(section, "texture", "res://assets/shift/characters/01.png")
	config.set_value(section, "photo_region", Rect2(254, 12, 270, 308))
	config.set_value(section, "first_name", "Тест")
	config.set_value(section, "last_name", "Покупатель")
	config.set_value(section, "birth_date", "2000-02-29")
	config.set_value(section, "greeting", ["Привет!", "Добрый вечер!"])
	return config

func _run() -> void:
	var catalog := CustomerCatalog.new()
	check(catalog.load_file("res://data/shift/customers.cfg"), "Live customer document loads: " + "; ".join(catalog.errors))
	check(catalog.customers.size() == 12, "Migration preserves twelve passport cases")
	if catalog.customers.size() != 12:
		quit(1)
		return
	check(catalog.customers[0].dialogue == catalog.customers[6].dialogue, "Cases of a type share dialogue history")
	check(catalog.customers[0].dialogue != catalog.customers[1].dialogue, "Different types have independent pools")
	check(catalog.customers[1].birth_year == 2009 and catalog.customers[7].birth_year == 2008, "Authored ages remain intact")
	check(catalog.customers[0].appearance.texture.resource_path.ends_with("01.png"), "Type texture is assigned")
	var config := example_config()
	check(catalog.load_config(config), "Type needs no separate passport case")
	check(catalog.customers.size() == 1 and catalog.customers[0].type_id == "new_buyer", "New type automatically joins queue")
	check(catalog.customers[0].birth_day == 29, "Leap-day identity accepted")
	var buyer := catalog.customers[0]
	var first := buyer.line(&"greeting")
	check(buyer.line(&"greeting") != first, "Two greeting variants alternate without immediate repeats")
	check(buyer.line(&"greeting") == first, "Pool boundary also avoids immediate repeat")
	check(buyer.line(&"waiting_reply") == buyer.waiting_reply, "Missing event uses legacy fallback")
	config.set_value("type:new_buyer", "greeting", [])
	check(catalog.load_config(config) and catalog.customers[0].line(&"greeting").is_empty(), "Empty list intentionally silences event")
	config.set_value("type:new_buyer", "greeting", ["Привет", " Привет ", "Ещё привет"])
	check(catalog.load_config(config), "Repeated phrases are cleaned at load")
	check(catalog.customers[0].dialogue.pools[&"greeting"].lines.size() == 2, "Duplicate wording does not break no-repeat rule")
	var long_line := "Длинная авторская реплика. ".repeat(300)
	config.set_value("type:new_buyer", "greeting", [long_line])
	check(catalog.load_config(config) and catalog.customers[0].line(&"greeting") == long_line.strip_edges(), "Author text is not truncated by catalog")
	var lines: Array[String] = []
	for i in 1000:
		lines.append("Авторское приветствие №%d" % i)
	config.set_value("type:new_buyer", "greeting", lines)
	var parsed := ConfigFile.new()
	check(parsed.parse(config.encode_to_text()) == OK, "Thousand-variant document parses in native CFG format")
	var start := Time.get_ticks_usec()
	check(catalog.load_config(parsed), "Thousand variants load without cap")
	var load_usec := Time.get_ticks_usec() - start
	buyer = catalog.customers[0]
	var all_unique := true
	var boundary_ok := true
	var previous := ""
	start = Time.get_ticks_usec()
	for cycle in 10:
		var seen: Dictionary = {}
		for i in 1000:
			var line := buyer.line(&"greeting")
			all_unique = all_unique and not seen.has(line)
			boundary_ok = boundary_ok and line != previous
			seen[line] = true
			previous = line
	check(all_unique, "All thousand variants used once per cycle over ten cycles")
	check(boundary_ok, "No immediate repeats across all cycle boundaries")
	print("CATALOG TIMING: load 1000 lines = %d us; 10000 draws = %d us" % [load_usec, Time.get_ticks_usec() - start])
	config = example_config()
	config.set_value("case:one", "type", "new_buyer")
	config.set_value("case:one", "birth_date", "2009-04-12")
	config.set_value("case:two", "type", "new_buyer")
	check(catalog.load_config(config) and catalog.customers.size() == 2, "Explicit passport cases replace automatic default case")
	var session := CounterShiftSession.new()
	session.fine_chance = 1.0
	session.start(catalog.customers, {"year": 2026, "month": 10, "day": 28}, false)
	session.begin_arrival()
	session.finish_arrival()
	var result := session.decide(true)
	check(result.fine == 3000 and result.npc_reply == session.current.sale_reply, "Catalog buyer retains explicit minor fine and NPC reply")
	config.set_value("case:one", "enabled", false)
	config.set_value("case:two", "enabled", false)
	check(not catalog.load_config(config) and catalog.customers.is_empty(), "Disabled cases do not respawn automatic default")
	config = example_config()
	config.set_value("type:new_buyer", "greetng", ["Опечатка"])
	check(not catalog.load_config(config) and catalog.customers.is_empty(), "Unknown key rejects partial catalog")
	check("greetng" in " ".join(catalog.errors), "Error identifies misspelled field")
	config = example_config()
	config.set_value("type:new_buyer", "birth_date", "2009-02-29")
	check(not catalog.load_config(config), "Impossible birthday rejected")
	config = example_config()
	config.set_value("type:new_buyer", "texture", "res://assets/shift/characters/missing.png")
	check(not catalog.load_config(config), "Missing texture identified before spawning")
	config = example_config()
	config.set_value("type:new_buyer", "photo_region", Rect2(99999, 0, 100, 100))
	check(not catalog.load_config(config), "Out-of-bounds passport crop rejected")
	config = example_config()
	config.set_value("type:new_buyer", "greeting", "Forgot brackets")
	check(not catalog.load_config(config), "String instead of list rejected")
	config = example_config()
	config.set_value("type:new_buyer", "greeting", ["Valid", 123])
	check(not catalog.load_config(config) and "№2" in " ".join(catalog.errors), "Invalid list item reports its index")
	config = example_config()
	config.set_value("case:broken", "type", "missing_type")
	check(not catalog.load_config(config), "Missing case type rejected")
	var game = load("res://scenes/shift/shift.tscn").instantiate()
	game.fine_chance = 1.0
	game.progress_path = ""
	game.auto_start = true
	game.pause_when_unfocused = false
	game.shuffle_customers = false
	root.add_child(game)
	await process_frame
	check(game.catalog.errors.is_empty() and game.customers.size() == 12, "Actual game scene uses live catalog")
	game.get_node("GapTimer").stop()
	game._begin_arrival()
	game.get_node("Shop/Customer/Motion").advance(game.arrival_seconds + 0.01)
	check(game.get_node("Shop/DialogueLayer/Dialogue/Text").text == "Здравствуйте. Жидкость с ягодами есть?", "Catalog greeting reaches existing dialogue scene")
	game._on_document()
	game.get_node("TransferTimer").stop()
	game._finish_transfer()
	check(game.get_node("Inspection/DeskLayer/Items/Passport/Open/Fields/BirthDate").text == "28.10.2005", "Catalog identity reaches passport")
	var dialogue = game.get_node("Inspection/DialogueLayer/Dialogue")
	dialogue.say("")
	check(not dialogue.visible and not dialogue.typing, "Intentional silence hides bubble and stops typing")
	game.queue_free()
	await process_frame
	print("CUSTOMER CATALOG CHECKS: %d passed, %d failed" % [checks - failures.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)
