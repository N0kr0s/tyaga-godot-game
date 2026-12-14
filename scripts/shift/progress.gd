class_name ShiftProgress
extends RefCounted

var last_error := ""

func load_rate(path: String, initial: float = 0.8) -> float:
	last_error = ""
	if path.is_empty() or not FileAccess.file_exists(path):
		return initial
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK:
		last_error = "Не удалось прочитать рейтинг магазина: " + error_string(error)
		return initial
	var value: Variant = config.get_value("shop", "shop_rate", initial)
	if not (value is float or value is int) or not is_finite(float(value)) or value < 0 or value > 1:
		last_error = "Повреждён рейтинг магазина; использовано начальное значение."
		return initial
	return float(value)

func save_rate(path: String, value: float) -> Error:
	last_error = ""
	if path.is_empty():
		return OK
	var config := ConfigFile.new()
	config.set_value("shop", "shop_rate", clampf(value, 0.0, 1.0))
	var error := config.save(path + ".tmp")
	if error == OK:
		error = DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))
	if error != OK:
		last_error = "Не удалось сохранить рейтинг магазина: " + error_string(error)
	return error
