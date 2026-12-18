extends SceneTree
func _initialize() -> void:call_deferred("run")
func api():
	var node=load("res://tests/shift/fake_launch_api.gd").new()
	var http=HTTPRequest.new();http.name="Request";node.add_child(http);root.add_child(node)
	return node
func next_process() -> void:
	var launch=root.get_node("GameLaunch")
	launch.launch_id=launch.uuid();launch.generation=str(int(launch.generation)+1);launch.responses={};launch.payloads={}
func run() -> void:
	var player=root.get_node("PlayerData");player.player_id=987654320
	var path := "user://shop_account_987654320.json";DirAccess.remove_absolute(path)
	var launch=root.get_node("GameLaunch")
	var old=api();old.run_id="A";old.state={"seq":3};old.pending={"request_id":"never-resend","seq":4,"action":"sell"};old.cache();old.free()
	next_process()
	var fresh=api();fresh.replies=[{"data":{"launch_id":launch.launch_id,"cancelled_shift_ids":["A"],"recovery":{"id":"A","status":"abandoned","result":null}}}]
	assert(await fresh.prepare_launch())
	assert(fresh.run_id.is_empty() and fresh.pending.is_empty() and not fresh.retry_blocked)
	assert(fresh.sent.size()==1 and fresh.sent[0].path=="/me/game-launch" and fresh.sent[0].body.recover_shift_id=="A")
	fresh.replies=[{"http":0}]
	assert((await fresh.begin()).is_empty() and fresh.pending_kind=="begin")
	var intent: String=fresh.pending.request_id
	fresh.replies=[{"data":{"id":"B","state":{"seq":0}}}]
	assert((await fresh.begin()).id=="B" and fresh.sent[-1].body.request_id==intent)
	# A transient disconnect IN THIS PROCESS replays exactly the same action.
	fresh.replies=[{"http":0}];await fresh.action("sell");var pending_id: String=fresh.pending.request_id
	fresh.replies=[{"data":{"id":"B","state":{"seq":1}}}];await fresh.action("heartbeat")
	assert(fresh.sent[-1].body.action=="sell" and fresh.sent[-1].body.request_id==pending_id and fresh.pending.is_empty())
	fresh.pending_kind="complete";fresh.pending={"shift_id":"B"};fresh.cache();fresh.free()
	# Already committed completion is recovered from the startup receipt, not replayed as gameplay.
	next_process()
	var committed=api();committed.replies=[{"data":{"launch_id":launch.launch_id,"cancelled_shift_ids":[],"recovery":{"id":"B","status":"completed","result":{"shift_id":"B","net":100,"points":1}}}}]
	var receipt: Dictionary=await committed.begin()
	assert(receipt.recovered_complete.shift_id=="B" and committed.sent.size()==1 and committed.sent[0].path=="/me/game-launch")
	assert(committed.run_id.is_empty() and committed.pending.is_empty());committed.free()
	# Starting a different device does not claim another device's running shift.
	next_process();DirAccess.remove_absolute(path)
	var other=api();other.replies=[{"data":{"launch_id":launch.launch_id,"cancelled_shift_ids":[],"recovery":null}},{"http":409,"error":"shift_active_elsewhere"}]
	assert((await other.begin()).is_empty() and other.run_id.is_empty() and other.pending.is_empty())
	assert(other.sent.size()==2 and other.sent[0].path=="/me/game-launch" and other.sent[1].path=="/me/shifts")
	other.free();DirAccess.remove_absolute(path)
	print("LAUNCH POLICY PASS: discard previous gameplay, new start UUID retry, reconnect within launch, committed result, other-device refusal")
	quit()
