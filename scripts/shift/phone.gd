extends "res://scripts/shift/desk_item.gd"

func set_datetime(datetime: Dictionary) -> void:
	$Screen/Date.text = ShiftCalendar.display_date(datetime)
	$Screen/Time.text = "%02d:%02d" % [datetime.hour, datetime.minute]
	$Screen/Year.text = ShiftCalendar.numeric_date(datetime)

func _tap(_local_point: Vector2) -> void:
	sound_requested.emit(&"phone")
	set_zoom(not zoomed)
