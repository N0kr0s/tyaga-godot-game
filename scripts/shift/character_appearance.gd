class_name CharacterAppearance
extends Resource

@export var display_name := "Покупатель"
@export var texture: Texture2D
@export var foot_uv := Vector2(0.49, 0.975)
@export var visible_height_fraction := 0.96
@export var photo: AtlasTexture
@export_group("Idle")
@export_range(0.0, 4.0) var idle_bob := 1.5
@export_range(0.0, 2.0) var idle_degrees := 0.35
@export_range(0.0, 0.02) var breath_amount := 0.005
@export_range(2.0, 6.0) var idle_period := 3.4
@export_group("Голос · заполняется после записи")
@export var voice: AudioStreamRandomizer
@export_range(0.5, 2.0) var voice_pitch := 1.0
@export_range(-40, 0) var voice_db := -12.0
