extends SceneTree

const Numbers=preload("res://scripts/ui/game_numbers.gd")
const Text=preload("res://scripts/ui/points_text.gd")
var failures := 0
var checks := 0
func _initialize() -> void:run.call_deferred()
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func run() -> void:
	for pair in [[999,"999"],[1000,"1K"],[14881,"14.8K"],[1000000,"1M"],[1234567890,"1.2B"],[1000000000000,"1T"],["9007199254740993","9Qa"],["9223372036854775807","9.2Qi"],[-14881,"-14.8K"],["2.11 / 5","2.11 / 5"]]:
		check(Numbers.short(pair[0])==pair[1],"Client compact number "+str(pair[0]))
	check(Numbers.grouped("9007199254740993")=="9 007 199 254 740 993","Exact tooltip does not use float")
	var event={"code":"new_year_2027","status":"active","name":"Новый год!","progress":"10006","target":"10000","player_contribution":"230","last_shift_id":"last","last_shift_contribution":"0","ends_at":"2026-12-31T21:00:00Z"}
	check(Text.event_for({"global_quests":[{"code":"other","status":"active"},event]})==event,"Event selected by code and server status")
	check("последняя смена: 0" in Text.event_text(event),"Last shift can have zero contribution")
	var result={"points":"230","points_rules_version":"alpha_points_v2","net":"2000","gross":"2000","fines":"0","points_breakdown":{"earning":"200","passport":"5","clean":"25"},"contributions":[{"event_code":"new_year_2027","amount":"230"}]}
	check("Чистая смена: 25" in Text.receipt(result) and "Вклад в «Новый год!»: 230" in Text.receipt(result),"New receipt details use server values")
	check("Старые правила" in Text.receipt({"net":366,"points":6}),"Old receipt supported")
	root.get_node("PlayerData").token=""
	set_meta("office_training",true)
	var office=load("res://tests/office/office_fixture.gd").create();root.add_child(office)
	var controller=office.get_node("Interactions")
	var game=load("res://tests/shift/shift_fixture.gd").create()
	game.progress_path="";game.pause_when_unfocused=false
	root.add_child(game)
	game.hide()
	for size in [Vector2i(1280,720),Vector2i(844,390),Vector2i(390,844),Vector2i(1920,1080)]:
		root.size=size;await create_timer(0.1).timeout
		office.get_node("Composition").part=1
		await create_timer(1.0).timeout
		var safe=ResponsiveLayout.safe_rect(root)
		check(safe.encloses(office.get_node("UI/PointsPaper").get_global_rect()),"Office points fit "+str(size))
		check(not office.get_node("UI/PointsPaper").get_global_rect().intersects(office.get_node("UI/MenuButton").get_global_rect()),"Balance cards do not overlap menu "+str(size))
		controller.state.completed_shifts=0;controller.state.events=[]
		check(controller.catalog.choose("hr",controller.state).id=="hr_intro","Training is not a completed ranked shift")
		controller.state.completed_shifts=1
		var money=controller.state.money
		controller.interact(controller.npcs.hr)
		check(controller.current_event_id=="hr_new_year_points_v1","New HR event available after ranked shift")
		controller.close()
		check("hr_new_year_points_v1" not in controller.state.events,"Interrupted HR event remains available")
		controller.interact(controller.npcs.hr)
		for index in controller.lines.size():
			controller.line_index=index;controller.show_line();controller.bubble.finish()
			var text_rect=controller.bubble.get_node("Text").get_global_rect()
			check(safe.encloses(text_rect),"HR reply fits safe area "+str(index)+" "+str(size))
			if controller.lines[index].speaker=="coffee_clerk":
				var npc=controller.npcs.coffee_clerk
				var body: Rect2=npc.get_global_transform()*npc.get_rect()
				check(npc.is_visible_in_tree() and body.intersects(safe),"Coffee clerk visible during own reply")
		controller.advance()
		check(controller.catalog.choose("hr",controller.state).is_empty() and controller.state.money==money,"HR finished once without money or rewards")
		await controller.open_quests()
		var profile=office.get_node("UI/Profile")
		check(profile.visible and profile.tabs.current_tab==2,"Points button opens Quests tab")
		profile.progression={"points":"9007199254740993","money":"14881","completed_shifts":"6","shop_rate":0.422,"global_quests":[event]}
		profile.render();await process_frame
		check(safe.grow(0.01).encloses(profile.get_global_rect()),"Profile stays inside viewport after UI scaling: "+str(size)+" "+str(profile.get_global_rect())+" safe="+str(safe))
		var card=profile.get_node(profile.MAIN+"/Details/Stats/Points")
		check(card.get_node("Content/Value").text=="9Qa","Profile card abbreviates large exact value")
		check(card.tooltip_text.is_empty() and not profile.has_node("ExactValue"),"Stat cards do not show tooltips or detail popups")
		profile.close()
		game.show();game._render_confirmed_receipt(result);game.get_node("UI/Shell/Results").show();await process_frame
		check(safe.encloses(game.get_node("UI/Shell/Results/Receipt").get_global_rect()),"Receipt fits "+str(size))
		check(game.get_node("UI/Shell/Results/Receipt/Points").text.contains("Всего очков: 230"),"Receipt shows confirmed total")
		game.hide()
	office.queue_free();game.queue_free();await process_frame
	root.get_node("AudioManager").stop_music()
	print("ALPHA POINTS UI: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
