extends Control

func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	fit()

func fit() -> void:
	var safe := ResponsiveLayout.safe_rect(get_viewport()).grow(-12)
	var paper := $Receipt
	var factor := minf(1,minf(safe.size.x/620.0,safe.size.y/650.0))
	paper.set_anchors_preset(Control.PRESET_TOP_LEFT)
	paper.size=Vector2(620,650)
	paper.scale=Vector2.ONE*factor
	paper.position=safe.position+(safe.size-paper.size*factor)/2.0
