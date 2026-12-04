extends SceneTree
## dev: (re)writes data/loot/parts.csv from the catalog: every part that can drop, with its catalog tier and the
## default weight multiplier (decor and fancy controls 0.1). Keeps the tier / weight_x / from_km / sources / notes
## already in the sheet for parts it lists. Run: godot --headless --path project -s tests/_loot_csv.gd
func _initialize() -> void:
	Catalog.ensure()
	var old := {}
	for r in LootTable.read_csv(LootTable.DIR + "parts.csv"):
		old[String(r.id)] = r
	var rows := []
	for id in Catalog.parts:
		var d := Parts.def(id)
		if d.get("role", "") == "" or not Catalog.recipes.has(String(Catalog.parts[id].get("recipe", ""))):
			continue
		if d.w * d.h > 16 or String(id).begins_with("art_") or d.get("role", "") == "cockpit" or Research.always_known(String(id)):
			continue
		var decor: bool = Parts.is_decor(String(id)) or Parts.is_controls(String(id))
		var o: Dictionary = old.get(String(id), {})
		rows.append([String(id), String(d.get("name", id)), Parts.category(String(id)), o.get("tier", str(int(d.get("tier", 1)))),
			o.get("weight_x", "0.1" if decor else "1"), o.get("from_km", ""), o.get("sources", ""), o.get("notes", "")])
	rows.sort_custom(func(a, b): return [int(a[3]), a[2], a[1]] < [int(b[3]), b[2], b[1]])
	var f := FileAccess.open(LootTable.DIR + "parts.csv", FileAccess.WRITE)
	f.store_csv_line(PackedStringArray(["id", "name", "category", "tier", "weight_x", "from_km", "sources", "notes"]))
	for r in rows:
		f.store_csv_line(PackedStringArray(r))
	f.close()
	print("LOOTCSV wrote %d parts" % rows.size())
	quit()
