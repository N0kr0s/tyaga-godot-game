extends Control

signal document_returned
signal examined_photo
signal sound_requested(event: StringName)

var current: ShiftCustomer
var visit := -1
var return_tween: Tween

func _ready() -> void:
	visibility_changed.connect(_sync_layers)
	_sync_layers()
	$DialogueLayer/Return.pressed.connect(func(): document_returned.emit())
	$DeskLayer/Items/Passport.return_requested.connect(func(): document_returned.emit())
	$DeskLayer/Items/Passport.examined.connect(func(): examined_photo.emit())
	for item in $DeskLayer/Items.get_children():
		if item.has_signal("sound_requested"):
			item.sound_requested.connect(func(event: StringName): sound_requested.emit(event))

func _sync_layers() -> void:
	$DeskLayer.visible = is_visible_in_tree()
	$DialogueLayer.visible = is_visible_in_tree()

func prepare_customer(customer: ShiftCustomer, number: int) -> void:
	if return_tween != null:
		return_tween.kill()
	current = customer
	visit = number
	$Customer.set_appearance(customer.appearance)
	$DeskLayer/Items/Passport.show_customer(customer)
	$DeskLayer/Items/Phone.reset_pose()

func enter(datetime: Dictionary) -> void:
	if return_tween != null:
		return_tween.kill()
	$DeskLayer/Items/Passport.present_closed()
	$DeskLayer/Items/Phone.reset_pose()
	$DeskLayer/Items/Phone.set_datetime(datetime)
	$DialogueLayer/Return.disabled = false
	$DialogueLayer/Hint.show()
	$Presentation.play("present")
	speak(current.line(&"document_reply"))

func speak(text: String) -> void:
	$DialogueLayer/Dialogue.say(text, current.appearance)

func cancel_interactions() -> void:
	$DialogueLayer/Return.disabled = true
	$DialogueLayer/Hint.hide()
	$Presentation.stop()
	if return_tween != null:
		return_tween.kill()
	for item in $DeskLayer/Items.get_children():
		item.cancel_interaction()

func returning() -> void:
	if return_tween != null and return_tween.is_running():return
	$DialogueLayer/Dialogue.stop()
	$DialogueLayer/Return.disabled=true
	$Presentation.stop()
	for item in $DeskLayer/Items.get_children():item.suspend_input()
	var passport: Control = $DeskLayer/Items/Passport
	if passport.pose_tween != null:
		passport.pose_tween.kill()
	return_tween = create_tween().set_parallel(true)
	return_tween.tween_property(passport, "position", Vector2(220, 220), 0.25)
	return_tween.tween_property(passport, "scale", Vector2.ONE * 0.35, 0.25)

func item_at(point: Vector2) -> Control:
	var items := $DeskLayer/Items.get_children()
	items.reverse()
	for item in items:
		if item is Control and item.has_method("contains_point") and item.input_enabled and item.visible and item.contains_point(point):
			return item
	return null

func handle_key(event: InputEventKey) -> void:
	var passport: Control = $DeskLayer/Items/Passport
	var phone: Control = $DeskLayer/Items/Phone
	if event.is_action_pressed("shift_return"):
		if passport.zoomed:
			passport.set_zoom(false)
		elif phone.zoomed:
			phone.set_zoom(false)
		elif not passport.busy:
			document_returned.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("shift_fold"):
		passport.toggle_open()
		get_viewport().set_input_as_handled()
