class_name OfficeCatalog
extends RefCounted

var characters: Dictionary = {}
var events: Array = []
var errors: Array[String] = []

func read(character_path := "res://data/office/characters.cfg", event_path := "res://data/office/events.cfg") -> bool:
	characters.clear()
	events.clear()
	errors.clear()
	var cfg := ConfigFile.new()
	for path in [character_path, event_path]:
		var sections := {}
		for raw_line in FileAccess.get_file_as_string(path).split("\n"):
			var line := raw_line.strip_edges()
			if line.begins_with("[") and line.ends_with("]"):
				if sections.has(line): errors.append("%s: повтор секции %s" % [path,line])
				sections[line]=true
		cfg.clear()
		var err := cfg.load(path)
		if err != OK:
			errors.append("%s: %s" % [path, error_string(err)])
			continue
		for section in cfg.get_sections():
			var data := {}
			for key in cfg.get_section_keys(section): data[key] = cfg.get_value(section,key)
			if path == character_path:
				characters[section] = data
			else:
				data.id = section
				events.append(data)
	for id in characters:
		var data: Dictionary = characters[id]
		if not data.get("texture",null) is String or not ResourceLoader.exists(data.get("texture","")):
			errors.append("[%s] texture: файл не найден" % id)
	for event in events:
		for key in ["priority", "repeatable", "marker", "effects", "requirements", "failure_replies"]:
			if not event.has(key): errors.append("[%s] отсутствует %s" % [event.id,key])
		if not event.get("requirements",[]) is Array or not event.get("effects",[]) is Array or not event.get("failure_replies",{}) is Dictionary:
			errors.append("[%s] requirements/effects: массивы; failure_replies: Dictionary" % event.id)
			continue
		if not (event.get("priority",0) is int or event.get("priority",0) is float) or not event.get("repeatable",false) is bool or not event.get("marker","") is String:
			errors.append("[%s] неверный тип priority/repeatable/marker" % event.id)
			continue
		validate_condition(event.get("available_if",{}),event.id)
		for requirement in event.get("requirements",[]):
			if not requirement is Dictionary:
				errors.append("[%s] requirements: нужен Dictionary" % event.id)
			else:validate_condition(requirement.get("condition",null),event.id)
		for reason in event.get("failure_replies",{}):
			if event.failure_replies[reason] is Array:validate_lines(event.failure_replies[reason],event.id)
			else:errors.append("[%s] failure_replies: нужен массив реплик" % event.id)
		for effect in event.get("effects",[]):
			if not effect is Dictionary:
				errors.append("[%s] effects: нужен Dictionary" % event.id)
				continue
			if effect.get("type", "") not in ["money","points","reputation","accept_quest","complete_quest","achievement"]:
				errors.append("[%s] неизвестный effect" % event.id)
			elif effect.type in ["money","points","reputation"]:
				if not (effect.get("amount",null) is int or effect.get("amount",null) is float):errors.append("[%s] effect.amount: нужно число" % event.id)
			elif not effect.get("id",null) is String:errors.append("[%s] effect.id: нужен ID" % event.id)
		if not characters.has(event.get("npc_id", "")):
			errors.append("[%s] npc_id: неизвестный персонаж" % event.id)
		if not event.get("dialogue", null) is Array:
			errors.append("[%s] dialogue: нужен массив" % event.id)
		else:
			validate_lines(event.dialogue,event.id)
		if event.get("repeatable",false) and not event.get("effects",[]).is_empty():
			errors.append("[%s] repeatable: повторяемые награды запрещены" % event.id)
	return errors.is_empty()

func validate_lines(lines: Array, id: String) -> void:
	for line in lines:
		if not line is Dictionary or not characters.has(line.get("speaker","")) or not line.get("text",null) is String:
			errors.append("[%s] dialogue: нужны speaker и text" % id)

static func matches(condition: Dictionary, state: Dictionary) -> bool:
	for key in condition:
		var value = condition[key]
		match key:
			"all":
				for child in value:
					if not matches(child,state):return false
			"any":
				var found := false
				for child in value: found = found or matches(child,state)
				if not found:return false
			"not":
				if matches(value,state):return false
			"money_gte", "shifts_gte", "rate_gte":
				var field: String = {"money_gte":"money","shifts_gte":"completed_shifts","rate_gte":"shop_rate"}[key]
				if float(state.get(field,0)) < float(value):return false
			"quest_accepted", "quest_completed", "event_completed", "achievement":
				var field: String = {"quest_accepted":"accepted","quest_completed":"completed","event_completed":"events","achievement":"achievements"}[key]
				if value not in state.get(field,[]):return false
			_:return false
	return true

func choose(npc: String, state: Dictionary) -> Dictionary:
	var found: Array = events.filter(func(e): return e.npc_id == npc and (e.get("repeatable",false) or e.id not in state.get("events",[])) and matches(e.get("available_if",{}),state))
	found.sort_custom(func(a,b): return a.priority > b.priority if a.priority != b.priority else a.id < b.id)
	var recoveries: Array = events.filter(func(e):return e.npc_id==npc and e.id in state.get("events",[]) and e.effects.any(func(x):return x.type=="achievement" and x.id not in state.get("achievements",[])))
	recoveries.sort_custom(func(a,b):return a.priority>b.priority if a.priority!=b.priority else a.id<b.id)
	if recoveries.is_empty():return found[0] if not found.is_empty() else {}
	var recovery: Dictionary=recoveries[0].duplicate(true)
	recovery.recovery=true
	recovery.marker="!"
	recovery.commit_on_start=false
	recovery.requirements=[]
	recovery.effects=recovery.effects.filter(func(x):return x.type=="achievement" and x.id not in state.get("achievements",[]))
	return recovery

func validate_condition(condition: Variant, id: String) -> void:
	if not condition is Dictionary:
		errors.append("[%s] condition: нужен Dictionary" % id)
		return
	for key in condition:
		var value = condition[key]
		match key:
			"all", "any":
				if not value is Array:
					errors.append("[%s] %s: нужен массив" % [id,key])
				else:
					for child in value:validate_condition(child,id)
			"not":validate_condition(value,id)
			"money_gte", "shifts_gte", "rate_gte":
				if not (value is int or value is float):errors.append("[%s] %s: нужно число" % [id,key])
			"quest_accepted", "quest_completed", "event_completed", "achievement":
				if not value is String or value.is_empty():errors.append("[%s] %s: нужен ID" % [id,key])
				elif key == "event_completed" and not events.any(func(e):return e.id==value):errors.append("[%s] event_completed: неизвестное событие %s" % [id,value])
			_:errors.append("[%s] неизвестное условие: %s" % [id,key])
