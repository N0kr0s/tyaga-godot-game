extends Node
var office: Node
var game: Node
var callback: JavaScriptObject
var screen := "office"
const RECEIPT={"points":"230","points_rules_version":"alpha_points_v2","net":"2000","gross":"2000","fines":"0","points_breakdown":{"earning":"200","passport":"5","clean":"25"},"contributions":[{"event_code":"new_year_2027","amount":"230"}]}
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	PlayerData.token=""
	get_tree().set_meta("office_training",true)
	office=load("res://tests/office/office_fixture.gd").create();office.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(office)
	game=load("res://tests/shift/shift_fixture.gd").create();game.progress_path="";game.pause_when_unfocused=false;game.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(game);game.hide();game.get_node("UI").hide()
	callback=JavaScriptBridge.create_callback(command)
	JavaScriptBridge.get_interface("window").tyagaAlphaCommand=callback
func command(args: Array) -> void:
	var action: String=str(args[0])
	var profile=office.get_node("UI/Profile")
	var interactions=office.get_node("Interactions")
	if profile.visible:profile.close()
	interactions.close()
	office.show();office.get_node("UI").show();game.hide();game.get_node("UI").hide()
	if action in ["profile","quests"]:
		await profile.open(true,interactions.state)
		profile.profile.nickname="N0kros"
		profile.progression={"points":"9007199254740993","money":"16987","completed_shifts":"6","shop_rate":0.422,"global_quests":[{"code":"new_year_2027","name":"Новый год!","status":"active","progress":"1050230","target":"1000000","player_contribution":"1326","last_shift_id":"last","last_shift_contribution":"230","ends_at":"2026-12-31T21:00:00Z"}]}
		profile.render();profile.tabs.current_tab=2 if action=="quests" else 0
	elif action.begins_with("hr"):
		office.get_node("Composition").part=1
		while office.get_node("Composition").transitioning:await get_tree().process_frame
		interactions.state.completed_shifts=1;interactions.state.events=[]
		interactions.interact(interactions.npcs.hr)
		var parts=action.split(":")
		interactions.line_index=int(parts[1]) if parts.size()>1 else 0
		interactions.show_line();interactions.bubble.finish()
	elif action=="receipt":
		office.hide();office.get_node("UI").hide();game.show();game.get_node("UI").show();game._present_recovered_completion(RECEIPT)
	screen=action
func _process(_delta: float) -> void:
	if not is_instance_valid(office) or not OS.has_feature("web"):return
	var profile=office.get_node("UI/Profile")
	var interactions=office.get_node("Interactions")
	var paper=game.get_node("UI/Shell/Results/Receipt")
	var rect: Rect2=paper.get_global_rect()
	var text_rect: Rect2=interactions.bubble.get_node("Text").get_global_rect()
	var npc=interactions.npcs.coffee_clerk
	var clerk: Rect2=npc.get_global_transform()*npc.get_rect()
	JavaScriptBridge.eval("window.tyagaAlpha="+JSON.stringify({"screen":screen,"ready":true,"viewport":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"profile_rect":[profile.get_global_rect().position.x,profile.get_global_rect().position.y,profile.get_global_rect().size.x,profile.get_global_rect().size.y],"profile_points":profile.get_node(profile.MAIN+"/Details/Stats/Points/Content/Value").text,"receipt":paper.get_node("Points").text,
	 "paper":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],"dialogue":[text_rect.position.x,text_rect.position.y,text_rect.size.x,text_rect.size.y],"clerk":[clerk.position.x,clerk.position.y,clerk.size.x,clerk.size.y]}))
