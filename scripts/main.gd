extends Control


@export var name_label: Label
@export var score_label: Label


func _ready():
	name_label.text = PlayerData.player_name
	score_label.text = str(PlayerData.points)
