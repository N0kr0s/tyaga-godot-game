extends RefCounted
## Rules and timing have no dependency on scene nodes or PlayerData.

signal changed
signal clock_changed
signal feedback(message: String, success: bool)
signal finished

const Data = preload("res://scripts/vape_shop/shop_data.gd")
var products: Array[Dictionary] = Data.catalog()
var sequence: Array[Dictionary] = Data.cases()
var hero := "yan"
var running := false
var paused := false
var time_left := Data.SHIFT_SECONDS
var patience := 0.0
var patience_limit := 1.0
var service_elapsed := 0.0
var transition := 0.0
var index := -1
var current: Dictionary = {}
var selected: Dictionary = {}
var document_checked := false
var clarified := false
var photo_armed := false
var photos_left := 2
var rush_left := 0.0
var score := 0
var combo := 0
var best_combo := 0
var sales := 0
var refusals := 0
var mistakes: Array[String] = []


func start(character: String, stress: bool = false) -> void:
	hero = character
	products = Data.catalog(stress)
	time_left = Data.SHIFT_SECONDS
	index = -1
	score = 0
	combo = 0
	best_combo = 0
	sales = 0
	refusals = 0
	mistakes.clear()
	photos_left = 2
	rush_left = 0.0
	transition = 0.0
	paused = false
	running = true
	next_customer()


func next_customer() -> void:
	if not running:
		return
	index += 1
	current = sequence[index % sequence.size()].duplicate(true)
	selected = {}
	document_checked = bool(current.verified)
	clarified = false
	photo_armed = false
	service_elapsed = 0.0
	patience_limit = float(current.patience) * (0.75 if rush_left > 0 else 1.0)
	patience = patience_limit
	changed.emit()


func tick(delta: float) -> void:
	if not running or paused:
		return
	time_left = maxf(0.0, time_left - delta)
	rush_left = maxf(0.0, rush_left - delta)
	if time_left <= 0:
		end_shift()
		return
	if transition > 0:
		transition = maxf(0.0, transition - delta)
		if transition <= 0:
			next_customer()
	else:
		service_elapsed += delta
		patience = maxf(0.0, patience - delta)
		if patience <= 0:
			resolve(false, "Покупатель ушёл: закончилось терпение.")
	clock_changed.emit()


func can_act() -> bool:
	return running and not paused and transition <= 0 and not current.is_empty()


func choose(product: Dictionary) -> void:
	if can_act():
		if photo_armed and selected.get("id", "") != product.get("id", ""):
			photo_armed = false
			feedback.emit("Фото отменено: покупка изменена. Кадр потрачен.", false)
		selected = product
		changed.emit()


func inspect_document() -> void:
	if can_act():
		document_checked = true
		changed.emit()


func allowed_conditions() -> Array:
	var conditions: Array = [current.wanted]
	conditions.append_array(current.alternatives)
	if clarified and not current.yan_alternative.is_empty():
		conditions.append(current.yan_alternative)
	return conditions


func sell() -> void:
	if not can_act() or selected.is_empty():
		return
	if not document_checked:
		resolve(false, "Возраст не подтверждён. Сначала запросите паспорт.", 150)
		return
	if not current.document:
		resolve(false, "Нет документа — возраст подтвердить нельзя.", 150)
		return
	if Data.age_on_shift(current.birth) < Data.AGE_LIMIT:
		resolve(false, "Покупателю %d лет. Продажа разрешена с 18." % Data.age_on_shift(current.birth), 150)
		return
	if Data.prohibited(selected):
		resolve(false, "Манговые одноразки запрещены правилом смены.", 150)
		return
	for conditions in allowed_conditions():
		if Data.matches(selected, conditions):
			sales += 1
			resolve(true, "Верный подбор. Покупатель доволен!", 0, 100)
			return
	resolve(false, "Не подходит. Запрос: %s. Выбрано: %s." % [describe(current.wanted), describe(selected)])


func describe(item: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in ["format", "flavor", "strength", "compat"]:
		if not str(item.get(key, "")).is_empty():
			parts.append(str(item[key]))
	if not item.has("format") and item.has("category"):
		parts.insert(0, str(item.category))
	return " · ".join(parts)


func refusal_valid(reason: String) -> bool:
	match reason:
		"age":
			return document_checked and current.document and Data.age_on_shift(current.birth) < Data.AGE_LIMIT
		"document":
			return document_checked and not current.document
		"rule":
			return Data.prohibited(current.wanted)
		"stock":
			# An explicitly accepted substitution means service is still possible.
			for conditions in allowed_conditions():
				for product in products:
					if Data.matches(product, conditions) and not Data.prohibited(product):
						return false
			return not Data.prohibited(current.wanted)
	return false


func refuse(reason: String) -> void:
	if not can_act():
		return
	if refusal_valid(reason):
		refusals += 1
		resolve(true, "Обоснованный отказ. Всё по правилам.", 0, 80)
	else:
		var explanation := "Эта причина отказа не подтверждена."
		match reason:
			"age", "document":
				explanation = "Сначала запросите документ: причина отказа не подтверждена."
				if document_checked:
					explanation = "По документу покупателю %d лет; возрастной отказ неверен." % Data.age_on_shift(current.birth) if current.document else "Документа нет. Выберите причину «Нет документа»."
			"rule":
				explanation = "Правило запрещает только манговые одноразки. Этот запрос разрешён."
			"stock":
				explanation = "В каталоге есть допустимый товар или согласованная замена."
		resolve(false, explanation)


func ability() -> void:
	if not can_act():
		return
	match hero:
		"yan":
			if clarified:
				return
			clarified = true
			tick(2.0)
			if can_act():
				feedback.emit("Клиент согласен на клубничную одноразку 2%." if not current.yan_alternative.is_empty() else "Уточнили: других допустимых замен нет.", true)
		"nokros":
			if combo < 3 or rush_left > 0:
				return
			rush_left = 10.0
			feedback.emit("Разгон: двойной бонус серии. У новых клиентов меньше терпения.", true)
		"glak":
			if photos_left <= 0 or photo_armed or selected.is_empty():
				return
			photos_left -= 1
			photo_armed = true
			feedback.emit("Кадр готов: +%d за успех / −75 дополнительно за ошибку." % (100 + 20 * combo), true)
	changed.emit()


func resolve(success: bool, message: String, penalty: int = 0, base: int = 0) -> void:
	var change := 0
	if success:
		var speed := maxi(0, int(30.0 - 3.0 * service_elapsed))
		var series := mini(combo, 3) * 10 * (2 if rush_left > 0 else 1)
		change = base + speed + series + (100 + 20 * combo if photo_armed else 0)
		combo += 1
		best_combo = maxi(best_combo, combo)
	else:
		change = -penalty - (75 if photo_armed else 0)
		mistakes.append(message)
		combo = 0
		rush_left = 0.0
	score = maxi(0, score + change)
	photo_armed = false
	transition = 0.2 if rush_left > 0 else 0.7
	feedback.emit(("+%d · " % change if success else "%d · " % change) + message, success)
	changed.emit()


func end_shift() -> void:
	running = false
	paused = false
	selected = {}
	transition = 0.0
	clock_changed.emit()
	finished.emit()


func report() -> Dictionary:
	var total := sales + refusals + mistakes.size()
	return {"served": total, "sales": sales, "refusals": refusals, "errors": mistakes.size(), "accuracy": roundi(100.0 * (sales + refusals) / total) if total > 0 else 0, "best_combo": best_combo, "score": score}
