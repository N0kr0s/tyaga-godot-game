extends Node
## Shared local mix and one music player across office, profile and shop.
signal volumes_changed

@export_file("*.cfg") var settings_path := "user://audio_settings.cfg"
@export_dir var music_directory := "res://music"
@export var office_track: AudioStreamOggVorbis
@export_range(-40, 0) var music_gain_db := -12.0
var music_volume := 0.6
var effects_volume := 0.8
var context := ""
var current_track := ""
var shop_tracks: Array[String] = []
var queue: Array[String] = []
var last_shop_track := ""

func _ready() -> void:
	$SaveDelay.timeout.connect(save_settings)
	$Music.finished.connect(_next_song)
	load_settings()
	refresh_playlist()

func refresh_playlist() -> void:
	shop_tracks.clear()
	queue.clear()
	for file in ResourceLoader.list_directory(music_directory):
		if file.get_extension().to_lower() in ["ogg", "mp3", "wav"] and file.to_lower() != "jewels.ogg":
			shop_tracks.append(music_directory.path_join(file))
	shop_tracks.sort()

func take_shop_track() -> String:
	if shop_tracks.is_empty():return ""
	if queue.is_empty():
		queue.assign(shop_tracks)
		queue.shuffle()
		# Every song plays once per round, without repeating across round boundaries.
		if queue.size() > 1 and queue.back() == last_shop_track:
			var index := randi_range(0, queue.size()-2)
			var swap := queue[index]
			queue[index] = queue.back()
			queue[queue.size()-1] = swap
	last_shop_track = queue.pop_back()
	return last_shop_track

func play_office() -> void:
	if context == "office" and $Music.playing:return
	context = "office"
	$Music.stop()
	if office_track == null:return
	var stream := office_track.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	current_track = office_track.resource_path
	$Music.stream = stream
	$Music.volume_db = music_gain_db
	$Music.play()

func play_shop() -> void:
	if context == "shop" and $Music.playing:return
	context = "shop"
	_next_song()

func _next_song() -> void:
	if context != "shop":return
	current_track = take_shop_track()
	$Music.stop()
	if current_track.is_empty():return
	var stream := load(current_track).duplicate() as AudioStream
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = false
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	$Music.stream = stream
	$Music.volume_db = music_gain_db
	$Music.play()

func stop_music() -> void:
	context = ""
	current_track = ""
	$Music.stop()
	$Music.stream = null

func set_music_volume(value: float) -> void:
	if not is_finite(value):return
	music_volume = clampf(value, 0, 1)
	_mix_changed()

func set_effects_volume(value: float) -> void:
	if not is_finite(value):return
	effects_volume = clampf(value, 0, 1)
	_mix_changed()

func _mix_changed() -> void:
	apply_mix()
	volumes_changed.emit()
	$SaveDelay.start()

func apply_mix() -> void:
	for pair in [["Music",music_volume],["Effects",effects_volume]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus < 0:continue
		AudioServer.set_bus_mute(bus, pair[1] <= 0)
		AudioServer.set_bus_volume_linear(bus, maxf(pair[1], 0.0001))

func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path) == OK:
		var music = config.get_value("audio", "music", 0.6)
		var effects = config.get_value("audio", "effects", 0.8)
		if (music is float or music is int) and is_finite(music):music_volume=clampf(music,0,1)
		if (effects is float or effects is int) and is_finite(effects):effects_volume=clampf(effects,0,1)
	apply_mix()
	volumes_changed.emit()

func save_settings() -> void:
	$SaveDelay.stop()
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "effects", effects_volume)
	if config.save(settings_path) != OK:push_warning("Не удалось сохранить громкость звука")

func _exit_tree() -> void:
	stop_music()
	if not $SaveDelay.is_stopped():save_settings()
