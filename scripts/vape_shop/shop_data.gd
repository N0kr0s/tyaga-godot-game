extends RefCounted
## Deterministic content shared by the game, catalog and headless tests.

const SHIFT_DATE := "21.10.2026"
const SHIFT_SECONDS := 90.0
const AGE_LIMIT := 18
const RULE_ID := "mango_disposable_v1"
const RULE_TEXT := "Манговые одноразки запрещены.\nЖидкости с манго и другие устройства разрешены."
const CATEGORIES := ["Жидкости", "Устройства", "Расходники"]
const FLAVORS := ["Манго", "Клубника", "Мята", "Арбуз", "Лесные ягоды", "Дыня"]
const HEROES := [
	{"id": "yan", "name": "Яни Бокс", "role": "Найти подход к каждому", "ability": "Уточнить замену", "description": "Уточнение занимает 2 секунды и открывает дополнительную замену, если клиент готов договориться."},
	{"id": "nokros", "name": "Нокросс", "role": "Поймать свой ритм", "ability": "Разгон · 10 секунд", "description": "После серии ×3: 10 секунд двойного бонуса серии, короче передышки и на 25% меньше терпения у новых клиентов. Ошибка прерывает разгон."},
	{"id": "glak", "name": "Глак", "role": "Зафиксировать удачный момент", "ability": "Фото · 2 кадра", "description": "До решения: бонус 100 + 20 × серия за успех или дополнительные −75 за ошибку. Всего 2 кадра за смену."},
]


static func catalog(include_stress: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for flavor in FLAVORS:
		for strength in ["2%", "0%"]:
			result.append({"id": "liquid_%s_%s" % [FLAVORS.find(flavor), strength.left(1)], "name": flavor, "category": "Жидкости", "flavor": flavor, "strength": strength, "format": "Жидкость", "compat": "", "price": 300, "icon": "liquid_%s" % FLAVORS.find(flavor), "detail": "30 мл · %s" % ("без никотина" if strength == "0%" else "солевой состав")})
	result.append({"id": "liquid_watermelon_3", "name": "Арбуз", "category": "Жидкости", "flavor": "Арбуз", "strength": "3%", "format": "Жидкость", "compat": "", "price": 320, "icon": "liquid_3", "detail": "30 мл · летний вкус"})
	for flavor in ["Манго", "Мята", "Клубника", "Дыня"]:
		result.append({"id": "disposable_%s" % FLAVORS.find(flavor), "name": "ТЯГА GO · " + flavor, "category": "Устройства", "flavor": flavor, "strength": "2%", "format": "Одноразка", "compat": "", "price": 650, "icon": "device", "detail": "Одноразка · 1500 затяжек"})
	for system in ["ECHO", "NOVA", "MINI"]:
		result.append({"id": "pod_" + system.to_lower(), "name": "ТЯГА " + system, "category": "Устройства", "flavor": "", "strength": "", "format": "POD-система", "compat": system, "price": 1200, "icon": "pod", "detail": "POD-система · " + system})
		for resistance in ["0.8 Ω", "1.2 Ω"]:
			result.append({"id": "cartridge_%s_%s" % [system.to_lower(), resistance.left(1)], "name": "Картридж " + system, "category": "Расходники", "flavor": "", "strength": "", "format": "Картридж", "compat": system, "price": 250, "icon": "cartridge", "detail": "%s · %s" % [system, resistance]})
	if include_stress:
		var file := FileAccess.open("res://data/vape_shop/catalog_stress.json", FileAccess.READ)
		if file:
			var fixtures: Array = JSON.parse_string(file.get_as_text())
			for item in fixtures:
				result.append(item)
	return result


static func matches(product: Dictionary, conditions: Dictionary) -> bool:
	for key in conditions:
		if product.get(key, "") != conditions[key]:
			return false
	return not product.get("fixture", false)


static func prohibited(product: Dictionary) -> bool:
	return product.get("format", "") == "Одноразка" and product.get("flavor", "") == "Манго"


static func age_on_shift(birth: String) -> int:
	# ISO dates, evaluated on the fixed and always visible shift date.
	var parts := birth.split("-")
	var age := 2026 - int(parts[0])
	if int(parts[1]) > 10 or (int(parts[1]) == 10 and int(parts[2]) > 21):
		age -= 1
	return age


static func cases() -> Array[Dictionary]:
	return [
		make_case("Саша", "Жидкость с манго, 2%. Самую обычную.", {"category": "Жидкости", "flavor": "Манго", "strength": "2%"}, "2001-04-12", true),
		make_case("Маша", "Клубнику без никотина, пожалуйста.", {"category": "Жидкости", "flavor": "Клубника", "strength": "0%"}, "2000-07-03", true),
		make_case("Денис", "Нужна POD-система ECHO. Без жидкости.", {"format": "POD-система", "compat": "ECHO"}, "1997-03-10", true),
		make_case("Лера", "Картридж для ECHO. Сопротивление любое.", {"format": "Картридж", "compat": "ECHO"}, "2003-08-11", true),
		make_case("Артём", "Мятную жидкость, 2%. Документ с собой.", {"category": "Жидкости", "flavor": "Мята", "strength": "2%"}, "2008-10-21"),
		make_case("Кирилл", "Лесные ягоды, жидкость 2%. Вот паспорт.", {"category": "Жидкости", "flavor": "Лесные ягоды", "strength": "2%"}, "2010-06-04"),
		make_case("Ника", "Одноразку с манго, 2%. Если нельзя — мятную одноразку, тоже 2%.", {"format": "Одноразка", "flavor": "Манго", "strength": "2%"}, "2000-09-10", true, [{"format": "Одноразка", "flavor": "Мята", "strength": "2%"}]),
		make_case("Илья", "Только манговую одноразку, 2%. Другие вкусы не хочу.", {"format": "Одноразка", "flavor": "Манго", "strength": "2%"}, "1999-02-15", true),
		make_case("Ася", "Картридж NOVA. Любое сопротивление, главное — совместимость.", {"format": "Картридж", "compat": "NOVA"}, "2002-05-19"),
		make_case("Женя", "Жидкость с дыней, 2%. Завтра день рождения!", {"category": "Жидкости", "flavor": "Дыня", "strength": "2%"}, "2008-10-22"),
		make_case("Паша", "Нужна POD-система NOVA.", {"format": "POD-система", "compat": "NOVA"}, "1995-12-30"),
		make_case("Соня", "Арбузную жидкость, именно 3%.", {"category": "Жидкости", "flavor": "Арбуз", "strength": "3%"}, "2004-01-09"),
		make_case("Олег", "Жидкость с манго, 4%. Если нет — возьму манго 2%.", {"category": "Жидкости", "flavor": "Манго", "strength": "4%"}, "1998-03-02", true, [{"category": "Жидкости", "flavor": "Манго", "strength": "2%"}]),
		make_case("Тим", "Клубничную одноразку, 2%. Документа с собой нет.", {"format": "Одноразка", "flavor": "Клубника", "strength": "2%"}, "2002-09-04", false, [], false),
		make_case("Вика", "Манговую одноразку, 2%. Может, договоримся?", {"format": "Одноразка", "flavor": "Манго", "strength": "2%"}, "2001-01-17", true, [], true, {"format": "Одноразка", "flavor": "Клубника", "strength": "2%"}),
	]


static func make_case(customer: String, request: String, wanted: Dictionary, birth: String, verified: bool = false, alternatives: Array = [], document: bool = true, yan_alternative: Dictionary = {}) -> Dictionary:
	return {"customer": customer, "request": request, "wanted": wanted, "birth": birth, "verified": verified, "alternatives": alternatives, "document": document, "yan_alternative": yan_alternative, "patience": 22.0 if verified else 26.0}
