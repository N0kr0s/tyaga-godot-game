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
# Kept for old .tres resources. Negative means no legacy override.
@export_storage var refusal_rating_cost := -1.0

func refusal_cost() -> float:
	return refusal_rating_cost / 5.0 if refusal_rating_cost >= 0 else refusal_shop_rate_cost

# Runtime dialogue pools are shared by all passport cases of the same type.
var type_id: String
var dialogue: CustomerDialogue

func line(event: StringName) -> String:
	var fallback: String = get(event)
	return dialogue.pick(event, fallback) if dialogue != null else fallback
