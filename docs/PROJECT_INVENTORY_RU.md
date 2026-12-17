# TYAGA: инвентаризация исходников и ресурсов

Срез 17.12.2026. Приложение к [техническому описанию](PROJECT_DESCRIPTION_RU.md). Ниже автоматически извлечены имена из текущих исходников; это не описание покрытия каждого теста и не доказательство использования каждого ресурса. Параметры из исходников могут переопределяться ресурсами и родительскими сценами.

## Скрипты игрового клиента

### scripts/PlayerData.gd

```gdscript
extends Node
const SAVE_PATH := "user://player.json"
signal appearance_changed
func apply_server_profile(profile: Dictionary) -> void:
func player_appearance() -> CharacterAppearance:
func save_data() -> void:
func load_data() -> bool:
func reset_data() -> void:
```

### scripts/audio_manager.gd

```gdscript
extends Node
signal volumes_changed
@export_file("*.cfg") var settings_path := "user://audio_settings.cfg"
@export_dir var music_directory := "res://music"
@export var office_track: AudioStreamOggVorbis
@export_range(-40, 0) var music_gain_db := -12.0
func _ready() -> void:
func refresh_playlist() -> void:
func take_shop_track() -> String:
func play_office() -> void:
func play_shop() -> void:
func _next_song() -> void:
func stop_music() -> void:
func set_music_volume(value: float) -> void:
func set_effects_volume(value: float) -> void:
func _mix_changed() -> void:
func apply_mix() -> void:
func load_settings() -> void:
func save_settings() -> void:
func _exit_tree() -> void:
```

### scripts/auth.gd

```gdscript
extends Control
@export var auth_button: Button
func _ready() -> void:
func _on_auth_pressed() -> void:
func _open_main_scene() -> void:
```

### scripts/auth_auto.gd

```gdscript
extends Control
const RETRY_DELAY_SECONDS := 1.0
@export_file("*.tscn") var game_scene_path := "res://scenes/office/main.tscn"
@export_group("Клубника")
@export_range(0.08, 0.3) var strawberry_screen_fraction := 0.18
@export var strawberry_width_range := Vector2(56, 180)
@export_range(0.01, 0.08) var strawberry_edge_fraction := 0.035
func _ready() -> void:
func _create_player_auth() -> TyagaPlayerAuth:
func _open_game_scene() -> void:
func _layout_strawberry() -> void:
func _safe_edges(screen_size: Vector2) -> Vector2:
func _exit_tree() -> void:
func _open_training() -> void:
```

### scripts/auth_client.gd

```gdscript
class_name TyagaAuthClient
extends Node
const API_BASE_URL := "https://api.tyaga-game.ru"
const SESSION_KEY_PATH := "user://tyaga_session.key"
const SESSION_DATA_PATH := "user://tyaga_session.bin"
const AES_KEY_SIZE := 32
const AES_IV_SIZE := 16
const HMAC_SIZE := 32
const AES_BLOCK_SIZE := 16
func _request(
func _http_result_name(result: int) -> String:
func start_device_auth() -> Dictionary:
func get_device_status(challenge: String) -> Dictionary:
func exchange_device_auth(
func get_me(session_token: String) -> Dictionary:
func save_session_token(session_token: String) -> Dictionary:
func load_session_token() -> String:
func clear_session_token() -> void:
func _get_or_create_session_key(crypto: Crypto) -> PackedByteArray:
func _pad(data: PackedByteArray) -> PackedByteArray:
func _unpad(data: PackedByteArray) -> PackedByteArray:
```

### scripts/game_closed.gd

```gdscript
extends Control
func _ready() -> void:
```

### scripts/game_exit.gd

```gdscript
class_name GameExit
extends RefCounted
static func leave(tree: SceneTree) -> void:
```

### scripts/logout_button.gd

```gdscript
extends Button
func _ready() -> void:
func _on_logout_pressed() -> void:
```

### scripts/main.gd

```gdscript
extends Control
@export var name_label: Label
@export var score_label: Label
func _ready():
```

### scripts/network/game_api.gd

```gdscript
extends Node
@export var persist_cache := true
@export var base_url := "https://api.tyaga-game.ru"
func _ready() -> void:
func uuid() -> String:
func call_api(method: int, path: String, data: Dictionary = {}) -> Dictionary:
func refresh() -> Dictionary:
func begin() -> Dictionary:
func action(name: String) -> Dictionary:
func complete() -> Dictionary:
func cache() -> void:
```

### scripts/office/catalog.gd

```gdscript
class_name OfficeCatalog
extends RefCounted
func read(character_path := "res://data/office/characters.cfg", event_path := "res://data/office/events.cfg") -> bool:
func validate_lines(lines: Array, id: String) -> void:
static func matches(condition: Dictionary, state: Dictionary) -> bool:
func choose(npc: String, state: Dictionary) -> Dictionary:
func validate_condition(condition: Variant, id: String) -> void:
```

### scripts/office/composition.gd

```gdscript
extends Control
@export_enum("1 — Вход", "2 — Сотрудники", "3 — Выход на работу") var part: int = 0:
@export_range(0.0, 1.0, 0.01) var appearance_seconds := 0.28
@export_range(0.0, 2.0, 0.01) var slide_seconds := 0.6
@export_range(0.0, 1.0, 0.01) var disappearance_seconds := 0.22
@export_range(0.0, 5.0, 0.1) var camera_blur_strength := 4.2
@export_range(0.01, 0.4, 0.01) var blur_appearance_seconds := 0.1
signal part_changed(index: int)
signal layout_changed
func _ready() -> void:
func fit_to_parent() -> void:
func _set_panorama_x(value: float) -> void:
func _set_blur(amount: float) -> void:
func _departure_frame(progress: float, previous: Control) -> void:
func _slide_frame(progress: float, from_x: float, to_x: float) -> void:
func _show_part() -> void:
func _reveal() -> void:
func _hide_characters() -> void:
func apply_part() -> void:
```

### scripts/office/dialogue.gd

```gdscript
extends "res://scripts/ui/text_dialogue.gd"
signal advance_requested
func _skip_input(_event: InputEvent) -> void:
```

### scripts/office/interactions.gd

```gdscript
extends Node
func _ready() -> void:
func _input(event: InputEvent) -> void:
func blocked() -> bool:
func refresh() -> void:
func apply_response(result: Dictionary) -> void:
func update_markers() -> void:
func hit(point: Vector2) -> Sprite2D:
func interact(npc: Sprite2D) -> void:
func local_effects(event: Dictionary) -> void:
func send(operation: String, data: Dictionary) -> void:
func retry() -> void:
func start_lines(value: Array) -> void:
func show_line() -> void:
func advance() -> void:
func close() -> void:
func show_achievements(refresh_open := false) -> void:
func reset_achievements() -> void:
func reset_from_profile() -> void:
func announce_new_achievements(previous: Array) -> void:
```

### scripts/office/menu_input.gd

```gdscript
extends Node
func _input(event: InputEvent) -> void:
```

### scripts/office/npc.gd

```gdscript
extends Sprite2D
@export var character_id := ""
@export var player_scale_multiplier := 1.0
@export var body_rect := Rect2(0, 0, 1024, 1536)
@export var player_foot_uv := Vector2(0.494140625, 0.962890625)
@export var player_visible_fraction := 0.924479167
func _ready() -> void:
func set_interaction(marker: String) -> void:
func place_player(player: Sprite2D) -> void:
func contains_point(point: Vector2) -> bool:
@export_range(0.1, 0.6, 0.01) var click_seconds := 0.28
@export_range(0.0, 0.2, 0.01) var click_squash := 0.08
@export_range(0.0, 0.1, 0.005) var click_rebound := 0.025
func react_to_click() -> void:
func _process(delta: float) -> void:
```

### scripts/office/office.gd

```gdscript
extends Control
@export var swipe_distance := 90.0
func _input(event: InputEvent) -> void:
func _ready() -> void:
func _layout_changed() -> void:
func apply_player_appearance() -> void:
func move(direction: int) -> void:
func _update_navigation(index: int) -> void:
func work() -> void:
func _unhandled_input(event: InputEvent) -> void:
func set_menu(value: bool) -> void:
func _exit_tree() -> void:
```

### scripts/player_auth.gd

```gdscript
class_name TyagaPlayerAuth
extends Node
signal authorization_url_ready(url: String)
const POLL_INTERVAL_SECONDS := 1.0
const DEVICE_AUTH_TIMEOUT_SECONDS := 300.0
func _ready() -> void:
func restore_saved_session() -> Dictionary:
func authenticate_player() -> Dictionary:
func logout() -> void:
func _apply_player_result(player_result: Dictionary) -> void:
```

### scripts/profile.gd

```gdscript
extends Control
signal closed
const ENTRY = preload("res://scenes/profile_entry.tscn")
const MAIN = "Margin/Page/Tabs/Основное/Main"
const ACH = "Margin/Page/Tabs/Достижения"
const QUESTS = "Margin/Page/Tabs/Квесты/Content"
func _ready() -> void:
func fit() -> void:
func open(demo: bool, data: Dictionary = {}, reset: Callable = Callable()) -> void:
func close() -> void:
func _input(event: InputEvent) -> void:
func refresh() -> void:
func render() -> void:
func clear_rows(parent: Node) -> void:
func add_entry(parent: Node, title: String, description: String, done: bool, icon: String) -> void:
func skin_data(name: String) -> Dictionary:
func edit_name() -> void:
func save_name() -> void:
func skin_clicked(name: String) -> void:
func select_skin() -> void:
func reset_achievements() -> void:
```

### scripts/shift/audio.gd

```gdscript
extends Node
@export var bank: ShiftAudioBank
@export_range(-40, 0) var effects_db := -10.0
@export_range(-50, 0) var shop_db := -24.0
@export_range(-50, 0) var street_db := -29.0
func _ready() -> void:
func set_walking(value: bool) -> void:
func play_event(event: StringName) -> void:
func start_ambience() -> void:
func set_progress(progress: float) -> void:
func set_muted(value: bool) -> void:
func stop_all() -> void:
func _exit_tree() -> void:
```

### scripts/shift/audio_bank.gd

```gdscript
class_name ShiftAudioBank
extends Resource
@export_group("Покупатель")
@export var footsteps: AudioStream
@export var door: AudioStream
@export var swipe: AudioStream
@export_group("Касса")
@export var sale: AudioStream
@export var sale_beep: AudioStream
@export var fine: AudioStream
@export var closing: AudioStream
@export_group("Документы")
@export var paper_pickup: AudioStream
@export var paper_slide: AudioStream
@export var paper_return: AudioStream
@export var paper_open: AudioStream
@export var paper_close: AudioStream
@export var phone: AudioStream
@export_group("Зацикленные фоновые записи")
@export var shop_ambience: AudioStream
@export var street_ambience: AudioStream
```

### scripts/shift/calendar.gd

```gdscript
class_name ShiftCalendar
extends RefCounted
static func age_on(birth_year: int, birth_month: int, birth_day: int, date: Dictionary) -> int:
static func next_day(date: Dictionary) -> Dictionary:
static func numeric_date(date: Dictionary) -> String:
static func display_date(date: Dictionary) -> String:
```

### scripts/shift/character_actor.gd

```gdscript
extends Node2D
signal motion_finished(kind: StringName)
signal footstep
@export var appearance: CharacterAppearance:
@export_range(100, 1000) var body_height := 620.0:
@export var gesture_pivot_height := 330.0
@export var max_swipe_offset := Vector2(48, 22)
@export_range(0, 12) var max_tilt_degrees := 8.0
@export var walk_bob := 6.0
@export_group("Уход в тень")
@export var departure_shadow_color := Color(0.18, 0.16, 0.22, 1.0)
@export_range(0, 400) var shadow_start_distance := 180.0
@export_range(1, 400) var shadow_outside_distance := 120.0
@export_group("Движение")
@export var travel_lean := 0.0:
@export var travel_progress := 0.0:
@export var gait_phase := 0.0:
@export var idle_phase := 0.0:
func _ready() -> void:
func _apply_appearance() -> void:
func set_appearance(value: CharacterAppearance) -> void:
func start_idle() -> void:
func travel(from: Vector2, to: Vector2, seconds: float, kind: StringName, facing_left: bool) -> void:
func _apply_departure_shadow() -> void:
func preview_swipe(direction: Vector2, progress: float) -> void:
func reset_gesture(immediate: bool = false) -> void:
func stop_motion() -> void:
func set_patience(value: float, serving: bool) -> void:
func step() -> void:
func _motion_done(_animation: StringName) -> void:
```

### scripts/shift/character_appearance.gd

```gdscript
class_name CharacterAppearance
extends Resource
@export var display_name := "Покупатель"
@export var texture: Texture2D
@export var foot_uv := Vector2(0.49, 0.975)
@export var visible_height_fraction := 0.96
@export var photo: AtlasTexture
@export_group("Idle")
@export_range(0.0, 4.0) var idle_bob := 1.5
@export_range(0.0, 2.0) var idle_degrees := 0.35
@export_range(0.0, 0.02) var breath_amount := 0.005
@export_range(2.0, 6.0) var idle_period := 3.4
@export_group("Голос · заполняется после записи")
@export var voice: AudioStreamRandomizer
@export_range(0.5, 2.0) var voice_pitch := 1.0
@export_range(-40, 0) var voice_db := -12.0
```

### scripts/shift/clock.gd

```gdscript
class_name ShiftClock
extends RefCounted
signal minute_changed(datetime: Dictionary)
signal closing_started
func start(day: Dictionary, real_seconds: float, hour: int = 16, hours: float = 6.0) -> void:
func tick(delta: float) -> void:
func datetime() -> Dictionary:
func progress() -> float:
func _publish_minute() -> void:
```

### scripts/shift/customer_case.gd

```gdscript
class_name ShiftCustomer
extends Resource
@export var case_id: String
@export var first_name: String = "Алексей"
@export var last_name: String = "Орлов"
@export var patronymic: String = "Сергеевич"
@export var birth_year: int = 2005
@export_range(1, 12) var birth_month: int = 10
@export_range(1, 31) var birth_day: int = 28
@export var birthplace: String = "г. Тяговск"
@export var appearance: CharacterAppearance
@export var greeting: String = "Здравствуйте. Мне одну жидкость."
@export var document_reply: String = "Да, конечно. Вот паспорт."
@export var waiting_reply: String = "Я подожду."
@export var photo_reply: String = "Фотография не самая удачная."
@export var sale_reply: String = "Спасибо. Хорошей смены!"
@export var refusal_reply: String = "Понятно. До свидания."
@export var return_reply: String = "Всё посмотрели?"
@export var starts_closed: bool = false
@export var angry_reply := "Всё, хватит. Я в другое место пойду."
@export_range(0.1, 120, 0.1, "or_greater") var patience_seconds := 20.0
@export_range(0, 1) var refusal_shop_rate_cost := 0.03
@export_storage var refusal_rating_cost := -1.0
func refusal_cost() -> float:
func line(event: StringName) -> String:
```

### scripts/shift/customer_catalog.gd

```gdscript
class_name CustomerCatalog
extends RefCounted
const EVENTS := ["greeting", "document_reply", "waiting_reply", "photo_reply", "sale_reply", "refusal_reply", "return_reply", "angry_reply"]
const PASSPORT_KEYS := ["first_name", "last_name", "patronymic", "birthplace", "birth_date", "starts_closed", "refusal_rating_cost", "refusal_shop_rate_cost", "patience_seconds"]
const TYPE_KEYS := ["enabled", "appearance", "texture", "photo_region", "foot_uv", "visible_height_fraction"]
const CASE_KEYS := ["type", "enabled"]
func load_file(path: String) -> bool:
func load_config(config: ConfigFile, source: String = "каталог покупателей") -> bool:
func _validate_keys(config: ConfigFile, section: String, allowed: Array) -> void:
func _enabled(config: ConfigFile, section: String) -> bool:
func _string(config: ConfigFile, section: String, key: String, fallback: String = "") -> String:
func _read_identity(config: ConfigFile, section: String, customer: ShiftCustomer, required: bool = false) -> void:
func _read_appearance(config: ConfigFile, section: String) -> CharacterAppearance:
func _read_dialogue(config: ConfigFile, section: String) -> CustomerDialogue:
func _error(section: String, key: String, message: String) -> void:
```

### scripts/shift/customer_dialogue.gd

```gdscript
class_name CustomerDialogue
extends RefCounted
func _init() -> void:
func add(event: StringName, lines: PackedStringArray) -> void:
func pick(event: StringName, fallback: String = "") -> String:
```

### scripts/shift/desk_item.gd

```gdscript
extends Control
signal examined
signal return_requested
signal sound_requested(event: StringName)
@export var can_return_to_customer := false
@export var drag_bounds := Rect2(465, 62, 800, 598)
@export var return_zone := Rect2(0, 100, 435, 580)
@export var focus_position := Vector2(510, -390)
@export var focus_scale := Vector2.ONE * 1.35
func suspend_input() -> void:
func _ready() -> void:
func reset_pose() -> void:
func cancel_interaction() -> void:
func visual_rect() -> Rect2:
func contains_point(viewport_point: Vector2) -> bool:
func begin_drag(viewport_point: Vector2) -> void:
func drag_to(viewport_point: Vector2) -> void:
func end_drag(cancelled: bool = false, viewport_point := Vector2.ZERO) -> void:
func _tap(_local_point: Vector2) -> void:
func set_zoom(value: bool) -> void:
func _desk_point(viewport_point: Vector2) -> Vector2:
func _clamp_to_desk() -> void:
```

### scripts/shift/dialogue_view.gd

```gdscript
extends "res://scripts/ui/text_dialogue.gd"
```

### scripts/shift/environment_view.gd

```gdscript
extends Node2D
@export_range(0, 1) var preview_progress := 0.0:
@export var ambient_curve: Gradient
@export_range(0, 2) var lamp_energy := 0.55
@export_range(0, 2) var window_energy := 0.4
@export var second_light_enabled := true
@export_range(0, 1) var lights_start := 0.65
@export_range(0, 1) var lights_full := 0.95
func _ready() -> void:
func apply_progress(value: float) -> void:
```

### scripts/shift/feedback.gd

```gdscript
extends Node2D
@export var lift_pixels := 22.0
@export var lifetime := 1.15
@export var opacity := 0.55
@export var shake_amplitude := 0.2
@export var shake_frequency := 6.0
func _ready() -> void:
func notify(rate_delta: float, police: bool) -> void:
func _process(delta: float) -> void:
```

### scripts/shift/game_api.gd

```gdscript
extends "res://scripts/network/game_api.gd"
```

### scripts/shift/gesture_controller.gd

```gdscript
extends Node
signal preview(direction: Vector2, progress: float)
signal cancelled
signal committed(action: StringName)
@export_range(0.06, 0.3) var threshold_fraction := 0.14
@export var dead_zone := 14.0
@export var axis_ratio := 1.25
func set_context(value: Context) -> void:
func _input(event: InputEvent) -> void:
func _unhandled_input(event: InputEvent) -> void:
func _begin(source: String, id: int, point: Vector2) -> void:
func _matches(event: InputEvent) -> bool:
func _move(point: Vector2) -> void:
func _release(point: Vector2, was_cancelled: bool) -> void:
func cancel() -> void:
func _clear_capture() -> void:
```

### scripts/shift/impatience.gd

```gdscript
extends Node2D
@export_range(0, 20) var maximum_amplitude := 6.0
@export var frequency_range := Vector2(2.0, 12.0)
func _ready() -> void:
func set_patience(value: float, serving: bool) -> void:
func _refresh_processing() -> void:
func _process(delta: float) -> void:
```

### scripts/shift/inspection.gd

```gdscript
extends Control
signal document_returned
signal examined_photo
signal sound_requested(event: StringName)
func _ready() -> void:
func _sync_layers() -> void:
func prepare_customer(customer: ShiftCustomer, number: int) -> void:
func enter(datetime: Dictionary) -> void:
func speak(text: String) -> void:
func cancel_interactions() -> void:
func returning() -> void:
func item_at(point: Vector2) -> Control:
func handle_key(event: InputEventKey) -> void:
```

### scripts/shift/mood.gd

```gdscript
extends TextureRect
@export var emotions: Array[Texture2D] = []
func set_patience(value: float) -> void:
```

### scripts/shift/online_shift.gd

```gdscript
extends "res://scripts/shift/shift.gd"
@export var return_to_office := true
func _ready() -> void:
func _training(connection_failed := false) -> void:
func _begin_from_start() -> void:
func _save_shop_rate(value: float) -> void:
func _restart() -> void:
func _process(delta: float) -> void:
func _poll() -> void:
func _send(action: String) -> void:
func _apply_state() -> void:
func _finalize() -> void:
func _begin_arrival() -> void:
func _arrival_done() -> void:
func _departure_done() -> void:
func _finish_transfer() -> void:
func _finish_reaction() -> void:
func _on_document() -> void:
func _on_return() -> void:
func _on_decision(sell: bool) -> void:
func set_paused(value: bool) -> void:
func _show_progress() -> void:
func _abandon() -> void:
func _return_to_office() -> void:
func _update_phase(progress: float) -> void:
func _exit_game() -> void:
```

### scripts/shift/passport.gd

```gdscript
extends "res://scripts/shift/desk_item.gd"
signal opened_changed(is_open: bool)
signal open_requested
@export_range(0.2, 1.2) var opening_seconds := 0.55
@export var closed_rect := Rect2(65, 200, 352, 500)
@export var open_rect := Rect2(0, 0, 500, 710)
@export var is_open := false
func _ready() -> void:
func show_customer(customer: ShiftCustomer) -> void:
func present_closed() -> void:
func cancel_interaction() -> void:
func visual_rect() -> Rect2:
func toggle_open() -> void:
func _tap(local_point: Vector2) -> void:
func set_zoom(value: bool) -> void:
func _apply_endpoint() -> void:
func _fold_done(_animation: StringName) -> void:
func server_open() -> void:
```

### scripts/shift/pause_input.gd

```gdscript
extends Node
func _input(event: InputEvent) -> void:
```

### scripts/shift/phone.gd

```gdscript
extends "res://scripts/shift/desk_item.gd"
func set_datetime(datetime: Dictionary) -> void:
func _tap(_local_point: Vector2) -> void:
```

### scripts/shift/progress.gd

```gdscript
class_name ShiftProgress
extends RefCounted
func load_rate(path: String, initial: float = 0.8) -> float:
func save_rate(path: String, value: float) -> Error:
```

### scripts/shift/session.gd

```gdscript
class_name CounterShiftSession
extends RefCounted
signal shop_rate_changed(value: float)
const SERVICE_MODES := [Mode.COUNTER, Mode.TO_DESK, Mode.DESK, Mode.TO_COUNTER]
func _init() -> void:
func start(cases: Array[ShiftCustomer], day: Dictionary, shuffle_queue: bool = true, game_hour: int = 16, game_hours: float = 6.0) -> void:
func tick(delta: float) -> void:
func closing() -> bool:
func request_document() -> bool:
func return_document() -> bool:
func decide(sell: bool) -> Dictionary:
func abandon_current() -> bool:
func finish_anger() -> void:
func gap_multiplier(low: float = 3.0, high: float = 0.6) -> float:
func finish_reaction() -> void:
func finish_departure() -> void:
func begin_arrival() -> bool:
func finish_arrival() -> void:
func finish_transfer() -> void:
func _maybe_birthday_case() -> void:
```

### scripts/shift/shift.gd

```gdscript
extends Control
@export_group("Смена")
@export_range(15, 600) var shift_seconds := 180.0
@export_range(1, 10000) var sale_income := 150
@export_range(0, 50000) var minor_fine := 3000
@export_range(1, 99) var minimum_age := 18
@export var shuffle_customers := true
@export_range(0, 1) var birthday_case_chance := 0.12
@export_range(1, 20) var birthday_case_gap := 4
@export_range(0, 1) var fine_chance := 0.45
@export_group("Покупатели")
@export_file("*.cfg") var customer_catalog_path := "res://data/shift/customers.cfg"
@export var customers: Array[ShiftCustomer] = []
@export_group("Ритм")
@export_range(0.1, 2.0) var arrival_seconds := 1.2
@export_range(0.1, 2.0) var departure_seconds := 1.2
@export var gap_seconds := Vector2(0.3, 1.2)
@export var reaction_seconds := 1.15
@export var fine_seconds := 3.8
@export var transfer_seconds := 0.35
@export_range(0.1, 5) var angry_hold_seconds := 0.6
@export_range(1, 10) var low_popularity_gap_multiplier := 3.0
@export_range(0.1, 1) var high_popularity_gap_multiplier := 0.6
@export_group("Рейтинг магазина")
@export_range(0, 1) var initial_shop_rate := 0.8
@export_range(0, 1) var sale_rate_gain := 0.003
@export_range(0, 1) var violation_rate_cost := 0.08
@export_range(0, 1) var abandonment_rate_cost := 0.02
@export var progress_path := "user://shift_progress.cfg"
@export_group("Игровое время")
@export var start_year := 2026
@export_range(1, 12) var start_month := 10
@export_range(1, 31) var start_day := 28
@export_range(0, 23) var start_hour := 16
@export_range(0.1, 12) var game_hours := 6.0
@export_group("Тестирование")
@export var auto_start := false
@export var show_exact_timer := false
@export var pause_when_unfocused := true
func _ready() -> void:
func _load_customers() -> void:
func _begin_from_start() -> void:
func _start(day: Dictionary) -> void:
func _process(delta: float) -> void:
func _save_shop_rate(value: float) -> void:
func _update_customer_mood() -> void:
func _begin_abandonment() -> void:
func _angry_document_returned(serial: int) -> void:
func _angry_line_finished(dialogue: Control) -> void:
func _maybe_start_angry_hold() -> void:
func _finish_anger() -> void:
func _schedule_gap() -> void:
func _begin_arrival() -> void:
func _arrival_done() -> void:
func _cancel_swipe() -> void:
func _action(action: StringName) -> void:
func _swipe_preview(direction: Vector2, progress: float) -> void:
func _on_document() -> void:
func _on_return() -> void:
func _finish_transfer() -> void:
func _on_decision(sell: bool) -> void:
func _finish_reaction() -> void:
func _departure_done() -> void:
func _photo_examined() -> void:
func _minute_changed(datetime: Dictionary) -> void:
func _update_hud() -> void:
func _update_phase(progress: float) -> void:
func _show_results() -> void:
func _restart() -> void:
func set_paused(value: bool) -> void:
func _notification(what: int) -> void:
func _check_orientation() -> void:
func _fit_layout() -> void:
func _exit_tree() -> void:
func _exit_game() -> void:
```

### scripts/shift/shop.gd

```gdscript
extends Control
signal arrived
signal departed
signal footstep
signal walking_changed(walking: bool)
@export var seller: CharacterAppearance:
func _ready() -> void:
func _apply_player() -> void:
func _sync_overlay() -> void:
func arrive(customer: ShiftCustomer, seconds: float) -> void:
func fit_routes() -> void:
func leave(seconds: float) -> void:
func speak(text: String, appearance: CharacterAppearance) -> void:
func stop_presentation() -> void:
func restore_customer(customer: ShiftCustomer) -> void:
func _motion_finished(kind: StringName) -> void:
```

### scripts/shift/star_rating.gd

```gdscript
extends Control
func _ready() -> void:
func set_rating(rate: float) -> void:
```

### scripts/texture_rect.gd

```gdscript
extends TextureRect
func _ready() -> void:
func _on_image_loaded(
func _request_result_name(value: int) -> String:
```

### scripts/texture_rect2.gd

```gdscript
class_name AnimatedTextureRect
extends TextureRect
@export var sprite_frames: SpriteFrames
@export var animation: StringName = &"default"
@export var autoplay := true
func _ready():
func _process(delta):
func play(anim: StringName = animation):
func stop():
func _update_texture():
```

### scripts/ui/audio_settings.gd

```gdscript
extends VBoxContainer
func _ready() -> void:
func refresh() -> void:
```

### scripts/ui/fullscreen_button.gd

```gdscript
extends Button
func _ready() -> void:
func _refresh() -> void:
func _toggle() -> void:
```

### scripts/ui/responsive_layout.gd

```gdscript
class_name ResponsiveLayout
extends Node
signal changed
const DESIGN := Vector2(1280, 720)
@export var canvas_layers: Array[NodePath] = []
func _ready() -> void:
func fit() -> void:
static func safe_rect(viewport: Viewport) -> Rect2:
```

### scripts/ui/safe_area.gd

```gdscript
extends Node
@export var controls: Array[NodePath] = []
func _ready() -> void:
func fit() -> void:
```

### scripts/ui/shop_artwork.gd

```gdscript
extends Node
func _ready() -> void:
func fit() -> void:
```

### scripts/ui/text_dialogue.gd

```gdscript
extends Control
signal line_finished
@export_range(10, 80) var characters_per_second := 30.0
@export_range(1, 8) var voice_every_characters := 3
@export var comma_pause := 0.12
@export var sentence_pause := 0.24
@export var pitch_variation := 0.035
func _ready() -> void:
func say(text: String, appearance: CharacterAppearance = null) -> void:
func _process(delta: float) -> void:
func _voice() -> void:
func finish() -> void:
func stop() -> void:
func _skip_input(event: InputEvent) -> void:
```

## Деревья сцен

Указаны все объявленные в каждом TSCN узлы. Вложенный instance дополнительно наследует узлы исходной сцены, а не копирует их объявления сюда.

### scenes/audio_manager.tscn

```text
[node name="AudioManager" type="Node"]
[node name="Music" type="AudioStreamPlayer" parent="."]
[node name="SaveDelay" type="Timer" parent="."]
```

### scenes/audio_settings.tscn

```text
[node name="AudioSettings" type="VBoxContainer"]
[node name="MusicLabel" type="Label" parent="."]
[node name="Music" type="HSlider" parent="."]
[node name="EffectsLabel" type="Label" parent="."]
[node name="Effects" type="HSlider" parent="."]
```

### scenes/auth-2.tscn

```text
[node name="Control" type="Control" unique_id=2133372014 node_paths=PackedStringArray("auth_button")]
[node name="MarginContainer" type="MarginContainer" parent="." unique_id=622255528]
[node name="VBoxContainer" type="VBoxContainer" parent="MarginContainer" unique_id=1662815471]
[node name="MarginContainer" type="MarginContainer" parent="MarginContainer/VBoxContainer" unique_id=158307843]
[node name="Button" type="Button" parent="MarginContainer/VBoxContainer/MarginContainer" unique_id=1764810260]
```

### scenes/auth.tscn

```text
[node name="Control" type="Control" unique_id=1429235661]
[node name="TextureRect" type="TextureRect" parent="." unique_id=411021692]
[node name="Training" type="Button" parent="."]
[node name="OpenAuth" type="Button" parent="."]
```

### scenes/auth_land.tscn

```text
[node name="Control" type="Control" unique_id=1429235661]
[node name="MarginContainer" type="MarginContainer" parent="." unique_id=1866148741]
[node name="HBoxContainer" type="HBoxContainer" parent="MarginContainer" unique_id=1247201108]
[node name="Control" type="Control" parent="MarginContainer/HBoxContainer" unique_id=1170638782]
[node name="VBoxContainer" type="VBoxContainer" parent="MarginContainer/HBoxContainer" unique_id=1613578046]
[node name="Control2" type="Control" parent="MarginContainer/HBoxContainer/VBoxContainer" unique_id=1782302167]
[node name="Control" type="Control" parent="MarginContainer/HBoxContainer/VBoxContainer" unique_id=1356179851]
[node name="TextureRect" type="TextureRect" parent="MarginContainer/HBoxContainer/VBoxContainer" unique_id=411021692]
```

### scenes/game_closed.tscn

```text
[node name="Closed" type="Control"]
[node name="Center" type="VBoxContainer" parent="."]
[node name="Title" type="Label" parent="Center"]
[node name="Return" type="Button" parent="Center"]
```

### scenes/lower_menu.tscn

```text
[node name="lower_menu" type="HBoxContainer" unique_id=2114950393]
[node name="ProfileSlot" type="CenterContainer" parent="." unique_id=1075263493]
[node name="TextureButton" type="TextureButton" parent="ProfileSlot" unique_id=1613429963]
[node name="GameSlot" type="CenterContainer" parent="." unique_id=272941354]
[node name="TextureButton" type="TextureButton" parent="GameSlot" unique_id=1951662048]
[node name="ShopSlot" type="CenterContainer" parent="." unique_id=1181564913]
[node name="TextureButton" type="TextureButton" parent="ShopSlot" unique_id=1707203826]
[node name="MenuSlot" type="CenterContainer" parent="." unique_id=1447587097]
[node name="TextureButton" type="TextureButton" parent="MenuSlot" unique_id=590570883]
```

### scenes/main.tscn

```text
[node name="Control" type="Control" unique_id=712634907 node_paths=PackedStringArray("label1", "label2")]
[node name="MarginContainer" type="MarginContainer" parent="." unique_id=563218734]
[node name="VBoxContainer" type="VBoxContainer" parent="MarginContainer" unique_id=1548736547]
[node name="MarginContainer" type="MarginContainer" parent="MarginContainer/VBoxContainer" unique_id=1181642322]
[node name="TextureRect" type="TextureRect" parent="MarginContainer/VBoxContainer/MarginContainer" unique_id=897879025]
[node name="MarginContainer4" type="MarginContainer" parent="MarginContainer/VBoxContainer" unique_id=1534513159]
[node name="Button" type="Button" parent="MarginContainer/VBoxContainer/MarginContainer4" unique_id=306495939]
[node name="MarginContainer2" type="MarginContainer" parent="MarginContainer/VBoxContainer" unique_id=271735785]
[node name="Label" type="Label" parent="MarginContainer/VBoxContainer/MarginContainer2" unique_id=116809662]
[node name="MarginContainer3" type="MarginContainer" parent="MarginContainer/VBoxContainer" unique_id=1597171667]
[node name="Label" type="Label" parent="MarginContainer/VBoxContainer/MarginContainer3" unique_id=2137458509]
```

### scenes/office/dialogue_view.tscn

```text
[node name="Dialogue" type="Control"]
[node name="Paper" type="Polygon2D" parent="."]
[node name="Outline" type="Line2D" parent="."]
[node name="Text" type="Label" parent="."]
[node name="Bubble" type="Panel" parent="."]
[node name="Voice" type="AudioStreamPlayer" parent="."]
```

### scenes/office/event_marker.tscn

```text
[node name="Marker" type="Node2D"]
[node name="Icon" type="Node2D" parent="."]
[node name="Stem" type="Polygon2D" parent="Icon"]
[node name="Dot" type="Polygon2D" parent="Icon"]
[node name="Price" type="Label" parent="."]
```

### scenes/office/main.tscn

```text
[node name="Control" type="Control" unique_id=973401638]
[node name="Composition" type="Control" parent="." unique_id=1333313396]
[node name="TextureRect" type="TextureRect" parent="Composition" unique_id=1315945681]
[node name="Control" type="Control" parent="Composition" unique_id=2007233283]
[node name="ОхранникСТелефоном3" type="Sprite2D" parent="Composition/Control" unique_id=2026580839]
[node name="PlayerSpot" type="Marker2D" parent="Composition/Control/ОхранникСТелефоном3" unique_id=851177485]
[node name="Marker" parent="Composition/Control/ОхранникСТелефоном3" unique_id=1035464728 instance=ExtResource("event_marker")]
[node name="player" type="Sprite2D" parent="Composition/Control" unique_id=1501469736]
[node name="Control2" type="Control" parent="Composition" unique_id=536234208]
[node name="УставшийКлеркСКружкойКофе4" type="Sprite2D" parent="Composition/Control2" unique_id=652699802]
[node name="PlayerSpot" type="Marker2D" parent="Composition/Control2/УставшийКлеркСКружкойКофе4" unique_id=1261153431]
[node name="Marker" parent="Composition/Control2/УставшийКлеркСКружкойКофе4" unique_id=1899456101 instance=ExtResource("event_marker")]
[node name="АрхивариусСПапкой«дело»5" type="Sprite2D" parent="Composition/Control2" unique_id=1198330403]
[node name="PlayerSpot" type="Marker2D" parent="Composition/Control2/АрхивариусСПапкой«дело»5" unique_id=518173330]
[node name="Marker" parent="Composition/Control2/АрхивариусСПапкой«дело»5" unique_id=1550393620 instance=ExtResource("event_marker")]
[node name="КабанКабанычВКреслеБосса2" type="Sprite2D" parent="Composition/Control2" unique_id=681999696]
[node name="PlayerSpot" type="Marker2D" parent="Composition/Control2/КабанКабанычВКреслеБосса2" unique_id=228948578]
[node name="Marker" parent="Composition/Control2/КабанКабанычВКреслеБосса2" unique_id=1111755010 instance=ExtResource("event_marker")]
[node name="СамоувереннаяHrБоссССигаретой1" type="Sprite2D" parent="Composition/Control2" unique_id=1363186331]
[node name="PlayerSpot" type="Marker2D" parent="Composition/Control2/СамоувереннаяHrБоссССигаретой1" unique_id=64035290]
[node name="Marker" parent="Composition/Control2/СамоувереннаяHrБоссССигаретой1" unique_id=23711454 instance=ExtResource("event_marker")]
[node name="player" type="Sprite2D" parent="Composition/Control2" unique_id=473874569]
[node name="Control3" type="Control" parent="Composition" unique_id=395378888]
[node name="УспешныйМенеджерПроверяетЧасы6" type="Sprite2D" parent="Composition/Control3" unique_id=1057995674]
[node name="PlayerSpot" type="Marker2D" parent="Composition/Control3/УспешныйМенеджерПроверяетЧасы6" unique_id=275743612]
[node name="Marker" parent="Composition/Control3/УспешныйМенеджерПроверяетЧасы6" unique_id=290730397 instance=ExtResource("event_marker")]
[node name="player" type="Sprite2D" parent="Composition/Control3" unique_id=993463217]
[node name="TextureRect2" type="TextureRect" parent="Composition" unique_id=374647094]
[node name="CameraBlur" type="ColorRect" parent="Composition" unique_id=1588970863]
[node name="UI" parent="." unique_id=837360735 instance=ExtResource("office_ui")]
[node name="Interactions" type="Node" parent="." unique_id=1518692357]
[node name="API" type="Node" parent="Interactions" unique_id=489492700]
[node name="Request" type="HTTPRequest" parent="Interactions/API" unique_id=371285213]
[node name="NoticeTimer" type="Timer" parent="Interactions" unique_id=525875057]
[node name="MenuInput" type="Node" parent="." unique_id=992520739]
```

### scenes/office/ui.tscn

```text
[node name="UI" type="CanvasLayer"]
[node name="Left" type="TextureButton" parent="."]
[node name="Right" type="TextureButton" parent="."]
[node name="Work" type="TextureButton" parent="."]
[node name="Dialogue" parent="." unique_id=202656422 instance=ExtResource("dialogue_scene")]
[node name="Status" type="Label" parent="." unique_id=249461164]
[node name="Retry" type="Button" parent="." unique_id=472959874]
[node name="MoneyPaper" type="Panel" parent="."]
[node name="Icon" type="TextureRect" parent="MoneyPaper"]
[node name="Money" type="Label" parent="MoneyPaper"]
[node name="Menu" type="Control" parent="." unique_id=382592813]
[node name="Dim" type="ColorRect" parent="Menu" unique_id=615076550]
[node name="Buttons" type="VBoxContainer" parent="Menu" unique_id=1326751702]
[node name="Resume" type="Button" parent="Menu/Buttons"]
[node name="AudioSettings" parent="Menu/Buttons" instance=ExtResource("audio_settings")]
[node name="Fullscreen" type="Button" parent="Menu/Buttons"]
[node name="Exit" type="Button" parent="Menu/Buttons" unique_id=1380717197]
[node name="SafeArea" type="Node" parent="."]
[node name="MenuButton" type="TextureButton" parent="."]
[node name="Achievements" type="Panel" parent="." unique_id=1876304182]
[node name="List" type="RichTextLabel" parent="Achievements" unique_id=1450857049]
[node name="Reset" type="Button" parent="Achievements" unique_id=1707095748]
[node name="Close" type="Button" parent="Achievements" unique_id=743691637]
[node name="ConfirmReset" type="ConfirmationDialog" parent="." unique_id=1632010993]
[node name="AchievementNotice" type="Label" parent="." unique_id=2087671467]
[node name="Profile" parent="." instance=ExtResource("profile")]
```

### scenes/profile.tscn

```text
[node name="Profile" type="Control"]
[node name="Background" type="ColorRect" parent="."]
[node name="Margin" type="MarginContainer" parent="."]
[node name="Page" type="VBoxContainer" parent="Margin"]
[node name="Header" type="HBoxContainer" parent="Margin/Page"]
[node name="Title" type="Label" parent="Margin/Page/Header"]
[node name="Audio" type="Button" parent="Margin/Page/Header"]
[node name="Close" type="Button" parent="Margin/Page/Header"]
[node name="Tabs" type="TabContainer" parent="Margin/Page"]
[node name="Основное" type="ScrollContainer" parent="Margin/Page/Tabs"]
[node name="Main" type="GridContainer" parent="Margin/Page/Tabs/Основное"]
[node name="Identity" type="VBoxContainer" parent="Margin/Page/Tabs/Основное/Main"]
[node name="Avatar" type="TextureRect" parent="Margin/Page/Tabs/Основное/Main/Identity"]
[node name="Nickname" type="Button" parent="Margin/Page/Tabs/Основное/Main/Identity"]
[node name="Details" type="VBoxContainer" parent="Margin/Page/Tabs/Основное/Main"]
[node name="Stats" type="Label" parent="Margin/Page/Tabs/Основное/Main/Details"]
[node name="Rating" type="HBoxContainer" parent="Margin/Page/Tabs/Основное/Main/Details"]
[node name="Star0" type="TextureProgressBar" parent="Margin/Page/Tabs/Основное/Main/Details/Rating"]
[node name="Star1" type="TextureProgressBar" parent="Margin/Page/Tabs/Основное/Main/Details/Rating"]
[node name="Star2" type="TextureProgressBar" parent="Margin/Page/Tabs/Основное/Main/Details/Rating"]
[node name="Star3" type="TextureProgressBar" parent="Margin/Page/Tabs/Основное/Main/Details/Rating"]
[node name="Star4" type="TextureProgressBar" parent="Margin/Page/Tabs/Основное/Main/Details/Rating"]
[node name="SkinTitle" type="Label" parent="Margin/Page/Tabs/Основное/Main/Details"]
[node name="Skins" type="GridContainer" parent="Margin/Page/Tabs/Основное/Main/Details"]
[node name="Yanibox" type="VBoxContainer" parent="Margin/Page/Tabs/Основное/Main/Details/Skins"]
[node name="Portrait" type="TextureRect" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/Yanibox"]
[node name="Name" type="Label" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/Yanibox"]
[node name="Action" type="Button" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/Yanibox"]
[node name="Nokros" type="VBoxContainer" parent="Margin/Page/Tabs/Основное/Main/Details/Skins"]
[node name="Portrait" type="TextureRect" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/Nokros"]
[node name="Name" type="Label" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/Nokros"]
[node name="Action" type="Button" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/Nokros"]
[node name="GLaK" type="VBoxContainer" parent="Margin/Page/Tabs/Основное/Main/Details/Skins"]
[node name="Portrait" type="TextureRect" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/GLaK"]
[node name="Name" type="Label" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/GLaK"]
[node name="Action" type="Button" parent="Margin/Page/Tabs/Основное/Main/Details/Skins/GLaK"]
[node name="Достижения" type="VBoxContainer" parent="Margin/Page/Tabs"]
[node name="Summary" type="Label" parent="Margin/Page/Tabs/Достижения"]
[node name="Scroll" type="ScrollContainer" parent="Margin/Page/Tabs/Достижения"]
[node name="Rows" type="VBoxContainer" parent="Margin/Page/Tabs/Достижения/Scroll"]
[node name="Reset" type="Button" parent="Margin/Page/Tabs/Достижения"]
[node name="Квесты" type="ScrollContainer" parent="Margin/Page/Tabs"]
[node name="Content" type="VBoxContainer" parent="Margin/Page/Tabs/Квесты"]
[node name="Event" type="PanelContainer" parent="Margin/Page/Tabs/Квесты/Content"]
[node name="Art" type="TextureRect" parent="Margin/Page/Tabs/Квесты/Content/Event"]
[node name="Overlay" type="MarginContainer" parent="Margin/Page/Tabs/Квесты/Content/Event"]
[node name="Text" type="VBoxContainer" parent="Margin/Page/Tabs/Квесты/Content/Event/Overlay"]
[node name="Title" type="Label" parent="Margin/Page/Tabs/Квесты/Content/Event/Overlay/Text"]
[node name="Status" type="Label" parent="Margin/Page/Tabs/Квесты/Content/Event/Overlay/Text"]
[node name="Bar" type="ProgressBar" parent="Margin/Page/Tabs/Квесты/Content/Event/Overlay/Text"]
[node name="QuestTitle" type="Label" parent="Margin/Page/Tabs/Квесты/Content"]
[node name="Rows" type="VBoxContainer" parent="Margin/Page/Tabs/Квесты/Content"]
[node name="Status" type="Label" parent="Margin/Page"]
[node name="API" type="Node" parent="."]
[node name="Request" type="HTTPRequest" parent="API"]
[node name="RefreshTimer" type="Timer" parent="."]
[node name="EditName" type="ConfirmationDialog" parent="."]
[node name="Input" type="LineEdit" parent="EditName"]
[node name="ConfirmSkin" type="ConfirmationDialog" parent="."]
[node name="ConfirmReset" type="ConfirmationDialog" parent="."]
[node name="AudioPopup" type="PopupPanel" parent="."]
[node name="AudioSettings" parent="AudioPopup" instance=ExtResource("audio_settings")]
```

### scenes/profile_entry.tscn

```text
[node name="Entry" type="PanelContainer"]
[node name="Row" type="HBoxContainer" parent="."]
[node name="Icon" type="Label" parent="Row"]
[node name="Texts" type="VBoxContainer" parent="Row"]
[node name="Title" type="Label" parent="Row/Texts"]
[node name="Description" type="Label" parent="Row/Texts"]
[node name="State" type="Label" parent="Row"]
```

### scenes/shift/audio.tscn

```text
[node name="Audio" type="Node"]
[node name="Effects" type="Node" parent="."]
[node name="Footsteps" type="AudioStreamPlayer" parent="."]
[node name="Cash" type="AudioStreamPlayer" parent="."]
[node name="Beep" type="AudioStreamPlayer" parent="."]
[node name="Effect0" type="AudioStreamPlayer" parent="Effects"]
[node name="Effect1" type="AudioStreamPlayer" parent="Effects"]
[node name="Effect2" type="AudioStreamPlayer" parent="Effects"]
[node name="Effect3" type="AudioStreamPlayer" parent="Effects"]
[node name="Shop" type="AudioStreamPlayer" parent="."]
[node name="Street" type="AudioStreamPlayer" parent="."]
```

### scenes/shift/character_actor.tscn

```text
[node name="CharacterActor" type="Node2D"]
[node name="Shadow" type="Sprite2D" parent="."]
[node name="Gesture" type="Node2D" parent="."]
[node name="Walk" type="Node2D" parent="Gesture"]
[node name="Idle" type="Node2D" parent="Gesture/Walk"]
[node name="Impatience" type="Node2D" parent="Gesture/Walk/Idle"]
[node name="Sprite" type="Sprite2D" parent="Gesture/Walk/Idle/Impatience"]
[node name="Motion" type="AnimationPlayer" parent="."]
[node name="Idle" type="AnimationPlayer" parent="."]
```

### scenes/shift/dialogue_view.tscn

```text
[node name="Dialogue" type="Control"]
[node name="Paper" type="Polygon2D" parent="."]
[node name="Outline" type="Line2D" parent="."]
[node name="Text" type="Label" parent="."]
[node name="Bubble" type="Panel" parent="."]
[node name="Voice" type="AudioStreamPlayer" parent="."]
```

### scenes/shift/environment.tscn

```text
[node name="Environment" type="Node2D"]
[node name="Ambient" type="CanvasModulate" parent="."]
[node name="Lamp" type="PointLight2D" parent="."]
[node name="Window" type="PointLight2D" parent="."]
[node name="LampGlow" type="Sprite2D" parent="."]
```

### scenes/shift/inspection.tscn

```text
[node name="Inspection" type="Control" unique_id=337671362]
[node name="BackgroundLeft" type="TextureRect" parent="."]
[node name="BackgroundRight" type="TextureRect" parent="."]
[node name="Background" type="TextureRect" parent="." unique_id=1492661645]
[node name="WindowStreet" type="Polygon2D" parent="." unique_id=804627375]
[node name="Customer" parent="." unique_id=1547582708 instance=ExtResource("actor")]
[node name="Background2" type="TextureRect" parent="." unique_id=2052565084]
[node name="DeskLayer" type="CanvasLayer" parent="." unique_id=507642991]
[node name="Items" type="Control" parent="DeskLayer" unique_id=219588472]
[node name="Passport" parent="DeskLayer/Items" unique_id=1778594837 instance=ExtResource("passport")]
[node name="Open" parent="DeskLayer/Items/Passport" index="0"]
[node name="Closed" parent="DeskLayer/Items/Passport" index="1"]
[node name="Phone" parent="DeskLayer/Items" unique_id=1985923461 instance=ExtResource("phone")]
[node name="DialogueLayer" type="CanvasLayer" parent="." unique_id=2134652251]
[node name="Dialogue" parent="DialogueLayer" unique_id=1096063617 instance=ExtResource("dialogue")]
[node name="Paper" parent="DialogueLayer/Dialogue" index="0"]
[node name="Outline" parent="DialogueLayer/Dialogue" index="1"]
[node name="Return" type="Button" parent="DialogueLayer" unique_id=1892166164]
[node name="Hint" type="Label" parent="DialogueLayer" unique_id=1894058244]
[node name="Presentation" type="AnimationPlayer" parent="." unique_id=2085341020]
[node name="Layout" type="Node" parent="."]
```

Связи/доступные дочерние сцены:

```text
[editable path="DeskLayer/Items/Passport"]
[editable path="DeskLayer/Items/Phone"]
[editable path="DialogueLayer/Dialogue"]
```

### scenes/shift/passport.tscn

```text
[node name="Passport" type="Control" unique_id=286601053]
[node name="Open" type="Control" parent="." unique_id=1931780141]
[node name="LowerPage" type="TextureRect" parent="Open"]
[node name="UpperPage" type="Control" parent="Open"]
[node name="Paper" type="TextureRect" parent="Open/UpperPage"]
[node name="Fields" type="Control" parent="Open" unique_id=785715339]
[node name="Issuer" type="Label" parent="Open/UpperPage" unique_id=1481273735]
[node name="IssueDate" type="Label" parent="Open/UpperPage" unique_id=967230997]
[node name="Division" type="Label" parent="Open/UpperPage" unique_id=304851569]
[node name="Surname" type="Label" parent="Open/Fields" unique_id=1428590203]
[node name="FirstName" type="Label" parent="Open/Fields" unique_id=665678256]
[node name="Patronymic" type="Label" parent="Open/Fields" unique_id=671283494]
[node name="BirthDate" type="Label" parent="Open/Fields" unique_id=1976545837]
[node name="Birthplace" type="Label" parent="Open/Fields" unique_id=345134109]
[node name="Photo" type="TextureRect" parent="Open/Fields" unique_id=868355282]
[node name="Closed" type="Control" parent="." unique_id=1612242519]
[node name="Cover" type="TextureRect" parent="Closed" unique_id=360627570]
[node name="Fold" type="AnimationPlayer" parent="." unique_id=1646089704]
```

### scenes/shift/phone.tscn

```text
[node name="Phone" type="Control"]
[node name="Body" type="TextureRect" parent="."]
[node name="Screen" type="ColorRect" parent="."]
[node name="Date" type="Label" parent="Screen"]
[node name="Time" type="Label" parent="Screen"]
[node name="Year" type="Label" parent="Screen"]
[node name="Note" type="Label" parent="Screen"]
```

### scenes/shift/shift.tscn

```text
[node name="Shift" type="Control" unique_id=1047638855]
[node name="Shop" parent="." unique_id=1581940552 instance=ExtResource("shop")]
[node name="Background2" parent="Shop" index="3" unique_id=1314298705]
[node name="DialogueLayer" parent="Shop" index="8" unique_id=336394541]
[node name="Inspection" parent="." unique_id=1701228828 instance=ExtResource("inspection")]
[node name="UpperPage" parent="Inspection/DeskLayer/Items/Passport/Open" parent_id_path=PackedInt32Array(1701228828, 1778594837, 1931780141) index="1"]
[node name="Environment" parent="." unique_id=946872266 instance=ExtResource("environment")]
[node name="Audio" parent="." unique_id=1116447461 instance=ExtResource("audio")]
[node name="Gestures" type="Node" parent="." unique_id=76245501]
[node name="GapTimer" type="Timer" parent="." unique_id=177832417]
[node name="ReactionTimer" type="Timer" parent="." unique_id=1579177995]
[node name="TransferTimer" type="Timer" parent="." unique_id=1981982603]
[node name="AngryHoldTimer" type="Timer" parent="." unique_id=1904675243]
[node name="HintTimer" type="Timer" parent="." unique_id=1769092831]
[node name="PauseInput" type="Node" parent="." unique_id=1852453486]
[node name="UI" type="CanvasLayer" parent="." unique_id=568594906]
[node name="Shell" type="Control" parent="UI" unique_id=276825358]
[node name="Mood" type="TextureRect" parent="UI/Shell" unique_id=1379388371]
[node name="MoneyPaper" type="Panel" parent="UI/Shell" unique_id=101228324]
[node name="Money" type="Label" parent="UI/Shell" unique_id=1663295412]
[node name="PauseButton" type="TextureButton" parent="UI/Shell" unique_id=929028714]
[node name="Status" type="Label" parent="UI/Shell" unique_id=578493366]
[node name="Hint" type="Label" parent="UI/Shell" unique_id=1261879840]
[node name="SwipeHint" type="Label" parent="UI/Shell" unique_id=1914196925]
[node name="Notice" type="Panel" parent="UI/Shell" unique_id=953882782]
[node name="Title" type="Label" parent="UI/Shell/Notice" unique_id=1050356443]
[node name="Text" type="Label" parent="UI/Shell/Notice" unique_id=1662919788]
[node name="Start" type="Control" parent="UI/Shell" unique_id=207941857]
[node name="Dim" type="ColorRect" parent="UI/Shell/Start" unique_id=853252719]
[node name="Title" type="Label" parent="UI/Shell/Start" unique_id=2021232296]
[node name="Subtitle" type="Label" parent="UI/Shell/Start" unique_id=1283538691]
[node name="CatalogError" type="Label" parent="UI/Shell/Start" unique_id=894572452]
[node name="Pause" type="Control" parent="UI/Shell" unique_id=1556786958]
[node name="Dim" type="ColorRect" parent="UI/Shell/Pause" unique_id=611381624]
[node name="Title" type="Label" parent="UI/Shell/Pause" unique_id=466189648]
[node name="Resume" type="Button" parent="UI/Shell/Pause" unique_id=1592844277]
[node name="AudioSettings" parent="UI/Shell/Pause" unique_id=1140354510 instance=ExtResource("audio_settings")]
[node name="Help" type="Label" parent="UI/Shell/Pause" unique_id=552169931]
[node name="Office" type="Button" parent="UI/Shell/Pause" unique_id=2049059902]
[node name="Exit" type="Button" parent="UI/Shell/Pause" unique_id=234512496]
[node name="Fullscreen" type="Button" parent="UI/Shell/Pause" unique_id=1520132928]
[node name="Results" parent="UI/Shell" unique_id=1517042212 instance=ExtResource("report")]
[node name="RatingStars" parent="UI/Shell/Results/Receipt" index="9"]
[node name="Portrait" type="Control" parent="UI/Shell" unique_id=2086845729]
[node name="Dim" type="ColorRect" parent="UI/Shell/Portrait" unique_id=1872706651]
[node name="Message" type="Label" parent="UI/Shell/Portrait" unique_id=1204989654]
[node name="CashIcon" type="TextureRect" parent="UI/Shell" unique_id=335666920]
[node name="Progress" type="Panel" parent="UI/Shell" unique_id=689964144]
[node name="Title" type="Label" parent="UI/Shell/Progress" unique_id=35950693]
[node name="Tabs" type="TabContainer" parent="UI/Shell/Progress" unique_id=842068030]
[node name="Quests" type="RichTextLabel" parent="UI/Shell/Progress/Tabs" unique_id=2106982811]
[node name="Achievements" type="RichTextLabel" parent="UI/Shell/Progress/Tabs" unique_id=1840053958]
[node name="Global" type="Control" parent="UI/Shell/Progress/Tabs" unique_id=935788839]
[node name="Event" type="Label" parent="UI/Shell/Progress/Tabs/Global" unique_id=2029356498]
[node name="EventBar" type="ProgressBar" parent="UI/Shell/Progress/Tabs/Global" unique_id=110878547]
[node name="Close" type="Button" parent="UI/Shell/Progress" unique_id=292774965]
[node name="SafeArea" type="Node" parent="UI/Shell" unique_id=1612245673]
[node name="Offline" type="HBoxContainer" parent="UI/Shell" unique_id=1763360139]
[node name="Icon" type="TextureRect" parent="UI/Shell/Offline" unique_id=590794668]
[node name="Text" type="Label" parent="UI/Shell/Offline" unique_id=1501847015]
[node name="GameAPI" type="Node" parent="." unique_id=1156698014]
[node name="Request" type="HTTPRequest" parent="GameAPI" unique_id=937429243]
[node name="OnlinePoll" type="Timer" parent="." unique_id=656465544]
[node name="ProgressPoll" type="Timer" parent="." unique_id=1230894313]
```

Связи/доступные дочерние сцены:

```text
[editable path="Shop"]
[editable path="Shop/Seller"]
[editable path="Shop/Customer"]
[editable path="Shop/DialogueLayer/Dialogue"]
[editable path="Inspection"]
[editable path="Inspection/DeskLayer/Items/Passport"]
[editable path="Inspection/DeskLayer/Items/Phone"]
[editable path="Inspection/DialogueLayer/Dialogue"]
[editable path="UI/Shell/Results"]
```

### scenes/shift/shift_report.tscn

```text
[node name="Results" type="Control"]
[node name="Dim" type="ColorRect" parent="."]
[node name="Receipt" type="Panel" parent="."]
[node name="Brand" type="Label" parent="Receipt"]
[node name="Title" type="Label" parent="Receipt"]
[node name="Served" type="Label" parent="Receipt"]
[node name="Lost" type="Label" parent="Receipt"]
[node name="Rating" type="Label" parent="Receipt"]
[node name="Earnings" type="Label" parent="Receipt"]
[node name="Breakdown" type="Label" parent="Receipt"]
[node name="Reviews" type="Label" parent="Receipt"]
[node name="Restart" type="Button" parent="Receipt"]
[node name="RatingStars" type="Control" parent="Receipt"]
[node name="Star1" type="TextureProgressBar" parent="Receipt/RatingStars"]
[node name="Star2" type="TextureProgressBar" parent="Receipt/RatingStars"]
[node name="Star3" type="TextureProgressBar" parent="Receipt/RatingStars"]
[node name="Star4" type="TextureProgressBar" parent="Receipt/RatingStars"]
[node name="Star5" type="TextureProgressBar" parent="Receipt/RatingStars"]
```

### scenes/shift/shop.tscn

```text
[node name="Shop" type="Control" unique_id=1991491035]
[node name="Background" type="Sprite2D" parent="." unique_id=12411588]
[node name="Feedback" type="Node2D" parent="." unique_id=1724986726]
[node name="Reputation" type="Label" parent="Feedback" unique_id=945776028]
[node name="Police" type="Label" parent="Feedback" unique_id=1308020425]
[node name="Seller" parent="." unique_id=1650744460 instance=ExtResource("actor")]
[node name="Sprite" parent="Seller/Gesture/Walk/Idle/Impatience" index="0"]
[node name="Background2" type="Polygon2D" parent="." unique_id=1314298705]
[node name="Customer" parent="." unique_id=504882729 instance=ExtResource("actor")]
[node name="Sprite" parent="Customer/Gesture/Walk/Idle/Impatience" index="0"]
[node name="Entrance" type="Marker2D" parent="." unique_id=106751947]
[node name="Stop" type="Marker2D" parent="." unique_id=1601394785]
[node name="Exit" type="Marker2D" parent="." unique_id=2066006760]
[node name="DialogueLayer" type="CanvasLayer" parent="." unique_id=336394541]
[node name="Dialogue" parent="DialogueLayer" unique_id=1420193163 instance=ExtResource("dialogue")]
[node name="Layout" type="Node" parent="." unique_id=1792172380]
[node name="ArtworkLayout" type="Node" parent="." unique_id=1536705530]
```

Связи/доступные дочерние сцены:

```text
[editable path="Seller"]
[editable path="Customer"]
[editable path="DialogueLayer/Dialogue"]
```

## Ресурсы и шейдеры

### assets/office/shaders/camera_blur.gdshader

```text
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur_lod : hint_range(0.0, 5.0) = 0.0;
void fragment() {
	COLOR = vec4(textureLod(screen_texture, SCREEN_UV, blur_lod).rgb, 1.0);
}

```

### assets/office/shaders/interactable.gdshader

```text
shader_type canvas_item;
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
void fragment() {
 vec4 original = COLOR;
 COLOR = vec4(mix(original.rgb, vec3(1.0), highlight * 0.28), original.a);
}

```

### assets/shift/appearances/01.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3 uid="uid://6kuoudsixg3f"]

[ext_resource type="Script" uid="uid://dybr6x3g1wtxw" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" uid="uid://cm66ukaj0mduv" path="res://assets/shift/characters/01.png" id="texture"]

[sub_resource type="AtlasTexture" id="Photo"]
atlas = ExtResource("texture")
region = Rect2(254, 12, 270, 308)
filter_clip = true

[resource]
script = ExtResource("script")
display_name = "Алексей"
texture = ExtResource("texture")
photo = SubResource("Photo")
idle_period = 3.19
voice_pitch = 0.96

```

### assets/shift/appearances/02.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3 uid="uid://drlaqfr3ye01n"]

[ext_resource type="Script" uid="uid://dybr6x3g1wtxw" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" uid="uid://l8tmyh5nmjm1" path="res://assets/shift/characters/02.png" id="texture"]

[sub_resource type="AtlasTexture" id="Photo"]
atlas = ExtResource("texture")
region = Rect2(245, 30, 270, 315)
filter_clip = true

[resource]
script = ExtResource("script")
display_name = "Нина"
texture = ExtResource("texture")
photo = SubResource("Photo")
idle_period = 3.38

```

### assets/shift/appearances/03.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3 uid="uid://cvtr0dxywtgsn"]

[ext_resource type="Script" uid="uid://dybr6x3g1wtxw" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" uid="uid://mcalogulfg7b" path="res://assets/shift/characters/03.png" id="texture"]

[sub_resource type="AtlasTexture" id="Photo"]
atlas = ExtResource("texture")
region = Rect2(259, 8, 270, 320)
filter_clip = true

[resource]
script = ExtResource("script")
display_name = "Марина"
texture = ExtResource("texture")
photo = SubResource("Photo")
idle_period = 3.5700000000000003
voice_pitch = 1.04

```

### assets/shift/appearances/04.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3 uid="uid://dl3d6j0jpfxml"]

[ext_resource type="Script" uid="uid://dybr6x3g1wtxw" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" uid="uid://irhya8vgfmtx" path="res://assets/shift/characters/04.png" id="texture"]

[sub_resource type="AtlasTexture" id="Photo"]
atlas = ExtResource("texture")
region = Rect2(249, 6, 270, 310)
filter_clip = true

[resource]
script = ExtResource("script")
display_name = "Кира"
texture = ExtResource("texture")
photo = SubResource("Photo")
idle_period = 3.76
voice_pitch = 1.08

```

### assets/shift/appearances/05.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3 uid="uid://dfx2fbojsynlu"]

[ext_resource type="Script" uid="uid://dybr6x3g1wtxw" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" uid="uid://c1eu41j182y8h" path="res://assets/shift/characters/05.png" id="texture"]

[sub_resource type="AtlasTexture" id="Photo"]
atlas = ExtResource("texture")
region = Rect2(247, 12, 285, 320)
filter_clip = true

[resource]
script = ExtResource("script")
display_name = "Игорь"
texture = ExtResource("texture")
photo = SubResource("Photo")
idle_period = 3.95
voice_pitch = 1.12

```

### assets/shift/appearances/06.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3 uid="uid://ude0ladidkvk"]

[ext_resource type="Script" uid="uid://dybr6x3g1wtxw" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" uid="uid://c3m0yvnq4kcix" path="res://assets/shift/characters/06.png" id="texture"]

[sub_resource type="AtlasTexture" id="Photo"]
atlas = ExtResource("texture")
region = Rect2(276, 10, 270, 315)
filter_clip = true

[resource]
script = ExtResource("script")
display_name = "Максим"
texture = ExtResource("texture")
photo = SubResource("Photo")
idle_period = 4.140000000000001
voice_pitch = 1.16

```

### assets/shift/appearances/glack.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3]
[ext_resource type="Script" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" path="res://assets/shift/characters/players/glack.png" id="texture"]
[resource]
script = ExtResource("script")
display_name = "glack"
texture = ExtResource("texture")
foot_uv = Vector2(0.49, 0.99)
visible_height_fraction = 0.98
idle_period = 4.1

```

### assets/shift/appearances/nokros.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3]
[ext_resource type="Script" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" path="res://assets/shift/characters/players/nokros.png" id="texture"]
[resource]
script = ExtResource("script")
display_name = "nokros"
texture = ExtResource("texture")
foot_uv = Vector2(0.5, 0.99)
visible_height_fraction = 0.98
idle_period = 4.1

```

### assets/shift/appearances/yanibox.tres

```text
[gd_resource type="Resource" script_class="CharacterAppearance" format=3 uid="uid://dchl1eldx5jrs"]

[ext_resource type="Script" uid="uid://dybr6x3g1wtxw" path="res://scripts/shift/character_appearance.gd" id="script"]
[ext_resource type="Texture2D" uid="uid://cjccmutcp83c0" path="res://assets/shift/characters/players/yanibox.png" id="texture"]

[resource]
script = ExtResource("script")
display_name = "yanibox"
texture = ExtResource("texture")
foot_uv = Vector2(0.49414063, 0.9628906)
visible_height_fraction = 0.924479167
idle_period = 4.1

```

### assets/shift/audio/bank.tres

```text
[gd_resource type="Resource" script_class="ShiftAudioBank" format=3]
[ext_resource type="Script" path="res://scripts/shift/audio_bank.gd" id="script"]
[ext_resource type="AudioStream" path="res://sounds/cash-register-purchase.mp3" id="cash"]
[ext_resource type="AudioStream" path="res://sounds/perfect_beep.ogg" id="beep"]
[ext_resource type="AudioStream" path="res://sounds/bamboo-swing.wav" id="refusal"]
[ext_resource type="AudioStream" path="res://sounds/pasport_open.ogg" id="passport"]
[ext_resource type="AudioStream" path="res://sounds/fast_steps.ogg" id="steps"]
[resource]
script = ExtResource("script")
sale = ExtResource("cash")
sale_beep = ExtResource("beep")
swipe = ExtResource("refusal")
paper_open = ExtResource("passport")
footsteps = ExtResource("steps")

```

### assets/shift/audio/buses.tres

```text
[gd_resource type="AudioBusLayout" format=3]
[resource]
bus/0/name = &"Master"
bus/0/volume_db = 0.0
bus/1/name = &"Effects"
bus/1/send = &"Master"
bus/2/name = &"Music"
bus/2/send = &"Master"
bus/3/name = &"ShiftVoice"
bus/3/send = &"Effects"
bus/4/name = &"ShiftSFX"
bus/4/send = &"Effects"
bus/5/name = &"ShiftAmbience"
bus/5/send = &"Effects"

```

### assets/shift/characters/paper_key.gdshader

```text
shader_type canvas_item;

// These six source illustrations have a pale paper backdrop.
// Editable material; original PNG files stay intact.
uniform float paper_threshold : hint_range(0.7, 1.0) = 0.86;
uniform float feather : hint_range(0.001, 0.12) = 0.012;
uniform bool remove_paper = true;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	if (remove_paper) {
		float pale = min(pixel.r, min(pixel.g, pixel.b));
		pixel.a *= 1.0 - smoothstep(paper_threshold - feather, paper_threshold + feather, pale);
	}
	COLOR = pixel * tint;
}

```

### assets/shift/ui/theme.tres

```text
[gd_resource type="Theme" format=3 uid="uid://cenh6o8svxm3u"]

[ext_resource type="FontFile" uid="uid://c2kwx461rds3d" path="res://assets/shift/ui/LiberationSans-Bold.ttf" id="bold"]
[ext_resource type="FontFile" uid="uid://dimfwljxcxn63" path="res://assets/shift/ui/LiberationSans-Regular.ttf" id="regular"]

[sub_resource type="StyleBoxFlat" id="Focus"]
bg_color = Color(0, 0, 0, 0)
border_width_left = 2
border_width_top = 2
border_width_right = 2
border_width_bottom = 2
border_color = Color(0.55, 0.68, 0.82, 1)

[sub_resource type="StyleBoxFlat" id="Hover"]
bg_color = Color(0.36, 0.48, 0.62, 1)
border_width_bottom = 1
border_color = Color(0.24, 0.35, 0.47, 1)
corner_radius_top_left = 3
corner_radius_top_right = 3
corner_radius_bottom_right = 3
corner_radius_bottom_left = 3

[sub_resource type="StyleBoxFlat" id="Button"]
content_margin_left = 18.0
content_margin_top = 12.0
content_margin_right = 18.0
content_margin_bottom = 12.0
bg_color = Color(0.3, 0.42, 0.55, 1)
border_width_bottom = 1
border_color = Color(0.24, 0.35, 0.47, 1)
corner_radius_top_left = 3
corner_radius_top_right = 3
corner_radius_bottom_right = 3
corner_radius_bottom_left = 3

[sub_resource type="StyleBoxFlat" id="TabIdle"]
content_margin_left = 16.0
content_margin_top = 10.0
content_margin_right = 16.0
content_margin_bottom = 10.0
bg_color = Color(0.88, 0.91, 0.94, 1)
corner_radius_top_left = 4
corner_radius_top_right = 4

[sub_resource type="StyleBoxFlat" id="ProgressFill"]
bg_color = Color(0.3, 0.42, 0.55, 1)
corner_radius_top_left = 3
corner_radius_top_right = 3
corner_radius_bottom_right = 3
corner_radius_bottom_left = 3

[sub_resource type="StyleBoxFlat" id="TabPanel"]
content_margin_left = 16.0
content_margin_top = 16.0
content_margin_right = 16.0
content_margin_bottom = 16.0
bg_color = Color(0.985, 0.975, 0.94, 1)

[sub_resource type="StyleBoxFlat" id="TabSelected"]
content_margin_left = 16.0
content_margin_top = 10.0
content_margin_right = 16.0
content_margin_bottom = 10.0
bg_color = Color(0.985, 0.975, 0.94, 1)
corner_radius_top_left = 4
corner_radius_top_right = 4

[resource]
default_font = ExtResource("regular")
default_font_size = 24
Button/colors/font_color = Color(1, 1, 1, 1)
Button/fonts/font = ExtResource("bold")
Button/styles/focus = SubResource("Focus")
Button/styles/hover = SubResource("Hover")
Button/styles/normal = SubResource("Button")
Button/styles/pressed = SubResource("Hover")
ProgressBar/styles/background = SubResource("TabIdle")
ProgressBar/styles/fill = SubResource("ProgressFill")
TabContainer/colors/font_selected_color = Color(0.2, 0.3, 0.4, 1)
TabContainer/colors/font_unselected_color = Color(0.3, 0.4, 0.5, 1)
TabContainer/styles/panel = SubResource("TabPanel")
TabContainer/styles/tab_hovered = SubResource("TabIdle")
TabContainer/styles/tab_selected = SubResource("TabSelected")
TabContainer/styles/tab_unselected = SubResource("TabIdle")

```

## Каталог исходных графических и аудиофайлов

Включены assets, images, music, sounds, fonts и web/assets. Импорты и производный .godot исключены. Размер — исходный файл, не расход RAM/VRAM.

### assets

```text
assets/office/assets/backgrounds/1.png — 6161029 B
assets/office/assets/backgrounds/2.png — 338294 B
assets/office/assets/backgrounds/Без названия273_20261214220740.png — 338294 B
assets/office/assets/backgrounds/Корпоративный лабиринт_ Тяга к порядку.png — 1817033 B
assets/office/assets/backgrounds/Корпоративный лабиринт_layer_1.png — 206763 B
assets/office/assets/characters/Архивариус с папкой «Дело»-5.png — 1571225 B
assets/office/assets/characters/Кабан Кабаныч в кресле босса-2.png — 1728985 B
assets/office/assets/characters/Охранник с телефоном-3.png — 1738552 B
assets/office/assets/characters/Самоуверенная HR-босс с сигаретой-1.png — 1736446 B
assets/office/assets/characters/Успешный менеджер проверяет часы-6.png — 1125915 B
assets/office/assets/characters/Уставший клерк с кружкой кофе-4.png — 770798 B
assets/office/profile/new_year_banner.png — 1646228 B
assets/office/ui/arrow_left.svg — 357 B
assets/office/ui/arrow_right.svg — 398 B
assets/office/ui/briefcase.svg — 636 B
assets/office/ui/menu.svg — 261 B
assets/office/Квесты_ праздничное событие и задания.png — 1493879 B
assets/office/Меню достижений_ первые успехи.png — 1654963 B
assets/office/Профиль Yanibox_ скины и статистика.png — 1697225 B
assets/shift/backgrounds/desk_sides_v1.png — 384044 B
assets/shift/backgrounds/shop_revised.png — 1697935 B
assets/shift/characters/01.png — 412743 B
assets/shift/characters/02.png — 669865 B
assets/shift/characters/03.png — 687352 B
assets/shift/characters/04.png — 561945 B
assets/shift/characters/05.png — 673490 B
assets/shift/characters/06.png — 535395 B
assets/shift/characters/players/glack.png — 733419 B
assets/shift/characters/players/nokros.png — 607156 B
assets/shift/characters/players/yanibox.png — 1117452 B
assets/shift/characters/tyaga_desk_gray(1).png — 811198 B
assets/shift/characters/tyaga_desk_gray.png — 779551 B
assets/shift/characters/tyaga_shop_gray(1).png — 326103 B
assets/shift/characters/tyaga_shop_gray.png — 1545306 B
assets/shift/documents/oblozhka.png — 1864301 B
assets/shift/documents/oblozhki/anime_pink.png — 1668190 B
assets/shift/documents/oblozhki/berserk.png — 1535619 B
assets/shift/documents/oblozhki/black.png — 2514506 B
assets/shift/documents/oblozhki/cat.png — 2681955 B
assets/shift/documents/oblozhki/cosmic.png — 2543657 B
assets/shift/documents/oblozhki/cute.png — 2729446 B
assets/shift/documents/oblozhki/forest.png — 2958963 B
assets/shift/documents/oblozhki/japan.png — 2329588 B
assets/shift/documents/oblozhki/mclovin.png — 2353318 B
assets/shift/documents/oblozhki/pink.png — 2800454 B
assets/shift/documents/oblozhki/sad_miku.png — 1702039 B
assets/shift/documents/oblozhki/ww2.png — 2776786 B
assets/shift/documents/pasport.png — 2097251 B
assets/shift/documents/smartphone.png — 1084958 B
assets/shift/ui/FONT_LICENSE.txt — 4414 B
assets/shift/ui/LiberationSans-Bold.ttf — 414568 B
assets/shift/ui/LiberationSans-Regular.ttf — 410820 B
assets/shift/ui/mood_sheet.svg — 2898 B
assets/shift/ui/rating_stars.svg — 642 B
```

### images

```text
images/glak/glak_profile.png — 896445 B
images/nokros/nokros_profile.png — 1158952 B
images/yanibox/yanibox_profile.png — 1177500 B
```

### music

```text
music/californication.ogg — 5516310 B
music/encore.ogg — 4297366 B
music/getaway.ogg — 4410706 B
music/jewels.ogg — 7842161 B
music/otherside.ogg — 4283155 B
```

### sounds

```text
sounds/bamboo-swing.wav — 209166 B
sounds/cash-register-purchase.mp3 — 48946 B
sounds/fast_steps.ogg — 69186 B
sounds/pasport_open.ogg — 9190 B
sounds/perfect_beep.ogg — 7708 B
```

### fonts

```text
fonts/DejaVuSans.ttf — 757076 B
```

### web/assets

```text
web/assets/auth-landscape-v1.png — 2289020 B
web/assets/loader-landscape-v1.png — 1432243 B
```

## Данные и конфигурация клиента

### data/office/characters.cfg

Секции: `[guard]`, `[coffee_clerk]`, `[archivist]`, `[boss]`, `[hr]`, `[manager]`, `[player]`.

### data/office/events.cfg

Секции: `[coffee_offer]`, `[coffee_buy]`, `[guard_intro]`, `[archivist_intro]`, `[boss_intro]`, `[hr_intro]`, `[manager_intro]`.

### data/shift/customers.cfg

Секции: `[type:alex]`, `[type:kira]`, `[type:nina]`, `[type:marina]`, `[type:igor]`, `[type:maxim]`, `[case:case_01]`, `[case:case_02]`, `[case:case_03]`, `[case:case_04]`, `[case:case_05]`, `[case:case_06]`, `[case:case_07]`, `[case:case_08]`, `[case:case_09]`, `[case:case_10]`, `[case:case_11]`, `[case:case_12]`.

## Серверные маршруты и функции

Пути извлечены из регистрации в исходниках. Глобальный onRequest может запрещать мутации, даже если ниже есть их обработчик. Регистрация серверного static дополняет этот список файловыми URL.

### server/src/db.js

```javascript
module.exports = pool;
```

### server/src/middleware/auth.js

```javascript
module.exports = {
```

### server/src/routes/account-merge.js

```text
POST /auth/accounts/merge/start
POST /auth/accounts/merge/confirm
```

```javascript
function generateMergeCode() {
async function accountMergeRoutes(fastify) {
module.exports = accountMergeRoutes;
```

### server/src/routes/achievements.js

```text
GET /achievements
GET /achievements/:id
GET /players/:id/achievements
POST /players/:id/achievements/:achievementId
POST /skins/:skinId/requirements/:achievementId
```

```javascript
async function achievementRoutes(fastify) {
module.exports = achievementRoutes;
```

### server/src/routes/auth.js

```text
POST /auth/telegram/app
GET /auth/me
POST /auth/logout
POST /auth/test/:playerId
```

```javascript
function getPublicAvatarUrl(avatarUrl) {
async function authRoutes(fastify) {
module.exports = authRoutes;
```

### server/src/routes/device-auth.js

```text
POST /auth/device/start
POST /auth/device/complete
POST /auth/device/status
POST /auth/device/exchange
```

```javascript
function generateCode() {
function isValidCode(code) {
function getRequestCode(value) {
async function deviceAuthRoutes(fastify) {
module.exports = deviceAuthRoutes;
```

### server/src/routes/office.js

```text
GET /me/office
POST /me/office/
```

```javascript
module.exports=async function(f) {
```

### server/src/routes/players.js

```text
GET /me
GET /me/skins
```

```javascript
async function playerRoutes(fastify) {
module.exports = playerRoutes;
```

### server/src/routes/profile.js

```text
GET /me/profile
POST /me/profile/nickname
POST /me/profile/skin
POST /players/:playerId/skins/:skinId/purchase
```

```javascript
module.exports = async function(f) {
```

### server/src/routes/sessions.js

```text
POST /me/sessions
POST /me/sessions/:sessionId/end
GET /me/sessions/active
```

```javascript
async function sessionRoutes(fastify) {
module.exports = sessionRoutes;
```

### server/src/routes/shop.js

```text
GET /me/progression
POST /me/shifts
GET /me/shifts/active
POST /me/shifts/:id/actions
POST /me/shifts/:id/abandon
POST /me/shifts/:id/complete
```

```javascript
module.exports = async function (f) {
```

### server/src/routes/skins.js

```text
GET /skins
GET /skins/:id
GET /skins/:id/requirements
GET /players/:playerId/skins/:skinId
```

```javascript
async function skinsRoutes(fastify) {
module.exports = skinsRoutes;
```

### server/src/routes/twitch-auth.js

```text
GET /twitch/start
POST /auth/identities/twitch/start
GET /twitch/callback
```

```javascript
function isValidCode(value) {
function htmlPage(title, message, success = false) {
function sendResult(reply, title, message, success = false, status = 200) {
function challengeIsValid(row) {
async function createLoginAttempt(challenge) {
async function createOAuthAttempt({ mode, challengeHash, playerId }) {
async function twitchAuthRoutes(fastify) {
async function completeLogin(reply, attempt, twitchUser, fastify) {
async function completeLink(reply, attempt, twitchUser, fastify) {
module.exports = twitchAuthRoutes;
```

### server/src/server.js

```text
GET /health
GET /avatar/*
GET /
GET /telegram/app
GET /telegram/app/
GET /auth
GET /telegram
```

```javascript
const start = async () => {
```

### server/src/services/achievements.js

```javascript
async function checkAndGrantAchievements(client, playerId) {
module.exports = {
```

### server/src/services/auth.js

```javascript
function generateToken() {
function hashToken(token) {
async function createAuthSession(playerId) {
async function createAuthSessionWithClient(
async function authenticateToken(token) {
async function revokeAuthSession(token) {
function getBearerToken(request) {
async function requireAuth(request, reply) {
module.exports = {
```

### server/src/services/office-engine.js

```javascript
function matches(condition, state) {
function choose(catalog,npc,state) {
function failure(event,state) {
module.exports={matches,choose,failure};
```

### server/src/services/office-validation.js

```javascript
function validate(catalog) {
module.exports=validate;
```

### server/src/services/shop-engine.js

```javascript
const fail = (code) => {
const clamp = (n) => Math.max(0, Math.min(1, Math.round(n * 1e6) / 1e6));
function start(rate, now, day_offset = 0, catalog_snapshot = null) {
function advance(s, now) {
function customer(s, catalog) {
function act(s, action, catalog, now) {
function publicState(s) {
module.exports = { start, advance, act, publicState, fail };
```

### server/src/services/shop-rewards.js

```javascript
async function grantPoints(c, playerId, source, amount, type = "other") {
async function completeQuest(c, playerId, code) {
module.exports = { grantPoints, completeQuest };
```

### server/src/services/telegram.js

```javascript
function getBotToken() {
function createSecretKey(botToken) {
function buildDataCheckString(params) {
function verifySignature(params) {
function verifyAuthDate(params) {
function parseTelegramUser(params) {
function validateInitData(initData) {
module.exports = {
```

### server/src/services/twitch.js

```javascript
function getConfig() {
function generateState() {
function hashState(state) {
function createAuthorizeUrl(state) {
async function exchangeCode(code) {
async function validateToken(accessToken) {
async function getUser(accessToken) {
async function authenticateCode(code) {
module.exports = {
```

## Миграции БД

- migrations/001_achievements.sql
- migrations/002_achievement_conditions.sql
- migrations/003_auth.sql
- migrations/004_one_active_session.sql
- migrations/005_game_auth.sql
- migrations/006_game_auth_compatibility.sql
- migrations/007_twitch_auth_and_account_merge.sql
- migrations/008_shift_progression.sql
- migrations/009_office_events.sql
- migrations/010_coffee_achievement.sql
- migrations/011_profile_skin.sql
- migrations/012_automatic_achievements.sql

## Тесты, их сценарии и инструменты

### tests/audio/test_audio.gd

```text
func _initialize() -> void:
func check(value: bool, message: String) -> void:
func run() -> void:
```

### tests/auth/auth_harness.gd

```text
func _create_player_auth() -> TyagaPlayerAuth:
```

### tests/auth/fake_player_auth.gd

```text
func _ready() -> void:
func restore_saved_session() -> Dictionary:
func authenticate_player() -> Dictionary:
```

### tests/auth/test_auth_flow.gd

```text
func _initialize() -> void:
func check(condition: bool, message: String) -> void:
func make_auth(restored: bool, hold: bool, calls: Dictionary) -> Control:
func wait_game() -> void:
func clear_scene() -> void:
func _run() -> void:
```

### tests/office/test_catalog.gd

```text
func _initialize():
```

### tests/office/test_click_motion.gd

```text
func _initialize():call_deferred("run")
func run():
```

### tests/office/test_cycle.gd

```text
func _initialize():call_deferred("run")
func run():
```

### tests/office/test_interactions.gd

```text
func _initialize() -> void:call_deferred("run")
func run() -> void:
```

### tests/office/test_layout.gd

```text
func _initialize() -> void:
func run() -> void:
```

### tests/office/test_menu.gd

```text
func _initialize():call_deferred("run")
func click(button: Control, touch := false):
func run():
```

### tests/office/test_online.gd

```text
func _initialize():call_deferred("run")
func run():
```

### tests/office/test_player_visual.gd

```text
func _initialize():call_deferred("run")
func run():
```

### tests/office/test_pointer.gd

```text
func _initialize():call_deferred("run")
func mouse(pressed: bool, point: Vector2):
func touch(pressed: bool, point: Vector2):
func run():
```

### tests/office/test_profile.gd

```text
func _initialize() -> void:
func run() -> void:
```

### tests/office/test_swipes.gd

```text
func _initialize():call_deferred("run")
func pointer(down: bool, point: Vector2, touch: bool):
func run():
```

### tests/shift/fake_game_api.gd

```text
func call_api(_method: int, path: String, _data: Dictionary = {}) -> Dictionary:
func complete() -> Dictionary:
```

### tests/shift/fake_startup_api.gd

```text
func call_api(_method: int, path: String, _data: Dictionary = {}) -> Dictionary:
func begin() -> Dictionary:
```

### tests/shift/test_customer_catalog.gd

```text
func _initialize() -> void:
func check(condition: bool, message: String) -> void:
func example_config() -> ConfigFile:
func _run() -> void:
```

### tests/shift/test_online_api.gd

```text
func _initialize():call_deferred("run")
func wait_idle():
func run():
```

### tests/shift/test_online_recovery.gd

```text
func _initialize():call_deferred("run")
func run():
```

### tests/shift/test_online_soak.gd

```text
func _initialize():call_deferred("run")
func run():
```

### tests/shift/test_passport_return.gd

```text
func _initialize():call_deferred("run")
func run():
```

### tests/shift/test_patience.gd

```text
func _initialize() -> void:
func check(condition: bool, message: String) -> void:
func arrive(model: CounterShiftSession) -> void:
func next_customer(model: CounterShiftSession) -> void:
func make_game() -> Control:
func arrive_game() -> void:
func transfer() -> void:
func expire() -> void:
func _run() -> void:
```

### tests/shift/test_reputation.gd

```text
func check(ok: bool, message: String):
func buyer(minor: bool, inspected: bool) -> CounterShiftSession:
func _initialize(): call_deferred("run")
func run():
```

### tests/shift/test_responsive.gd

```text
func _initialize() -> void:
func check(value: bool, message: String) -> void:
func run() -> void:
```

### tests/shift/test_shift.gd

```text
func _initialize() -> void:
func check(condition: bool, message: String) -> void:
func _run() -> void:
func _arrive() -> void:
func _transfer() -> void:
func _depart() -> void:
func key(code: int) -> void:
func mouse_button(pressed: bool, position: Vector2) -> void:
func mouse_move(position: Vector2) -> void:
func touch(id: int, pressed: bool, position: Vector2) -> void:
func drag_touch(id: int, position: Vector2) -> void:
func capture(name: String) -> void:
```

### tests/shift/test_startup.gd

```text
func _initialize():call_deferred("run")
func make_game(unavailable: bool):
func run():
```

### tests/shift/test_swipe_feedback.gd

```text
func _initialize() -> void:
func run() -> void:
```

### tests/web/check_audio.cjs

```text
async function level(page){
  page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Failed loading resource/.test(m.text()))errors.push(m.text());});
```

### tests/web/check_landscape.cjs

```text
Проверки выполняются в теле файла; см. исходник.
```

### tests/web/check_responsive.cjs

```text
async function assertOffice(page){
  page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Assertion failed/.test(m.text()))errors.push(m.text());});
```

### tools/export_office_catalog.gd

```text
func _initialize() -> void:
```

### tools/export_shop_catalog.gd

```text
func _initialize():
```

### server/test/office-integration.test.js

```text
Проверки выполняются в теле файла; см. исходник.
```

### server/test/profile-integration.test.js

```text
Проверки выполняются в теле файла; см. исходник.
```

### server/test/shop-engine.test.js

```text
function action(a, dt = 0) {
```

### server/test/shop-integration.test.js

```text
Проверки выполняются в теле файла; см. исходник.
```

### server/test/twitch.test.js

```text
test('Twitch state is cryptographically random and hashable', () => {
test('Twitch authorize URL uses code flow without unnecessary scopes', () => {
```

### server/ops/serve-shop-stage.js

```text
Проверки выполняются в теле файла; см. исходник.
```


