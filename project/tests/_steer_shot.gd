extends SceneTree
## dev: steering wheels. The new rig's steering wheel; take it off and the rig won't drive; take the seat off too and
## a milk crate and a ship's wheel welded on drive it, the driver sat on the crate behind a van panel. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var x0 := 0.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(out + "_" + n + ".png")
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
		print("STEER new rig has steering: ", main.has_steering(), " welds ", main.welds.map(func(w): return w.t))
	if f == 60:
		main.zoom = 2.4
	if f == 100:
		_shot("start")
		# off with the steering: the rig can't be driven
		main.welds = main.welds.filter(func(w): return not Parts.is_controls(String(w.t)))
		main.vehicle_view.welds = main.welds
		print("STEER after taking it off: ", main.has_steering())
		x0 = main.sim.vehicle_state().pos.x
		Input.action_press("ui_right")
	if f >= 100 and f < 160:
		main.keys.dev_hold(KEY_D, true) if main.keys.has_method("dev_hold") else null
	if f == 160:
		print("STEER moved without steering: %.2f m" % (main.sim.vehicle_state().pos.x - x0))
		# take the seat off (it is just a part now) and sit on a milk crate behind a ship's wheel, inside a van side
		var seat := -1
		for k in main.parts.size():
			if Parts.def(main.parts[k].t).role == "cockpit":
				seat = k
		var sp: Vector2 = Parts.center(main.parts[seat]) / Parts.PG
		var rest: Array = main.parts.duplicate()
		rest.remove_at(seat)
		print("STEER the seat comes off and the rig holds: ", Parts.connected_ok(rest))
		main.parts = rest
		main.welds.append({"t": "pp_panel_shell_van", "x": -0.5, "y": 1.7, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		# the crate stands on the deck (its bottom on the deck top), the wheel where his hands reach from the crate
		var ch: float = Parts.weld_size("pp_chair_crate_red").y * Parts.PG
		var deck_top: float = (sp.y - 0.5) * Parts.PG + 0.25
		var crate := Vector2(sp.x * Parts.PG - 0.2, deck_top + ch * 0.5)
		var hip := crate + Vector2(-0.04, ch * 0.48)
		var wheel: Vector2 = hip + VehicleView.STEER_REACH
		main.welds.append({"t": "pp_chair_crate_red", "x": crate.x / Parts.PG, "y": crate.y / Parts.PG, "a": 0.0, "flip": false, "layer": 0, "hp_left": 30.0})
		main.welds.append({"t": "pp_ctl_wheel_ship", "x": wheel.x / Parts.PG, "y": wheel.y / Parts.PG, "a": 0.0, "flip": false, "layer": 0, "hp_left": 40.0})
		main.welds.append({"t": "pp_bits_1_14", "x": -3.0, "y": 3.2, "a": 0.0, "flip": false, "layer": 1, "hp_left": 10.0})
		main.welds.append({"t": "pp_bits_2_47", "x": -0.5, "y": 3.4, "a": 0.0, "flip": false, "layer": 1, "hp_left": 10.0})
		main.vehicle_view.welds = main.welds
		main._rebuild()
		print("STEER with the ship's wheel: ", main.has_steering(), " driver at ", main.vehicle_view.driver_at, " seat part ", main.vehicle_view.driver_seat)
	if f == 220:
		_shot("crate")
		main.welds[0]["win"] = 1
		main.vehicle_view.welds = main.welds
	if f == 240:
		_shot("tinted")
		main.welds[0]["win"] = 2
		main.vehicle_view.welds = main.welds
	if f == 260:
		_shot("down")
		quit()
	return false
