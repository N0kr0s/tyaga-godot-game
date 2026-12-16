@tool
class_name ResponsiveLayout
extends Node
## Fits an authored stage without changing its local coordinates or sprite proportions.
signal changed

const DESIGN := Vector2(1280, 720)
@export var canvas_layers: Array[NodePath] = []

func _ready() -> void:
	var host := get_parent().get_parent()
	if host is Control:
		host.resized.connect(fit)
	get_viewport().size_changed.connect(fit)
	fit()

func fit() -> void:
	var stage := get_parent() as Control
	var available: Vector2 = stage.get_parent().size if stage.get_parent() is Control else get_viewport().get_visible_rect().size
	stage.set_anchors_preset(Control.PRESET_TOP_LEFT)
	stage.size = DESIGN
	stage.scale = Vector2.ONE * minf(available.x / DESIGN.x, available.y / DESIGN.y)
	stage.position = (available - DESIGN * stage.scale) * 0.5
	for path in canvas_layers:
		var layer := stage.get_node(path) as CanvasLayer
		layer.transform = stage.get_global_transform()
	changed.emit()

static func safe_rect(viewport: Viewport) -> Rect2:
	var area := viewport.get_visible_rect()
	if OS.has_feature("web") and not Engine.is_editor_hint():
		var json = JavaScriptBridge.eval("window.tyagaDisplay ? JSON.stringify(window.tyagaDisplay.metrics()) : 'null'", true)
		var data = JSON.parse_string(json) if json is String else null
		if data is Array and data.size() == 6:
			var ratio := area.size / Vector2(maxf(data[4], 1), maxf(data[5], 1))
			var start := Vector2(data[0], data[1]) * ratio
			var end := Vector2(data[2], data[3]) * ratio
			return Rect2(start, (area.size - start - end).max(Vector2.ONE))
	elif OS.has_feature("android") or OS.has_feature("ios"):
		var physical := Vector2(DisplayServer.screen_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if safe.has_area() and physical.x > 0 and physical.y > 0:
			return Rect2(Vector2(safe.position) / physical * area.size, Vector2(safe.size) / physical * area.size)
	return area
