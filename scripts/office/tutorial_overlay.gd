extends CanvasLayer

signal dismissed

const MINIMUM_SECONDS := 2.0
const FADE_SECONDS := 0.45
const PLAYBACK_TIMEOUT := 5.0

@export_file("*.ogv") var video_path := "res://videos/tutorial1.ogv"
@export var enabled := true
var active := false
var elapsed := 0.0
var initialized := false
var draining_input := false
var first_frame := false
var playback_wait := 0.0
var held_touches: Dictionary = {}
var held_buttons: Dictionary = {}
var suppress_emulated := false
var appearance: Tween

func _ready() -> void:
	get_viewport().size_changed.connect(_fit_video)
	_fit_video()
	initialized = true
	hide()

func start() -> void:
	if not enabled or not initialized or active or draining_input:return
	elapsed = 0.0
	first_frame = false
	playback_wait = 0.0
	$Cover.modulate.a = 0.0
	active = true
	show()
	if not ResourceLoader.exists(video_path):
		_playback_failed()
		return
	$Cover/Video.stream = load(video_path) as VideoStream
	if $Cover/Video.stream == null:
		_playback_failed()
		return
	$Cover/Video.play()

func blocks_office() -> bool:
	return not initialized or active or draining_input

func _fit_video() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	$Cover.position = Vector2.ZERO
	$Cover.size = viewport_size
	var factor := minf(viewport_size.x / 16.0, viewport_size.y / 9.0)
	$Cover/Video.size = Vector2(16.0, 9.0) * factor
	$Cover/Video.position = (viewport_size - $Cover/Video.size) * 0.5

func _process(delta: float) -> void:
	if not active:return
	var texture: Texture2D = $Cover/Video.get_video_texture()
	if $Cover/Video.is_playing() and texture != null and texture.get_width() > 0:
		playback_wait = 0.0
		if not first_frame:
			first_frame = true
			appearance = create_tween()
			appearance.tween_property($Cover, "modulate:a", 1.0, FADE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			return
		if appearance != null and appearance.is_running():return
		# A suspended browser tab must not unlock the video with a single huge frame.
		elapsed += minf(delta, 0.25)
	else:
		playback_wait += delta
		if playback_wait >= PLAYBACK_TIMEOUT:_playback_failed()

func _input(event: InputEvent) -> void:
	if suppress_emulated and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	if not blocks_office():
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
			suppress_emulated = false
		return
	get_viewport().set_input_as_handled()
	if event.device == InputEvent.DEVICE_ID_EMULATION:return
	var fresh_press := false
	if event is InputEventScreenTouch:
		fresh_press = event.pressed and not event.is_canceled() and not held_touches.has(event.index)
		if event.pressed:held_touches[event.index] = true
		else:held_touches.erase(event.index)
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
		fresh_press = event.pressed and not event.is_canceled() and not held_buttons.has(event.button_index)
		if event.pressed:held_buttons[event.button_index] = true
		else:held_buttons.erase(event.button_index)
	if active and fresh_press and elapsed >= MINIMUM_SECONDS:
		_dismiss()
	elif draining_input and held_touches.is_empty() and held_buttons.is_empty():
		draining_input = false

func _dismiss() -> void:
	if not active or elapsed < MINIMUM_SECONDS:return
	active = false
	draining_input = not held_touches.is_empty() or not held_buttons.is_empty()
	suppress_emulated = true
	$Cover/Video.stop()
	hide()
	dismissed.emit()

func _playback_failed() -> void:
	if appearance != null:appearance.kill()
	active = false
	$Cover/Video.stop()
	hide()
	push_warning("Не удалось воспроизвести обучение: " + video_path)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		held_touches.clear()
		held_buttons.clear()
		draining_input = false
