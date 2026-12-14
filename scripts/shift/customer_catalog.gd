class_name CustomerCatalog
extends RefCounted

const EVENTS := ["greeting", "document_reply", "waiting_reply", "photo_reply", "sale_reply", "refusal_reply", "return_reply", "angry_reply"]
const PASSPORT_KEYS := ["first_name", "last_name", "patronymic", "birthplace", "birth_date", "starts_closed", "refusal_rating_cost", "refusal_shop_rate_cost", "patience_seconds"]
const TYPE_KEYS := ["enabled", "appearance", "texture", "photo_region", "foot_uv", "visible_height_fraction"]
const CASE_KEYS := ["type", "enabled"]

var customers: Array[ShiftCustomer] = []
var errors: PackedStringArray = []
var source_path := ""

func load_file(path: String) -> bool:
	source_path = path
	var config := ConfigFile.new()
	var result := config.load(path)
	if result != OK:
		customers.clear()
		errors = PackedStringArray(["%s: не удалось прочитать файл (%s). Проверь синтаксис в Output Godot." % [path, error_string(result)]])
		return false
	return load_config(config, path)

func load_config(config: ConfigFile, source: String = "каталог покупателей") -> bool:
	customers.clear()
	errors.clear()
	source_path = source
	var types: Dictionary = {}
	var with_cases: Dictionary = {}
	for section in config.get_sections():
		if section.begins_with("type:"):
			var id := section.trim_prefix("type:")
			if id.is_empty():
				_error(section, "", "задай идентификатор после type:")
				continue
			_validate_keys(config, section, TYPE_KEYS + PASSPORT_KEYS + EVENTS)
			if not _enabled(config, section):
				continue
			var customer := ShiftCustomer.new()
			customer.case_id = id
			customer.type_id = id
			_read_identity(config, section, customer, true)
			customer.appearance = _read_appearance(config, section)
			customer.dialogue = _read_dialogue(config, section)
			types[id] = customer
		elif not section.begins_with("case:"):
			_error(section, "", "ожидается секция [type:идентификатор] или [case:идентификатор]")
	for section in config.get_sections():
		if not section.begins_with("case:"):
			continue
		_validate_keys(config, section, CASE_KEYS + PASSPORT_KEYS)
		var type_id := _string(config, section, "type")
		with_cases[type_id] = true
		if not _enabled(config, section):
			continue
		if not config.has_section("type:" + type_id):
			_error(section, "type", "нет типа «%s»" % type_id)
			continue
		if not types.has(type_id):
			continue # Disabled types also disable their passport cases.
		var prototype: ShiftCustomer = types[type_id]
		var customer: ShiftCustomer = prototype.duplicate()
		customer.type_id = type_id
		customer.dialogue = prototype.dialogue
		customer.case_id = section.trim_prefix("case:")
		if customer.case_id.is_empty():
			_error(section, "", "задай идентификатор после case:")
		_read_identity(config, section, customer)
		customers.append(customer)
	# A new type needs no additional case section to appear in the game.
	for id in types:
		if not with_cases.has(id):
			customers.append(types[id])
	if customers.is_empty() and errors.is_empty():
		_error("", "", "нет включённых покупателей")
	if not errors.is_empty():
		customers.clear() # Never run partially loaded or silently substituted content.
	return errors.is_empty()

func _validate_keys(config: ConfigFile, section: String, allowed: Array) -> void:
	for key in config.get_section_keys(section):
		if not key in allowed:
			_error(section, key, "неизвестное поле; проверь написание")

func _enabled(config: ConfigFile, section: String) -> bool:
	var value: Variant = config.get_value(section, "enabled", true)
	if not value is bool:
		_error(section, "enabled", "ожидается true или false")
		return false
	return value

func _string(config: ConfigFile, section: String, key: String, fallback: String = "") -> String:
	var value: Variant = config.get_value(section, key, fallback)
	if not value is String:
		_error(section, key, "ожидается строка в кавычках")
		return fallback
	return value

func _read_identity(config: ConfigFile, section: String, customer: ShiftCustomer, required: bool = false) -> void:
	for key in ["first_name", "last_name", "patronymic", "birthplace"]:
		if required and key in ["first_name", "last_name"] and not config.has_section_key(section, key):
			_error(section, key, "обязательное поле")
		customer.set(key, _string(config, section, key, customer.get(key)))
	if config.has_section_key(section, "birth_date"):
		var date := _string(config, section, "birth_date")
		var parts := date.split("-")
		var valid := parts.size() == 3
		for part in parts:
			valid = valid and part.is_valid_int()
		if valid:
			var year := int(parts[0])
			var month := int(parts[1])
			var day := int(parts[2])
			var days := [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
			valid = year >= 1900 and year <= 9999 and month >= 1 and month <= 12
			if valid:
				valid = day >= 1 and day <= days[month - 1]
			if valid:
				customer.birth_year = year
				customer.birth_month = month
				customer.birth_day = day
		if not valid:
			_error(section, "birth_date", "ожидается существующая дата в формате «2005-10-28»")
	elif required:
		_error(section, "birth_date", "обязательное поле")
	if config.has_section_key(section, "starts_closed"):
		var value: Variant = config.get_value(section, "starts_closed")
		if value is bool:
			customer.starts_closed = value
		else:
			_error(section, "starts_closed", "ожидается true или false")
	if config.has_section_key(section, "patience_seconds"):
		var seconds: Variant = config.get_value(section, "patience_seconds")
		if (seconds is float or seconds is int) and is_finite(float(seconds)) and seconds > 0:
			customer.patience_seconds = float(seconds)
		else:
			_error(section, "patience_seconds", "ожидается положительное число секунд")
	if config.has_section_key(section, "refusal_rating_cost") and config.has_section_key(section, "refusal_shop_rate_cost"):
		_error(section, "refusal_shop_rate_cost", "не задавай одновременно старую и новую цену отказа")
	for key in ["refusal_rating_cost", "refusal_shop_rate_cost"]:
		if not config.has_section_key(section, key):
			continue
		var cost: Variant = config.get_value(section, key)
		var maximum := 5.0 if key == "refusal_rating_cost" else 1.0
		if (cost is float or cost is int) and is_finite(float(cost)) and cost >= 0 and cost <= maximum:
			customer.refusal_shop_rate_cost = float(cost) / maximum
			customer.refusal_rating_cost = -1.0
		else:
			_error(section, key, "ожидается число от 0 до %s" % maximum)

func _read_appearance(config: ConfigFile, section: String) -> CharacterAppearance:
	var appearance := CharacterAppearance.new()
	var path := _string(config, section, "appearance")
	if not path.is_empty():
		if ResourceLoader.exists(path) and load(path) is CharacterAppearance:
			appearance = load(path).duplicate()
		else:
			_error(section, "appearance", "не найден ресурс внешности: " + path)
	var texture_path := _string(config, section, "texture")
	if not texture_path.is_empty():
		if ResourceLoader.exists(texture_path) and load(texture_path) is Texture2D:
			appearance.texture = load(texture_path)
			appearance.photo = null # A crop of another skin must never leak into a new type.
		else:
			_error(section, "texture", "не найдена текстура: " + texture_path)
	if appearance.texture == null:
		_error(section, "texture", "укажи текстуру или ресурс appearance")
		return appearance
	if config.has_section_key(section, "photo_region"):
		var region: Variant = config.get_value(section, "photo_region")
		var bounds := Rect2(Vector2.ZERO, appearance.texture.get_size())
		if region is Rect2 and region.size.x > 0 and region.size.y > 0 and bounds.encloses(region):
			appearance.photo = AtlasTexture.new()
			appearance.photo.atlas = appearance.texture
			appearance.photo.region = region
			appearance.photo.filter_clip = true
		else:
			_error(section, "photo_region", "ожидается Rect2(x, y, ширина, высота) внутри импортированной текстуры")
	if appearance.photo == null:
		_error(section, "photo_region", "задай область портрета для паспорта")
	if config.has_section_key(section, "foot_uv"):
		var foot: Variant = config.get_value(section, "foot_uv")
		if foot is Vector2 and foot.is_finite() and foot.x >= 0 and foot.x <= 1 and foot.y >= 0 and foot.y <= 1:
			appearance.foot_uv = foot
		else:
			_error(section, "foot_uv", "ожидается Vector2(x, y) с координатами от 0 до 1")
	if config.has_section_key(section, "visible_height_fraction"):
		var fraction: Variant = config.get_value(section, "visible_height_fraction")
		if (fraction is float or fraction is int) and is_finite(float(fraction)) and fraction > 0 and fraction <= 1:
			appearance.visible_height_fraction = float(fraction)
		else:
			_error(section, "visible_height_fraction", "ожидается число больше 0 и не больше 1")
	return appearance

func _read_dialogue(config: ConfigFile, section: String) -> CustomerDialogue:
	var dialogue := CustomerDialogue.new()
	for event in EVENTS:
		if not config.has_section_key(section, event):
			continue
		var value: Variant = config.get_value(section, event)
		if not (value is Array or value is PackedStringArray):
			_error(section, event, "ожидается список строк: [\"Первая реплика\", \"Вторая реплика\"]")
			continue
		var lines := PackedStringArray()
		var seen: Dictionary = {}
		for i in value.size():
			if not value[i] is String or value[i].strip_edges().is_empty():
				_error(section, event, "вариант №%d: ожидается непустая строка" % (i + 1))
				continue
			var line: String = value[i].strip_edges()
			if not seen.has(line):
				seen[line] = true
				lines.append(line)
		dialogue.add(StringName(event), lines)
	return dialogue

func _error(section: String, key: String, message: String) -> void:
	errors.append("%s [%s] %s: %s" % [source_path, section, key, message])
