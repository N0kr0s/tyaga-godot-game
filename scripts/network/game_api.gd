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
var cache_path: String:
	get: return "user://shop_account_%d.json" % PlayerData.player_id
func _ready() -> void:
	# Keep native DNS/TLS and HTTP work off the rendering thread. Web uses browser networking.
	$Request.use_threads = not OS.has_feature("web")
	progression={"quests":[{"name":"Раф на кокосовом","description":"Купить кофе клерку","reward_points":100,"available":false}],"achievements":[{"name":"Первая смена","description":"Доиграть зачётную смену","obtained_at":null}]}
	if persist_cache and FileAccess.file_exists(cache_path):
		var cached=JSON.parse_string(FileAccess.get_file_as_string(cache_path))
		if cached is Dictionary and int(cached.get("player_id",-1))==PlayerData.player_id and cached.get("progression") is Dictionary:
			var valid := true
			for key in ["quests","achievements","global_quests"]:
				var entries=cached.progression.get(key,[])
				if not entries is Array:valid=false;break
				for entry in entries:
					if not entry is Dictionary:valid=false;break
			if valid:progression=cached.progression

func uuid() -> String:
	var hex := Crypto.new().generate_random_bytes(16).hex_encode()
	return "%s-%s-4%s-a%s-%s" % [hex.substr(0,8),hex.substr(8,4),hex.substr(13,3),hex.substr(17,3),hex.substr(20,12)]
func call_api(method: int, path: String, data: Dictionary = {}) -> Dictionary:
	if busy: return {}
	busy = true
	status_code = 0
	var body := JSON.stringify(data) if method == HTTPClient.METHOD_POST else ""
	var err: int = $Request.request(base_url+path, PackedStringArray(["Authorization: Bearer "+PlayerData.token,"Content-Type: application/json"]),method,body)
	if err != OK:
		busy=false;error_message="Не удалось отправить запрос";return {}
	var response = await $Request.request_completed
	busy=false
	status_code=int(response[1])
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		error_message="Нет связи. Переподключение…";return {}
	var result = JSON.parse_string(response[3].get_string_from_utf8())
	if not result is Dictionary or response[1] < 200 or response[1] >= 300:
		error_message=str(result.get("error","Ошибка сервера")) if result is Dictionary else "Ошибка ответа";return {}
	error_message=""
	return result
func refresh() -> Dictionary:
	var result: Dictionary = await call_api(HTTPClient.METHOD_GET,"/me/progression")
	if not result.is_empty():
		progression=result
		PlayerData.money=int(result.money);PlayerData.points=int(result.points)
		if persist_cache: PlayerData.save_data()
		cache()
	return result
func begin() -> Dictionary:
	var result: Dictionary = await call_api(HTTPClient.METHOD_POST,"/me/shifts")
	if not result.is_empty():
		run_id=result.id;state=result.state;pending={};cache()
	return result
func action(name: String) -> Dictionary:
	if busy or run_id.is_empty(): return {}
	if pending.is_empty(): pending={"request_id":uuid(),"seq":int(state.seq)+1,"action":name}
	# Heartbeats need no disk journal; keep pending retries in memory.
	if name != "heartbeat":cache()
	var result: Dictionary = await call_api(HTTPClient.METHOD_POST,"/me/shifts/%s/actions" % run_id,pending)
	if result.is_empty() and status_code == 409:
		result = await call_api(HTTPClient.METHOD_GET,"/me/shifts/active")
		if not result.has("state"): result={}
	if not result.is_empty():
		state=result.state
		pending={}
		if name != "heartbeat":cache()
	return result
func complete() -> Dictionary:
	var result: Dictionary = await call_api(HTTPClient.METHOD_POST,"/me/shifts/%s/complete" % run_id)
	if not result.is_empty(): run_id="";pending={};await refresh();cache()
	return result
func cache() -> void:
	if not persist_cache:return
	var file=FileAccess.open(cache_path,FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"player_id":PlayerData.player_id,"run_id":run_id,"state":state,"pending":pending,"progression":progression}))
