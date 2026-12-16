@tool
extends Node
## Apply safe insets to authored offsets, never accumulate them across resizes.
@export var controls: Array[NodePath] = []
var authored: Dictionary = {}

func _ready() -> void:
	for path in controls:
		var control := get_parent().get_node(path) as Control
		authored[path] = Vector4(control.offset_left, control.offset_top, control.offset_right, control.offset_bottom)
	get_viewport().size_changed.connect(fit)
	fit()

func fit() -> void:
	var safe := ResponsiveLayout.safe_rect(get_viewport())
	var end := get_viewport().get_visible_rect().end - safe.end
	for path in authored:
		var control := get_parent().get_node(path) as Control
		var base: Vector4 = authored[path]
		control.offset_left = base.x + lerpf(safe.position.x, -end.x, control.anchor_left)
		control.offset_right = base.z + lerpf(safe.position.x, -end.x, control.anchor_right)
		control.offset_top = base.y + lerpf(safe.position.y, -end.y, control.anchor_top)
		control.offset_bottom = base.w + lerpf(safe.position.y, -end.y, control.anchor_bottom)
