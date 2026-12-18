extends Node

const Numbers = preload("res://scripts/ui/game_numbers.gd")

signal event_completed(event_id: String)

var catalog := OfficeCatalog.new()
var state := {"money":350,"shop_rate":0.8,"completed_shifts":0,"points":"0","accepted":[],"completed":[],"events":[],"achievements":[]}
var online := false
var debug_hr_unlocked := false
var busy := false
var lines: Array = []
var line_index := 0
var dialogue_id := ""
var current_event_id := ""
var local_event: Dictionary = {}
var active_shift := false
var available := false
var remote_interactions: Dictionary = {}
var pending: Dictionary = {}
var saved_player: Sprite2D
var saved_transform: Transform2D
var saved_flip := false
var swallow_release := false
var current_npc: Sprite2D
var npcs: Dictionary = {}
@onready var office = get_parent()
@onready var api = $API
@onready var bubble = $"../UI/Dialogue"

func _ready() -> void:
	if not catalog.read():
		$"../UI/Status".text = "\n".join(catalog.errors)
		push_error($"../UI/Status".text)
		return
	for group_name in ["Control","Control2","Control3"]:
		for child in office.get_node("Composition/"+group_name).get_children():
			if child is Sprite2D and child.get("character_id") != null:
				npcs[child.character_id] = child
				var data: Dictionary = catalog.characters[child.character_id]
				child.texture = load(data.texture)
	bubble.advance_requested.connect(advance)
	$"../UI/Retry".pressed.connect(retry)
	$"../UI/Achievements/Close".pressed.connect(func(): $"../UI/Achievements".hide())
	$"../UI/Achievements/Reset".pressed.connect(func(): $"../UI/ConfirmReset".popup_centered())
	$"../UI/ConfirmReset".confirmed.connect(reset_achievements)
	$NoticeTimer.timeout.connect(func(): $"../UI/AchievementNotice".hide())
	bubble.hide()
	# F6 skips auth/menu, so it must establish its own local training context.
	if editor_office_launch():get_tree().set_meta("office_training",true)
	online = not PlayerData.token.is_empty() and not get_tree().get_meta("office_training",false)
	$"../UI/Achievements/Reset".visible=not online
	if online:
		await refresh()

	else:
		available=true
		update_markers()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and is_hr_preview_key(event):
		if not online and get_tree().get_meta("office_training",false):
			get_viewport().set_input_as_handled()
			unlock_hr_preview()
		return
	if office.tutorial_blocked():return
	if $"../UI/Profile".visible:return
	if $"../UI/Menu".visible:return
	if event.device == InputEvent.DEVICE_ID_EMULATION:return
	var pointer: bool = event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	if not pointer:return
	if $"../UI/MenuButton".get_global_rect().has_point(event.position):return
	if not event.pressed and swallow_release:
		swallow_release=false
		get_viewport().set_input_as_handled()
		return
	if not event.pressed or (lines.is_empty() and not busy and pending.is_empty()):return
	if not pending.is_empty() and $"../UI/Retry".visible and $"../UI/Retry".get_global_rect().has_point(event.position):return
	get_viewport().set_input_as_handled()
	swallow_release=true
	office.captured=false
	if busy or not pending.is_empty() or lines.is_empty():return
	if bubble.typing:bubble.finish()
	else:advance()

func blocked() -> bool:
	return office.tutorial_blocked() or not available or busy or not lines.is_empty() or not pending.is_empty() or $"../UI/Achievements".visible or $"../UI/Menu".visible or $"../UI/Profile".visible

func refresh() -> void:
	busy = true
	var result: Dictionary = await api.call_api(HTTPClient.METHOD_GET,"/me/office")
	if result.is_empty():
		busy = false
		$"../UI/Status".text = api.error_message
		$"../UI/Retry".show()
		return
	var profile: Dictionary = await api.call_api(HTTPClient.METHOD_GET,"/me/profile")
	busy=false
	if profile.is_empty():
		$"../UI/Status".text=api.error_message
		$"../UI/Retry".show()
		return
	PlayerData.apply_server_profile(profile)
	# Older office snapshots omit points, but progression already exposes the exact balance.
	if not result.state.has("points"):
		busy=true
		var progression: Dictionary=await api.call_api(HTTPClient.METHOD_GET,"/me/progression")
		busy=false
		if progression.has("points"):result.state.points=progression.points
	apply_response(result)

func apply_response(result: Dictionary) -> void:
	var old_achievements: Array=state.get("achievements",[]).duplicate()
	var announce := available
	available=true
	active_shift=result.get("active_shift",false)
	state = result.state
	if online:PlayerData.money=int(state.money)
	remote_interactions.clear()
	for item in result.get("interactions",[]):remote_interactions[item.npc_id]=item
	update_markers()
	if announce:announce_new_achievements(old_achievements)
	$"../UI/Retry".hide()

func update_markers() -> void:
	for id in npcs:
		var event := catalog.choose(id,state)
		if id=="hr" and debug_hr_unlocked and not online:event=hr_preview_event()
		npcs[id].set_interaction(remote_interactions.get(id,{}).get("marker", "") if online else event.get("marker", ""))
		if active_shift:npcs[id].set_interaction("")
	$"../UI/MoneyPaper/Money".text="%s ₽" % Numbers.short(state.money)
	$"../UI/PointsPaper".text="★ %s очк." % Numbers.short(state.get("points","—") if online else "0")
	office._layout_changed()
	$"../UI/Status".text = ("Тренировка" if not online else "")

func hit(point: Vector2) -> Sprite2D:
	for id in npcs:
		var npc: Sprite2D = npcs[id]
		if npc.is_visible_in_tree() and npc.contains_point(point):return npc
	return null

func interact(npc: Sprite2D) -> void:
	if active_shift or blocked() or office.get_node("Composition").transitioning:return
	var event := hr_preview_event() if npc.character_id=="hr" and debug_hr_unlocked and not online else catalog.choose(npc.character_id,state)
	var has_event: bool = not remote_interactions.get(npc.character_id,{}).get("event_id","").is_empty() if online else not event.is_empty()
	if npc.character_id == "archivist" and not has_event:
		office.captured=false
		await $"../UI/Profile".open(not online,state,reset_from_profile)
		return
	if online:
		if remote_interactions.get(npc.character_id,{}).get("event_id", "").is_empty():return
	elif event.is_empty():return
	current_event_id = str(remote_interactions.get(npc.character_id,{}).get("event_id","")) if online else str(event.id)
	current_npc = npc
	var player: Sprite2D = npc.get_parent().get_node("player")
	saved_player=player
	saved_transform=player.transform
	saved_flip=player.flip_h
	npc.place_player(player)
	if online:
		await send("interact",{"npc_id":npc.character_id})
	else:
		local_event = event
		var denied := false
		for requirement in event.get("requirements",[]):
			if not OfficeCatalog.matches(requirement.condition,state):
				start_lines(event.failure_replies.get(requirement.reason,event.failure_replies.get("default",[])))
				local_event = {}
				current_event_id = ""
				denied = true
				break
		if not denied:
			if event.get("commit_on_start",false):
				local_effects(event)
				local_event = {}
			start_lines(event.dialogue)

func local_effects(event: Dictionary) -> void:
	var old_achievements: Array=state.achievements.duplicate()
	for effect in event.effects:
		match effect.type:
			"accept_quest":
				if effect.id not in state.accepted:state.accepted.append(effect.id)
			"complete_quest":
				if effect.id not in state.completed:state.completed.append(effect.id)
			"money": state.money += effect.amount
			"achievement":
				if effect.id not in state.achievements:state.achievements.append(effect.id)
			"reputation": state.shop_rate = clampf(state.shop_rate + effect.amount,0,1)
	if not event.repeatable and event.id not in state.events:state.events.append(event.id)
	update_markers()
	announce_new_achievements(old_achievements)

func send(operation: String, data: Dictionary) -> void:
	busy = true
	if pending.is_empty():pending = {"operation":operation,"data":data.duplicate()};pending.data.request_id=api.uuid()
	var result: Dictionary = await api.call_api(HTTPClient.METHOD_POST,"/me/office/"+str(pending.operation),pending.data)
	busy = false
	if result.is_empty():
		if api.status_code == 409 and api.error_code not in ["request_conflict","request_id_conflict"]:
			pending={}
			close()
			await refresh()
			$"../UI/Status".text="Покупка отклонена: задание недоступно." if api.error_code=="quest_unavailable" else "Условия изменились. Начни разговор заново."
			return
		$"../UI/Status".text=api.error_message
		$"../UI/Retry".show()
		return
	var op: String = pending.operation
	pending={}
	apply_response(result)
	if op == "interact":
		dialogue_id=result.get("dialogue_id", "")
		start_lines(result.get("dialogue",[]))
	elif op == "reset-achievements":
		close()
		await show_achievements(true)
	elif op == "finish":
		finish_event()
	else:close()

func retry() -> void:
	if busy:return
	if pending.is_empty():await refresh()
	else:await send(pending.operation,pending.data)

func start_lines(value: Array) -> void:
	lines=value
	line_index=0
	if lines.is_empty():close();return
	show_line()

func show_line() -> void:
	var line: Dictionary = lines[line_index]
	var data: Dictionary = catalog.characters[line.speaker]
	var appearance := CharacterAppearance.new()
	appearance.voice_pitch = data.get("voice_pitch",1.0)
	if not data.get("voice", "").is_empty():
		var voice = load(data.voice)
		if voice is AudioStreamRandomizer:appearance.voice = voice
		elif voice is AudioStream:
			appearance.voice = AudioStreamRandomizer.new()
			appearance.voice.add_stream(0,voice)
	var speaker: Sprite2D = npcs.get(line.speaker,current_npc)
	if line.speaker == "player":speaker=current_npc.get_parent().get_node("player")
	var safe := ResponsiveLayout.safe_rect(get_viewport()).grow(-12)
	var width := minf(470, safe.size.x)
	bubble.size.x = width
	bubble.get_node("Text").offset_right = width - 20
	bubble.get_node("Bubble").offset_right = width
	var head_local := Vector2.ZERO
	if line.speaker == "player":
		head_local = (speaker.get_meta("head_uv",Vector2(0.5,60.0/1536.0))-Vector2(0.5,0.5))*speaker.texture.get_size()
		if speaker.flip_h:head_local.x = -head_local.x
	else:
		head_local = Vector2(speaker.get_node("Marker").position.x, speaker.body_rect.position.y - speaker.texture.get_height() * 0.5)
	var point := speaker.to_global(head_local)
	# Fit to the actual line height instead of reserving a large empty panel.
	var label: Label = bubble.get_node("Text")
	label.text=str(line.text)
	label.visible_characters=-1
	label.size.x=width-40
	var font: Font = label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var measured := font.get_multiline_string_size(str(line.text), HORIZONTAL_ALIGNMENT_LEFT, width-40, font_size)
	var height := maxf(64, measured.y+28)
	label.offset_bottom=height-12
	bubble.get_node("Bubble").offset_bottom=height
	bubble.size.y=height
	var box := Vector2(clampf(point.x-width*0.5,safe.position.x,maxf(safe.position.x,safe.end.x-width)),point.y-height-30)
	var side := false
	if line.speaker == "hr":
		# HR stands above and left of the player: keep her cloud beside her own head.
		side=true
		var body: Rect2=speaker.get_global_transform()*speaker.get_rect()
		box=Vector2(clampf(point.x-width*0.25,safe.position.x,maxf(safe.position.x,safe.end.x-width)),clampf(body.end.y+28,safe.position.y,maxf(safe.position.y,safe.end.y-height)))
	elif box.y < safe.position.y:
		# Upper-floor speakers: place the cloud alongside the pair, not over their bodies.
		side=true
		var player: Sprite2D=current_npc.get_parent().get_node("player")
		var right_edge := maxf(current_npc.global_position.x,player.global_position.x)+70
		box=Vector2(clampf(right_edge,safe.position.x,maxf(safe.position.x,safe.end.x-width)),clampf(point.y+12,safe.position.y,maxf(safe.position.y,safe.end.y-height)))
	bubble.position=box
	if line.speaker == "hr":
		var tail_x := clampf(point.x-box.x,24,width-24)
		bubble.get_node("Paper").polygon=PackedVector2Array([Vector2(tail_x-12,1),Vector2(tail_x,-22),Vector2(tail_x+12,1)])
	elif side:
		var tail_y := clampf(point.y-box.y+20,18,height-18)
		bubble.get_node("Paper").polygon=PackedVector2Array([Vector2(1,tail_y-10),Vector2(point.x-box.x,point.y+20-box.y),Vector2(1,tail_y+10)])
	else:
		var tail_x := clampf(point.x-box.x,24,width-24)
		bubble.get_node("Paper").polygon=PackedVector2Array([Vector2(tail_x-12,height-1),Vector2(tail_x,height+22),Vector2(tail_x+12,height-1)])
	bubble.get_node("Text").text = ""
	bubble.say(str(line.text),appearance)

func advance() -> void:
	if busy or not pending.is_empty():return
	line_index+=1
	if line_index<lines.size():show_line();return
	if online and not dialogue_id.is_empty():await send("finish",{"dialogue_id":dialogue_id})
	else:
		if not local_event.is_empty():local_effects(local_event)
		finish_event()

func finish_event() -> void:
	var completed_id := current_event_id
	if completed_id=="hr_new_year_points_v1":debug_hr_unlocked=false
	close()
	if not completed_id.is_empty() and completed_id in state.events:
		event_completed.emit(completed_id)

func close() -> void:
	if busy or not pending.is_empty():return
	if is_instance_valid(saved_player):
		saved_player.transform=saved_transform
		saved_player.flip_h=saved_flip
	saved_player=null
	lines=[]
	dialogue_id=""
	current_event_id=""
	local_event={}
	bubble.stop()
	bubble.hide()

func show_achievements(refresh_open := false) -> void:
	if blocked() and not refresh_open:return
	$"../UI/Achievements".show()
	var entries: Array=[]
	if online:
		busy=true
		var result: Dictionary=await api.refresh()
		busy=false
		if result.is_empty():
			$"../UI/Achievements/List".text=api.error_message
			return
		entries=result.get("achievements",[])
	else:
		entries=[{"code":"coffee_for_clerk","name":"Раф на кокосовом","description":"Купить кофе клерку в офисе","obtained_at":"тренировка" if "coffee_for_clerk" in state.achievements else null}]
	var text := "Достижения\n\n"
	for achievement in entries:
		text+="%s — %s\n%s\n%s\n\n" % [achievement.name,"Получено" if achievement.get("obtained_at")!=null else "Не получено",achievement.get("description",""),str(achievement.get("obtained_at","")) if achievement.get("obtained_at")!=null else ""]
	$"../UI/Achievements/List".text=text

func reset_achievements() -> void:
	if busy:return
	$NoticeTimer.stop()
	$"../UI/AchievementNotice".hide()
	if online:return
	else:
		state.achievements=[]
		update_markers()
		await show_achievements(true)

func reset_from_profile() -> void:
	if busy:return
	if online:return
	else:
		state.achievements=[]
		update_markers()
	$"../UI/Achievements".hide()

func announce_new_achievements(previous: Array) -> void:
	for code in state.get("achievements",[]):
		if code != null and code not in previous:
			var names: Dictionary=state.get("achievement_names",{"coffee_for_clerk":"Раф на кокосовом"})
			$"../UI/AchievementNotice".text="Достижение: "+str(names.get(code,code))
			$"../UI/AchievementNotice".show()
			$NoticeTimer.start()

func open_quests() -> void:
	if blocked():return
	office.captured=false
	await $"../UI/Profile".open(not online,state,reset_from_profile,2)

func hr_preview_event() -> Dictionary:
	for event in catalog.events:
		if event.id=="hr_new_year_points_v1":return event
	return {}

func unlock_hr_preview() -> void:
	if online or not get_tree().get_meta("office_training",false) or busy or not pending.is_empty() or active_shift:return
	if office.tutorial_blocked() or $"../UI/Profile".visible or $"../UI/Menu".visible or $"../UI/Achievements".visible:return
	close()
	debug_hr_unlocked=true
	office.captured=false
	office.get_node("Composition").part=1
	update_markers()
	$"../UI/Status".text="Тренировка · проверка диалога HR"
	while office.get_node("Composition").transitioning:await get_tree().process_frame
	if debug_hr_unlocked and not online and get_tree().get_meta("office_training",false):await interact(npcs.hr)

func is_hr_preview_key(event: InputEventKey) -> bool:
	return event.physical_keycode in [KEY_BRACKETRIGHT] or event.keycode in [KEY_BRACKETRIGHT] or event.unicode in [93,125,1098,1066]

func editor_office_launch() -> bool:
	if not OS.has_feature("editor"):return false
	for argument in OS.get_cmdline_args():
		var path: String=argument
		if path.begins_with("uid://"):
			var id := ResourceUID.text_to_id(path)
			if ResourceUID.has_id(id):path=ResourceUID.get_id_path(id)
		if path=="res://scenes/office/main.tscn" or path.ends_with("/scenes/office/main.tscn"):return true
	return false
