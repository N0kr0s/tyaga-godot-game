extends TyagaPlayerAuth

signal response_ready
var calls: Dictionary
var restored := false
var hold := false

func _ready() -> void:
	pass

func restore_saved_session() -> Dictionary:
	calls.restore += 1
	await get_tree().process_frame
	return {"success": restored}

func authenticate_player() -> Dictionary:
	calls.authenticate += 1
	if hold:
		await response_ready
	else:
		await get_tree().process_frame
	return {"success": true}
