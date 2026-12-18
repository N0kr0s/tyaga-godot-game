extends Node
func _ready() -> void:
	var scenario=JavaScriptBridge.eval("window.tyagaCase || ''")
	var strict: bool = scenario in ["","committed"]
	var api=load("res://tests/shift/fake_launch_api.gd" if strict else "res://tests/shift/fake_recovery_api.gd").new()
	var http=HTTPRequest.new();http.name="Request";api.add_child(http);add_child(api)
	if not api.storage_available:
		JavaScriptBridge.eval("window.tyagaTest='storage_unavailable'")
		return
	if scenario in ["legacy","legacy_other"]:
		api.run_id="A";api.state={"seq":1}
		var active_id := "A" if scenario=="legacy" else "B"
		api.replies=[{"http":404,"error":"route_not_found"},{"data":{"id":active_id,"state":{"seq":3,"paused":true}}}]
		var restored: Dictionary=await api.inspect_shift()
		assert(api.sent.size()==2 and api.sent[1].path=="/me/shifts/active")
		if scenario=="legacy":
			assert(restored.id=="A" and api.state.seq==3)
		else:
			assert(restored.is_empty() and api.run_id=="A" and api.state.seq==1 and api.error_code=="shift_status_unavailable")
		JavaScriptBridge.eval("window.tyagaTest='legacy_checked'")
		return
	if scenario=="reject":
		api.run_id="A";api.state={"seq":1}
		api.replies=[{"http":409,"error":"shift_paused"},{"data":{"id":"A","status":"active","state":{"seq":1,"paused":true}}},{"data":{"id":"A","state":{"seq":2,"paused":false}}}]
		await api.action("sell");await api.action("resume")
		assert(api.sent.size()==3 and api.sent[0].body.action=="sell" and api.sent[2].body.action=="resume" and api.sent[0].body.request_id!=api.sent[2].body.request_id)
		assert(api.pending.is_empty() and not api.state.paused)
		JavaScriptBridge.eval("window.tyagaTest='rejection_resumed'")
		return
	if scenario=="cancel":
		if JavaScriptBridge.eval("localStorage.getItem('tyaga_cancel_done')"):
			assert(api.run_id.is_empty() and api.pending.is_empty() and not api.retry_blocked and api.pending_kind=="action")
			api.replies=[{"data":{"id":"B","state":{"seq":0}}}]
			assert((await api.begin()).id=="B" and api.sent.size()==1 and api.sent[0].path=="/me/shifts")
			JavaScriptBridge.eval("window.tyagaTest='cancel_restored'")
		else:
			api.run_id="A";api.state={"seq":1};api.replies=[{"http":409,"error":"request_conflict"},{"data":{"success":true}}]
			await api.action("sell");await api.abandon()
			assert(api.run_id.is_empty() and api.pending.is_empty() and not api.retry_blocked)
			JavaScriptBridge.eval("localStorage.setItem('tyaga_cancel_done','1');window.tyagaTest='cancel_saved'")
		return
	var launch=get_node("/root/GameLaunch")
	if api.pending.is_empty():
		api.replies=[{"data":{"launch_id":launch.launch_id,"cancelled_shift_ids":[],"recovery":null}}]
		assert(await api.prepare_launch())
		api.run_id="A";api.state={"seq":1}
		if scenario=="committed":
			api.pending_kind="complete";api.pending={"shift_id":"A"};api.cache()
		else:
			api.replies=[{"http":0}];await api.action("sell")
		JavaScriptBridge.eval("window.tyagaTest='saved'")
	else:
		assert(api.run_id=="A")
		if scenario=="committed":
			api.replies=[{"data":{"launch_id":launch.launch_id,"cancelled_shift_ids":[],"recovery":{"id":"A","status":"completed","result":{"shift_id":"A","net":100,"points":1}}}}]
			var result: Dictionary=await api.begin()
			assert(result.recovered_complete.shift_id=="A")
		else:
			api.replies=[{"data":{"launch_id":launch.launch_id,"cancelled_shift_ids":["A"],"recovery":{"id":"A","status":"abandoned","result":null}}}]
			assert(await api.prepare_launch())
		assert(api.sent.size()==1 and api.sent[0].path=="/me/game-launch" and api.pending.is_empty() and api.run_id.is_empty())
		JavaScriptBridge.eval("window.tyagaTest='new_launch_ready'")
