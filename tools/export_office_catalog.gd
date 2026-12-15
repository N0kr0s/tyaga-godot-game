extends SceneTree
func _initialize() -> void:
	var catalog := OfficeCatalog.new()
	if not catalog.read():
		for error in catalog.errors:push_error(error)
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Usage: --script tools/export_office_catalog.gd -- /server/src/office-catalog.json")
		quit(1)
		return
	var file := FileAccess.open(args[0],FileAccess.WRITE)
	if file == null:
		push_error("Cannot write output")
		quit(1)
		return
	file.store_string(JSON.stringify({"version":1,"characters":catalog.characters,"events":catalog.events},"  "))
	print("OFFICE CATALOG EXPORTED: %d events" % catalog.events.size())
	quit()
