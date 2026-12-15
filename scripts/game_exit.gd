class_name GameExit
extends RefCounted

static func leave(tree: SceneTree) -> void:
	tree.paused=false
	if OS.has_feature("web"):
		tree.change_scene_to_file("res://scenes/game_closed.tscn")
	else:tree.quit()
