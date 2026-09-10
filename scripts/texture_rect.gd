extends TextureRect

var _avatar_http: HTTPRequest
var _using_proxy := false

func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture = null

	if PlayerData.photo_url.is_empty():
		print("URL фотографии пустой")
		return

	print("Загружаем аватар из player_profiles: ", PlayerData.photo_url)

	_avatar_http = HTTPRequest.new()
	add_child(_avatar_http)
	_avatar_http.timeout = 10.0

	_avatar_http.request_completed.connect(_on_image_loaded)

	var request_error: Error = _avatar_http.request(
		PlayerData.photo_url
	)

	if request_error != OK:
		print("Ошибка HTTP запроса: ", request_error)


func _on_image_loaded(
	result,
	response_code,
	headers,
	body
):
	print("=== AVATAR ===")
	print("Request result: ", result, " (", _request_result_name(result), ")")
	print("Response: ", response_code)
	print("Body size: ", body.size())

	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		if not _using_proxy and PlayerData.photo_url.begins_with("https://t.me/"):
			_using_proxy = true
			var proxy_url := (
				"https://auth.tyaga-game.ru/avatar" +
				PlayerData.photo_url.trim_prefix("https://t.me")
			)
			print("Прямой Telegram URL недоступен, пробуем прокси: ", proxy_url)
			var retry_error: Error = _avatar_http.request(proxy_url)
			if retry_error == OK:
				return

		print("Ошибка загрузки: ", response_code)
		return

	if body.is_empty():
		print("Сервер вернул пустой аватар")
		return

	print("First bytes: ", body.slice(0, min(body.size(), 32)))

	var image := Image.new()

	var error: Error = image.load_jpg_from_buffer(body)

	if error == OK:
		print("Аватар загружен как JPEG")
		texture = ImageTexture.create_from_image(image)
		return

	print("JPEG не загрузился, пробуем PNG")

	error = image.load_png_from_buffer(body)

	if error == OK:
		print("Аватар загружен как PNG")
		texture = ImageTexture.create_from_image(image)
		return

	print("PNG не загрузился, пробуем SVG")

	error = image.load_svg_from_buffer(body)

	if error == OK:
		print("Аватар загружен как SVG")
		texture = ImageTexture.create_from_image(image)
		return

	print("SVG не загрузился, пробуем WebP")
	error = image.load_webp_from_buffer(body)

	if error == OK:
		print("Аватар загружен как WebP")
		texture = ImageTexture.create_from_image(image)
		return

	print("Не удалось определить формат аватара")
	print("Godot error: ", error)


func _request_result_name(value: int) -> String:
	match value:
		0:
			return "success"
		3:
			return "dns_resolution_failed"
		5:
			return "tls_handshake_failed"
		13:
			return "request_timeout"
		_:
			return "godot_http_result_" + str(value)
