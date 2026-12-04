extends SceneTree
func _initialize() -> void:
	Catalog.ensure()
	for id in Catalog.parts:
		var c: Dictionary = Catalog.parts[id]
		var st: Dictionary = c.get("stats", {})
		if st.has("torque_nm") and float(c.get("power_kw", 0)) > 0 and not String(id).begins_with("wheel"):
			print("ENG %s | %s | kw %s | Nm %s | rpm %s | kg %s | hp(health) %s" % [id, c.name, c.power_kw, st.torque_nm, st.get("max_rpm", "?"), c.get("mass_kg", "?"), c.get("hp", "?")])
	quit()
