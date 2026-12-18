extends SceneTree
func _initialize():call_deferred("run")
func run():
	var player_data=root.get_node("PlayerData")
	set_meta("office_training",true)
	player_data.token=""
	var initial_office=load("res://tests/office/office_fixture.gd").create()
	root.add_child(initial_office)
	current_scene=initial_office
	await create_timer(0.5).timeout
	var office=current_scene
	var anchors: Dictionary=office.player_anchors.duplicate(true)
	for name in ["Nokros","GLaK","Yanibox"]:
		player_data.apply_server_profile({"selected_skin":{"name":name}})
		var appearance=player_data.player_appearance()
		for group in anchors:
			var player=office.get_node("Composition/"+group+"/player")
			assert(player.texture==appearance.texture)
			var offset=(appearance.foot_uv-Vector2(0.5,0.5))*player.texture.get_size()
			if player.flip_h:offset.x = -offset.x
			assert((player.position+offset*player.scale).is_equal_approx(anchors[group].feet))
			assert(is_equal_approx(player.texture.get_height()*appearance.visible_height_fraction*player.scale.y,anchors[group].height))
		var shop=load("res://scenes/shift/shop.tscn").instantiate()
		root.add_child(shop)
		assert(shop.get_node("Seller").appearance==appearance)
		shop.free()
	# A fresh server response restores the choice after clearing client memory.
	player_data.selected_player="yanibox"
	player_data.apply_server_profile({"selected_skin":{"name":"Nokros"}})
	assert(player_data.selected_player=="nokros")
	var npc=office.get_node("Interactions").npcs.guard
	var player=npc.get_parent().get_node("player")
	npc.place_player(player)
	var offset=(player.get_meta("foot_uv")-Vector2(0.5,0.5))*player.texture.get_size()
	if player.flip_h:offset.x = -offset.x
	assert((player.global_position+offset*player.global_scale).is_equal_approx(npc.get_node("PlayerSpot").global_position))
	player_data.apply_server_profile({"selected_skin":{"name":"unknown"}})
	assert(player_data.selected_player=="yanibox")
	print("PLAYER VISUAL PASS")
	quit()
