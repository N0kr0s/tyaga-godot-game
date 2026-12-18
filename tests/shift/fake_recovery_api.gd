extends "res://scripts/network/game_api.gd"
var replies: Array=[]
var sent: Array=[]
var on_response: Callable
func call_api(method: int,path: String,data: Dictionary={}) -> Dictionary:
	sent.append({"method":method,"path":path,"body":data.duplicate(true)})
	var reply: Dictionary=replies.pop_front()
	status_code=reply.get("http",200)
	error_code=reply.get("error","")
	error_message=error_code
	if on_response.is_valid():
		var callback := on_response
		on_response=Callable();callback.call()
	return reply.get("data",{})

func prepare_launch() -> bool:return true
