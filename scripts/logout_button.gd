extends Button


func _ready() -> void:
	pressed.connect(_on_logout_pressed)


func _on_logout_pressed() -> void:
	var auth_client := TyagaAuthClient.new()
	add_child(auth_client)
	auth_client.clear_session_token()
	PlayerData.reset_data()

	get_tree().change_scene_to_file(
		"res://scenes/auth.tscn"
	)
