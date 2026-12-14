extends Control
## Scene controller only. Layout, controls and every panel live in vape_shop.tscn.
## The only instantiated UI is the editable vape_shop_product_card.tscn prefab.

const Data = preload("res://scripts/vape_shop/shop_data.gd")
const Session = preload("res://scripts/vape_shop/shop_session.gd")
const ProductCard = preload("res://scenes/vape_shop_product_card.tscn")
const INK := Color("243441")
const MUTED := Color("76828a")
const PAPER := Color("f3f0e9")
const BLUE := Color("397da7")
const GREEN := Color("4e8562")
const RED := Color("ad5961")
const ASSETS := "res://assets/vape_shop/"
const SAVE_PATH := "user://vape_shop_records.cfg"

@export var records_path: String = SAVE_PATH
@export_enum("yan", "nokros", "glak") var chosen_hero := "yan"
@export var stress_mode := false
@export_group("Character assets")
@export var yan_texture: Texture2D = preload("res://assets/vape_shop/yan.png")
@export var nokros_texture: Texture2D = preload("res://assets/vape_shop/nokros.png")
@export var glak_texture: Texture2D = preload("res://assets/vape_shop/glak.png")
@export_group("Feedback styles")
@export var feedback_success_style: StyleBox = preload("res://assets/vape_shop/styles/feedback_success.tres")
@export var feedback_error_style: StyleBox = preload("res://assets/vape_shop/styles/feedback_error.tres")

@onready var shop: Control = %ShopStage
@onready var seller: TextureRect = %Seller
@onready var customer: TextureRect = %Customer
@onready var counter: Polygon2D = $Layout/Content/ShopStage/CounterForeground
@onready var request_label: Label = %RequestText
@onready var customer_name: Label = %CustomerName
@onready var age_status: Label = %AgeStatus
@onready var clock_label: Label = %Clock
@onready var score_label: Label = %Score
@onready var combo_label: Label = %Combo
@onready var patience_bar: ProgressBar = %Patience
@onready var patience_label: Label = %PatienceText
@onready var catalog_panel: PanelContainer = %Catalog
@onready var product_scroll: ScrollContainer = %Products
@onready var grid: GridContainer = %ProductsGrid
@onready var count_label: Label = %ProductCount
@onready var selected_label: Label = %SelectedText
@onready var selected_icon: TextureRect = %SelectedIcon
@onready var clear_button: Button = %ClearPurchase
@onready var sell_button: Button = %ConfirmSale
@onready var refuse_button: Button = %RefuseButton
@onready var document_button: Button = %PassportButton
@onready var ability_button: Button = %AbilityButton
@onready var hero_name: Label = %HeroName
@onready var feedback_panel: PanelContainer = %Feedback
@onready var feedback_label: Label = %FeedbackText
@onready var workspace: PanelContainer = %Workspace
@onready var overlay: Control = %ShiftOverlay
@onready var ability_description: Label = %AbilityDescription
@onready var sound_player: AudioStreamPlayer = %SoundPlayer

var session := Session.new()
var sound_enabled := true
var category := "Жидкости"
var query := ""
var filter_a := ""
var filter_b := ""
var last_customer := -2
var elapsed := 0.0
var feedback_left := 0.0
var records := ConfigFile.new()
var hero_textures: Dictionary = {}
var cards: Dictionary = {}
var category_buttons: Dictionary = {}
var category_normal_style: StyleBox
var category_selected_style: StyleBox
var hero_normal_style: StyleBox
var hero_selected_style: StyleBox
var seller_rest_top := 0.0
var seller_rest_bottom := 0.0
var customer_rest_left := 0.0
var customer_rest_right := 0.0


func _ready() -> void:
	hero_textures = {"yan": yan_texture, "nokros": nokros_texture, "glak": glak_texture}
	category_buttons = {"Жидкости": %LiquidsTab, "Устройства": %DevicesTab, "Расходники": %SuppliesTab}
	category_normal_style = %DevicesTab.get_theme_stylebox("normal")
	category_selected_style = %LiquidsTab.get_theme_stylebox("normal")
	hero_normal_style = %NokrosChoice.get_theme_stylebox("normal")
	hero_selected_style = %YanChoice.get_theme_stylebox("normal")
	seller_rest_top = seller.offset_top
	seller_rest_bottom = seller.offset_bottom
	customer_rest_left = customer.offset_left
	customer_rest_right = customer.offset_right
	records.load(records_path)
	sound_enabled = records.get_value("settings", "sound", true)
	connect_controls()
	session.changed.connect(sync_session)
	session.clock_changed.connect(sync_clock)
	session.feedback.connect(show_feedback)
	session.finished.connect(show_report)
	build_filters()
	populate_catalog()
	show_setup()


func connect_controls() -> void:
	%PauseButton.pressed.connect(show_pause)
	%StartShift.pressed.connect(start_shift)
	%ResumeButton.pressed.connect(resume_shift)
	%RetryButton.pressed.connect(start_shift)
	%ChooseHeroFromPause.pressed.connect(show_setup)
	%ChooseHeroFromReport.pressed.connect(show_setup)
	%ClearPurchase.pressed.connect(func(): session.choose({}))
	%ConfirmSale.pressed.connect(sell)
	%RefuseButton.pressed.connect(show_refusal)
	%PassportButton.pressed.connect(show_document)
	%RulesButton.pressed.connect(show_rules)
	%AbilityButton.pressed.connect(use_ability)
	%CloseWorkspace.pressed.connect(func(): workspace.hide())
	%Search.text_changed.connect(func(value: String): query = value; populate_catalog())
	%FilterA.item_selected.connect(func(index: int): filter_a = "" if index == 0 else %FilterA.get_item_text(index); populate_catalog())
	%FilterB.item_selected.connect(func(index: int): filter_b = "" if index == 0 else %FilterB.get_item_text(index); populate_catalog())
	%StressToggle.toggled.connect(func(value: bool): stress_mode = value)
	%SoundToggle.toggled.connect(set_sound)
	for cat in category_buttons:
		category_buttons[cat].pressed.connect(change_category.bind(cat))
	for pair in [[%YanChoice, "yan"], [%NokrosChoice, "nokros"], [%GlakChoice, "glak"]]:
		var id: String = pair[1]
		pair[0].pressed.connect(func(): chosen_hero = id; select_hero_cards(); play_sound("select"))
	for pair in [[%RefuseAge, "age"], [%RefuseNoDocument, "document"], [%RefuseRule, "rule"], [%RefuseStock, "stock"]]:
		var reason: String = pair[1]
		pair[0].pressed.connect(func(): workspace.hide(); session.refuse(reason))


func _process(delta: float) -> void:
	session.tick(delta)
	if session.paused:
		return
	elapsed += delta
	# Animate offsets around their authored values; never rebuild the layout.
	var motion := sin(elapsed * 1.7) * 2.0
	seller.offset_top = seller_rest_top + motion
	seller.offset_bottom = seller_rest_bottom + motion
	if feedback_left > 0:
		feedback_left -= delta
		feedback_panel.visible = feedback_left > 0
	if session.running:
		sync_ability()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if overlay.visible and session.paused:
			resume_shift()
		elif workspace.visible:
			workspace.hide()
		elif session.running:
			show_pause()
		get_viewport().set_input_as_handled()


func change_category(value: String) -> void:
	category = value
	filter_a = ""
	filter_b = ""
	build_filters()
	populate_catalog()
	play_sound("select")


func build_filters() -> void:
	var options_a: Array = ["Вкус: любой"] + Data.FLAVORS if category != "Расходники" else ["Совместимость: любая", "ECHO", "NOVA", "MINI"]
	var options_b: Array = ["Крепость: любая", "0%", "2%", "3%"]
	if category == "Устройства":
		options_b = ["Формат: любой", "Одноразка", "POD-система"]
	elif category == "Расходники":
		options_b = ["Тип: любой", "Картридж"]
	for pair in [[%FilterA, options_a], [%FilterB, options_b]]:
		var dropdown: OptionButton = pair[0]
		dropdown.clear()
		for option in pair[1]:
			dropdown.add_item(option)
		dropdown.select(0)


func populate_catalog() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	cards.clear()
	var count := 0
	var total := 0
	for product in session.products:
		if product.category != category:
			continue
		total += 1
		if not query.is_empty() and not (product.name + " " + product.detail).to_lower().contains(query.to_lower()):
			continue
		var key_a := "compat" if category == "Расходники" else "flavor"
		var key_b := "strength" if category == "Жидкости" else "format"
		if not filter_a.is_empty() and product.get(key_a, "") != filter_a:
			continue
		if not filter_b.is_empty() and product.get(key_b, "") != filter_b:
			continue
		count += 1
		var card: Button = ProductCard.instantiate()
		grid.add_child(card)
		card.configure(product, session.selected.get("id", "") == product.id)
		card.pressed.connect(func(): session.choose(product); play_sound("select"))
		cards[product.id] = card
	%NoProducts.visible = count == 0
	product_scroll.visible = count > 0
	count_label.text = "%d из %d · прокручивайте каталог" % [count, total]
	for cat in category_buttons:
		var tab: Button = category_buttons[cat]
		tab.add_theme_stylebox_override("normal", category_selected_style if cat == category else category_normal_style)
		tab.add_theme_color_override("font_color", Color.WHITE if cat == category else INK)


func sync_cards() -> void:
	for id in cards:
		cards[id].chosen = session.selected.get("id", "") == id


func sync_session() -> void:
	if last_customer != session.index:
		last_customer = session.index
		workspace.hide()
		request_label.text = session.current.get("request", "")
		customer_name.text = "ПОКУПАТЕЛЬ · " + str(session.current.get("customer", "")).to_upper()
		customer.modulate = [Color.WHITE, Color("d4dfe5"), Color("e6dfd0"), Color("d3ded2")][session.index % 4]
		customer.offset_left = customer_rest_left - 28
		customer.offset_right = customer_rest_right - 28
		var entry := create_tween().set_parallel()
		entry.tween_property(customer, "offset_left", customer_rest_left, 0.2)
		entry.tween_property(customer, "offset_right", customer_rest_right, 0.2)
	var verified: bool = session.current.get("verified", false)
	age_status.text = "✓ Возраст подтверждён" if verified else ("Документ просмотрен" if session.document_checked else "? Запросите документ · 18+")
	age_status.add_theme_color_override("font_color", GREEN if verified else BLUE)
	var selected: Dictionary = session.selected
	selected_icon.visible = not selected.is_empty()
	clear_button.disabled = selected.is_empty() or not session.can_act()
	if selected.is_empty():
		selected_label.text = "ПОКУПКА ПУСТА\nВыберите товар в каталоге"
		sell_button.text = "Продать"
	else:
		selected_icon.texture = load(ASSETS + "icons/" + selected.icon + ".svg")
		selected_label.text = "%s · %s\n%s" % [selected.name, selected.strength if not selected.strength.is_empty() else selected.compat, selected.detail]
		sell_button.text = "Продать · %d ₽" % selected.price
	sell_button.disabled = not session.can_act() or selected.is_empty()
	refuse_button.disabled = not session.can_act()
	document_button.disabled = not session.can_act()
	document_button.text = "Паспорт ✓" if session.document_checked else "Паспорт · проверить"
	sync_cards()
	sync_clock()
	sync_ability()


func sync_clock() -> void:
	var seconds := ceili(session.time_left)
	clock_label.text = "%02d:%02d" % [seconds / 60, seconds % 60]
	clock_label.add_theme_color_override("font_color", Color("e9aaa0") if seconds <= 15 else PAPER)
	score_label.text = "%d очков" % session.score
	combo_label.text = "Серия ×%d" % session.combo
	patience_bar.value = 100.0 * session.patience / session.patience_limit
	patience_label.text = "Терпение · %d с" % ceili(session.patience)
	patience_bar.modulate = Color("efb2a5") if session.patience < 6 else Color.WHITE


func sync_ability() -> void:
	ability_button.disabled = not session.can_act()
	match session.hero:
		"yan":
			ability_button.text = "Уточнить замену · −2 с" if not session.clarified else "Замены уточнены ✓"
			ability_button.disabled = ability_button.disabled or session.clarified
		"nokros":
			ability_button.text = "Разгон · %d с" % ceili(session.rush_left) if session.rush_left > 0 else "Разгон · нужна серия ×3"
			if session.combo >= 3 and session.rush_left <= 0:
				ability_button.text = "Включить разгон · 10 с"
			ability_button.disabled = ability_button.disabled or session.combo < 3 or session.rush_left > 0
		"glak":
			ability_button.text = "Фото готово · +%d / −75" % (100 + 20 * session.combo) if session.photo_armed else "Фото · %d кадра · +%d / −75" % [session.photos_left, 100 + 20 * session.combo]
			ability_button.add_theme_font_size_override("font_size", 15)
			ability_button.disabled = ability_button.disabled or session.photos_left <= 0 or session.photo_armed or session.selected.is_empty()


func sell() -> void:
	workspace.hide()
	session.sell()


func use_ability() -> void:
	session.ability()
	if session.clarified and not session.current.get("yan_alternative", {}).is_empty():
		request_label.text = session.current.request + "\nУточнение: клубничная одноразка 2% тоже подойдёт."
	play_sound("select")


func play_sound(sound: String) -> void:
	if sound_enabled:
		sound_player.stream = load(ASSETS + sound + ".wav")
		sound_player.play()


func set_sound(value: bool) -> void:
	sound_enabled = value
	records.set_value("settings", "sound", value)
	records.save(records_path)


func show_feedback(message: String, success: bool) -> void:
	feedback_label.text = message
	feedback_panel.add_theme_stylebox_override("panel", feedback_success_style if success else feedback_error_style)
	feedback_panel.show()
	feedback_left = 3.6
	play_sound("success" if success else "error")
	var reaction := create_tween()
	reaction.tween_property(seller, "modulate", Color("dcead7") if success else Color("e8c6bf"), 0.1)
	reaction.tween_property(seller, "modulate", Color.WHITE, 0.35)


func show_workspace(mode: String, title: String) -> void:
	%DocumentPanel.visible = mode == "document"
	%RulesPanel.visible = mode == "rules"
	%RefusalPanel.visible = mode == "refusal"
	%WorkspaceTitle.text = title
	workspace.show()


func show_document() -> void:
	if not session.can_act():
		return
	session.inspect_document()
	show_workspace("document", "ПАСПОРТ")
	%DocumentBirth.visible = session.current.document
	if not session.current.document:
		%DocumentName.text = "Документа нет"
		%DocumentHint.text = "«Документ дома. Честно, мне уже есть 18».\nВозраст подтвердить нельзя."
	else:
		%DocumentName.text = session.current.customer
		var parts: PackedStringArray = session.current.birth.split("-")
		%DocumentBirth.text = "Дата рождения: %s.%s.%s" % [parts[2], parts[1], parts[0]]
		%DocumentHint.text = "Сверьте даты. Продажа разрешена с 18 лет по правилам игры."


func show_rules() -> void:
	show_workspace("rules", "ПРАВИЛА СМЕНЫ")


func show_refusal() -> void:
	if session.can_act():
		show_workspace("refusal", "ПРИЧИНА ОТКАЗА")


func show_overlay(mode: String) -> void:
	%SetupPanel.visible = mode == "setup"
	%PausePanel.visible = mode == "pause"
	%ReportPanel.visible = mode == "report"
	overlay.show()


func show_setup() -> void:
	session.running = false
	session.paused = false
	feedback_left = 0.0
	feedback_panel.hide()
	workspace.hide()
	%StressToggle.set_pressed_no_signal(stress_mode)
	select_hero_cards()
	show_overlay("setup")
	%StartShift.grab_focus()


func select_hero_cards() -> void:
	for pair in [[%YanChoice, "yan"], [%NokrosChoice, "nokros"], [%GlakChoice, "glak"]]:
		pair[0].add_theme_stylebox_override("normal", hero_selected_style if pair[1] == chosen_hero else hero_normal_style)
	for hero in Data.HEROES:
		if hero.id == chosen_hero:
			ability_description.text = hero.description


func start_shift() -> void:
	overlay.hide()
	feedback_left = 0.0
	feedback_panel.hide()
	ability_button.add_theme_font_size_override("font_size", 18)
	last_customer = -2
	seller.texture = hero_textures[chosen_hero]
	for hero in Data.HEROES:
		if hero.id == chosen_hero:
			hero_name.text = hero.name.to_upper()
			ability_button.tooltip_text = hero.description
	session.start(chosen_hero, stress_mode)
	populate_catalog()
	play_sound("select")


func show_pause() -> void:
	if not session.running:
		return
	session.paused = true
	%SoundToggle.set_pressed_no_signal(sound_enabled)
	show_overlay("pause")
	%ResumeButton.grab_focus()


func resume_shift() -> void:
	session.paused = false
	overlay.hide()


func show_report() -> void:
	workspace.hide()
	feedback_panel.hide()
	feedback_left = 0.0
	var report: Dictionary = session.report()
	var key := session.hero + "_" + Data.RULE_ID + ("_stress" if stress_mode else "_base")
	var previous_best: int = records.get_value("records", key, 0)
	var best := maxi(previous_best, session.score)
	records.set_value("records", key, best)
	%SaveStatus.visible = records.save(records_path) != OK
	%ReportTitle.text = "Хорошая работа." if report.accuracy >= 70 else "Опыт — тоже результат."
	%ReportScore.text = "%d очков" % session.score
	%ReportRecord.text = "Личный рекорд героя: %d%s" % [best, " · новый!" if session.score > previous_best else ""]
	%ReportServed.text = "Обслужено: %d" % report.served
	%ReportSales.text = "Продажи: %d" % report.sales
	%ReportRefusals.text = "Отказы: %d" % report.refusals
	%ReportAccuracy.text = "Точность: %d%%" % report.accuracy
	%ReportCombo.text = "Лучшая серия: ×%d" % report.best_combo
	%ReportErrors.text = "Ошибки: %d" % report.errors
	%ErrorScroll.visible = not session.mistakes.is_empty()
	var seen: Dictionary = {}
	for reason in session.mistakes:
		seen[reason] = int(seen.get(reason, 0)) + 1
	var reasons: PackedStringArray = []
	for reason in seen:
		reasons.append("%d × %s" % [seen[reason], reason])
	%ErrorReasons.text = "\n".join(reasons)
	show_overlay("report")
	%RetryButton.grab_focus()
