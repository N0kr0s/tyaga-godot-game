extends RefCounted

const Numbers = preload("res://scripts/ui/game_numbers.gd")

const EVENT_CODE := "new_year_2027"
const RULE := "1 очко за каждые 10 ₽ после штрафов"

static func event_for(progression: Dictionary) -> Dictionary:
	for event in progression.get("global_quests",[]):
		if event.get("code")==EVENT_CODE and event.get("status","") in ["active","scheduled","ended"]:return event
	return {}

static func event_text(event: Dictionary) -> String:
	var percent := clampf(float(event.get("progress",0))/maxf(1,float(event.get("target",1)))*100,0,100)
	var status: String = {"active":"Идёт сбор очков","scheduled":"Событие ещё не началось","ended":"Событие завершено"}.get(event.get("status",""),"")
	if percent>=100:status+=" · Цель достигнута"
	var latest := "—"
	if event.has("last_shift_id"):
		latest=Numbers.short(event.get("last_shift_contribution","0")) if event.get("last_shift_id")!=null else "пока не было зачётных смен"
	var personal := "Ваш вклад: %s" % Numbers.short(event.get("player_contribution","—"))
	if event.get("last_shift_id")!=null:personal+=" · последняя смена: "+latest
	var deadline := end_date(str(event.get("ends_at","")))
	if event.get("status")!="active" or percent>=100:deadline=status+" · "+deadline
	return "Все игроки: %s / %s очков · %.1f%%\n%s\n%s" % [Numbers.short(event.get("progress",0)),Numbers.short(event.get("target",0)),percent,personal,deadline]


static func end_date(iso: String) -> String:
	if iso.is_empty():return "Дата окончания уточняется"
	# PostgreSQL timestamps reach the API as UTC ISO strings; display the event deadline in Moscow.
	var clean := iso.trim_suffix("Z").split(".")[0]
	var stamp := Time.get_unix_time_from_datetime_string(clean)+10800
	var date := Time.get_datetime_dict_from_unix_time(stamp)
	var months := ["января","февраля","марта","апреля","мая","июня","июля","августа","сентября","октября","ноября","декабря"]
	return "до %d %s, %02d:%02d МСК" % [date.day,months[int(date.month)-1],date.hour,date.minute]


static func receipt(result: Dictionary) -> String:
	var detail: Dictionary=result.get("points_breakdown",{})
	var text := ""
	if not detail.is_empty():
		text="За заработок: %s\nЗа проверку паспорта: %s\nЧистая смена: %s\n" % [Numbers.short(detail.get("earning","0")),Numbers.short(detail.get("passport","0")),Numbers.short(detail.get("clean","0"))]
	text+="Всего очков: %s" % Numbers.short(result.get("points","0"))
	for contribution in result.get("contributions",[]):
		if contribution.get("event_code")==EVENT_CODE:text+="\nВклад в «Новый год!»: %s" % Numbers.short(contribution.amount)
	if result.get("points_rules_version")=="alpha_points_v2":text+="\n"+RULE
	elif detail.is_empty():text+="\nСтарые правила · детализация недоступна"
	return text
