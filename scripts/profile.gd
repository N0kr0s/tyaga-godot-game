extends Control

signal closed
const ENTRY = preload("res://scenes/profile_entry.tscn")
const MAIN = "Margin/Page/Tabs/Основное/Main"
const ACH = "Margin/Page/Tabs/Достижения"
const QUESTS = "Margin/Page/Tabs/Квесты/Content"
var profile: Dictionary = {}
var progression: Dictionary = {}
var training := false
var loading := false
var mutation_pending := false
var previous_pause := false
var chosen_skin: Dictionary = {}
var reset_handler: Callable
var training_state: Dictionary = {}
@onready var tabs: TabContainer = $Margin/Page/Tabs

func _ready() -> void:
	$Margin/Page/Header/Audio.pressed.connect(func():$AudioPopup.popup_centered(Vector2i(420,280)))
	$Margin/Page/Header/Close.pressed.connect(close)
	get_node(MAIN+"/Identity/Nickname").pressed.connect(edit_name)
	$EditName.confirmed.connect(save_name)
	$EditName/Input.text_submitted.connect(func(_text):save_name();$EditName.hide())
	get_node(ACH+"/Reset").pressed.connect(func():$ConfirmReset.popup_centered())
	$ConfirmReset.confirmed.connect(reset_achievements)
	$ConfirmSkin.confirmed.connect(select_skin)
	$RefreshTimer.timeout.connect(refresh)
	resized.connect(fit)
	for name in ["Yanibox","Nokros","GLaK"]:
		get_node(MAIN+"/Details/Skins/"+name+"/Action").pressed.connect(skin_clicked.bind(name))
	fit()
	if get_tree().current_scene == self:
		open(PlayerData.token.is_empty())

func fit() -> void:
	if not is_node_ready():return
	var safe := ResponsiveLayout.safe_rect(get_viewport())
	$Margin.offset_left = safe.position.x
	$Margin.offset_top = safe.position.y
	$Margin.offset_right = safe.end.x - size.x
	$Margin.offset_bottom = safe.end.y - size.y
	get_node(MAIN).columns = 1 if size.x < 760 else 2
	get_node(MAIN+"/Details/Skins").columns = 1 if size.x < 540 else 3
	get_node(MAIN+"/Identity/Avatar").custom_minimum_size.y = 180 if size.x < 760 else 300
	tabs.add_theme_font_size_override("font_size",18 if size.x < 760 else 26)
	$Margin/Page/Header/Title.add_theme_font_size_override("font_size",16 if size.x < 540 else 23)

func open(demo: bool, data: Dictionary = {}, reset: Callable = Callable()) -> void:
	training=demo
	training_state=data
	reset_handler=reset
	previous_pause=get_tree().paused
	get_tree().paused=true
	show()
	tabs.current_tab=0
	await refresh()
	if visible:$RefreshTimer.start()

func close() -> void:
	# Do not discard an in-flight purchase or name change.
	if mutation_pending:return
	$AudioPopup.hide()
	$RefreshTimer.stop()
	hide()
	get_tree().paused=previous_pause
	closed.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file("res://scenes/office/main.tscn")

func _input(event: InputEvent) -> void:
	if not visible:return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		if $AudioPopup.visible:
			$AudioPopup.hide()
			get_viewport().set_input_as_handled()
			return
		if $EditName.visible or $ConfirmSkin.visible or $ConfirmReset.visible:return
		close()
		get_viewport().set_input_as_handled()

func refresh() -> void:
	if loading or not visible:return
	loading=true
	$Margin/Page/Status.text="Загрузка…" if not training else "Тренировка — без сохранения и наград"
	if training:
		profile={"nickname":"Yanibox","skins":[]}
		progression={"money":training_state.get("money",350),"points":0,"shop_rate":training_state.get("shop_rate",0.8),"completed_shifts":0,
			"achievements":[{"name":"Раф на кокосовом","description":"Купить кофе клерку в офисе","obtained_at":"Тренировка" if "coffee_for_clerk" in training_state.get("achievements",[]) else null}],
			"quests":[{"name":"Раф на кокосовом","description":"Купить кофе клерку — 350 ₽","reward_points":100,"available":true,"accepted":"coconut_raf" in training_state.get("accepted",[]),"completed_at":"Тренировка" if "coconut_raf" in training_state.get("completed",[]) else null}],"global_quests":[]}
	else:
		var result: Dictionary = await $API.call_api(HTTPClient.METHOD_GET,"/me/profile")
		if result.is_empty():
			$Margin/Page/Status.text=$API.error_message
			loading=false
			return
		profile=result
		PlayerData.apply_server_profile(profile)
		result=await $API.refresh()
		if result.is_empty():
			$Margin/Page/Status.text=$API.error_message
			loading=false
			return
		progression=result
		PlayerData.player_name=str(profile.get("nickname","")) if profile.get("nickname") != null else ""
		PlayerData.save_data()
		$Margin/Page/Status.text=""
	render()
	loading=false

func render() -> void:
	var nickname = profile.get("nickname")
	get_node(MAIN+"/Identity/Nickname").text=(str(nickname) if nickname != null and not str(nickname).is_empty() else "Без имени")+"  ✎"
	get_node(MAIN+"/Identity/Nickname").disabled=training
	get_node(MAIN+"/Details/Stats").text="Очки: %s    ₽ %s\nРейтинг: %.2f / 5    Смен: %s" % [progression.get("points",0),progression.get("money",0),float(progression.get("shop_rate",0.8))*5.0,progression.get("completed_shifts",0)]
	get_node(MAIN+"/Details/Rating").set_rating(float(progression.get("shop_rate",0.8)))
	for name in ["Yanibox","Nokros","GLaK"]:
		var card=get_node(MAIN+"/Details/Skins/"+name)
		var skin=skin_data(name)
		var owned: bool = skin.get("owned",name=="Yanibox")
		card.get_node("Portrait").modulate=Color.WHITE if owned else Color(0.035,0.035,0.035,1)
		var selected: bool = str(skin.get("id",-1))==str(profile.get("selected_skin_id",-2)) or (profile.get("selected_skin_id")==null and name=="Yanibox")
		card.get_node("Action").text="ВЫБРАН" if selected else ("Выбрать" if owned else ("Закрыт" if skin.is_empty() or skin.get("requires_identity",false) or skin.get("requires_achievement",false) else "%s ₽" % skin.get("price",0)))
		card.get_node("Action").disabled=training or selected or skin.is_empty()
		if selected:get_node(MAIN+"/Identity/Avatar").texture=card.get_node("Portrait").texture
	var rows=get_node(ACH+"/Scroll/Rows")
	clear_rows(rows)
	var obtained := 0
	for item in progression.get("achievements",[]):
		var done: bool = item.get("obtained_at") != null
		if done:obtained+=1
		add_entry(rows,item.get("name",""),item.get("description",""),done,"★")
	get_node(ACH+"/Summary").text="Получено: %d / %d" % [obtained,progression.get("achievements",[]).size()]
	rows=get_node(QUESTS+"/Rows")
	clear_rows(rows)
	for item in progression.get("quests",[]):
		var done: bool = item.get("completed_at") != null
		if done or not item.get("accepted",false):continue
		var status := "Выполнен" if done else ("Выполняется" if item.get("accepted",false) else "Доступен в офисе")
		add_entry(rows,item.get("name",""),"%s\n%s — награда %s очков" % [item.get("description",""),status,item.get("reward_points",0)],done,"!")
	if rows.get_child_count()==0:
		add_entry(rows,"Нет активных квестов","Новые поручения можно получить у сотрудников офиса.",false,"")
	var events: Array=progression.get("global_quests",[])
	get_node(QUESTS+"/Event").visible=not events.is_empty()
	if not events.is_empty():
		var event: Dictionary=events[0]
		var progress:=float(event.progress)
		var target:=maxf(1,float(event.target))
		get_node(QUESTS+"/Event/Overlay/Text/Title").text="ГЛОБАЛЬНЫЙ КВЕСТ\n"+str(event.name).to_upper()
		get_node(QUESTS+"/Event/Overlay/Text/Status").text="%s / %s очков — %s\nДо 01.01.2027, 00:00 МСК" % [event.progress,event.target,"ВЫПОЛНЕН" if progress>=target else "Общая цель всех игроков"]
		get_node(QUESTS+"/Event/Overlay/Text/Bar").value=clampf(progress/target*100,0,100)

func clear_rows(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func add_entry(parent: Node, title: String, description: String, done: bool, icon: String) -> void:
	var row=ENTRY.instantiate()
	parent.add_child(row)
	row.get_node("Row/Texts/Title").text=title
	row.get_node("Row/Texts/Description").text=description
	row.get_node("Row/Icon").text=icon
	row.get_node("Row/State").text="✓" if done else "□"
	if not done:row.modulate=Color(0.67,0.67,0.67,1)

func skin_data(name: String) -> Dictionary:
	for skin in profile.get("skins",[]):
		if str(skin.name).to_lower()==name.to_lower():return skin
	return {}

func edit_name() -> void:
	if loading or training:return
	$EditName/Input.text=str(profile.get("nickname","")) if profile.get("nickname")!=null else ""
	$EditName.popup_centered()
	$EditName/Input.grab_focus()

func save_name() -> void:
	if loading or training:return
	mutation_pending=true
	loading=true
	var result: Dictionary=await $API.call_api(HTTPClient.METHOD_POST,"/me/profile/nickname",{"nickname":$EditName/Input.text})
	loading=false
	mutation_pending=false
	if result.is_empty():$Margin/Page/Status.text=$API.error_message;return
	await refresh()

func skin_clicked(name: String) -> void:
	if loading or training:return
	chosen_skin=skin_data(name)
	if chosen_skin.is_empty():return
	$ConfirmSkin.dialog_text="Выбрать "+name+"?" if chosen_skin.get("owned",false) else "Купить %s за %s ₽?\nЗа покупку: +500 очков." % [name,chosen_skin.price]
	$ConfirmSkin.popup_centered()

func select_skin() -> void:
	if loading or training or chosen_skin.is_empty():return
	mutation_pending=true
	loading=true
	var result: Dictionary=await $API.call_api(HTTPClient.METHOD_POST,"/me/profile/skin",{"skin_id":int(chosen_skin.id)})
	loading=false
	mutation_pending=false
	if result.is_empty():$Margin/Page/Status.text=$API.error_message;return
	await refresh()

func reset_achievements() -> void:
	if loading:return
	if reset_handler.is_valid():
		mutation_pending=true
		await reset_handler.call()
		mutation_pending=false
		await refresh()
