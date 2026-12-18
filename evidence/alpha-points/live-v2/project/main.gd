extends Node
var api: Node
func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message);get_tree().quit(1)
	return ok
func _ready() -> void:
	api=load("res://scripts/network/game_api.gd").new()
	api.base_url=OS.get_environment("TYAGA_E2E_URL")
	var request=HTTPRequest.new();request.name="Request";request.timeout=5
	api.add_child(request);add_child(api)
	var stage := OS.get_environment("TYAGA_E2E_STAGE")
	if stage=="play":
		var started: Dictionary=await api.begin()
		if not check(started.has("id"),"begin failed"):return
		await api.action("pause")
		if not check((await api.action("sell")).is_empty() and api.error_code=="shift_paused" and api.pending.is_empty(),"refusal was not resolved"):return
		await api.action("resume")
		if not check(not api.state.paused,"resume failed"):return
		var deadline := Time.get_ticks_msec()+230000
		while Time.get_ticks_msec()<deadline:
			await get_tree().create_timer(1).timeout
			await api.action("heartbeat")
			if not check(api.error_code.is_empty(),"heartbeat/retry failed: "+api.error_code):return
			var s: Dictionary=api.state
			if s.elapsed>=180 and s.phase=="gap":break
			if s.sales>0:continue
			match s.phase:
				"gap":
					if s.elapsed>=s.ready_at:await api.action("next")
				"counter":
					if not s.current.get("inspected",false):await api.action("document")
					else:
						# Conservative legal sale; inspect younger customers, then refuse.
						var command := "sell" if int(s.current.birth_year)<=2007 else "refuse"
						await api.action(command)
				"desk":
					if not s.current.opened:await api.action("open")
					elif s.elapsed>=s.current.open_ready:await api.action("return")
			if int(s.elapsed)%30==0:print("PLAY elapsed=",s.elapsed," seq=",s.seq," sales=",s.sales)
		if not check(api.state.elapsed>=180 and api.state.sales>0,"shift did not finish naturally with sales"):return
		var result: Dictionary=await api.complete()
		if not check(result.is_empty() and api.pending_kind=="complete" and not api.pending.is_empty(),"dropped completion must stay pending"):return
		print("LIVE LOST COMPLETE JOURNALED ",api.run_id)
	elif stage=="recover":
		var restored: Dictionary=await api.begin()
		if not check(restored.has("recovered_complete") and int(restored.recovered_complete.net)>0,"saved completion not recovered by launch handshake"):return
		print("LIVE RECOVERED ",JSON.stringify(restored))
		var fresh: Dictionary=await api.begin()
		if not check(fresh.has("id"),"new shift after committed result failed"):return
		await api.action("pause")
		print("LIVE LEFT UNFINISHED ",api.run_id)
	elif stage=="cancel_again":
		var previous: String=api.run_id
		if not check(not previous.is_empty(),"previous shift journal missing"):return
		# Proxy loses the first committed bootstrap response that cancelled this shift.
		if not check(not await api.prepare_launch(),"test must hide bootstrap reply"):return
		if not check(await api.prepare_launch(),"bootstrap retry failed"):return
		if not check(api.run_id.is_empty() and api.pending.is_empty(),"previous gameplay survived restart"):return
		var office: Dictionary=await api.call_api(HTTPClient.METHOD_GET,"/me/office")
		if not check(not office.is_empty() and not office.active_shift,"office blocked after restart"):return
		var offer: Dictionary=await api.call_api(HTTPClient.METHOD_POST,"/me/office/interact",{"request_id":api.uuid(),"npc_id":"coffee_clerk"})
		await api.call_api(HTTPClient.METHOD_POST,"/me/office/finish",{"request_id":api.uuid(),"dialogue_id":offer.dialogue_id})
		var bought_coffee: Dictionary=await api.call_api(HTTPClient.METHOD_POST,"/me/office/interact",{"request_id":api.uuid(),"npc_id":"coffee_clerk"})
		if not check(not bought_coffee.is_empty(),"coffee unavailable after restart"):return
		var profile: Dictionary=await api.call_api(HTTPClient.METHOD_GET,"/me/profile")
		var skin: Dictionary={}
		for item in profile.skins:
			if item.name=="Nokros":skin=item
		var purchase := {"request_id":api.uuid(),"skin_id":str(skin.id),"offer_version":str(skin.offer_version)}
		var receipt: Dictionary=await api.call_api(HTTPClient.METHOD_POST,"/me/profile/skins/purchase",purchase)
		if not check(not receipt.is_empty(),"skin unavailable after restart"):return
		var file=FileAccess.open("user://e2e_purchase_receipt.json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"request":purchase,"receipt":receipt}));file.close()
		var fresh: Dictionary=await api.begin()
		if not check(fresh.has("id") and fresh.id!=previous and fresh.state.seq==0,"new work resumed old shift"):return
		print("LIVE NEW AFTER CANCEL ",fresh.id)
	elif stage=="new":
		if not check(await api.prepare_launch() and api.run_id.is_empty() and api.pending.is_empty(),"unfinished context resurrected"):return
		var saved=JSON.parse_string(FileAccess.get_file_as_string("user://e2e_purchase_receipt.json"))
		var receipt: Dictionary=await api.call_api(HTTPClient.METHOD_POST,"/me/profile/skins/purchase",saved.request)
		if not check(receipt.get("request_id")==saved.receipt.request_id and receipt.get("operation")==saved.receipt.operation,"purchase receipt changed after restart"):return
		var fresh: Dictionary=await api.begin()
		if not check(fresh.has("id") and fresh.state.seq==0,"fresh shift not created"):return
		print("LIVE NEW SHIFT ",fresh.id)
	print("LIVE NETWORK STAGE PASS ",stage)
	get_tree().quit()