extends SceneTree
func _initialize():run.call_deferred()
func run():
	root.get_node("PlayerData").token=""
	var profile=load("res://scenes/profile.tscn").instantiate()
	root.add_child(profile)
	await profile.open(true)
	var avatar=profile.get_node(profile.MAIN+"/Identity/Avatar")
	var fallback=avatar.texture
	profile.training=false
	profile.profile.avatar_url="https://example.invalid/avatar.png"
	profile.avatar_url=profile.profile.avatar_url
	profile.avatar_player=root.get_node("PlayerData").player_id
	profile._avatar_completed(HTTPRequest.RESULT_SUCCESS,404,PackedStringArray(),PackedByteArray())
	assert(avatar.texture==fallback)
	var image=Image.create(4,4,false,Image.FORMAT_RGBA8);image.fill(Color.RED)
	profile._avatar_completed(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),image.save_png_to_buffer())
	assert(avatar.texture!=fallback and avatar.texture.get_image().get_pixel(0,0)==Color.RED)
	profile.training=true;profile.render()
	assert(avatar.texture==fallback)
	profile.close();profile.queue_free();await process_frame
	print("AVATAR PASS: valid PNG, failed request fallback, training fallback")
	quit()
