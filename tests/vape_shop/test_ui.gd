extends SceneTree
## Exercise actual scene controls, then optionally capture via a real renderer.
## -- --capture writes previews to /tmp/tyaga-shop-*.png.

var failures := 0
var checks := 0
var stage: SubViewport


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, reason: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(reason)


func shot(name: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var result := stage.get_texture().get_image().save_png("/tmp/tyaga-shop-" + name + ".png")
		check(result == OK, "Screenshot saved")


func settle() -> void:
	for i in 5:
		await process_frame


func run() -> void:
	# A fixed render target avoids desktop tiling changing the requested aspect.
	stage = SubViewport.new()
	stage.size = Vector2i(1600, 900)
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	# The authored scene must be useful even with its controller removed.
	var packed: PackedScene = load("res://scenes/vape_shop.tscn")
	check(packed.get_state().get_node_count() > 150, "Main tscn contains authored UI nodes")
	var preview: Control = packed.instantiate()
	preview.set_script(null)
	stage.add_child(preview)
	await settle()
	check(preview.get_node("%Seller").texture != null, "Seller exists without controller")
	check(preview.get_node("%ProductsGrid").get_child_count() == 6, "Editable prefab previews exist without controller")
	check(not preview.get_node("%ShiftOverlay").visible, "Editor opens on the game layout")
	await shot("editor")
	preview.queue_free()
	await process_frame
	var scene = load("res://scenes/vape_shop.tscn").instantiate()
	scene.records_path = "/tmp/tyaga-shop-ui-test-records.cfg"
	scene.get_node("%RequestText").add_theme_font_size_override("font_size", 24)
	stage.add_child(scene)
	await settle()
	check(scene.request_label.get_theme_font_size("font_size") == 24, "Authored typography survives controller initialization")
	check(scene.overlay.visible, "Hero selector shown on entry")
	await shot("setup")
	scene.get_node("%StartShift").pressed.emit()
	await settle()
	check(scene.session.running and not scene.overlay.visible, "Start opens shift")
	check(scene.grid.get_child_count() == 13, "Liquid catalog populated")
	check(scene.shop.size.x > stage.size.x * 0.5, "Shop occupies more than half the scene")
	check(scene.sell_button.get_global_rect().end.y < scene.size.y, "Sale button within viewport")
	check(scene.document_button.get_global_rect().end.y < scene.size.y, "Document button within viewport")
	await shot("gameplay")
	# Use actual signals, not only direct calls into the rules object.
	scene.cards["liquid_0_2"].pressed.emit()
	check(not scene.sell_button.disabled, "Selecting a product enables confirmation")
	check(scene.selected_icon.visible, "Purchase has visible product icon")
	scene.sell_button.pressed.emit()
	check(scene.session.sales == 1, "Sale button services customer")
	scene.session.tick(0.8)
	check(scene.category == "Жидкости", "Category persists across customers")
	check(scene.session.selected.is_empty(), "Purchase clears across customers")
	scene.change_category("Расходники")
	check(scene.grid.get_child_count() == 6, "Cartridge category and filters")
	scene.get_node("%FilterA").selected = 1
	scene.get_node("%FilterA").item_selected.emit(1)
	check(scene.grid.get_child_count() == 2, "Compatibility filter reduces cartridge list")
	scene.get_node("%DevicesTab").pressed.emit()
	check(scene.category == "Устройства" and scene.grid.get_child_count() == 7, "Authored category tab is connected")
	scene.category = "Жидкости"
	scene.query = "Несуществующий товар"
	scene.populate_catalog()
	check(scene.count_label.text.begins_with("0 из"), "Empty search state")
	scene.query = ""
	scene.change_category("Жидкости")
	scene.session.index = 3
	scene.session.next_customer()
	scene.show_document()
	await settle()
	check(scene.workspace.visible and scene.session.document_checked, "Document opens and is inspected")
	check(scene.workspace.get_global_rect().position.x >= scene.catalog_panel.get_global_rect().position.x, "Document stays within catalog")
	check(scene.workspace.get_global_rect().end.y <= scene.selected_label.get_global_rect().position.y, "Document leaves purchase footer accessible")
	await shot("document")
	scene.show_pause()
	var before: float = scene.session.time_left
	scene.session.tick(3)
	check(scene.session.time_left == before, "Pause button stops time")
	await shot("pause")
	scene.get_node("%ResumeButton").pressed.emit()
	check(not scene.overlay.visible and not scene.session.paused, "Resume continues")
	scene.session.index = 6
	scene.session.next_customer()
	scene.show_refusal()
	scene.get_node("%RefuseRule").pressed.emit()
	check(scene.session.refusals == 1 and not scene.workspace.visible, "Authored refusal reason services the request")
	# Check every hero through the same scene and sequence.
	for hero in ["nokros", "glak", "yan"]:
		scene.chosen_hero = hero
		scene.start_shift()
		await settle()
		check(scene.session.hero == hero and scene.seller.texture != null, "Hero loaded " + hero)
		check(not scene.feedback_panel.visible, "Restart clears old feedback")
		await shot(hero)
	# Logical viewports: 16:9, 16:10 and wider. Physical windows use project scaling.
	for dimensions in [Vector2i(1600, 900), Vector2i(1600, 1000), Vector2i(1920, 900)]:
		stage.size = dimensions
		await settle()
		check(scene.document_button.get_global_rect().end.y <= scene.size.y, "Footer fits at " + str(dimensions))
		check(scene.catalog_panel.size.x >= 640, "Catalog stays readable at " + str(dimensions))
		await shot("aspect-%dx%d" % [dimensions.x, dimensions.y])
	stage.size = Vector2i(1600, 900)
	await settle()
	scene.stress_mode = true
	scene.start_shift()
	await settle()
	check(scene.session.products.size() == 96, "Stress mode loads the separate 96-position catalog")
	check(scene.grid.get_child_count() == 37, "Large liquid category uses the same editable prefab")
	await shot("stress")
	scene.stress_mode = false
	scene.start_shift()
	scene.show_rules()
	await shot("rules")
	scene.workspace.hide()
	# The scene uses an isolated /tmp record file throughout this test.
	scene.set_process(false)
	scene.session.running = false
	scene.records = ConfigFile.new()
	scene.show_report()
	await settle()
	check(scene.overlay.visible, "Report shown")
	await shot("report")
	# A second report must preserve a higher saved record.
	var key: String = scene.session.hero + "_" + scene.Data.RULE_ID + "_base"
	scene.records.set_value("records", key, 9999)
	scene.show_report()
	check(scene.records.get_value("records", key) == 9999, "Lower score does not erase personal best")
	scene.queue_free()
	await process_frame
	print("Vape shop UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
