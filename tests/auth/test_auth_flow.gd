extends SceneTree

var expected_game_aspect := Window.CONTENT_SCALE_ASPECT_KEEP
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func make_auth(restored: bool, hold: bool, calls: Dictionary) -> Control:
	var auth = load("res://scenes/auth.tscn").instantiate()
	auth.set_script(load("res://tests/auth/auth_harness.gd"))
	var backend = load("res://tests/auth/fake_player_auth.gd").new()
	backend.restored = restored
	backend.hold = hold
	backend.calls = calls
	auth.backend = backend
	root.add_child(auth)
	current_scene = auth
	return auth

func wait_game() -> void:
	for frame in range(20):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == "res://scenes/office/main.tscn":
			return

func clear_scene() -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	current_scene = null
	await process_frame

func _run() -> void:
	expected_game_aspect = root.content_scale_aspect
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/auth.tscn", "Authorization is startup scene")
	var restored_calls := {"restore": 0, "authenticate": 0}
	make_auth(true, false, restored_calls)
	await wait_game()
	check(is_instance_valid(current_scene) and current_scene.scene_file_path == "res://scenes/office/main.tscn", "Restored session opens actual game scene")
	check(root.content_scale_aspect == expected_game_aspect, "Game stretch policy restored")
	check(restored_calls.restore == 1 and restored_calls.authenticate == 0, "Saved session does not repeat device login")
	await clear_scene()
	var fresh_calls := {"restore": 0, "authenticate": 0}
	make_auth(false, false, fresh_calls)
	await wait_game()
	check(is_instance_valid(current_scene) and current_scene.scene_file_path == "res://scenes/office/main.tscn", "Successful fresh login opens actual game scene")
	check(fresh_calls.restore == 1 and fresh_calls.authenticate == 1, "Fresh authorization starts automatically")
	await clear_scene()
	var pending_calls := {"restore": 0, "authenticate": 0}
	var auth := make_auth(false, true, pending_calls)
	for frame in range(4):
		await process_frame
	check(current_scene == auth, "Pending authorization stays on auth scene")
	var strawberry: TextureRect = auth.get_node("TextureRect")
	check(strawberry.is_visible_in_tree() and strawberry.texture != null, "Strawberry has a visible texture")
	var bounds := strawberry.get_global_rect()
	var viewport_bounds := root.get_visible_rect()
	check(viewport_bounds.encloses(bounds), "Strawberry is inside viewport")
	check(viewport_bounds.end.x - bounds.end.x > 0, "Strawberry has right margin")
	check(viewport_bounds.end.y - bounds.end.y > 0, "Strawberry has bottom margin")
	var first_frame: int = strawberry.frame
	await create_timer(0.35).timeout
	check(strawberry.frame != first_frame, "Strawberry animation advances during authorization")
	# Check phone and desktop viewports without depending on the desktop window manager.
	for dimensions in [Vector2i(320, 568), Vector2i(568, 320), Vector2i(390, 844), Vector2i(844, 390), Vector2i(1080, 2400), Vector2i(2400, 1080), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1080, 1920), Vector2i(3840, 2160)]:
		var surface := SubViewport.new()
		surface.size = dimensions
		surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(surface)
		var sample = load("res://scenes/auth.tscn").instantiate()
		sample.set_script(load("res://tests/auth/auth_harness.gd"))
		var fake = load("res://tests/auth/fake_player_auth.gd").new()
		fake.calls = {"restore": 0, "authenticate": 0}
		fake.hold = true
		sample.backend = fake
		surface.add_child(sample)
		await process_frame
		await process_frame
		var icon: TextureRect = sample.get_node("TextureRect")
		var area := Rect2(Vector2.ZERO, Vector2(dimensions))
		var icon_rect := icon.get_global_rect()
		check(area.encloses(icon_rect), "Strawberry fits %s" % dimensions)
		check(icon_rect.position.x > dimensions.x * 0.5 and icon_rect.position.y > dimensions.y * 0.5, "Bottom-right placement %s" % dimensions)
		check(icon_rect.size.x >= 55 and icon_rect.size.x <= 181, "Bounded icon size %s" % dimensions)
		check(is_equal_approx(icon_rect.size.x / icon_rect.size.y, 247.0 / 280.0), "Undistorted aspect %s" % dimensions)
		if "--capture" in OS.get_cmdline_user_args() and dimensions in [Vector2i(390, 844), Vector2i(844, 390)]:
			await RenderingServer.frame_post_draw
			var path := "/tmp/tyaga-auth-%dx%d.png" % [dimensions.x, dimensions.y]
			surface.get_texture().get_image().save_png(path)
			print("CAPTURE: " + path)
		surface.queue_free()
		await process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/tyaga-auth-strawberry.png")
		print("CAPTURE: /tmp/tyaga-auth-strawberry.png")
	await clear_scene()
	var training_calls := {"restore":0,"authenticate":0}
	var training_auth := make_auth(false,true,training_calls)
	await process_frame
	await process_frame
	training_auth.player_auth.authorization_url_ready.emit("https://example.invalid/login")
	check(training_auth.get_node("OpenAuth").visible,"Manual browser login fallback appears")
	root.get_node("PlayerData").token="not-a-session"
	training_auth._open_training()
	await wait_game()
	check(current_scene.scene_file_path=="res://scenes/office/main.tscn","Offline training opens game from auth")
	check(root.get_node("PlayerData").token.is_empty() and not current_scene.get_node("Interactions").online,"Offline training has no authenticated rewards")
	await clear_scene()
	print("AUTH CHECKS: %d passed, %d failed" % [checks - failures.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)
