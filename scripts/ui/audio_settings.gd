extends VBoxContainer

func _ready() -> void:
	$Music.value_changed.connect(func(value: float): AudioManager.set_music_volume(value / 100.0))
	$Effects.value_changed.connect(func(value: float): AudioManager.set_effects_volume(value / 100.0))
	$Music.drag_ended.connect(func(_changed: bool):AudioManager.save_settings())
	$Effects.drag_ended.connect(func(_changed: bool):AudioManager.save_settings())
	AudioManager.volumes_changed.connect(refresh)
	refresh()

func refresh() -> void:
	$Music.set_value_no_signal(roundf(AudioManager.music_volume * 100))
	$Effects.set_value_no_signal(roundf(AudioManager.effects_volume * 100))
	$MusicLabel.text = "Музыка · %d%%" % roundi(AudioManager.music_volume * 100)
	$EffectsLabel.text = "Звуки · %d%%" % roundi(AudioManager.effects_volume * 100)
