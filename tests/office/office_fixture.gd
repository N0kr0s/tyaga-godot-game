extends RefCounted

static func create():
	var scene=load("res://scenes/office/main.tscn").instantiate()
	scene.get_node("Tutorial").enabled=false
	return scene
