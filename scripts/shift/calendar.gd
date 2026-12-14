class_name ShiftCalendar
extends RefCounted

static func age_on(birth_year: int, birth_month: int, birth_day: int, date: Dictionary) -> int:
	var age := int(date.year) - birth_year
	if int(date.month) < birth_month or (int(date.month) == birth_month and int(date.day) < birth_day):
		age -= 1
	return age

static func next_day(date: Dictionary) -> Dictionary:
	var noon := {"year": date.year, "month": date.month, "day": date.day, "hour": 12, "minute": 0, "second": 0}
	return Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_dict(noon) + 86400)

static func numeric_date(date: Dictionary) -> String:
	return "%02d.%02d.%04d" % [date.day, date.month, date.year]

static func display_date(date: Dictionary) -> String:
	var months := ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"]
	return "%d %s %d" % [date.day, months[int(date.month) - 1], date.year]
