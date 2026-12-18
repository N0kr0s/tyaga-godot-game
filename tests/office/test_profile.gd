extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	set_meta("office_training",true)
	var initial_office=load("res://tests/office/office_fixture.gd").create()
	root.add_child(initial_office)
	current_scene=initial_office
	await create_timer(0.7).timeout
	var office=current_scene
	var interactions=office.get_node("Interactions")
	await interactions.interact(interactions.npcs.archivist)
	var profile=office.get_node("UI/Profile")
	assert(not profile.visible and not interactions.lines.is_empty())
	assert(interactions.npcs.archivist.get_node("Marker").visible)
	while not interactions.lines.is_empty():
		interactions.bubble.finish()
		await interactions.advance()
	assert(not interactions.npcs.archivist.get_node("Marker").visible)
	await interactions.interact(interactions.npcs.archivist)
	assert(profile.visible and paused)
	profile.get_node("Margin/Page/Header/Audio").pressed.emit()
	await process_frame
	assert(profile.get_node("AudioPopup").visible,"Profile exposes shared audio settings")
	var escape := InputEventKey.new()
	escape.pressed=true
	escape.keycode=KEY_ESCAPE
	escape.physical_keycode=KEY_ESCAPE
	root.push_input(escape,true)
	await process_frame
	assert(not profile.get_node("AudioPopup").visible and profile.visible and paused,"Escape closes sound popup without closing profile")
	assert(interactions.blocked())
	assert(profile.get_node(profile.QUESTS+"/Rows").get_child(0).get_node("Row/Texts/Title").text=="Нет активных квестов")
	profile.progression.quests=[{"name":"Done","completed_at":"today","accepted":true}]
	profile.render()
	assert(profile.get_node(profile.QUESTS+"/Rows").get_child_count()==1)
	assert(profile.get_node(profile.QUESTS+"/Rows").get_child(0).get_node("Row/Texts/Title").text=="Нет активных квестов")
	profile.tabs.current_tab=2
	profile.progression.global_quests=[{"code":"new_year_2027","name":"Новый год!","progress":1000000,"target":1000000,"status":"active","ends_at":"2027-01-01T00:00:00+03:00"}]
	profile.render()
	assert("Цель достигнута" in profile.get_node(profile.QUESTS+"/Event/Overlay/Text/Status").text)
	profile.close()
	assert(not paused and not profile.visible)
	assert(not interactions.blocked())
	office.queue_free()
	root.get_node("AudioManager").stop_music()
	await create_timer(0.3).timeout
	print("OFFICE PROFILE PASS")
	quit()
