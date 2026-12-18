extends RefCounted

static func create():
	var scene=load("res://scenes/shift/shift.tscn").instantiate()
	scene.get_node("Tutorial").enabled=false
	return scene
