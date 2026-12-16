extends Button

func _ready() -> void:
	pressed.connect(_toggle)
	get_parent().visibility_changed.connect(_refresh)
	get_viewport().size_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	if not OS.has_feature("web"):
		hide()
		return
	visible = JavaScriptBridge.eval("window.tyagaDisplay && window.tyagaDisplay.available() ? 'yes' : 'no'", true) == "yes"
	text = "Оконный режим" if JavaScriptBridge.eval("document.fullscreenElement ? 'yes' : 'no'", true) == "yes" else "На весь экран"

func _toggle() -> void:
	JavaScriptBridge.eval("window.tyagaDisplay && window.tyagaDisplay.toggleFullscreen()")
