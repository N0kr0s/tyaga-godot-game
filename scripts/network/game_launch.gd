extends Node
# One identity per installation, one launch id/generation per process (or browser reload).
# The private installation key is separate from the shift journal and bearer session.
const PATH := "user://game_installation.json"
var device_key := ""
var launch_id := ""
var generation := ""
var storage_error := ""
var responses: Dictionary = {}
var payloads: Dictionary = {}
func uuid() -> String:
	var hex := Crypto.new().generate_random_bytes(16).hex_encode()
	return "%s-%s-4%s-a%s-%s" % [hex.substr(0,8),hex.substr(8,4),hex.substr(13,3),hex.substr(17,3),hex.substr(20,12)]
func initialize() -> bool:
	if not launch_id.is_empty():return storage_error.is_empty()
	storage_error=""
	var content := FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else ""
	if OS.has_feature("web"):
		var saved=JavaScriptBridge.eval("(function(){try{return localStorage.getItem('tyaga_installation');}catch(e){return null;}})()")
		if saved is String:content=saved
	var saved=JSON.parse_string(content) if not content.is_empty() else null
	var previous := 0
	if saved is Dictionary:
		device_key=str(saved.get("device_key",""))
		previous=int(saved.get("generation",0))
	if device_key.length()!=64 or not device_key.is_valid_hex_number(false):device_key=Crypto.new().generate_random_bytes(32).hex_encode();previous=0
	if previous<0 or previous>=99999999999999999:
		storage_error="Не удалось определить номер запуска игры.";return false
	generation=str(previous+1)
	content=JSON.stringify({"device_key":device_key,"generation":generation})
	var file=FileAccess.open(PATH,FileAccess.WRITE)
	var stored := false
	if file:
		file.store_string(content);file.flush();file.close();stored=true
	if OS.has_feature("web"):
		stored=bool(JavaScriptBridge.eval("(function(){try{localStorage.setItem('tyaga_installation',%s);return true;}catch(e){return false;}})()" % JSON.stringify(content)))
	if not stored:
		storage_error="Хранилище недоступно. Нельзя безопасно определить устройство для онлайн-смены."
		return false
	launch_id=uuid()
	return true
func payload(player_id: int, shift_id: String) -> Dictionary:
	if not payloads.has(player_id):
		payloads[player_id]={"generation":generation}
		if not shift_id.is_empty():payloads[player_id].recover_shift_id=shift_id
	return payloads[player_id]
