@tool
extends Button
## Editable catalog prefab. Exported values also provide an editor preview.

@export var product_name := "Манго":
	set(value):
		product_name = value
		refresh()
@export var attributes := "2%":
	set(value):
		attributes = value
		refresh()
@export var details := "30 мл · солевой состав":
	set(value):
		details = value
		refresh()
@export var price := 300:
	set(value):
		price = value
		refresh()
@export var product_icon: Texture2D = preload("res://assets/vape_shop/icons/liquid_0.svg"):
	set(value):
		product_icon = value
		refresh()
@export var chosen := false:
	set(value):
		chosen = value
		refresh()
@export var test_fixture := false:
	set(value):
		test_fixture = value
		refresh()

var product: Dictionary = {}
@export var selection_style: StyleBox
var normal_style: StyleBox


func _ready() -> void:
	refresh()


func configure(item: Dictionary, selected: bool = false) -> void:
	product = item
	product_name = item.name
	attributes = item.strength if not item.strength.is_empty() else item.compat
	details = item.detail
	price = item.price
	product_icon = load("res://assets/vape_shop/icons/" + item.icon + ".svg")
	test_fixture = item.get("fixture", false)
	chosen = selected
	tooltip_text = "%s · %s\n%s" % [product_name, attributes, details]
	refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	$CardLayout/Icon.texture = product_icon
	$CardLayout/Info/ProductName.text = product_name
	$CardLayout/Info/Attributes.text = attributes
	$CardLayout/Info/Details.text = details
	$CardLayout/Info/Price.text = "%d ₽ · %s" % [price, "ТЕСТ" if test_fixture else "в наличии"]
	$Check.visible = chosen
	if normal_style == null:
		normal_style = get_theme_stylebox("normal").duplicate()
	if chosen and selection_style:
		add_theme_stylebox_override("normal", selection_style)
	elif normal_style:
		add_theme_stylebox_override("normal", normal_style)
