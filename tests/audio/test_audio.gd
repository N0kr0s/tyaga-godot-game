extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func run() -> void:
	root.size = Vector2i(1280,720)
	var manager = root.get_node("AudioManager")
	var previous_path: String = manager.settings_path
	var previous_music: float = manager.music_volume
	var previous_effects: float = manager.effects_volume
	manager.settings_path = "user://test_audio_settings.cfg"
	manager.get_node("SaveDelay").stop()
	check(manager.shop_tracks.size() == 4, "All four shop songs discovered")
	var last := ""
	for round_index in 10:
		var seen: Array[String] = []
		for i in manager.shop_tracks.size():
			var track: String = manager.take_shop_track()
			check(not track.ends_with("jewels.ogg"), "Office song excluded from shop")
			check(track != last, "No immediate repeat across shuffle rounds")
			seen.append(track)
			last = track
		seen.sort()
		check(seen == manager.shop_tracks, "Every song plays exactly once in a round")
	var first = load("res://scenes/audio_settings.tscn").instantiate()
	var second = load("res://scenes/audio_settings.tscn").instantiate()
	root.add_child(first)
	root.add_child(second)
	first.get_node("Music").value = 25
	first.get_node("Effects").value = 40
	check(is_equal_approx(manager.music_volume,0.25), "Music slider changes shared setting")
	check(second.get_node("Music").value == 25 and second.get_node("Effects").value == 40, "Other menu immediately synchronizes")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")),0.25), "Music bus receives volume")
	first.get_node("Effects").value = 0
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")), "Zero effects truly mutes")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Effects mute does not mute music")
	for bus in ["ShiftSFX","ShiftVoice","ShiftAmbience"]:
		check(AudioServer.get_bus_send(AudioServer.get_bus_index(bus)) == &"Effects", "Effects include voice and ambience: "+bus)
	manager.set_effects_volume(0.4)
	manager.save_settings()
	var reloaded = load("res://scenes/audio_manager.tscn").instantiate()
	reloaded.settings_path = manager.settings_path
	root.add_child(reloaded)
	check(is_equal_approx(reloaded.music_volume,0.25) and is_equal_approx(reloaded.effects_volume,0.4), "Mix survives manager recreation")
	reloaded.queue_free()
	manager.play_office()
	check(manager.current_track.ends_with("jewels.ogg") and manager.get_node("Music").stream.loop, "Office uses looping Jewels")
	paused = true
	await create_timer(0.05,true).timeout
	check(manager.get_node("Music").playing and manager.can_process(), "Music continues in pause menu")
	first.get_node("Music").value=35
	check(is_equal_approx(manager.music_volume,0.35), "Mix can change while paused")
	paused = false
	manager.play_shop()
	check(not manager.current_track.ends_with("jewels.ogg") and not manager.get_node("Music").stream.loop, "Shop advances finite shuffled songs")
	manager.get_node("Music").finished.emit()
	check(manager.current_track != "" and manager.get_node("Music").playing, "Playlist advances after completion")
	var audio = load("res://scenes/shift/audio.tscn").instantiate()
	root.add_child(audio)
	audio.play_event(&"swipe")
	check(not audio.get_node("Cash").playing and not audio.get_node("Beep").playing, "Refusal has no cash or sale beep")
	check(audio.get_node("Effects/Effect0").stream.resource_path.ends_with("bamboo-swing.wav"), "Refusal uses bamboo swing")
	audio.play_event(&"sale")
	check(audio.get_node("Cash").playing and audio.get_node("Beep").playing, "Sale starts both sounds together")
	check(audio.get_node("Cash").volume_db < audio.effects_db, "Register is quieter than regular effects")
	audio.play_event(&"paper_open")
	check(audio.get_node("Effects/Effect1").stream.resource_path.ends_with("pasport_open.ogg"), "Passport opening sound mapped")
	var shop = load("res://scenes/shift/shop.tscn").instantiate()
	root.add_child(shop)
	shop.walking_changed.connect(audio.set_walking)
	var buyer = load("res://data/shift/case_01.tres")
	shop.arrive(buyer,0.2)
	check(audio.get_node("Footsteps").playing,"Arrival starts one continuous steps stream")
	await create_timer(0.3).timeout
	check(not audio.get_node("Footsteps").playing,"Steps stop at counter before recording ends")
	shop.leave(0.2)
	check(audio.get_node("Footsteps").playing,"Departure restarts steps")
	await create_timer(0.3).timeout
	check(not audio.get_node("Footsteps").playing,"Steps stop when buyer exits")
	shop.arrive(buyer,1)
	shop.stop_presentation()
	check(not audio.get_node("Footsteps").playing,"Interrupted animation cannot leave footsteps running")
	audio.stop_all()
	check(not audio.get_node("Cash").playing and not audio.get_node("Beep").playing,"Stopping scene clears sale effects")
	root.get_node("PlayerData").token = ""
	var online_view = load("res://scenes/shift/shift.tscn").instantiate()
	online_view.auto_start=false
	online_view.progress_path=""
	online_view.customer_catalog_path=""
	root.add_child(online_view)
	online_view.session.current=buyer
	online_view.last_visit=1
	online_view.last_phase_name="counter"
	var state := {"phase":"reaction","rate":0.8,"gross":100,"fines":3000,"served":1,"sales":1,"lost":0,"paused":false,
		"current":{"id":1,"patience_seconds":12},"last_outcome":{"sold":true,"lost":false,"fine":3000,"amount":100,"delta":-0.08}}
	online_view.get_node("GameAPI").state=state
	online_view._apply_state()
	var online_audio=online_view.get_node("Audio")
	check(online_audio.get_node("Cash").playing and online_audio.get_node("Beep").playing,"Confirmed online sale also plays pair even with a fine")
	await process_frame
	online_audio.stop_all()
	online_view._apply_state()
	check(not online_audio.get_node("Cash").playing,"Repeated server snapshots do not replay sale")
	online_view.last_phase_name="counter"
	state.last_outcome={"sold":false,"lost":false,"fine":0,"amount":0,"delta":0}
	online_view._apply_state()
	check(not online_audio.get_node("Cash").playing and online_audio.get_node("Effects/Effect0").stream.resource_path.ends_with("bamboo-swing.wav"),"Confirmed online refusal uses bamboo only")
	online_audio.stop_all()
	online_view.get_node("Inspection").prepare_customer(buyer,1)
	var passport=online_view.get_node("Inspection/DeskLayer/Items/Passport")
	passport.toggle_open()
	check(online_audio.get_node("Effects/Effect1").stream.resource_path.ends_with("pasport_open.ogg"),"Actual passport opening reaches sound player")
	await process_frame
	online_audio.stop_all()
	online_view.queue_free()
	first.queue_free();second.queue_free();audio.queue_free();shop.queue_free()
	await process_frame
	manager.stop_music()
	manager.get_node("SaveDelay").stop()
	DirAccess.remove_absolute(manager.settings_path)
	manager.settings_path = previous_path
	manager.music_volume = previous_music
	manager.effects_volume = previous_effects
	manager.apply_mix()
	await create_timer(0.3).timeout # Let the mixer release stopped streaming playbacks.
	print("AUDIO CHECKS: ",checks-failures," passed, ",failures," failed")
	quit(1 if failures else 0)
