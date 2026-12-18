extends "res://scripts/shift/shift.gd"
const Numbers = preload("res://scripts/ui/game_numbers.gd")
const PointsText = preload("res://scripts/ui/points_text.gd")
var force_training := false
@export var return_to_office := true
var online := false
var online_started := false
var last_phase_name := ""
var last_visit := -1
var passport_data_visit := -1
var last_outcome := -1
var polling := false
var completing := false
var finish_pending := false
var predicted := 0.0
var pause_requested := false
var command_waiting := false
var pause_sequence := 0
var starting := false
var offline_fallback := false
func _ready() -> void:
	online = not PlayerData.token.is_empty()
	if get_tree().get_meta("next_shift_training", false):
		online = false
		force_training = true
		get_tree().remove_meta("next_shift_training")
	if online: progress_path=""
	var requested_auto_start := auto_start
	auto_start=false
	super._ready()
	auto_start=requested_auto_start
	$UI/Shell/Start/RecoveryActions/Retry.pressed.connect(_begin_from_start)
	$UI/Shell/Start/RecoveryActions/Office.pressed.connect(func():
		if starting:return
		get_tree().set_meta("office_training",false)
		get_tree().change_scene_to_file("res://scenes/office/main.tscn"))
	$OnlinePoll.timeout.connect(_poll)
	$ProgressPoll.timeout.connect(func():
		if $UI/Shell/Progress.visible and not $GameAPI.busy:_show_progress())
	$ProgressPoll.start()
	$Inspection/DeskLayer/Items/Passport.open_requested.connect(func(): _send("open"))
	$UI/Shell/Pause/Office.pressed.connect(_return_to_office)
	$UI/Shell/Progress/Tabs.set_tab_title(0,"Квесты")
	$UI/Shell/Progress/Tabs.set_tab_title(1,"Достижения")
	$UI/Shell/Progress/Tabs.set_tab_title(2,"Общее событие")
	$UI/Shell/Progress/Close.pressed.connect(func(): $UI/Shell/Progress.hide())
	var from_office: bool=get_tree().get_meta("office_start_work",false)
	if from_office:
		get_tree().remove_meta("office_start_work")
	# Do not create a server shift or start the training clock while reading the tutorial.
	if $Tutorial.running:await $Tutorial.finished
	if auto_start:
		_begin_from_start()
	elif session.mode==CounterShiftSession.Mode.READY and (from_office or get_tree().current_scene==self):
		_begin_from_start.call_deferred()
func _training(connection_failed := false) -> void:
	offline_fallback=connection_failed
	online=false
	force_training=true
	online_started=false
	progress_path=""
	$Inspection/DeskLayer/Items/Passport.require_server_approval=false
	$UI/Shell/Offline.show()
	$UI/Shell/Results/Receipt/Title.text="Офлайн-смена завершена."
	super._begin_from_start()
func _begin_from_start() -> void:
	if $Tutorial.running or starting or session.mode!=CounterShiftSession.Mode.READY:return
	starting=true
	$UI/Shell/Start/Title.text="ПОДГОТОВКА СМЕНЫ"
	$UI/Shell/Start/RecoveryActions.hide()
	$UI/Shell/Start/RecoveryActions/Retry.text="Повторить"
	$Shop.stop_presentation()
	if not force_training and not PlayerData.token.is_empty():
		online=true
		$Inspection/DeskLayer/Items/Passport.require_server_approval=true
	if not online:
		_training();starting=false;return
	$UI/Shell/Offline.hide()
	$UI/Shell/Start/Subtitle.text="Подключение к серверу…"
	if not await $GameAPI.prepare_launch():
		$UI/Shell/Start/Title.text="НЕ УДАЛОСЬ ОТКРЫТЬ СМЕНУ"
		$UI/Shell/Start/Subtitle.text=$GameAPI.error_message
		$UI/Shell/Start/RecoveryActions.show()
		starting=false;return
	var profile: Dictionary=await $GameAPI.call_api(HTTPClient.METHOD_GET,"/me/profile")
	if profile.is_empty():
		_training(true);starting=false;return
	PlayerData.apply_server_profile(profile)
	$UI/Shell/Results/Receipt/Title.text="Смена закрыта."
	var result: Dictionary = await $GameAPI.begin()
	if result.is_empty():
		$UI/Shell/Start/Title.text="НЕ УДАЛОСЬ ОТКРЫТЬ СМЕНУ"
		$UI/Shell/Start/Subtitle.text=$GameAPI.error_message if not $GameAPI.error_message.is_empty() else "Не удалось получить состояние смены. Повтори подключение."
		$UI/Shell/Start/RecoveryActions.show()
		starting=false;return
	if result.has("recovered_complete"):
		$UI/Shell/Start/Title.text="СМЕНА ЗАВЕРШЕНА"
		$UI/Shell/Start/RecoveryActions/Retry.text="Начать новую"
		$UI/Shell/Start/RecoveryActions.show()
		_present_recovered_completion(result.recovered_complete)
		starting=false;return
	starting=false
	passport_data_visit=-1
	finish_pending=false
	online_started=true;last_phase_name="";last_visit=-1;last_outcome=-1
	var first_day := {"year":2026,"month":10,"day":28,"hour":12,"minute":0,"second":0}
	var day := Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_dict(first_day)+int(result.state.get("day_offset",0))*86400)
	super._start(day)
	$GapTimer.stop();$OnlinePoll.start()
	_apply_state()
	if result.state.paused:super.set_paused(true)
	if not $GameAPI.storage_available:
		$UI/Shell/Status.text="Хранилище недоступно: после закрытия восстановление команды не гарантируется."
func _save_shop_rate(value: float) -> void:
	# Only the server may commit progression; training never writes a balance.
	pass
func _restart() -> void:
	if not return_to_office:
		super._restart()
		return
	get_tree().set_meta("office_training", not online and not offline_fallback)
	get_tree().change_scene_to_file("res://scenes/office/main.tscn")
func _process(delta: float) -> void:
	if not online:
		super._process(delta);return
	if not online_started:return
	predicted=minf(predicted+delta,2.0)
	var s: Dictionary=$GameAPI.state
	if s.is_empty():return
	session.clock.elapsed=float(s.elapsed)+(0 if s.paused else predicted)
	session.elapsed=session.clock.elapsed
	if session.mode in CounterShiftSession.SERVICE_MODES and session.current!=null:
		session.service_elapsed=maxf(0,session.current.patience_seconds-(float(s.current.deadline)-session.elapsed))
	$Environment.apply_progress(session.clock.progress())
	$Audio.set_progress(session.clock.progress())
	_update_phase(session.clock.progress())
	if session.current != null and session.mode in [CounterShiftSession.Mode.COUNTER,CounterShiftSession.Mode.DESK] and session.patience<=0.5 and not session.waiting_spoken:
		var dialogue=$Inspection/DialogueLayer/Dialogue if $Inspection.visible else $Shop/DialogueLayer/Dialogue
		if not dialogue.typing:
			session.waiting_spoken=true
			dialogue.say(session.current.line(&"waiting_reply"),session.current.appearance)
	_update_customer_mood()
func _poll() -> void:
	if not online or not online_started or polling or command_waiting or $GameAPI.busy:return
	polling=true
	if finish_pending:
		if not completing:await _finalize()
		polling=false
		return
	await _send("heartbeat")
	polling=false
func _send(action: String) -> void:
	if not online_started:return
	var command := action != "heartbeat"
	if command:
		if command_waiting:return
		command_waiting=true
		$Gestures.set_context(0)
		if action=="return":
			$Inspection/DialogueLayer/Return.disabled=true
			for item in $Inspection/DeskLayer/Items.get_children():item.suspend_input()
		while $GameAPI.busy and online_started:
			await get_tree().process_frame
	if not online_started or $GameAPI.busy:
		if command:command_waiting=false
		return
	if command:
		$UI/Shell/SwipeHint.hide()
		$Gestures.set_context(0)
	var actual_action: String = $GameAPI.pending.get("action",action)
	var result: Dictionary = await $GameAPI.action(action)
	if command:command_waiting=false
	if result.is_empty():
		$UI/Shell/Status.text=$GameAPI.error_message
		super.set_paused(true)
		return
	predicted=0
	_apply_state()
	if actual_action == "open" and result.state.current is Dictionary and result.state.current.get("opened",false) and not $Inspection/DeskLayer/Items/Passport.is_open and not $Inspection/DeskLayer/Items/Passport.busy:
		$Inspection/DeskLayer/Items/Passport.server_open()
func _apply_state() -> void:
	var s: Dictionary=$GameAPI.state
	if s.is_empty():return
	session.shop_rate=float(s.rate);session.gross_income=int(s.gross);session.fines=int(s.fines);session.served=int(s.served);session.sales=int(s.sales);session.lost_customers=int(s.lost)
	if s.paused and not get_tree().paused:
		super.set_paused(true)
	var phase: String=s.phase
	if s.current is Dictionary:
		if int(s.current.id)!=last_visit:
			last_visit=int(s.current.id)
			session.waiting_spoken=false
			session.photo_spoken=false
			for c in customers:
				if c.case_id==s.current.case_id:
					session.current=c.duplicate();session.current.dialogue=c.dialogue;break
			if session.current == null:
				$UI/Shell/Status.text="Обнови клиент: неизвестный покупатель"
				super.set_paused(true)
				return
			session.current.patience_seconds=float(s.current.patience_seconds)
			$Inspection.prepare_customer(session.current,last_visit)
		if s.current.has("birth_year") and passport_data_visit != last_visit:
			passport_data_visit = last_visit
			for key in ["birth_year","birth_month","birth_day"]:session.current.set(key,int(s.current[key]))
			$Inspection/DeskLayer/Items/Passport.show_customer(session.current)
	var previous_phase := last_phase_name
	var changed := phase!=last_phase_name
	last_phase_name=phase
	if previous_phase.is_empty() and session.current!=null:
		$Shop.restore_customer(session.current)
		if phase in ["to_desk","desk","to_counter"]:
			$Shop.hide()
			$Inspection.show()
	match phase:
		"gap":
			session.mode=CounterShiftSession.Mode.GAP
			$Shop/Customer.hide()
			$Shop.stop_presentation()
			if float(s.elapsed)>=180 and not completing:
				_finalize();return
			if float(s.elapsed)>=float(s.ready_at) and not $GameAPI.busy:
				_send("next")
		"arriving":
			session.mode=CounterShiftSession.Mode.ARRIVING
			if changed:$Shop.show();$Inspection.hide();$Shop.arrive(session.current,arrival_seconds)
		"counter":
			session.mode=CounterShiftSession.Mode.COUNTER
			$Shop.show();$Inspection.hide()
			if changed:
				$Shop.restore_customer(session.current)
				$Shop/Customer.reset_gesture(true)
				$Shop.speak(session.current.line(&"return_reply" if previous_phase == "to_counter" else &"greeting"),session.current.appearance)
			$Gestures.set_context(1)
		"to_desk":
			session.mode=CounterShiftSession.Mode.TO_DESK
			if changed:$Shop.hide();$Inspection.show();$Inspection.enter(session.clock.datetime())
		"desk":
			session.mode=CounterShiftSession.Mode.DESK
			if changed and previous_phase!="to_desk":
				$Shop.hide()
				$Inspection.show()
				$Inspection.enter(session.clock.datetime())
				if s.current.get("opened",false):$Inspection/DeskLayer/Items/Passport.server_open()
			$Gestures.set_context(2)
		"to_counter":
			session.mode=CounterShiftSession.Mode.TO_COUNTER
			if changed:$Inspection.returning()
		"reaction":
			session.mode=CounterShiftSession.Mode.REACTION
			if changed:
				$Inspection.cancel_interactions()
				var outcome: Dictionary=s.get("last_outcome",{})
				if outcome.get("lost",false):
					session.mode=CounterShiftSession.Mode.ANGRY
					session.service_elapsed=session.current.patience_seconds
					if $Inspection.visible:$Inspection.returning()
					var dialogue=$Inspection/DialogueLayer/Dialogue if $Inspection.visible else $Shop/DialogueLayer/Dialogue
					dialogue.say(session.current.line(&"angry_reply"),session.current.appearance)
				else:
					$Audio.play_event(&"sale" if outcome.sold else &"swipe")
					if outcome.fine > 0:$Audio.play_event(&"fine")
					$Shop.speak(session.current.line(&"sale_reply" if outcome.sold else &"refusal_reply"),session.current.appearance)
					$UI/Shell/Notice/Title.text="ШТРАФ" if outcome.fine>0 else ("ПРОДАЖА" if outcome.sold else "ОТКАЗ")
					$UI/Shell/Notice/Text.text="−%d ₽" % int(outcome.fine) if outcome.fine>0 else ("+%d ₽" % int(outcome.amount) if outcome.sold else "Без продажи")
					$UI/Shell/Notice.show()
				$Shop/Feedback.notify(float(outcome.get("delta",0)),outcome.get("violation",false) or int(outcome.get("fine",0)) > 0)
		"leaving":
			session.mode=CounterShiftSession.Mode.LEAVING
			if changed:$Inspection.hide();$Shop.show();$Shop.leave(departure_seconds);$UI/Shell/Notice.hide()
	$Inspection/DeskLayer/Items/Phone.set_datetime(session.clock.datetime())
	_update_hud()
func _finalize() -> void:
	finish_pending=true
	completing=true
	$UI/Shell/Status.text="Смена завершена. Сохраняем…"
	var result: Dictionary = await $GameAPI.complete()
	completing=false
	if result.is_empty():return
	finish_pending=false
	$GameAPI.take_completed_receipt()
	$OnlinePoll.stop();online_started=false
	session.mode=CounterShiftSession.Mode.FINISHED
	super._show_results()
	_render_confirmed_receipt(result)
	$UI/Shell/Results/Receipt/Restart.text="В офис"
	$UI/Shell/Status.text="Первая смена — достижение получено!" if result.first_shift else "Прогресс сохранён"
func _begin_arrival() -> void:
	if not online:super._begin_arrival()
func _arrival_done() -> void:
	if not online:super._arrival_done()
	else:_poll()
func _departure_done() -> void:
	if not online:super._departure_done()
	else:_poll()
func _finish_transfer() -> void:
	if not online:super._finish_transfer()
	else:_poll()
func _finish_reaction() -> void:
	if not online:super._finish_reaction()
func _on_document() -> void:
	if online:_send("document")
	else:super._on_document()
func _on_return() -> void:
	if online:
		if not $Inspection/DeskLayer/Items/Passport.busy:_send("return")
	else:super._on_return()
func _on_decision(sell: bool) -> void:
	if online:_send("sell" if sell else "refuse")
	else:super._on_decision(sell)
func set_paused(value: bool) -> void:
	pause_sequence+=1
	var serial := pause_sequence
	if online and online_started:
		while ($GameAPI.busy or command_waiting) and online_started:
			await get_tree().process_frame
		if serial!=pause_sequence:return
		if not $GameAPI.pending.is_empty():
			if $GameAPI.pending_kind!="action":return
			await _send(str($GameAPI.pending.action))
			if not $GameAPI.error_message.is_empty():return
		await _send("pause" if value else "resume")
		if not $GameAPI.error_message.is_empty():return
	super.set_paused(value)

func _show_progress() -> void:
	$UI/Shell/Progress.show()
	if online:await $GameAPI.refresh()
	var p: Dictionary=$GameAPI.progression
	var text := "Деньги: %s ₽\n\n" % Numbers.short(p.get("money","—"))
	var active_quests := 0
	for q in p.get("quests",[]):
		if q.get("completed_at")!=null or not q.get("accepted",false):continue
		active_quests+=1
		var status := "Выполнен" if q.get("completed_at")!=null else ("Выполняется" if q.get("accepted",false) else ("Доступен в офисе" if q.get("available",false) else "Пока недоступно"))
		text+="%s\n%s\nНаграда: %s очков · %s\n\n" % [q.get("name",""),q.get("description",""),Numbers.short(q.get("reward_points",0)),status]
	if active_quests==0:text+="Нет активных квестов"
	$UI/Shell/Progress/Tabs/Quests.text=text
	text=""
	for a in p.get("achievements",[]):
		text+="%s — %s\n%s\n" % [a.get("name",""),"Получено" if a.get("obtained_at")!=null else "Не получено",a.get("description","")]
		if a.get("obtained_at")!=null:text+="Дата: %s\n" % a.obtained_at
		text+="\n"
	$UI/Shell/Progress/Tabs/Achievements.text=text
	var event := PointsText.event_for(p)
	$UI/Shell/Progress/Tabs/Global/Event.text="Нет актуального события" if event.is_empty() else str(event.name)+"\n"+PointsText.event_text(event)
	$UI/Shell/Progress/Tabs/Global/EventBar.value=0 if event.is_empty() else clampf(float(event.progress)/maxf(1,float(event.target)),0,1)

func _abandon() -> void:
	if online and online_started:
		var result: Dictionary = await $GameAPI.abandon()
		if result.is_empty():return
		if result.get("status")=="completed":
			_present_recovered_completion($GameAPI.take_completed_receipt());return
		$OnlinePoll.stop()
		online_started=false
	super.set_paused(false)
	$Shop.stop_presentation()
	$Inspection.cancel_interactions()
	$Inspection.hide()
	session.mode=CounterShiftSession.Mode.READY
	$UI/Shell/Start.show()
	$UI/Shell/Results.hide()
	$UI/Shell/Start/Subtitle.text="Смена отменена. Награды не начислены."

func _return_to_office() -> void:
	if completing:return
	$UI/Shell/Pause/Office.disabled=true
	$OnlinePoll.stop()
	while $GameAPI.busy or command_waiting:
		await get_tree().process_frame
	await _abandon()
	if online and online_started:
		$UI/Shell/Pause/Office.disabled=false
		$UI/Shell/Pause/Help.text="Не удалось отменить смену: "+$GameAPI.error_message
		$OnlinePoll.start()
		return
	if session.mode==CounterShiftSession.Mode.FINISHED:return
	return_to_office=true
	_restart()

func _present_recovered_completion(receipt: Dictionary) -> void:
	$OnlinePoll.stop();online_started=false;finish_pending=false
	super.set_paused(false)
	session.mode=CounterShiftSession.Mode.FINISHED
	session.gross_income=int(receipt.get("net",0));session.fines=0
	super._show_results()
	_render_confirmed_receipt(receipt)
	$UI/Shell/Status.text="Смена уже завершена: %s ₽, %s очков" % [receipt.get("net",0),receipt.get("points",0)]

func _update_phase(progress: float) -> void:
	super._update_phase(progress)
	if not online:$UI/Shell/Status.text=""

func _exit_game() -> void:
	$UI/Shell/Pause/Exit.disabled=true
	$OnlinePoll.stop()
	while $GameAPI.busy or command_waiting:
		await get_tree().process_frame
	if online and online_started and not $GameAPI.run_id.is_empty() and not finish_pending:
		var result: Dictionary=await $GameAPI.abandon()
		if result.get("status")=="completed":
			_present_recovered_completion($GameAPI.take_completed_receipt())
			$UI/Shell/Pause/Exit.disabled=false
			return
	GameExit.leave(get_tree())

func _render_confirmed_receipt(result: Dictionary) -> void:
	var receipt := $UI/Shell/Results/Receipt
	receipt.get_node("Points").text=PointsText.receipt(result)
	receipt.get_node("Earnings").text="%s ₽" % Numbers.short(result.get("net",0))
	if result.has("gross") and result.has("fines"):
		receipt.get_node("Breakdown").text="Выручка %s ₽  /  Штрафы %s ₽" % [Numbers.short(result.gross),Numbers.short(result.fines)]
	receipt.get_node("Rating").text="Рейтинг: %.2f / 5" % (float(result.get("shop_rate",session.shop_rate))*5)
	if result.has("served"):
		receipt.get_node("Served").text="Обслужено: %s    Продаж: %s" % [result.served,result.get("sales",0)]
		receipt.get_node("Lost").text="Ушли, не дождавшись: %s" % result.get("lost",0)
