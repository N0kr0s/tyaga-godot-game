extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	set_meta("office_training",true)
	change_scene_to_file("res://scenes/office/main.tscn")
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
	assert(interactions.blocked())
	assert(profile.get_node(profile.QUESTS+"/Rows").get_child(0).get_node("Row/Texts/Title").text=="Нет активных квестов")
	profile.progression.quests=[{"name":"Done","completed_at":"today","accepted":true}]
	profile.render()
	assert(profile.get_node(profile.QUESTS+"/Rows").get_child_count()==1)
	assert(profile.get_node(profile.QUESTS+"/Rows").get_child(0).get_node("Row/Texts/Title").text=="Нет активных квестов")
	profile.tabs.current_tab=2
	profile.progression.global_quests=[{"name":"Новый год!","progress":1000000,"target":1000000}]
	profile.render()
	assert("ВЫПОЛНЕН" in profile.get_node(profile.QUESTS+"/Event/Overlay/Text/Status").text)
	profile.close()
	assert(not paused and not profile.visible)
	assert(not interactions.blocked())
	print("OFFICE PROFILE PASS")
	quit()
