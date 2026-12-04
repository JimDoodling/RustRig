extends SceneTree
## the split painted weapons in game: a rig of guns whose aim and shots are driven directly, so each one sweeps and fires
##   godot --path project --resolution 1280x720 [--write-movie x.avi --fixed-fps 30] -s tests/_gun_anim.gd -- --rig=<json> [--shot=<png>]
var main: Node
var f := 0
var rig := ""
var shot := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rig="): rig = a.substr(6)
		elif a.begins_with("--shot="): shot = a.substr(7)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var j = JSON.parse_string(FileAccess.get_file_as_string(rig))
		var rows: Array = j.parts.duplicate()
		rows.sort_custom(func(a, b): return float(a.z) < float(b.z))
		var ps := []
		for a in rows:
			ps.append({"t": a.id, "x": int(a.x), "y": int(a.y), "rot": 0, "hp_left": Parts.def(a.id).hp})
		main.parts = ps
		print("GUNANIM connected ", Parts.connected_ok(ps))
		var st: Dictionary = main.sim.vehicle_state()
		main.sim.build_vehicle(main._sim_parts(), st.pos + Vector2(0, 2.0), 0.0)
		main.zoom = 3.2
	if f > 30:
		var t := f / 30.0
		var k := 0
		for p in main.parts:
			if not Parts.def(p.t).stats.has("gun_rig"):
				continue
			var fwd: bool = fmod(t, 6.0) < 3.0
			var el := deg_to_rad(18.0 + 20.0 * sin(t * 1.3 + k * 0.8))
			p["aim"] = el if fwd else PI - el
			var cyc := fmod(t + k * 0.37, 1.4)
			p["flash"] = maxf(0.0, 0.05 - cyc) if cyc < 0.05 or (cyc > 0.15 and cyc < 0.2) or (cyc > 0.3 and cyc < 0.35) else 0.0
			if cyc > 0.15 and cyc < 0.2: p["flash"] = 0.2 - cyc
			if cyc > 0.3 and cyc < 0.35: p["flash"] = 0.35 - cyc
			k += 1
		main.combat.set_process(false)
	if shot != "" and f == 160:
		root.get_viewport().get_texture().get_image().save_png(shot)
	if f >= 330:
		quit()
	return false
