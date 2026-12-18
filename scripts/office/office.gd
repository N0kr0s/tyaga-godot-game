extends Control

var screen_index: int:
	get: return $Composition.part
@export var swipe_distance := 90.0
var candidate: Sprite2D
var start := Vector2.ZERO
var captured := false
var captured_touch := -1

func tutorial_blocked() -> bool:
	return $Tutorial.blocks_office()

func _input(event: InputEvent) -> void:
	if tutorial_blocked():return
	if not captured or event.device == InputEvent.DEVICE_ID_EMULATION:return
	var release: bool = (event is InputEventScreenTouch and event.index == captured_touch and not event.pressed) or (event is InputEventMouseButton and captured_touch == -1 and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed)
	if not release:return
	captured=false
	get_viewport().set_input_as_handled()
	if event.is_canceled() or $Interactions.blocked() or $Composition.transitioning:return
	var delta: Vector2 = event.position-start
	var threshold := clampf(get_viewport_rect().size.x/1280.0*swipe_distance,36,swipe_distance)
	if absf(delta.x)>=threshold and absf(delta.x)>absf(delta.y)*1.15:
		move(-1 if delta.x>0 else 1)
	elif delta.length()<14.0 and candidate!=null and candidate==$Interactions.hit(event.position):
		$Interactions.interact(candidate)
		candidate.react_to_click()
var player_anchors: Dictionary = {}

func _ready() -> void:
	AudioManager.play_office()
	$UI/PointsPaper.pressed.connect($Interactions.open_quests)
	$UI/Profile.closed.connect(func():
		if $Interactions.online:$Interactions.refresh())
	$Interactions.event_completed.connect(func(event_id: String):
		if event_id == "archivist_intro":$Tutorial.start())
	$Tutorial.dismissed.connect(func():
		captured=false
		candidate=null
		captured_touch=-1)
	for group in ["Control","Control2","Control3"]:
		var player: Sprite2D=$Composition.get_node(group+"/player")
		var dimensions := player.texture.get_size()
		var offset := (Vector2(0.494140625,0.962890625)-Vector2(0.5,0.5))*dimensions
		if player.flip_h:offset.x = -offset.x
		player_anchors[group]={"feet":player.position+offset*player.scale,"height":dimensions.y*0.924479167*player.scale.y,"aspect":player.scale.x/player.scale.y}
	PlayerData.appearance_changed.connect(apply_player_appearance)
	apply_player_appearance()
	$UI/MenuButton.pressed.connect(func():set_menu(not $UI/Menu.visible))
	$UI/Menu/Buttons/Exit.pressed.connect(func():GameExit.leave(get_tree()))
	$UI/Menu/Buttons/Resume.pressed.connect(func():set_menu(false))
	$UI/Left.pressed.connect(func(): move(-1))
	$UI/Right.pressed.connect(func(): move(1))
	$UI/Work.pressed.connect(work)
	$Composition.part_changed.connect(_update_navigation)
	$Composition.layout_changed.connect(_layout_changed)
	get_viewport().size_changed.connect(_layout_changed)
	_update_navigation(screen_index)
	_layout_changed()

func _layout_changed() -> void:
	var safe := ResponsiveLayout.safe_rect(get_viewport())
	var width := minf(220,maxf(90,(safe.size.x-112)/2.0))
	$UI/MoneyPaper.position=safe.position+Vector2(20,20)
	$UI/MoneyPaper.size=Vector2(width,51)
	$UI/MoneyPaper/Icon.visible=width>=180
	var money: Label=$UI/MoneyPaper/Money
	money.position.x=50 if width>=180 else 8
	money.size.x=width-money.position.x-8
	$UI/PointsPaper.position=safe.position+Vector2(30+width,20)
	$UI/PointsPaper.size=Vector2(width,51)
	for label in [money,$UI/PointsPaper]:
		var font: Font=label.get_theme_font("font")
		var font_size := 26
		while font_size>8 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>label.size.x-12:font_size-=1
		label.add_theme_font_size_override("font_size",font_size)
	captured = false
	candidate = null
	if $UI/Dialogue.visible and $Interactions.line_index < $Interactions.lines.size():
		$Interactions.show_line()

func apply_player_appearance() -> void:
	var appearance: CharacterAppearance=PlayerData.player_appearance()
	for group in player_anchors:
		var player: Sprite2D=$Composition.get_node(group+"/player")
		var anchor: Dictionary=player_anchors[group]
		player.texture=appearance.texture
		var dimensions:=player.texture.get_size()
		var factor: float=anchor.height/(dimensions.y*appearance.visible_height_fraction)
		player.scale=Vector2(factor*anchor.aspect,factor)
		var offset: Vector2=(appearance.foot_uv-Vector2(0.5,0.5))*dimensions
		if player.flip_h:offset.x = -offset.x
		player.position=anchor.feet-offset*player.scale
		player.set_meta("foot_uv",appearance.foot_uv)
		player.set_meta("visible_fraction",appearance.visible_height_fraction)
		player.set_meta("head_uv",Vector2(appearance.foot_uv.x,0.04 if PlayerData.selected_player=="yanibox" else 0.01))

func move(direction: int) -> void:
	if $Composition.transitioning or $Interactions.blocked(): return
	$Composition.part = clampi(screen_index + direction, 0, 2)

func _update_navigation(index: int) -> void:
	$UI/Left.visible = index > 0
	$UI/Right.visible = index < 2
	$UI/Work.visible = index == 2

func work() -> void:
	if $Composition.transitioning or $Interactions.blocked(): return
	if get_tree().get_meta("office_training", false) and not get_tree().get_meta("office_offline_fallback",false):
		get_tree().set_meta("next_shift_training", true)
	get_tree().set_meta("office_start_work",true)
	get_tree().change_scene_to_file("res://scenes/shift/shift.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:return
	if $Interactions.blocked() or $Composition.transitioning:return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_A: move(-1)
		elif event.physical_keycode == KEY_D: move(1)
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:
			if captured:return
			captured_touch=event.index if event is InputEventScreenTouch else -1
			start = event.position
			candidate = $Interactions.hit(event.position)
			captured = true

func set_menu(value: bool) -> void:
	if tutorial_blocked():return
	captured=false
	$UI/Menu.visible=value
	get_tree().paused=value

func _exit_tree() -> void:
	if $UI/Menu.visible:get_tree().paused=false
