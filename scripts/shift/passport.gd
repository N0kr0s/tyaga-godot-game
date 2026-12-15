extends "res://scripts/shift/desk_item.gd"

signal opened_changed(is_open: bool)
signal open_requested
var require_server_approval := false
var server_approved := false
@export_range(0.2, 1.2) var opening_seconds := 0.55
@export var closed_rect := Rect2(65, 200, 352, 500)
@export var open_rect := Rect2(0, 0, 500, 710)
@export var is_open := false
var busy := false
var target_open := true

func _ready() -> void:
	super._ready()
	$Fold.animation_finished.connect(_fold_done)
	_apply_endpoint()

func show_customer(customer: ShiftCustomer) -> void:
	$Fold.stop()
	busy = false
	reset_pose()
	$Open/Fields/Surname.text = customer.last_name.to_upper()
	$Open/Fields/FirstName.text = customer.first_name.to_upper()
	$Open/Fields/Patronymic.text = customer.patronymic.to_upper()
	$Open/Fields/BirthDate.text = "%02d.%02d.%04d" % [customer.birth_day, customer.birth_month, customer.birth_year]
	$Open/Fields/Birthplace.text = customer.birthplace
	$Open/Fields/Photo.texture = customer.appearance.photo
	is_open = false
	_apply_endpoint()

func present_closed() -> void:
	$Fold.stop()
	busy = false
	is_open = false
	target_open = false
	reset_pose()
	_apply_endpoint()

func cancel_interaction() -> void:
	$Fold.stop()
	busy = false
	_apply_endpoint()
	super.cancel_interaction()

func visual_rect() -> Rect2:
	return open_rect if is_open else closed_rect

func toggle_open() -> void:
	if not input_enabled or busy or zoomed:
		return
	if not is_open and require_server_approval and not server_approved:
		open_requested.emit()
		return
	busy = true
	target_open = not is_open
	sound_requested.emit(&"paper_open" if target_open else &"paper_close")
	$Fold.play("open" if target_open else "close", -1, 1.0 / opening_seconds)

func _tap(local_point: Vector2) -> void:
	if busy:
		return
	if not is_open:
		toggle_open()
	elif zoomed:
		set_zoom(false)
	elif local_point.y > 320 and local_point.y < 395:
		toggle_open()
	else:
		set_zoom(true)

func set_zoom(value: bool) -> void:
	if not busy and is_open:
		super.set_zoom(value)

func _apply_endpoint() -> void:
	$Open.visible = is_open
	$Closed.visible = not is_open
	$Open.scale = Vector2.ONE
	$Open.rotation = 0
	$Closed.scale = Vector2.ONE
	$Closed.rotation = 0
	$Closed.position = closed_rect.position
	$Open/Fields.visible = is_open
	$Open/UpperPage.scale = Vector2.ONE
	$Open/UpperPage.modulate = Color.WHITE

func _fold_done(_animation: StringName) -> void:
	is_open = target_open
	busy = false
	_apply_endpoint()
	opened_changed.emit(is_open)

func server_open() -> void:
	server_approved = true
	toggle_open()
	server_approved = false
