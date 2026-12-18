extends "res://scripts/shift/game_api.gd"
var attempts := 0
func call_api(_method: int, path: String, _data: Dictionary = {}) -> Dictionary:
	if path=="/me/profile":return {"selected_skin":{"name":"Yanibox"}}
	if path=="/me/progression":return {"money":"0","points":"0","shop_rate":"0.8","completed_shifts":"0","quests":[],"achievements":[],"global_quests":[]}
	if path=="/me/shifts":return {"id":"fake","state":{"elapsed":181,"phase":"gap","ready_at":0,"current":null,"rate":0.8,"gross":0,"fines":0,"sales":0,"served":0,"lost":0,"seq":0,"paused":false,"day_offset":0}}
	return {}
func complete() -> Dictionary:
	attempts+=1
	if attempts==1:return {}
	run_id=""
	return {"success":true,"first_shift":true,"points":0,"net":0}

func prepare_launch() -> bool:return true
