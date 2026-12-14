@tool
class_name AnimatedTextureRect
extends TextureRect

@export var sprite_frames: SpriteFrames
@export var animation: StringName = &"default"
@export var autoplay := true

var frame := 0
var elapsed := 0.0


func _ready():
	_update_texture()
	set_process(autoplay)


func _process(delta):
	if sprite_frames == null:
		return

	if not sprite_frames.has_animation(animation):
		return

	var fps := sprite_frames.get_animation_speed(animation)
	if fps <= 0:
		return

	elapsed += delta

	var frame_duration := \
		sprite_frames.get_frame_duration(animation, frame) / fps

	if elapsed >= frame_duration:
		elapsed -= frame_duration
		frame += 1

		var count := sprite_frames.get_frame_count(animation)

		if frame >= count:
			if sprite_frames.get_animation_loop(animation):
				frame = 0
			else:
				frame = count - 1
				set_process(false)

		_update_texture()


func play(anim: StringName = animation):
	animation = anim
	frame = 0
	elapsed = 0.0
	_update_texture()
	set_process(true)


func stop():
	set_process(false)


func _update_texture():
	if sprite_frames == null:
		return

	if not sprite_frames.has_animation(animation):
		return

	texture = sprite_frames.get_frame_texture(animation, frame)
