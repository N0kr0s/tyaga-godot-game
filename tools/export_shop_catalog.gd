extends SceneTree
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Usage: --script tools/export_shop_catalog.gd -- /path/to/server/src/shop-customers.json");quit(1);return
	var catalog=CustomerCatalog.new()
	if not catalog.load_file("res://data/shift/customers.cfg"):
		push_error(str(catalog.errors));quit(1);return
	var rows=[]
	for c in catalog.customers:
		rows.append({"case_id":c.case_id,"type_id":c.type_id,"first_name":c.first_name,"last_name":c.last_name,"patronymic":c.patronymic,"birthplace":c.birthplace,"birth_year":c.birth_year,"birth_month":c.birth_month,"birth_day":c.birth_day,"patience_seconds":c.patience_seconds,"refusal_shop_rate_cost":c.refusal_cost()})
	var file=FileAccess.open(args[0],FileAccess.WRITE)
	if file==null:push_error("Cannot write catalog export");quit(1);return
	file.store_string(JSON.stringify(rows,"  "));file.close();quit()
