extends Node
@export var persist_cache := true
@export var base_url := "https://api.tyaga-game.ru"
var progression: Dictionary = {}
var run_id := ""
var state: Dictionary = {}
var pending: Dictionary = {}
var busy := false
var error_message := ""
var status_code := 0
var error_code := ""
var shift_status_route_available := true
var journal_launch_id := ""
var storage_available := true
var context_player := -1
var pending_kind := "action"
var retry_blocked := false
var abandon_pending := false
var last_rejection: Dictionary = {}
var completed_receipt: Dictionary = {}
var cache_path: String:
	get: return "user://shop_account_%d.json" % PlayerData.player_id
func _ready() -> void:
	# Keep native DNS/TLS and HTTP work off the rendering thread. Web uses browser networking.
	$Request.use_threads = not OS.has_feature("web")
	progression={"quests":[{"name":"Раф на кокосовом","description":"Купить кофе клерку","reward_points":100,"available":false}],"achievements":[{"name":"Первая смена","description":"Доиграть зачётную смену","obtained_at":null}]}
	context_player=PlayerData.player_id
	if has_node("/root/GameLaunch"):get_node("/root/GameLaunch").initialize()
	if OS.has_feature("web"):
		storage_available=bool(JavaScriptBridge.eval("(function(){try{localStorage.setItem('tyaga_storage_probe','1');localStorage.removeItem('tyaga_storage_probe');return true;}catch(e){return false;}})()"))
	if persist_cache:
		var content := ""
		if FileAccess.file_exists(cache_path):content=FileAccess.get_file_as_string(cache_path)
		if OS.has_feature("web") and storage_available:
			var saved=JavaScriptBridge.eval("localStorage.getItem('tyaga_shift_%d')" % context_player)
			if saved is String:content=saved
		var cached=JSON.parse_string(content) if not content.is_empty() else null
		if cached is Dictionary and int(cached.get("player_id",-1))==context_player:
			if cached.get("progression") is Dictionary:progression=cached.progression
			journal_launch_id=str(cached.get("launch_id",""))
			run_id=str(cached.get("run_id",""))
			if cached.get("state") is Dictionary:state=cached.state
			if cached.get("pending") is Dictionary:pending=cached.pending
			pending_kind=str(cached.get("pending_kind","action"))
			retry_blocked=bool(cached.get("retry_blocked",false))
			abandon_pending=bool(cached.get("abandon_pending",false))
			last_rejection=cached.get("last_rejection",{})
			completed_receipt=cached.get("completed_receipt",{})

func uuid() -> String:
	var hex := Crypto.new().generate_random_bytes(16).hex_encode()
	return "%s-%s-4%s-a%s-%s" % [hex.substr(0,8),hex.substr(8,4),hex.substr(13,3),hex.substr(17,3),hex.substr(20,12)]
func call_api(method: int, path: String, data: Dictionary = {}) -> Dictionary:
	if busy: return {}
	if path.begins_with("/me/") and path!="/me/game-launch":
		if not await prepare_launch():return {}
	busy = true
	status_code = 0
	error_code = ""
	var body := JSON.stringify(data) if method == HTTPClient.METHOD_POST else ""
	var headers := PackedStringArray(["Authorization: Bearer "+PlayerData.token,"Content-Type: application/json"])
	if has_node("/root/GameLaunch"):
		var launch=get_node("/root/GameLaunch")
		headers.append("X-TYAGA-Device: "+launch.device_key)
		headers.append("X-TYAGA-Launch: "+launch.launch_id)
	var err: int = $Request.request(base_url+path,headers,method,body)
	if err != OK:
		busy=false;error_message="Не удалось отправить запрос";return {}
	var response = await $Request.request_completed
	busy=false
	status_code=int(response[1])
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		error_message="Нет связи. Переподключение…";return {}
	var result = JSON.parse_string(response[3].get_string_from_utf8())
	if not result is Dictionary or response[1] < 200 or response[1] >= 300:
		error_code=_response_error_code(result) if result is Dictionary else "invalid_response"
		error_message=error_code;return {}
	error_message=""
	return result
func prepare_launch() -> bool:
	if not _same_player() or not has_node("/root/GameLaunch"):return false
	var launch=get_node("/root/GameLaunch")
	if not launch.initialize():error_message=launch.storage_error;error_code="installation_unavailable";return false
	var response: Dictionary=launch.responses.get(context_player,{})
	var first := response.is_empty()
	if first:
		var owner := context_player
		response=await call_api(HTTPClient.METHOD_POST,"/me/game-launch",launch.payload(context_player,run_id))
		if owner!=PlayerData.player_id:return false
		if response.is_empty():
			if status_code==404:
				error_code="server_update_required";error_message="Для запуска игры требуется обновление сервера."
			return false
		if str(response.get("launch_id",""))!=launch.launch_id:
			error_code="launch_mismatch";error_message="Ответ другого запуска игры.";return false
	if journal_launch_id!=launch.launch_id:
		# Previous process: never resend its gameplay queue or continue its active shift.
		var recovery=response.get("recovery")
		var receipt := completed_receipt.duplicate(true)
		if recovery is Dictionary and recovery.get("status")=="completed":receipt=recovery.get("result",{})
		run_id="";state={};pending={};pending_kind="action";retry_blocked=false;abandon_pending=false;last_rejection={}
		completed_receipt=receipt
		journal_launch_id=launch.launch_id
		if first:cache()
	launch.responses[context_player]=response
	return true

func _response_error_code(result: Dictionary) -> String:
	var code := str(result.get("error","server_error"))
	var message := str(result.get("message",""))
	# Older Fastify sends the domain code in message and "Conflict" in error.
	if code in ["Conflict","Not Found","Bad Request"]:
		if message.begins_with("Route ") and message.ends_with(" not found"):return "route_not_found"
		if not message.is_empty() and message==message.to_snake_case() and not " " in message:return message
	return code

func refresh() -> Dictionary:
	var owner := PlayerData.player_id
	var result: Dictionary = await call_api(HTTPClient.METHOD_GET,"/me/progression")
	if owner!=PlayerData.player_id:return {}
	if not result.is_empty():
		progression=result
		PlayerData.money=int(result.money);PlayerData.points=int(result.points)
		if persist_cache: PlayerData.save_data()
	return result
func _same_player() -> bool:
	if context_player == PlayerData.player_id:return true
	run_id="";state={};pending={};retry_blocked=false
	error_code="player_changed";error_message="Игрок изменился. Открой смену заново."
	return false

# Close only the context for which a terminal status was confirmed.
func close_context(owner: int, shift_id: String, receipt: Dictionary = {}) -> bool:
	if owner!=PlayerData.player_id or owner!=context_player or shift_id!=run_id:return false
	run_id="";state={};pending={};pending_kind="action";retry_blocked=false;abandon_pending=false
	completed_receipt=receipt.duplicate(true)
	cache()
	return true

# This read remains available when the pending command must never be resent.
func inspect_shift() -> Dictionary:
	if busy or not _same_player() or not await prepare_launch() or run_id.is_empty():return {}
	var owner := context_player
	var shift_id := run_id
	var result: Dictionary={}
	if shift_status_route_available:
		result=await call_api(HTTPClient.METHOD_GET,"/me/shifts/"+shift_id)
		if owner!=PlayerData.player_id or owner!=context_player or run_id!=shift_id:return {}
		if result.is_empty():
			if status_code!=404:return {}
			if error_code=="route_not_found":shift_status_route_available=false
	if result.is_empty():
		# Compatibility with the deployed API before GET /me/shifts/:id existed.
		# An active snapshot proves only this exact id; it cannot resolve another shift.
		var active: Dictionary=await call_api(HTTPClient.METHOD_GET,"/me/shifts/active")
		if owner!=PlayerData.player_id or owner!=context_player or run_id!=shift_id:return {}
		if active.is_empty():return {}
		if str(active.get("id",""))!=shift_id:
			error_code="shift_status_unavailable"
			error_message="Сервер не может проверить сохранённую смену. Вернись в офис; для восстановления нужен обновлённый сервер."
			return {}
		if not active.get("state") is Dictionary:
			error_code="invalid_shift_state";error_message="Сервер вернул неполное состояние смены.";return {}
		result={"id":active.id,"status":"active","state":active.state}
	if str(result.get("id",""))!=shift_id:
		error_code="shift_mismatch";error_message="Ответ другой смены";return {}

	match result.get("status",""):
		"active":
			_accept_state(result)
			if pending.is_empty() and not last_rejection.is_empty():retry_blocked=false
			cache()
		"completed":
			var receipt: Dictionary=result.get("result",{})
			if str(receipt.get("shift_id",""))!=shift_id:
				error_code="invalid_receipt";error_message="Неверная квитанция смены";return {}
			close_context(owner,shift_id,receipt)
		"abandoned":close_context(owner,shift_id)
		_:
			error_code="invalid_shift_status";error_message="Неизвестный статус смены";return {}
	return result

func take_completed_receipt() -> Dictionary:
	var receipt := completed_receipt.duplicate(true)
	completed_receipt={};cache()
	return receipt

func begin() -> Dictionary:
	if not _same_player() or not await prepare_launch():return {}
	if not completed_receipt.is_empty():return {"recovered_complete":take_completed_receipt()}
	if pending_kind=="complete" and not pending.is_empty():
		var receipt: Dictionary=await complete()
		return {"recovered_complete":take_completed_receipt()} if not receipt.is_empty() else {}
	if not run_id.is_empty():
		var cancelled: Dictionary=await abandon()
		if cancelled.get("status")=="completed":return {"recovered_complete":take_completed_receipt()}
		if cancelled.get("status")!="abandoned":return {}
	if retry_blocked:return {}
	if pending_kind!="begin" or pending.is_empty():
		pending_kind="begin";pending={"request_id":uuid()};cache()
	var owner := context_player
	var sent := pending.duplicate(true)
	var result: Dictionary=await call_api(HTTPClient.METHOD_POST,"/me/shifts",sent)
	if owner!=PlayerData.player_id or pending!=sent:return {}
	if result.is_empty():
		if error_code=="shift_active_elsewhere":
			pending={};pending_kind="action";cache()
			error_message="На другом устройстве идёт смена. Новую можно начать после её завершения."
		elif error_code in ["request_conflict","game_launch_expired"]:retry_blocked=true;cache()
		return {}
	run_id=result.id;state=result.state;pending={};pending_kind="action";cache()
	return result

func abandon() -> Dictionary:
	if busy or not _same_player() or not await prepare_launch() or run_id.is_empty():return {}
	var owner := context_player
	var shift_id := run_id
	# Preserve the disputed/unknown action until a terminal status is known.
	var already_pending := abandon_pending
	abandon_pending=true;cache()
	if already_pending:
		var before: Dictionary=await inspect_shift()
		if before.is_empty() or before.get("status")!="active":return before
	var result: Dictionary=await call_api(HTTPClient.METHOD_POST,"/me/shifts/%s/abandon" % shift_id)
	if owner!=PlayerData.player_id or run_id!=shift_id:return {}
	if result.get("success",false):
		close_context(owner,shift_id)
		return {"id":shift_id,"status":"abandoned"}
	# A lost reply may mean abandon committed, or complete won the race.
	var failure := error_code
	var snapshot: Dictionary=await inspect_shift()
	if snapshot.get("status","") in ["completed","abandoned"]:return snapshot
	if not snapshot.is_empty():
		error_code=failure;error_message="Отмена не подтверждена. Смена ещё активна."
	return {}

func _accept_state(result: Dictionary) -> void:
	if str(result.get("id",""))!=run_id or not result.get("state") is Dictionary:return
	if int(result.state.get("seq",-1))>=int(state.get("seq",-1)):state=result.state

func action(name: String) -> Dictionary:
	if busy or not _same_player() or not await prepare_launch() or run_id.is_empty():return {}
	if abandon_pending:
		error_message="Сначала нужно выяснить исход отмены смены.";return {}
	if retry_blocked:
		error_message="Конфликт команды. Автоматический повтор остановлен.";return {}
	if pending_kind!="action" and not pending.is_empty():return {}
	if pending.is_empty():
		pending={"request_id":uuid(),"seq":int(state.seq)+1,"action":name}
		pending_kind="action"
	# Persist even heartbeat: the next meaningful action must not reuse its revision.
	cache()
	if not storage_available:
		error_message="Постоянное хранилище недоступно: восстановление после закрытия не гарантируется."
	var sent_player := context_player
	var sent_run := run_id
	var sent := pending.duplicate(true)
	var result: Dictionary=await call_api(HTTPClient.METHOD_POST,"/me/shifts/%s/actions" % sent_run,sent)
	if PlayerData.player_id!=sent_player or run_id!=sent_run or pending!=sent:return {}
	if result.is_empty():
		if error_code in ["request_conflict","request_id_conflict"]:
			retry_blocked=true;cache()
		elif status_code==409 and error_code in ["shift_paused","not_ready_for_customer","not_at_counter","not_at_desk","document_busy","invalid_action","revision_conflict","shift_closed"]:
			var failure := error_code
			var failure_http := status_code
			last_rejection={"shift_id":sent_run,"command":sent,"error":failure,"http":failure_http}
			# The server explicitly rejected this UUID. It is not an unknown outcome.
			pending={};cache()
			var snapshot: Dictionary=await inspect_shift()
			if snapshot.is_empty():retry_blocked=true
			cache()
			status_code=failure_http;error_code=failure;error_message="Команда отклонена: "+failure

		return {}
	if str(result.get("id",""))!=sent_run:
		error_code="shift_mismatch";error_message="Ответ другой смены";return {}
	_accept_state(result)
	pending={};cache()
	return result

func complete() -> Dictionary:
	if busy or not _same_player() or not await prepare_launch():return {}
	if run_id.is_empty():return completed_receipt.duplicate(true)
	if not pending.is_empty() and pending_kind!="complete":
		error_message="Сначала нужно разрешить ожидающее действие";return {}
	pending_kind="complete";pending={"shift_id":run_id};cache()
	var sent_run := run_id
	var sent_player := context_player
	var result: Dictionary=await call_api(HTTPClient.METHOD_POST,"/me/shifts/%s/complete" % sent_run)
	if PlayerData.player_id!=sent_player or run_id!=sent_run:return {}
	if not result.is_empty() and str(result.get("shift_id",""))!=sent_run:
		error_code="shift_mismatch";error_message="Ответ другой смены";return {}
	if not result.is_empty():
		close_context(sent_player,sent_run,result);await refresh()
	return result
func cache() -> void:
	if not persist_cache or context_player!=PlayerData.player_id:return
	if has_node("/root/GameLaunch") and journal_launch_id.is_empty():journal_launch_id=get_node("/root/GameLaunch").launch_id
	var content := JSON.stringify({"player_id":context_player,"launch_id":journal_launch_id,"run_id":run_id,"state":state,"pending":pending,"progression":progression,"pending_kind":pending_kind,"retry_blocked":retry_blocked,"abandon_pending":abandon_pending,"last_rejection":last_rejection,"completed_receipt":completed_receipt})
	var file=FileAccess.open(cache_path,FileAccess.WRITE)
	if file:
		file.store_string(content);file.flush();file.close()
	else:storage_available=false
	if OS.has_feature("web"):
		# localStorage commits synchronously before sending; IndexedDB's filesystem sync is asynchronous.
		storage_available=bool(JavaScriptBridge.eval("(function(){try{localStorage.setItem('tyaga_shift_%d',%s);return true;}catch(e){return false;}})()" % [context_player,JSON.stringify(content)]))
