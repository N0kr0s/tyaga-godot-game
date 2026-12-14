extends TextureRect

@export var emotions: Array[Texture2D] = []
var emotion := -1

func set_patience(value: float) -> void:
	var next := 0 if value > 0.5 else (1 if value > 0.2 else 2)
	if next != emotion and next < emotions.size():
		emotion = next
		texture = emotions[emotion]
