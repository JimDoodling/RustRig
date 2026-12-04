extends SceneTree
## weld parts (WELDCHECK in run_tests.sh, headless; --out=<prefix> also saves screenshots): load a preset, weld a door, a hood and a sign onto it off the grid at different angles, check they
## save and come back, take one off with a right click, then screenshots (build view and close up)
##   godot --path project --resolution 1600x900 -s tests/_weld_shot.gd -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var mount_ok := false
var mass_ok := false
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _weld(t: String, at: Vector2, ang: float, flip := false) -> void:
	main.build_cat = Parts.CATEGORIES.find("weld")
	main.build_sel = main.build_list().find(t)
	main.weld_angle = ang
	main.weld_flip = flip
	var st: Dictionary = main.sim.vehicle_state()
	main.mouse_override = st.pos + (at * main.PG).rotated(st.angle)
	var g: Dictionary = main._ghost_info(st)
	print("WELD %s at %s %.0f deg: ok=%s %s" % [t, at, ang, g.ok, g.why])
	main._place_part()

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.research.salvage = false   # the whole catalog to weld from (salvage progression would only know the starter's parts)
		main.welds = []                 # counts below start from a bare rig (a new rig's steering wheel is a weld too)
		main.vehicle_view.welds = main.welds
		for id in Catalog.nodes:
			main.research.done[id] = true
		main.dev_free_build = true
	if f == 40:
		main._key_event(KEY_B)
		# the old long-frame Rust Hauler (no longer listed as a preset; its file stays as this test's rig)
		var e: Dictionary = {"id": "preset_rust_hauler", "name": "Rust Hauler", "json": "preset_rust_hauler.json"}
		main.load_preset(PresetPicker.rows(e), e.name)
	if f == 100:
		print("WELD tab lists %d panels" % [(func(): main.build_cat = Parts.CATEGORIES.find("weld"); return main.build_list().size()).call()])
		_weld("pp_armor_car_door", Vector2(8.6, 2.4), 8.0)
		_weld("pp_armor_hood", Vector2(2.2, 3.1), -12.0, true)
		_weld("pp_armor_sign", Vector2(4.3, 2.2), 35.0)
		_weld("pp_armor_patch", Vector2(-30, 20), 0.0)       # off the rig: refused
		var lv0: int = main.combat.player_level()
		_weld("pp_gatling", Vector2(1.0, 3.2), 20.0)
		main.weld_layer = 0
		_weld("mg_light", Vector2(7.0, 4.0), -10.0)
		main.weld_layer = 1
		_weld("pp_searchlight", Vector2(10.0, 3.8), -8.0)
		var lv1: int = main.combat.player_level()
		var m0: float = 0.0
		for e in main._sim_parts():
			m0 += float(e.mass)
		var base_m: float = 0.0
		for e in Parts.to_sim(main.parts):
			base_m += float(e.mass)
		print("MOUNT sim mass with weld weapons %.0f kg, without %.0f kg" % [m0, base_m])
		mass_ok = m0 > base_m
		# a winch turned off the grid is welded on: it still works as a winch
		var nw0: int = main._sim_parts().filter(func(e): return e.get("winch", false)).size()
		main.welds.append({"t": "winch_s_scrap", "x": 9.5, "y": 2.0, "a": 0.5, "flip": false, "layer": 1})   # turned off the grid
		var nw1: int = main._sim_parts().filter(func(e): return e.get("winch", false)).size()
		print("MOUNT winches in the sim: %d, with a turned winch welded on %d" % [nw0, nw1])
		mass_ok = mass_ok and nw1 == nw0 + 1
		# an engine and a fluid tank welded on work too: the engine's torque reaches the sim and counts as an engine,
		# the tank adds its litres to the rig's fluid room
		var tq0 := 0.0
		for e in main._sim_parts():
			tq0 += float(e.torque)
		main.econ.update_stats(main.working_parts())
		var en0: int = main.econ.stats.engines
		main.production.tick(0.01, false)
		var fc0: int = main.econ.fluid_cap
		main.welds.append({"t": "diesel_engine_s_scrap", "x": 6.0, "y": 2.5, "a": 0.3, "flip": false, "layer": 1})
		main.welds.append({"t": "fluid_tank_l_alloy", "x": 3.0, "y": 2.5, "a": -0.4, "flip": false, "layer": 1})
		var tq1 := 0.0
		for e in main._sim_parts():
			tq1 += float(e.torque)
		main.econ.update_stats(main.working_parts())
		main.production.tick(0.01, false)
		print("MOUNT welded engine: torque %.0f -> %.0f, engines %d -> %d; welded tank: fluid room %d -> %d" % [tq0, tq1, en0, main.econ.stats.engines, fc0, main.econ.fluid_cap])
		mass_ok = mass_ok and tq1 > tq0 and main.econ.stats.engines == en0 + 1 and main.econ.fluid_cap > fc0
		main.welds = main.welds.filter(func(x): return not (x.t in ["winch_s_scrap", "diesel_engine_s_scrap", "fluid_tank_l_alloy"]))   # the counts below are of the panels and guns
		main.econ.update_stats(main.working_parts())
		main.vehicle_view.welds = main.welds
		var gk: int = -1
		for k in main.welds.size():
			if main.welds[k].t == "pp_gatling":
				gk = k
		var st2: Dictionary = main.sim.vehicle_state()
		var hit_at: Vector2 = st2.pos + Parts.mount_center(main.welds[gk]).rotated(st2.angle)
		print("MOUNT bullet at the gatling hits weld %d" % main.weld_hit(hit_at))
		main.damage_weld(gk, 99999.0, false)
		print("MOUNT gatling shot off: %s" % (not main.welds.any(func(w): return w.t == "pp_gatling")))
		mass_ok = mass_ok and not main.welds.any(func(w): return w.t == "pp_gatling")
		var dk: int = -1
		for k in main.welds.size():
			if main.welds[k].t == "pp_armor_car_door":
				dk = k
		var door_at: Vector2 = st2.pos + Parts.mount_center(main.welds[dk]).rotated(st2.angle)
		var hp0: float = float(main.welds[dk].hp_left)
		var wk2: int = main.weld_hit(door_at)
		main.damage_weld(wk2, 10.0, false)
		print("MOUNT door takes the bullet: hit weld %d (door %d), hp %.1f -> %.1f (armour cut %.0f%%)" % [wk2, dk, hp0, float(main.welds[dk].hp_left), Parts.weld_armor_cut("pp_armor_car_door") * 100.0])
		mass_ok = mass_ok and wk2 == dk and float(main.welds[dk].hp_left) < hp0 and float(main.welds[dk].hp_left) > hp0 - 10.0
		main.rig_lights.update_lamps(main.sim.vehicle_state(), main.parts, main.part_body, true, 1.0, main.welds)
		print("MOUNT level %d -> %d, lamps %d" % [lv0, lv1, main.rig_lights._lamps.size()])
		mount_ok = lv1 > lv0 and main.rig_lights._lamps.size() >= 1
		var n: int = main.welds.size()
		var saved: Array = JSON.parse_string(JSON.stringify(main.welds))
		print("WELD placed %d, round trip %s" % [n, saved.size() == n])
		main.mouse_override = null
	if f == 150:
		if out != "":
			root.get_viewport().get_texture().get_image().save_png(out + "_build.png")
		# right click over the sign takes it off
		var st: Dictionary = main.sim.vehicle_state()
		main.mouse_override = st.pos + (Vector2(4.3, 2.2) * main.PG).rotated(st.angle)
		main._remove_part()
		main.mouse_override = null
		print("WELD after removing one: %d, sign in stock %s" % [main.welds.size(), main.econ.stock_index("pp_armor_sign") >= 0])
		# middle click picks a sample: the door weld part (with its angle), then a grid part
		main.mouse_override = st.pos + (Vector2(8.6, 2.4) * main.PG).rotated(st.angle)
		main.weld_angle = 0.0
		main._pick_sample()
		var pick_weld: bool = main.build_part() == "pp_armor_car_door" and absf(main.weld_angle - 8.0) < 0.1
		main.mouse_override = st.pos + (Vector2(0.5, 0.5) * main.PG).rotated(st.angle)
		main._pick_sample()
		var picked_part: String = main.build_part()
		print("WELD pick sample: weld part %s, grid part %s" % [pick_weld, picked_part])
		main.mouse_override = null
		mount_ok = mount_ok and pick_weld and picked_part != "" and picked_part != "pp_armor_car_door"
		# snap off: a gun picked from the Weapons tab goes on as a weld part at an angle, between grid cells
		main.snap_on = false
		main.build_cat = Parts.CATEGORIES.find("weapon")
		main.build_sel = main.build_list().find("mg_light")
		main.weld_angle = 25.0
		main.mouse_override = st.pos + (Vector2(3.3, 3.4) * main.PG).rotated(st.angle)
		var n_before: int = main.welds.size()
		var gfree: Dictionary = main._ghost_info(st)
		main._place_part()
		var free_ok: bool = gfree.get("weld", false) and main.welds.size() == n_before + 1 and absf(float(main.welds[-1].x) - 3.3) < 0.05
		print("WELD snap off: weapon placed freely %s" % free_ok)
		main.snap_on = true
		main.mouse_override = null
		mount_ok = mount_ok and free_ok
		if free_ok:
			main.welds.pop_back()
		print("WELDCHECK " + ("OK" if main.welds.filter(func(w): return not Parts.is_controls(String(w.t))).size() == 4 and mount_ok and mass_ok and main.econ.stock_index("pp_armor_sign") >= 0 else "FAIL"))
		main._key_event(KEY_B)
		main.zoom = 3.6
	if f == 200:
		if out != "":
			root.get_viewport().get_texture().get_image().save_png(out + "_zoom.png")
		quit()
	return false
