extends Control
var tutorial: CanvasLayer
var clicks := 0
var introduction_finished := false
var shift_tutorial := false
func _ready() -> void:
	var background=ColorRect.new();background.color=Color(0.2,0.4,0.6);background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(background)
	var button=Button.new();button.flat=true;button.text="OFFICE";button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(func():
		if not introduction_finished:
			introduction_finished=true
			tutorial.start()
		else:clicks+=1)
	add_child(button)
	tutorial=load("res://scenes/office/tutorial_overlay.tscn").instantiate()
	shift_tutorial=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('shift')"))
	if shift_tutorial:tutorial.set_script(load("res://scripts/shift/tutorial_sequence.gd"))
	add_child(tutorial)
func _process(_delta: float) -> void:
	if not is_instance_valid(tutorial):return
	var video: Control=tutorial.get_node("Cover/Video")
	var size=get_viewport().get_visible_rect().size
	var state={"active":tutorial.active,"elapsed":tutorial.elapsed,"first_frame":tutorial.first_frame,"blocking":tutorial.blocks_office(),"clicks":clicks,
		"rect":[video.position.x,video.position.y,video.size.x,video.size.y],"viewport":[size.x,size.y],"cover_alpha":tutorial.get_node("Cover").modulate.a,"alpha":tutorial.get_node("Cover/Dim").color.a}
	if shift_tutorial:
		state.clip_index=tutorial.clip_index
		state.running=tutorial.running
	JavaScriptBridge.eval("window.tyagaTutorial="+JSON.stringify(state))
