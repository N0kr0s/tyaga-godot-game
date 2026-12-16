extends Control

const RETRY_DELAY_SECONDS := 1.0

@export_file("*.tscn") var game_scene_path := "res://scenes/office/main.tscn"
@export_group("Клубника")
@export_range(0.08, 0.3) var strawberry_screen_fraction := 0.18
@export var strawberry_width_range := Vector2(56, 180)
@export_range(0.01, 0.08) var strawberry_edge_fraction := 0.035

var player_auth: TyagaPlayerAuth
var auth_window: Window
var pending_auth_url := ""
var previous_aspect := Window.CONTENT_SCALE_ASPECT_KEEP

func _ready() -> void:
	if OS.has_feature("web"):
		# Keep the HTML loader over Godot's own splash until the first real frame.
		RenderingServer.frame_post_draw.connect(JavaScriptBridge.eval.bind("window.dispatchEvent(new Event('tyaga:first-frame'));"), CONNECT_ONE_SHOT)
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)
	# Expand only this loading screen; restore the game's stretch policy on exit.
	if get_viewport() is Window:
		auth_window = get_viewport() as Window
		previous_aspect = auth_window.content_scale_aspect
		auth_window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_layout_strawberry)
	$OpenAuth.pressed.connect(func():
		if not pending_auth_url.is_empty():OS.shell_open(pending_auth_url))
	$Training.pressed.connect(_open_training)
	_layout_strawberry()
	player_auth = _create_player_auth()
	add_child(player_auth)
	player_auth.authorization_url_ready.connect(func(url: String):
		pending_auth_url=url
		$OpenAuth.show())

	var restore_result: Dictionary = (
		await player_auth.restore_saved_session()
	)

	if restore_result.get("success", false):
		_open_game_scene()
		return

	while is_inside_tree():
		var auth_result: Dictionary = (
			await player_auth.authenticate_player()
		)

		if auth_result.get("success", false):
			_open_game_scene()
			return

		print("=== AUTH ERROR ===")
		print(auth_result)
		await get_tree().create_timer(RETRY_DELAY_SECONDS).timeout

func _create_player_auth() -> TyagaPlayerAuth:
	return TyagaPlayerAuth.new()

func _open_game_scene() -> void:
	get_tree().set_meta("office_offline_fallback",false)
	get_tree().set_meta("office_training", PlayerData.token.is_empty())
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	var error := get_tree().change_scene_to_file(game_scene_path)
	if error != OK:
		push_error("Не удалось открыть сцену игры: %s (%s)" % [game_scene_path, error_string(error)])

func _layout_strawberry() -> void:
	if not is_inside_tree():
		return
	var viewport := get_viewport()
	var screen_scale := Vector2.ONE
	if viewport is Window:
		screen_scale = viewport.get_screen_transform().get_scale().abs()
	screen_scale = screen_scale.max(Vector2(0.001, 0.001))
	var screen_size := viewport.get_visible_rect().size * screen_scale
	if OS.has_feature("web"):
		var metrics_json = JavaScriptBridge.eval("window.tyagaDisplay ? JSON.stringify(window.tyagaDisplay.metrics()) : 'null'", true)
		var metrics = JSON.parse_string(metrics_json) if metrics_json is String else null
		if metrics is Array and metrics.size() == 6:
			# Touch targets are measured in CSS pixels, independent of the canvas DPR.
			screen_size = Vector2(metrics[4], metrics[5])
			screen_scale = (screen_size / viewport.get_visible_rect().size).max(Vector2(0.001, 0.001))
	$Training.position = Vector2(16, screen_size.y - 60) / screen_scale
	$Training.size = Vector2(170,44) / screen_scale
	$Training.add_theme_font_size_override("font_size",clampi(roundi(18 / screen_scale.y),4,96))
	$OpenAuth.position = (screen_size - Vector2(220,48)) * 0.5 / screen_scale
	$OpenAuth.size = Vector2(220,48) / screen_scale
	$OpenAuth.add_theme_font_size_override("font_size",clampi(roundi(18 / screen_scale.y),4,96))
	var short_side := minf(screen_size.x, screen_size.y)
	var width := clampf(short_side * strawberry_screen_fraction, strawberry_width_range.x, strawberry_width_range.y)
	var padding := clampf(short_side * strawberry_edge_fraction, 12.0, 32.0)
	var safe_edges := _safe_edges(screen_size)
	var available_width := minf(screen_size.x - padding * 2 - safe_edges.x, (screen_size.y - padding * 2 - safe_edges.y) * 247.0 / 280.0)
	width = minf(width, maxf(8, available_width))
	var strawberry: TextureRect = $TextureRect
	strawberry.offset_right = -(padding + safe_edges.x) / screen_scale.x
	strawberry.offset_bottom = -(padding + safe_edges.y) / screen_scale.y
	strawberry.offset_left = strawberry.offset_right - width / screen_scale.x
	strawberry.offset_top = strawberry.offset_bottom - width * 280.0 / 247.0 / screen_scale.y

func _safe_edges(screen_size: Vector2) -> Vector2:
	if OS.has_feature("web"):
		var result = JavaScriptBridge.eval("""
		(() => {
			const probe = document.createElement('div');
			probe.style.cssText = 'position:fixed;visibility:hidden;padding-right:env(safe-area-inset-right,0px);padding-bottom:env(safe-area-inset-bottom,0px)';
			document.body.appendChild(probe);
			const style = getComputedStyle(probe);
			const canvas = document.querySelector('canvas');
			const bounds = canvas ? canvas.getBoundingClientRect() : {width:innerWidth,height:innerHeight};
			const data = [parseFloat(style.paddingRight)||0, parseFloat(style.paddingBottom)||0, bounds.width, bounds.height];
			probe.remove();
			return JSON.stringify(data);
		})()
		""", true)
		if result is String:
			var edges = JSON.parse_string(result)
			if edges is Array and edges.size() == 4:
				return Vector2(float(edges[0]) * screen_size.x / maxf(float(edges[2]), 1), float(edges[1]) * screen_size.y / maxf(float(edges[3]), 1))
	elif OS.has_feature("android") or OS.has_feature("ios"):
		var safe := DisplayServer.get_display_safe_area()
		if safe.has_area():
			return (screen_size - Vector2(safe.end)).max(Vector2.ZERO)
	return Vector2.ZERO

func _exit_tree() -> void:
	if is_instance_valid(auth_window):
		auth_window.content_scale_aspect = previous_aspect

func _open_training() -> void:
	PlayerData.token=""
	_open_game_scene()
