@tool
extends Control

signal arrived
signal departed
signal footstep

@export var seller: CharacterAppearance:
	set(value):
		seller = value
		if is_node_ready():
			$Seller.appearance = value

func _ready() -> void:
	$Seller.appearance = seller
	visibility_changed.connect(_sync_overlay)
	_sync_overlay()
	if not Engine.is_editor_hint():
		$Customer.motion_finished.connect(_motion_finished)
		$Customer.footstep.connect(func(): footstep.emit())

func _sync_overlay() -> void:
	$DialogueLayer.visible = is_visible_in_tree()

func arrive(customer: ShiftCustomer, seconds: float) -> void:
	$DialogueLayer/Dialogue.hide()
	$Customer.show()
	$Customer.set_appearance(customer.appearance)
	$Customer.travel($Entrance.position, $Stop.position, seconds, &"arrive", false)

func leave(seconds: float) -> void:
	$DialogueLayer/Dialogue.stop()
	$DialogueLayer/Dialogue.hide()
	$Customer.travel($Stop.position, $Exit.position, seconds, &"leave", $Exit.position.x < $Stop.position.x)

func speak(text: String, appearance: CharacterAppearance) -> void:
	$DialogueLayer/Dialogue.say(text, appearance)

func stop_presentation() -> void:
	$Customer.stop_motion()
	$DialogueLayer/Dialogue.stop()

func _motion_finished(kind: StringName) -> void:
	if kind == &"arrive":
		arrived.emit()
	else:
		$Customer.hide()
		departed.emit()
