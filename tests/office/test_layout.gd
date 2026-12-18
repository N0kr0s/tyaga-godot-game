extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene = load("res://tests/office/office_fixture.gd").create()
	root.add_child(scene)
	await process_frame
	var composition = scene.get_node("Composition")
	for viewport_size in [Vector2(1280,720), Vector2(1920,1080), Vector2(1600,720), Vector2(1920,720), Vector2(720,1280)]:
		scene.size = viewport_size
		composition.fit_to_parent()
		assert(composition.size.y == 720)
		assert(composition.scale.x == composition.scale.y)
		assert(is_equal_approx(composition.size.x * composition.scale.x, viewport_size.x))
		for part in 3:
			composition.part = part
			await create_timer(composition.disappearance_seconds + composition.slide_seconds + composition.appearance_seconds + 0.1).timeout
			for i in 3:
				var group = composition.get_node(["Control","Control2","Control3"][i])
				assert(group.visible == (i == part))
				assert(group.has_node("player"))
			var crop: Rect2 = composition.get_node("TextureRect").texture.region
			assert(crop.position.x >= 0 and crop.end.x <= 5760)
			assert(crop == composition.get_node("TextureRect2").texture.region)
			assert(is_equal_approx(crop.size.x, composition.size.x * 1.5))
			var active = composition.get_node(["Control", "Control2", "Control3"][part])
			assert(is_equal_approx(active.position.x * 1.5 + crop.position.x, part * 1920.0), "NPCs stay aligned with the panorama")
			assert(scene.get_node("UI/Left").visible == (part > 0))
			assert(scene.get_node("UI/Work").visible == (part == 2))
	assert(composition.get_node("Control/player").position == Vector2(340,570))
	composition.part = 0
	await create_timer(1.5).timeout
	composition.part = 1
	await create_timer(composition.disappearance_seconds * 0.5).timeout
	assert(composition.get_node("CameraBlur").visible, "Blur starts while characters fade out")
	assert(composition.get_node("Control").visible)
	assert(composition.get_node("Control").modulate.a > 0.0)
	assert(composition.get_node("Control").modulate.a < 1.0)
	assert(is_zero_approx(composition.get_node("TextureRect").texture.region.position.x), "Camera waits for fade out")
	await create_timer(composition.disappearance_seconds * 0.5 + composition.slide_seconds * 0.5).timeout
	for name in ["Control", "Control2", "Control3"]:
		assert(not composition.get_node(name).visible, "Characters hidden during slide")
	var x: float = composition.get_node("TextureRect").texture.region.position.x
	assert(x > 0 and x < 1920, "Camera slides through intermediate positions")
	assert(composition.get_node("CameraBlur").visible, "Blur active during camera slide")
	await create_timer(composition.slide_seconds * 0.5 + composition.appearance_seconds * 0.4).timeout
	assert(not composition.get_node("CameraBlur").visible, "Blur ends before character reveal")
	assert(composition.get_node("Control2").visible)
	assert(composition.get_node("Control2").modulate.a < 1.0, "Reveal follows slide")
	await create_timer(composition.appearance_seconds + 0.1).timeout
	assert(is_equal_approx(composition.get_node("Control2").modulate.a, 1.0))
	composition.part = 2
	await create_timer(composition.disappearance_seconds * 0.5).timeout
	scene.size = Vector2(1600,720)
	composition.fit_to_parent()
	assert(not composition.transitioning,"Resize settles camera at the selected room")
	assert(composition.get_node("Control3").visible)
	assert(is_equal_approx(composition.get_node("TextureRect").texture.region.end.x,5760))

	scene.queue_free()
	await process_frame
	print("OFFICE LAYOUT PASS")
	quit()
