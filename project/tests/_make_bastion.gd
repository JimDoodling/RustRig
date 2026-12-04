extends SceneTree
## dev: writes the "Wasteland Bastion" preset (a mobile base) after checking it the way presetcheck does
func _initialize() -> void:
	Catalog.ensure()
	var P := [["chassis_24x2_alloy", -12, 0], ["cab_war_sleeper", 12, 0],
		["wheel_offroad_r100", -12, -4], ["wheel_offroad_r100", -6, -4], ["wheel_offroad_r100", 0, -4], ["wheel_offroad_r100", 6, -4], ["wheel_offroad_r100", 13, -4],
		["module_market", -12, 2], ["crew_crew_quarters", -6, 2], ["drone_dock_m", -2, 2], ["smelter_mk2", 2, 2], ["diesel_engine_l_steel", 5, 2],
		["module_water_tower", -12, 6], ["module_fuel_depot", -6, 4], ["module_lookout", 5, 5]]
	var ps := []
	for e in P:
		ps.append({"t": e[0], "x": e[1], "y": e[2], "rot": 0})
	# fill the deck out to a full base with crates and plates where they fit and join
	var fill := ["crate_m_steel", "crate_s_steel"]
	var occ := {}
	for p in ps:
		for c in Parts.cells(p):
			occ[c] = true
	var k := 0
	for y in range(2, 13):
		for x in range(-12, 18):
			if ps.size() >= 42:
				break
			var q := {"t": fill[k % fill.size()], "x": x, "y": y, "rot": 0}
			var cs: Array = Parts.cells(q)
			if cs.any(func(c): return occ.has(c)):
				continue
			if not Parts.connected_ok(ps + [q]):
				continue
			ps.append(q)
			for c in cs:
				occ[c] = true
			k += 1
	var seen := {}
	var overlap := []
	for p in ps:
		for c in Parts.cells(p):
			if seen.has(c):
				overlap.append([p.t, c, seen[c]])
			seen[c] = p.t
	var roles := []
	for p in ps:
		roles.append(Parts.def(p.t).role)
	print("BASTION overlap ", overlap)
	print("BASTION connected ", Parts.connected_ok(ps), " roles ", roles)
	print("BASTION mobile base ", MobileBase.check(ps))
	if overlap.is_empty() and Parts.connected_ok(ps):
		var rows := []
		for p in ps:
			rows.append({"id": p.t, "x": p.x, "y": p.y})
		var f := FileAccess.open("res://art/rig/presets/preset_bastion.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"name": "Wasteland Bastion", "parts": rows}, " "))
		f.close()
		var idx: Dictionary = Catalog._json("res://art/rig/presets/index.json")
		var list: Array = idx.presets.filter(func(e): return e.id != "preset_bastion")
		list.append({"id": "preset_bastion", "name": "Wasteland Bastion", "json": "preset_bastion.json", "thumb": "preset_bastion.png", "parts": rows.size()})
		idx.presets = list
		var g := FileAccess.open("res://art/rig/presets/index.json", FileAccess.WRITE)
		g.store_string(JSON.stringify(idx, " "))
		g.close()
		print("BASTION written")
	quit()
