extends RefCounted

# Presentation only. Never convert balances to float or send the abbreviated text to the API.
const SUFFIXES := ["", "K", "M", "B", "T", "Qa", "Qi"]

static func short(value: Variant) -> String:
	var exact := str(value)
	var negative := exact.begins_with("-")
	var digits := exact.trim_prefix("-")
	if not digits.is_valid_int():return exact
	while digits.length()>1 and digits.begins_with("0"):digits=digits.substr(1)
	if digits.length()<4:return ("-" if negative else "")+digits
	var group := mini(SUFFIXES.size()-1,floori(float(digits.length()-1)/3.0))
	var whole_digits := digits.length()-group*3
	var decimal := digits.substr(whole_digits,1)
	return ("-" if negative else "")+digits.substr(0,whole_digits)+("."+decimal if decimal!="0" else "")+SUFFIXES[group]

static func grouped(value: Variant) -> String:
	var exact := str(value)
	var negative := exact.begins_with("-")
	var digits := exact.trim_prefix("-")
	if not digits.is_valid_int():return exact
	var result := ""
	for i in digits.length():
		if i>0 and (digits.length()-i)%3==0:result+=" "
		result+=digits[i]
	return ("−" if negative else "")+result
