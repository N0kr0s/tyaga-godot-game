extends Node

@export var bank: ShiftAudioBank
@export_range(-40, 0) var effects_db := -10.0
@export_range(-50, 0) var shop_db := -24.0
@export_range(-50, 0) var street_db := -29.0
var muted := false
var next_player := 0

func _ready() -> void:
	if bank != null and bank.footsteps != null:
		var stream := bank.footsteps.duplicate() as AudioStreamOggVorbis
		stream.loop = true
		$Footsteps.stream = stream

func set_walking(value: bool) -> void:
	if value and not muted and $Footsteps.stream != null:
		if not $Footsteps.playing:$Footsteps.play()
	else:
		$Footsteps.stop()

func play_event(event: StringName) -> void:
	if muted or bank == null:
		return
	if event == &"footsteps":return # Continuous recording belongs to the movement interval.
	if event == &"sale":
		$Cash.stream = bank.sale
		$Beep.stream = bank.sale_beep
		if $Cash.stream != null:$Cash.play()
		if $Beep.stream != null:$Beep.play()
		return
	var stream: AudioStream = bank.get(event)
	if stream == null:
		return
	var player: AudioStreamPlayer = $Effects.get_child(next_player)
	next_player = (next_player + 1) % $Effects.get_child_count()
	player.stream = stream
	player.volume_db = effects_db
	player.play()

func start_ambience() -> void:
	if bank == null or muted:
		return
	$Shop.stream = bank.shop_ambience
	$Street.stream = bank.street_ambience
	$Shop.volume_db = shop_db
	$Street.volume_db = street_db
	if $Shop.stream != null:
		$Shop.play()
	if $Street.stream != null:
		$Street.play()

func set_progress(progress: float) -> void:
	$Street.volume_db = street_db - progress * 8.0

func set_muted(value: bool) -> void:
	muted = value
	stop_all()
	if not muted:
		start_ambience()

func stop_all() -> void:
	$Footsteps.stop()
	$Cash.stop()
	$Beep.stop()
	$Shop.stop()
	$Street.stop()
	for player in $Effects.get_children():
		player.stop()

func _exit_tree() -> void:
	stop_all()
