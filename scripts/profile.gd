extends Control

signal closed
const Numbers = preload("res://scripts/ui/game_numbers.gd")
const PointsText = preload("res://scripts/ui/points_text.gd")
const ENTRY = preload("res://scenes/profile_entry.tscn")
const MAIN = "Margin/Page/Tabs/Основное/Main"
const ACH = "Margin/Page/Tabs/Достижения"
const QUESTS = "Margin/Page/Tabs/Квесты/Content"
var profile: Dictionary = {}
var progression: Dictionary = {}
var training := false
var loading := false
var fitting := false
var avatar_url := ""
var avatar_player := -1
var avatar_texture: Texture2D
var avatar_loading := false
var mutation_pending := false
var previous_pause := false
var chosen_skin: Dictionary = {}
var skin_request: Dictionary = {}
var skin_request_player := -1
var skin_conflict := false
var reset_handler: Callable
var training_state: Dictionary = {}
@onready var tabs: TabContainer = $Margin/Page/Tabs

func _ready() -> void:
	$AvatarRequest.request_completed.connect(_avatar_completed)
	# Distance-field glyphs remain sharp when the profile cancels the game canvas scale.
	var font: FontFile=load("res://assets/shift/ui/LiberationSans-Regular.ttf").duplicate()
	font.multichannel_signed_distance_field=true
	theme=theme.duplicate()
	theme.default_font=font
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
	get_viewport().size_changed.connect(fit)
	for name in ["Yanibox","Nokros","GLaK"]:
		get_node(MAIN+"/Details/Skins/"+name+"/Action").pressed.connect(skin_clicked.bind(name))
	fit()
	if get_tree().current_scene == self:
		open(PlayerData.token.is_empty())

func fit() -> void:
	if not is_node_ready() or fitting:return
	fitting=true
	# The game world keeps its 1280x720 canvas; the profile stays readable in CSS pixels.
	var viewport_size := get_viewport().get_visible_rect().size
	var display_size := Vector2(get_window().size)
	# A headless window may report a dummy 64x64 size; it has no physical UI scale.
	if display_size.x<320 or display_size.y<320:display_size=viewport_size
	if OS.has_feature("web"):
		var css=JSON.parse_string(str(JavaScriptBridge.eval("JSON.stringify([innerWidth,innerHeight])")))
		if css is Array and css.size()==2:display_size=Vector2(float(css[0]),float(css[1]))
	var factor := maxf(1,viewport_size.x/maxf(1,display_size.x))
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	scale=Vector2.ONE*factor
	size=viewport_size/factor
	position=Vector2.ZERO
	var viewport_safe := ResponsiveLayout.safe_rect(get_viewport())
	var safe := Rect2(viewport_safe.position/factor,viewport_safe.size/factor)
	$Margin.offset_left = safe.position.x
	$Margin.offset_top = safe.position.y
	$Margin.offset_right = safe.end.x - size.x
	$Margin.offset_bottom = safe.end.y - size.y
	get_node(MAIN).columns = 1 if size.x < 760 else 2
	get_node(MAIN+"/Details/Skins").columns = 1 if size.x < 540 else 3
	get_node(MAIN+"/Identity/Avatar").custom_minimum_size.y = 180 if size.x < 760 else 300
	tabs.add_theme_font_size_override("font_size",18 if size.x < 760 else 26)
	$Margin/Page/Header/Title.add_theme_font_size_override("font_size",16 if size.x < 540 else 23)
	fitting=false

func open(demo: bool, data: Dictionary = {}, reset: Callable = Callable(), initial_tab: int = 0) -> void:
	training=demo
	training_state=data
	reset_handler=reset
	previous_pause=get_tree().paused
	get_tree().paused=true
	show()
	tabs.current_tab=initial_tab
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
		_load_skin_request()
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
	if not training and not skin_request.is_empty() and not skin_conflict:await select_skin()

func render() -> void:
	get_node(ACH+"/Reset").visible=training
	var nickname = profile.get("nickname")
	get_node(MAIN+"/Identity/Nickname").text=(str(nickname) if nickname != null and not str(nickname).is_empty() else "Без имени")+"  ✎"
	get_node(MAIN+"/Identity/Nickname").disabled=training
	set_stat("Points","★ ЛИЧНЫЕ ОЧКИ",progression.get("points","0"),Color(0.56,0.39,0.10))
	set_stat("Cash","₽ НА БАЛАНСЕ",progression.get("money","0"),Color(0.17,0.39,0.27))
	set_stat("Shifts","ЗАЧЁТНЫЕ СМЕНЫ",progression.get("completed_shifts","0"),Color(0.19,0.33,0.44))
	set_stat("RatingCard","РЕЙТИНГ МАГАЗИНА","%.2f / 5" % (float(progression.get("shop_rate",0.8))*5),Color(0.56,0.39,0.10))
	get_node(MAIN+"/Details/Rating").set_rating(float(progression.get("shop_rate",0.8)))
	for name in ["Yanibox","Nokros","GLaK"]:
		var card=get_node(MAIN+"/Details/Skins/"+name)
		var skin=skin_data(name)
		var owned: bool = skin.get("owned",name=="Yanibox")
		card.get_node("Portrait").modulate=Color.WHITE if owned else Color(0.035,0.035,0.035,1)
		var selected: bool = str(skin.get("id",-1))==str(profile.get("selected_skin_id",-2)) or (profile.get("selected_skin_id")==null and name=="Yanibox")
		card.get_node("Action").text="ВЫБРАН" if selected else ("Выбрать" if owned else ("Закрыт" if skin.is_empty() or skin.get("requires_identity",false) or skin.get("requires_achievement",false) else "%s ₽" % Numbers.short(skin.get("price",0))))
		card.get_node("Action").disabled=training or selected or skin.is_empty()
		if selected:get_node(MAIN+"/Identity/Avatar").texture=card.get_node("Portrait").texture
	_update_avatar()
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
		add_entry(rows,item.get("name",""),"%s\n%s — награда %s очков" % [item.get("description",""),status,Numbers.short(item.get("reward_points",0))],done,"!")
	if rows.get_child_count()==0:
		add_entry(rows,"Нет активных квестов","Новые поручения можно получить у сотрудников офиса.",false,"")
	var event := PointsText.event_for(progression)
	get_node(QUESTS+"/Event").visible=not event.is_empty()
	if not event.is_empty():
		get_node(QUESTS+"/Event/Overlay/Text/Title").text=str(event.name).to_upper()
		get_node(QUESTS+"/Event/Overlay/Text/Status").text=PointsText.event_text(event)
		get_node(QUESTS+"/Event/Overlay/Text/Bar").value=clampf(float(event.progress)/maxf(1,float(event.target))*100,0,100)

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
	if not skin_request.is_empty():
		if skin_conflict:
			$Margin/Page/Status.text="Конфликт сохранённой покупки. Повтор остановлен.";return
		await select_skin();return
	chosen_skin=skin_data(name)
	if chosen_skin.is_empty():return
	$ConfirmSkin.dialog_text="Выбрать "+name+"?" if chosen_skin.get("owned",false) else "Купить %s за %s ₽?\nЗа покупку: +%s очков." % [name,chosen_skin.price,chosen_skin.get("purchase_bonus",0)]
	$ConfirmSkin.popup_centered()

func select_skin() -> void:
	if loading or training or (chosen_skin.is_empty() and skin_request.is_empty()) or skin_conflict:return
	mutation_pending=true
	loading=true
	if skin_request.is_empty():
		var operation := "select" if chosen_skin.get("owned",false) else "purchase"
		var body := {"request_id":$API.uuid(),"skin_id":str(chosen_skin.id)}
		if operation=="purchase":body.offer_version=str(chosen_skin.offer_version)
		else:body.selection_version=str(profile.get("selection_version",0))
		skin_request={"operation":operation,"body":body}
		skin_request_player=PlayerData.player_id
		_save_skin_request()
	var sent_player := skin_request_player
	var result: Dictionary=await $API.call_api(HTTPClient.METHOD_POST,"/me/profile/skins/"+skin_request.operation,skin_request.body)
	if sent_player!=PlayerData.player_id:
		loading=false;mutation_pending=false;return
	if $API.error_code=="request_conflict":skin_conflict=true
	elif not result.is_empty() or $API.status_code in [400,409,410]:skin_request={}
	_save_skin_request()
	loading=false
	mutation_pending=false
	if result.is_empty():
		var message: String=$API.error_message
		if $API.error_code in ["offer_changed","selection_conflict"]:await refresh()
		$Margin/Page/Status.text="Предложение изменилось. Подтверди новую цену." if message=="offer_changed" else message
		return
	await refresh()

func _load_skin_request() -> void:
	if skin_request_player==PlayerData.player_id:return
	skin_request={};skin_conflict=false;skin_request_player=PlayerData.player_id
	var path := "user://skin_request_%d.json" % PlayerData.player_id
	var content := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	if OS.has_feature("web"):
		var saved=JavaScriptBridge.eval("(function(){try{return localStorage.getItem('tyaga_skin_%d');}catch(e){return null;}})()" % skin_request_player)
		if saved is String:content=saved
	var value=JSON.parse_string(content) if not content.is_empty() else null
	if value is Dictionary and int(value.get("player_id",-1))==PlayerData.player_id:
		skin_request=value.get("request",{})
		skin_conflict=bool(value.get("conflict",false))

func _save_skin_request() -> void:
	if skin_request_player!=PlayerData.player_id:return
	var content := JSON.stringify({"player_id":skin_request_player,"request":skin_request,"conflict":skin_conflict})
	var file=FileAccess.open("user://skin_request_%d.json" % PlayerData.player_id,FileAccess.WRITE)
	if file:
		file.store_string(content);file.close()
	if OS.has_feature("web"):
		var saved=JavaScriptBridge.eval("(function(){try{localStorage.setItem('tyaga_skin_%d',%s);return true;}catch(e){return false;}})()" % [skin_request_player,JSON.stringify(content)])
		if not saved:$Margin/Page/Status.text="Хранилище недоступно: восстановление покупки после закрытия не гарантируется."

func reset_achievements() -> void:
	if loading or not training:return
	if reset_handler.is_valid():
		mutation_pending=true
		await reset_handler.call()
		mutation_pending=false
		await refresh()

func set_stat(key: String, caption: String, value: Variant, accent: Color) -> void:
	var card=get_node(MAIN+"/Details/Stats/"+key)
	card.get_node("Content/Caption").text=caption
	card.get_node("Content/Value").text=Numbers.short(value)
	card.get_node("Content/Value").add_theme_color_override("font_color",accent)

func _update_avatar() -> void:
	var url := "" if training or profile.get("avatar_url")==null else str(profile.get("avatar_url",""))
	if url!=avatar_url or avatar_player!=PlayerData.player_id:
		$AvatarRequest.cancel_request()
		avatar_loading=false
		avatar_texture=null
		avatar_url=url
		avatar_player=PlayerData.player_id
	if avatar_texture!=null:
		get_node(MAIN+"/Identity/Avatar").texture=avatar_texture
		return
	if avatar_loading or not (url.begins_with("https://") or url.begins_with("http://")):return
	avatar_loading=true
	if $AvatarRequest.request(url)!=OK:avatar_loading=false

func _avatar_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	avatar_loading=false
	if training or avatar_player!=PlayerData.player_id or avatar_url!=str(profile.get("avatar_url","")):return
	if result!=HTTPRequest.RESULT_SUCCESS or code<200 or code>=300:return
	var image := Image.new()
	var decoded := ERR_FILE_UNRECOGNIZED
	if body.size()>=8 and body.slice(0,8).hex_encode()=="89504e470d0a1a0a":decoded=image.load_png_from_buffer(body)
	elif body.size()>=2 and body[0]==255 and body[1]==216:decoded=image.load_jpg_from_buffer(body)
	elif body.size()>=12 and body.slice(8,12).get_string_from_ascii()=="WEBP":decoded=image.load_webp_from_buffer(body)
	if decoded!=OK or image.is_empty():return
	if image.get_width()>4096 or image.get_height()>4096:return
	avatar_texture=ImageTexture.create_from_image(image)
	get_node(MAIN+"/Identity/Avatar").texture=avatar_texture
