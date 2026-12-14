class_name ShiftClock
extends RefCounted

signal minute_changed(datetime: Dictionary)
signal closing_started

var elapsed := 0.0
var duration := 180.0
var game_hours := 6.0
var start_epoch := 0
var last_minute := -1
var closed := false

func start(day: Dictionary, real_seconds: float, hour: int = 16, hours: float = 6.0) -> void:
	duration = maxf(1.0, real_seconds)
	game_hours = hours
	var initial := day.duplicate()
	initial.merge({"hour": hour, "minute": 0, "second": 0}, true)
	start_epoch = Time.get_unix_time_from_datetime_dict(initial)
	elapsed = 0.0
	last_minute = -1
	closed = false
	_publish_minute()

func tick(delta: float) -> void:
	elapsed += maxf(delta, 0.0)
	_publish_minute()
	if elapsed >= duration and not closed:
		closed = true
		closing_started.emit()

func datetime() -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(start_epoch + int(elapsed * game_hours * 3600.0 / duration))

func progress() -> float:
	return clampf(elapsed / duration, 0.0, 1.0)

func _publish_minute() -> void:
	var value := datetime()
	var minute := int((start_epoch + int(elapsed * game_hours * 3600.0 / duration)) / 60)
	if minute != last_minute:
		last_minute = minute
		minute_changed.emit(value)
