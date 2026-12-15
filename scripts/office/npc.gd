@tool
extends Sprite2D
@export var character_id := ""
@export var player_scale_multiplier := 1.0
## Visible sprite bounds, in source pixels (ignores transparent PNG margins).
@export var body_rect := Rect2(0, 0, 1024, 1536)
@export var player_foot_uv := Vector2(0.494140625, 0.962890625)
@export var player_visible_fraction := 0.924479167

func _ready() -> void:
	set_process(false)
	# Counteract NPC scale so markers stay readable across different depths.
	$Marker.scale = Vector2.ONE / scale.abs().max(Vector2(0.001, 0.001))

func set_interaction(marker: String) -> void:
	$Marker.visible = not marker.is_empty()
	$Marker/Icon.visible = marker == "!"
	$Marker/Price.visible = marker != "!"
	$Marker/Price.text = marker
	material.set_shader_parameter("highlight", 0.0 if marker.is_empty() else 1.0)

func place_player(player: Sprite2D) -> void:
	var player_size := player.texture.get_size()
	var height_scale := body_rect.size.y / maxf(player_size.y * float(player.get_meta("visible_fraction",player_visible_fraction)), 1.0)
	player.scale = scale.abs() * height_scale * player_scale_multiplier
	player.flip_h = $PlayerSpot.global_position.x < global_position.x
	var foot_offset: Vector2 = (player.get_meta("foot_uv",player_foot_uv) - Vector2(0.5, 0.5)) * player_size
	if player.flip_h:foot_offset.x = -foot_offset.x
	# PlayerSpot specifies where the feet stand, not the sprite centre.
	player.global_position = $PlayerSpot.global_position - foot_offset * player.global_scale

func contains_point(point: Vector2) -> bool:
	return get_rect().has_point(to_local(point))

@export_range(0.1, 0.6, 0.01) var click_seconds := 0.28
@export_range(0.0, 0.2, 0.01) var click_squash := 0.08
@export_range(0.0, 0.1, 0.005) var click_rebound := 0.025
var click_elapsed := 0.0
var click_active := false
var rest_position := Vector2.ZERO
var rest_scale := Vector2.ONE

func react_to_click() -> void:
	if Engine.is_editor_hint():return
	if not click_active:
		rest_position=position
		rest_scale=scale
	click_elapsed=0.0
	click_active=true
	set_process(true)

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not click_active:return
	click_elapsed=minf(click_elapsed+delta,click_seconds)
	var progress:=click_elapsed/click_seconds
	var factor: float
	if progress<0.25:factor=lerpf(1.0,1.0-click_squash,smoothstep(0.0,0.25,progress))
	elif progress<0.6:factor=lerpf(1.0-click_squash,1.0+click_rebound,smoothstep(0.25,0.6,progress))
	else:factor=lerpf(1.0+click_rebound,1.0,smoothstep(0.6,1.0,progress))
	scale=Vector2(rest_scale.x,rest_scale.y*factor)
	var foot_y:=body_rect.end.y-texture.get_height()*0.5
	position=rest_position+Vector2(0,foot_y*(rest_scale.y-scale.y)).rotated(rotation)
	$Marker.scale=Vector2.ONE/scale.abs().max(Vector2(0.001,0.001))
	if progress>=1.0:
		position=rest_position
		scale=rest_scale
		click_active=false
		set_process(false)
