@tool
extends Control

signal arrived
signal departed
signal footstep
signal walking_changed(walking: bool)

@export var seller: CharacterAppearance:
	set(value):
		seller = value
		if is_node_ready():
			$Seller.appearance = value

func _ready() -> void:
	$Seller.appearance = seller
	if not Engine.is_editor_hint():
		PlayerData.appearance_changed.connect(_apply_player)
		_apply_player()
	visibility_changed.connect(_sync_overlay)
	_sync_overlay()
	if not Engine.is_editor_hint():
		$Customer.motion_finished.connect(_motion_finished)
		$Customer.footstep.connect(func(): footstep.emit())

func _apply_player() -> void:
	$Seller.set_appearance(PlayerData.player_appearance())

func _sync_overlay() -> void:
	$DialogueLayer.visible = is_visible_in_tree()

func arrive(customer: ShiftCustomer, seconds: float) -> void:
	$DialogueLayer/Dialogue.hide()
	$Customer.show()
	$Customer.set_appearance(customer.appearance)
	$Customer.travel($Entrance.position, $Stop.position, seconds, &"arrive", false)
	walking_changed.emit(true)

func fit_routes() -> void:
	var extra := maxf(0, position.x / maxf(scale.x, 0.001))
	$Entrance.position.x = -250 - extra
	$Exit.position.x = -270 - extra

func leave(seconds: float) -> void:
	$DialogueLayer/Dialogue.stop()
	$DialogueLayer/Dialogue.hide()
	$Customer.travel($Stop.position, $Exit.position, seconds, &"leave", $Exit.position.x < $Stop.position.x)
	walking_changed.emit(true)

func speak(text: String, appearance: CharacterAppearance) -> void:
	$DialogueLayer/Dialogue.say(text, appearance)

func stop_presentation() -> void:
	walking_changed.emit(false)
	$Customer.stop_motion()
	$DialogueLayer/Dialogue.stop()
	$DialogueLayer/Dialogue.hide()

func restore_customer(customer: ShiftCustomer) -> void:
	walking_changed.emit(false)
	$Customer.stop_motion()
	$Customer.set_appearance(customer.appearance)
	$Customer.position=$Stop.position
	$Customer.show()

func _motion_finished(kind: StringName) -> void:
	walking_changed.emit(false)
	if kind == &"arrive":
		arrived.emit()
	else:
		$Customer.hide()
		departed.emit()
