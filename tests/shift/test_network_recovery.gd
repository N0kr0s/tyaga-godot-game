extends SceneTree
func _initialize() -> void:call_deferred("run")
func make_api():
	var api=load("res://tests/shift/fake_recovery_api.gd").new()
	var request=HTTPRequest.new();request.name="Request";api.add_child(request)
	root.add_child(api)
	return api
func run() -> void:
	var player=root.get_node("PlayerData")
	player.player_id=987654321
	var path: String="user://shop_account_987654321.json"
	DirAccess.remove_absolute(path)
	var a=make_api();a.run_id="A";a.state={"seq":1};a.replies=[{"http":0}]
	assert((await a.action("sell")).is_empty())
	var original=a.pending.duplicate(true)
	a.free()
	var b=make_api()
	assert(b.run_id=="A" and b.pending.request_id==original.request_id and int(b.pending.seq)==2 and b.pending.action=="sell")
	b.replies=[{"data":{"id":"A","state":{"seq":2}}}]
	var recovered: Dictionary=await b.action("heartbeat")
	assert(recovered.id=="A" and b.sent[0].body.request_id==original.request_id and b.sent[0].path=="/me/shifts/A/actions")
	assert(b.pending.is_empty() and b.sent.size()==1)
	b.state={"seq":5};b.replies=[{"data":{"id":"A","state":{"seq":3}}}]
	await b.action("heartbeat")
	assert(int(b.state.seq)==5,"An older receipt cannot roll state back")
	b.replies=[{"http":409,"error":"request_conflict"}]
	await b.action("sell")
	assert(b.retry_blocked and b.run_id=="A" and b.sent[-1].path=="/me/shifts/A/actions")
	var count: int=b.sent.size()
	await b.action("sell");assert(count==b.sent.size())
	b.free();DirAccess.remove_absolute(path)
	var c=make_api();c.run_id="A";c.state={"seq":1};c.replies=[{"http":409,"error":"revision_conflict"},{"data":{"id":"B","status":"active","state":{"seq":5}}}]
	await c.action("sell")
	assert(c.run_id=="A" and c.state.seq==1 and c.pending.is_empty() and c.retry_blocked and c.last_rejection.error=="revision_conflict")
	c.free();DirAccess.remove_absolute(path)
	var d=make_api();d.run_id="A";d.replies=[{"http":0}]
	await d.complete();d.free()
	var e=make_api();assert(e.pending_kind=="complete" and e.pending.shift_id=="A")
	e.replies=[{"data":{"shift_id":"A","net":100}},{"data":{"money":100,"points":1}}]
	var result: Dictionary=await e.begin()
	assert(result.recovered_complete.shift_id=="A" and e.sent[0].path=="/me/shifts/A/complete")
	e.run_id="A";e.pending={"action":"sell"};e.cache()
	player.player_id=987654322
	assert((await e.begin()).is_empty() and e.pending.is_empty())
	e.free();DirAccess.remove_absolute(path)
	player.player_id=987654321
	DirAccess.remove_absolute(path)
	# A: definitive refusal must not prevent a fresh resume.
	var f=make_api();f.run_id="A";f.state={"seq":1}
	f.replies=[{"http":409,"error":"shift_paused"},{"data":{"id":"A","status":"active","state":{"seq":1,"paused":true}}},{"data":{"id":"A","state":{"seq":2,"paused":false}}}]
	await f.action("sell")
	assert(f.pending.is_empty() and f.last_rejection.error=="shift_paused" and f.state.paused)
	await f.action("resume")
	assert(f.sent.size()==3 and f.sent[0].body.action=="sell" and f.sent[2].body.action=="resume")
	assert(f.sent[0].body.request_id!=f.sent[2].body.request_id and f.sent[2].body.seq==2)
	assert(not f.state.paused and f.pending.is_empty());f.free();DirAccess.remove_absolute(path)
	# B: conflict -> confirmed cancellation -> restart -> B, never resend A.
	var g=make_api();g.run_id="A";g.state={"seq":1};g.replies=[{"http":409,"error":"request_conflict"},{"data":{"success":true}}]
	await g.action("sell");assert(g.retry_blocked)
	assert((await g.abandon()).status=="abandoned")
	assert(g.run_id.is_empty() and g.state.is_empty() and g.pending.is_empty() and not g.retry_blocked and g.pending_kind=="action")
	g.free()
	var h=make_api();h.replies=[{"data":{"id":"B","state":{"seq":0}}}]
	assert((await h.begin()).id=="B" and h.sent.size()==1 and h.sent[0].path=="/me/shifts")
	h.free();DirAccess.remove_absolute(path)
	# Lost cancellation reply: status resolves it; unknown status preserves action.
	var i=make_api();i.run_id="A";i.state={"seq":1};i.replies=[{"http":409,"error":"request_conflict"},{"http":0},{"http":0}]
	await i.action("sell");var disputed: Dictionary=i.pending.duplicate(true)
	assert((await i.abandon()).is_empty() and i.pending==disputed and i.abandon_pending)
	var cancellation_requests: int=i.sent.size()
	await i.action("resume");assert(i.sent.size()==cancellation_requests)
	i.free()
	var j=make_api();j.replies=[{"data":{"id":"A","status":"abandoned","result":null}}]
	assert((await j.abandon()).status=="abandoned" and j.run_id.is_empty() and not j.retry_blocked)
	assert(j.sent.size()==1 and j.sent[0].method==HTTPClient.METHOD_GET)
	j.replies=[{"data":{"id":"B","state":{"seq":0}}}]
	assert((await j.begin()).id=="B")
	j.free();DirAccess.remove_absolute(path)
	# Blocked command can be inspected without resending; completed shows receipt.
	var k=make_api();k.run_id="A";k.state={"seq":1};k.replies=[{"http":409,"error":"request_conflict"},{"data":{"id":"A","status":"active","state":{"seq":4}}}]
	await k.action("sell");assert((await k.inspect_shift()).status=="active" and k.state.seq==4 and k.retry_blocked)
	assert(k.sent.size()==2 and k.sent[1].method==HTTPClient.METHOD_GET)
	k.replies=[{"data":{"id":"A","status":"completed","result":{"shift_id":"A","net":100,"points":1}}}]
	assert((await k.inspect_shift()).status=="completed" and k.take_completed_receipt().net==100 and k.run_id.is_empty() and not k.retry_blocked)
	k.free();DirAccess.remove_absolute(path)
	# An answer belonging to an already closed context cannot recreate it.
	var late=make_api();late.run_id="A";late.state={"seq":1};late.close_context(player.player_id,"A")
	late._accept_state({"id":"A","state":{"seq":99}})
	assert(late.state.is_empty() and late.run_id.is_empty())
	assert(not late.close_context(player.player_id,"B"));late.free();DirAccess.remove_absolute(path)
	var response_late=make_api();response_late.run_id="A";response_late.state={"seq":1}
	response_late.replies=[{"data":{"id":"A","state":{"seq":2}}}]
	response_late.on_response=func():response_late.close_context(player.player_id,"A")
	assert((await response_late.action("sell")).is_empty() and response_late.run_id.is_empty() and response_late.state.is_empty() and response_late.pending.is_empty())
	response_late.free();DirAccess.remove_absolute(path)
	# The deployed older server has /active, but no GET /:id route.
	var legacy=make_api();legacy.run_id="A";legacy.state={"seq":1}
	assert(legacy._response_error_code({"error":"Conflict","message":"shift_paused"})=="shift_paused")
	assert(legacy._response_error_code({"error":"Not Found","message":"Route GET:/me/shifts/A not found"})=="route_not_found")
	legacy.replies=[{"http":404,"error":"route_not_found"},{"data":{"id":"A","state":{"seq":3,"paused":true}}}]
	var resumed: Dictionary=await legacy.inspect_shift()
	assert(resumed.id=="A" and resumed.state.seq==3 and legacy.sent.size()==2)
	assert(legacy.sent[0].path=="/me/shifts/A" and legacy.sent[1].path=="/me/shifts/active" and not legacy.shift_status_route_available)
	legacy.replies=[{"data":{"id":"A","state":{"seq":4,"paused":true}}}]
	await legacy.inspect_shift()
	assert(legacy.sent.size()==3 and legacy.sent[2].path=="/me/shifts/active" and legacy.state.seq==4)
	legacy.free();DirAccess.remove_absolute(path)
	var other=make_api();other.run_id="A";other.state={"seq":1};other.pending={"request_id":"preserve-this-uuid","seq":2,"action":"sell"}
	other.replies=[{"http":404,"error":"route_not_found"},{"data":{"id":"B","state":{"seq":9}}}]
	assert((await other.inspect_shift()).is_empty() and other.run_id=="A" and other.state.seq==1 and other.pending.request_id=="preserve-this-uuid")
	assert(other.error_code=="shift_status_unavailable")
	other.replies=[{"data":{"id":null}}]
	assert((await other.inspect_shift()).is_empty() and other.run_id=="A" and not other.pending.is_empty())
	other.free();DirAccess.remove_absolute(path)
	print("NETWORK RECOVERY PASS: rejection/resume, unknown sale, cancellation/restart, lost cancel/status, completed conflict, late snapshot; legacy route fallback and id isolation");quit()
