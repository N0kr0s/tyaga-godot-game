extends "res://scripts/network/game_api.gd"
var unavailable := false
var begin_calls := 0
var begin_error := false
func call_api(_method: int, path: String, _data: Dictionary = {}) -> Dictionary:
	if unavailable:return {}
	if path=="/me/profile":return {"selected_skin":{"name":"Yanibox"}}
	return {}
func begin() -> Dictionary:
	begin_calls+=1
	if begin_error:
		error_message="Сервер не может проверить сохранённую смену."
		return {}
	run_id="fixture"
	state={"seq":0,"elapsed":2.0,"phase":"counter","paused":false,"rate":0.8,"gross":0,"fines":0,"served":0,"sales":0,"lost":0,"day_offset":0,"current":{"id":1,"case_id":"case_01","patience_seconds":12.0,"deadline":14.0,"opened":false}}
	return {"id":run_id,"state":state}

func prepare_launch() -> bool:return true
