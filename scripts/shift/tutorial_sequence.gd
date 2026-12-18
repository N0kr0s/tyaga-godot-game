extends "res://scripts/office/tutorial_overlay.gd"

signal finished

const ProgressStore = preload("res://scripts/office/tutorial_progress.gd")
const VIDEOS := ["res://videos/tutorial2.ogv", "res://videos/tutorial3.ogv", "res://videos/tutorial4.ogv"]
var progress_store: RefCounted
var running := false
var clip_index := 0
var next_clip := false

func _ready() -> void:
	super._ready()
	if progress_store == null:progress_store = ProgressStore.new()
	if not enabled or progress_store.is_seen():return
	running = true
	_play_clip.call_deferred()

func _play_clip() -> void:
	next_clip = false
	video_path = VIDEOS[clip_index]
	start()

func blocks_office() -> bool:
	return running or super.blocks_office()

func _process(delta: float) -> void:
	super._process(delta)
	# Consume the closing gesture, including release, before accepting input for the next clip.
	if next_clip and not draining_input:_play_clip()

func _dismiss() -> void:
	if not active or elapsed < MINIMUM_SECONDS:return
	super._dismiss()
	clip_index += 1
	if clip_index < VIDEOS.size():
		next_clip = true
	else:
		if not progress_store.mark_seen():push_warning("Не удалось сохранить просмотр обучения смене.")
		running = false
		finished.emit()

func _playback_failed() -> void:
	super._playback_failed()
	next_clip = false
	running = false
	finished.emit()
