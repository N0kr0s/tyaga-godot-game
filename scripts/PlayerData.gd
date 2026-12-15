extends Node

const SAVE_PATH := "user://player.json"

var token: String = ""
var player_id: int = 0
var player_name: String = ""
var photo_url: String = ""
var points: int = 0
var money: int = 0
signal appearance_changed
var selected_player := "yanibox"

func apply_server_profile(profile: Dictionary) -> void:
	var selected = profile.get("selected_skin")
	var key := str(selected.get("name","Yanibox")).to_lower() if selected is Dictionary else "yanibox"
	if key == "glak":key="glack"
	if key not in ["yanibox","nokros","glack"]:key="yanibox"
	if selected_player != key:
		selected_player=key
		appearance_changed.emit()

func player_appearance() -> CharacterAppearance:
	return load("res://assets/shift/appearances/"+selected_player+".tres")


func save_data() -> void:
	var data := {
		"id": player_id,
		"name": player_name,
		"photo_url": photo_url,
		"points": points,
		"money": money
	}

	var file := FileAccess.open(
		SAVE_PATH,
		FileAccess.WRITE
	)

	if file == null:
		print("Не удалось сохранить player.json")
		return

	file.store_string(
		JSON.stringify(data)
	)

	file.close()


func load_data() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file := FileAccess.open(
		SAVE_PATH,
		FileAccess.READ
	)

	if file == null:
		return false

	var data = JSON.parse_string(
		file.get_as_text()
	)

	file.close()

	if data == null or not data is Dictionary:
		return false

	player_id = int(
		data.get("id", 0)
	)

	player_name = str(
		data.get("name", "")
	)

	photo_url = str(
		data.get("photo_url", "")
	)

	points = int(
		data.get("points", 0)
	)

	money = int(
		data.get("money", 0)
	)

	return true


func reset_data() -> void:
	selected_player="yanibox"
	token = ""
	player_id = 0
	player_name = ""
	photo_url = ""
	points = 0
	money = 0

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(SAVE_PATH)
		)
