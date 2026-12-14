extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.get_node("PlayerData").token = ""
	var game = load("res://scenes/shift/shift.tscn").instantiate()
	game.pause_when_unfocused = false
	root.add_child(game)
	await process_frame
	var gestures = game.get_node("Gestures")
	var hint = game.get_node("UI/Shell/SwipeHint")
	gestures.set_context(1)
	game._swipe_preview(Vector2.DOWN, 0.8)
	assert(hint.visible and hint.text == "ПАСПОРТ")
	gestures.cancel()
	assert(not hint.visible, "Cancelled swipe must hide its label")
	game._swipe_preview(Vector2.DOWN, 0.8)
	game._action(&"document")
	assert(not hint.visible, "Committed swipe must hide its label")
	game._swipe_preview(Vector2.RIGHT, 0.8)
	gestures.set_context(0)
	assert(not hint.visible, "Leaving counter must hide its label")
	game.queue_free()
	await process_frame
	print("SWIPE FEEDBACK PASS")
	quit()
