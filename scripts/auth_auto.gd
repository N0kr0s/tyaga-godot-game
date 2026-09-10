extends Control

const RETRY_DELAY_SECONDS := 1.0

var player_auth: TyagaPlayerAuth

func _ready() -> void:
	player_auth = TyagaPlayerAuth.new()
	add_child(player_auth)

	var restore_result: Dictionary = (
		await player_auth.restore_saved_session()
	)

	if restore_result.get("success", false):
		_open_main_scene()
		return

	while is_inside_tree():
		var auth_result: Dictionary = (
			await player_auth.authenticate_player()
		)

		if auth_result.get("success", false):
			_open_main_scene()
			return

		print("=== AUTH ERROR ===")
		print(auth_result)
		await get_tree().create_timer(RETRY_DELAY_SECONDS).timeout

func _open_main_scene() -> void:
	get_tree().change_scene_to_file(
		"res://scenes/profile.tscn"
	)
