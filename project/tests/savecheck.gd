extends SceneTree
## save robustness: a big rig (60+ parts) afloat on a lake, with a parked section, goal progress, ballast and
## warlord state round-trips through save and load; an older-version save still loads; a damaged file is set
## aside, not lost; parts the catalog no longer knows are dropped. Run: godot --headless --path project --script res://tests/savecheck.gd
var main: Node
var f := 0
var fails := []
var snap := {}

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

## the starter rig with a 7 x 8 tower of crates on the seat side and floats under the deck
func _big_rig() -> Array:
	var ps: Array = Parts.starter()
	for y in range(2, 9):
		for x in range(2, 10):
			ps.append({"t": "crate_s_scrap", "x": x, "y": y, "rot": 0})
	for x in range(4, 10):
		ps.append({"t": "crate_s_scrap", "x": x, "y": 1, "rot": 0})
	ps.append({"t": "buoyancy_s_alloy", "x": -2, "y": -1, "rot": 0})
	ps.append({"t": "buoyancy_s_alloy", "x": 0, "y": -1, "rot": 0})
	ps.append({"t": "decoupler_mechanical_s", "x": -4, "y": 2, "rot": 0})
	ps.append({"t": "block_2x1_scrap", "x": -4, "y": 3, "rot": 0})
	for p in ps:
		p["hp_left"] = Parts.def(p.t).hp
	return ps

func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		main.parts = _big_rig()
		_check(main.parts.size() >= 60 and Parts.connected_ok(main.parts), "the big test rig is valid (%d parts)" % main.parts.size())
		main._rebuild()
		var lk: Array = main.dev_find_lake()
		main.dev_teleport(lk[1])
	if f == 120:
		main.fire_decouplers()
		main.ballast = 0.4
		main.road_log.index = 5
		main.road_log.counts["salvaged"] = 3
		main.combat.warlords_spawned = {0: true}
		main.econ.cargo["steel_plate"] = 77
	if f == 180:
		var st: Dictionary = main.sim.vehicle_state()
		snap = {"parts": main.parts.size(), "x": st.pos.x, "afloat": st.afloat, "sections": main.wrecks.list.filter(func(w): return w.has("section")).size()}
		_check((snap.afloat or st.submerged > 0.2) and snap.sections == 1, "in the lake with a parked section before saving")
		main.save_game(true)
		main.parts = Parts.starter()
		main.road_log.index = 0
		main.econ.cargo["steel_plate"] = 0
		main.ballast = 0.0
		_check(main.load_game(), "it loads")
	if f == 260:
		var st: Dictionary = main.sim.vehicle_state()
		_check(main.parts.size() == snap.parts, "every part came back (%d)" % main.parts.size())
		_check(absf(st.pos.x - snap.x) < 3.0 and (st.afloat or st.submerged > 0.2), "the rig is back in the lake")
		_check(main.wrecks.list.filter(func(w): return w.has("section")).size() == 1, "the parked section is still there")
		_check(main.road_log.index == 5 and main.road_log.counts.get("salvaged", 0) == 3, "goal progress came back")
		_check(absf(main.ballast - 0.4) < 0.01 and main.combat.warlords_spawned.has(0) and main.econ.cargo.steel_plate == 77, "ballast, warlords and cargo came back")
		# an older (version 2) save without any of the new fields still loads
		var fr := FileAccess.open_compressed(main.save_path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var data: Dictionary = fr.get_var()
		fr.close()
		for k in ["bridges", "lost_parts", "road_log", "warlords", "ballast"]:
			data.erase(k)
		data.version = 2
		_write(data)
		_check(main.load_game(), "a version 2 save still loads")
		# unknown parts are dropped, the rest of the rig survives
		data.version = 3
		data.parts.append({"t": "no_such_part_9000", "x": 20, "y": 0, "rot": 0, "hp_left": 1.0})
		_write(data)
		var n_before: int = data.parts.size()
		_check(main.load_game() and main.parts.size() < n_before and main.parts.size() > 20, "a part the catalog no longer has is dropped")
		# a damaged file is kept aside and reported, not loaded and not lost
		var fw := FileAccess.open(main.save_path, FileAccess.WRITE)
		fw.store_string("this is not a save game")
		fw.close()
		_check(not main.load_game(), "a damaged save is refused")
		_check(FileAccess.file_exists(main.save_path + ".unreadable"), "and kept as .unreadable")
		_check(FileAccess.file_exists(main.save_path), "the original file is untouched")
		print("SAVECHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false

func _write(data: Dictionary) -> void:
	var fw := FileAccess.open_compressed(main.save_path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	fw.store_var(data)
	fw.close()
