extends RefCounted

# Local completion of the full shift tutorial. Office introduction does not use this flag.

const DEFAULT_PATH := "user://tutorial_progress.cfg"
const DEFAULT_WEB_KEY := "tyaga.tutorial.shift.2-4.seen"
static var seen_in_session: Dictionary = {}

var storage_path := DEFAULT_PATH
var web_key := DEFAULT_WEB_KEY
var browser_storage := OS.has_feature("web")

func _init(path: String = DEFAULT_PATH, key: String = DEFAULT_WEB_KEY) -> void:
	storage_path = path
	web_key = key

func _session_key() -> String:
	return storage_path + "|" + web_key

func is_seen() -> bool:
	if seen_in_session.get(_session_key(), false):return true
	if browser_storage:
		var saved = JavaScriptBridge.eval("(function(){try{return localStorage.getItem(%s);}catch(e){return null;}})()" % JSON.stringify(web_key))
		if saved == "1":return true
	var config := ConfigFile.new()
	return config.load(storage_path) == OK and bool(config.get_value("shift", "tutorial_2_4_seen", false))

func mark_seen() -> bool:
	# Closing remains effective in this process even when persistence is unavailable.
	seen_in_session[_session_key()] = true
	var config := ConfigFile.new()
	config.load(storage_path)
	config.set_value("shift", "tutorial_2_4_seen", true)
	var saved := config.save(storage_path) == OK
	if browser_storage:
		# Commit before returning: a reload must not race the asynchronous userfs sync.
		saved = bool(JavaScriptBridge.eval("(function(){try{localStorage.setItem(%s,'1');return true;}catch(e){return false;}})()" % JSON.stringify(web_key))) or saved
	return saved
