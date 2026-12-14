@tool
extends Control
## Keeps the authored foreground mask aligned in both the editor and the game.
## Disable fit_foreground to position the Polygon2D manually.

@export var fit_foreground := true:
	set(value):
		fit_foreground = value
		if is_node_ready():
			fit()


func _ready() -> void:
	if not resized.is_connected(fit):
		resized.connect(fit)
	call_deferred("fit")


func fit() -> void:
	if not fit_foreground or not is_node_ready():
		return
	var background := get_node_or_null("ShopInterior") as TextureRect
	var foreground := get_node_or_null("CounterForeground") as Polygon2D
	if background == null or foreground == null or background.texture == null:
		return
	foreground.texture = background.texture
	var source_size := background.texture.get_size()
	var factor := maxf(size.x / source_size.x, size.y / source_size.y)
	foreground.scale = Vector2.ONE * factor
	foreground.position = (size - source_size * factor) * 0.5
