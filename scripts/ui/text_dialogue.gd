extends Control

signal line_finished

@export_range(10, 80) var characters_per_second := 30.0
@export_range(1, 8) var voice_every_characters := 3
@export var comma_pause := 0.12
@export var sentence_pause := 0.24
@export var pitch_variation := 0.035

var elapsed := 0.0
var next_character := 0.0
var typing := false
var spoken_characters := 0
var voice_pitch := 1.0
var last_voice_time := -1.0
var muted := false

func _ready() -> void:
	set_process(false)
	$Text.gui_input.connect(_skip_input)

func say(text: String, appearance: CharacterAppearance = null) -> void:
	stop()
	$Text.text = text
	$Text.visible_characters = 0
	spoken_characters = 0
	elapsed = 0
	next_character = 0
	last_voice_time = -1
	if appearance != null:
		$Voice.stream = appearance.voice
		voice_pitch = appearance.voice_pitch
		$Voice.volume_db = appearance.voice_db
	else:
		$Voice.stream = null
	typing = not text.is_empty()
	visible = not text.is_empty()
	set_process(typing)

func _process(delta: float) -> void:
	elapsed += delta
	var advances := 0
	while typing and elapsed >= next_character and advances < 8:
		advances += 1
		var index: int = $Text.visible_characters
		if index >= $Text.text.length():
			finish()
			break
		var character: String = $Text.text.substr(index, 1)
		$Text.visible_characters += 1
		next_character += 1.0 / characters_per_second
		if character in [".", "!", "?", "…", "\n"]:
			next_character += sentence_pause
		elif character in [",", ";", ":"]:
			next_character += comma_pause
		elif character != " ":
			spoken_characters += 1
			if spoken_characters % voice_every_characters == 0 and elapsed - last_voice_time > 0.07:
				_voice()

func _voice() -> void:
	if $Voice.stream != null and not muted:
		$Voice.pitch_scale = voice_pitch + randf_range(-pitch_variation, pitch_variation)
		$Voice.play()
	last_voice_time = elapsed

func finish() -> void:
	$Text.visible_characters = -1
	typing = false
	set_process(false)
	$Voice.stop()
	line_finished.emit()

func stop() -> void:
	typing = false
	set_process(false)
	$Voice.stop()

func _skip_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		finish()
		$Text.accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		finish()
		$Text.accept_event()
