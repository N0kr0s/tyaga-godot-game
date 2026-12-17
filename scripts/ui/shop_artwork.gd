@tool
extends Node
## Keep the supplied panorama and its foreground aligned without stretching.
func _ready() -> void:
	get_parent().get_node("Layout").changed.connect(fit)
	fit()

func fit() -> void:
	var stage := get_parent() as Control
	var width := stage.get_viewport_rect().size.x / stage.scale.x
	var factor := maxf(720.0 / 835.0, width / 1884.0)
	for path in ["Background", "Background2"]:
		var artwork := stage.get_node(path) as Node2D
		artwork.position = Vector2(640, 360) - Vector2(942, 417.5) * factor
		artwork.scale = Vector2.ONE * factor
