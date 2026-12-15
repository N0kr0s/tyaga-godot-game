extends "res://scripts/ui/text_dialogue.gd"
signal advance_requested

func _skip_input(_event: InputEvent) -> void:
	# The office controller handles clicks anywhere before GUI dispatch.
	pass
