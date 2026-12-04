extends SceneTree
## build mode clicks: with a part in hand, a click on top of a part already on the rig places the new part and leaves
## the old one where it is; only an empty hand picks parts up.
## Run: godot --headless --path project --script res://tests/placecheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("PLACECHECK PASS  " if ok else "PLACECHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	main.mouse_override = at
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	main._unhandled_input(e)
	var u := InputEventMouseButton.new()
	u.button_index = button
	u.pressed = false
	main._unhandled_input(u)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
		main.dev_free_build = true
		main.research.salvage = true
		for t in ["pp_panel_door_military", "pp_panel_door_taxi", "block_1x1_scrap"]:
			main.research.known[t] = true
		main._key_event(KEY_B)
	if f == 50:
		var st: Dictionary = main.sim.vehicle_state()
		var at: Vector2 = st.pos + Vector2(0.0, 0.9).rotated(st.angle)
		main.build_cat = Parts.CATEGORIES.find("weld")
		main.build_sel = main.build_list().find("pp_panel_door_military")
		var n0: int = main.welds.size()
		main.mouse_override = at
		var g: Dictionary = main._ghost_info(st)
		print("PLACECHECK debug ghost ok=", g.get("ok"), " why=", g.get("why"), " sel=", main.build_part(), " panel_over=", main.build_panel.mouse_over())
		_click(at)
		_check(main.welds.size() == n0 + 1, "a door panel is welded on (%d -> %d welds)" % [n0, main.welds.size()])
		main.build_sel = main.build_list().find("pp_panel_door_taxi")
		_click(at)
		var ts: Array = main.welds.map(func(w): return w.t)
		_check(main.welds.size() == n0 + 2 and ts.has("pp_panel_door_military") and ts.has("pp_panel_door_taxi"), "a second panel clicked on top of it is placed, and the first stays (%s)" % str(ts))
		# a grid part on a cell beside the deck, in hand, clicked over the deck: it fits where it can, nothing comes off
		var np0: int = main.parts.size()
		main.build_cat = Parts.CATEGORIES.find("structural")
		var bl: Array = main.build_list()
		main.build_sel = bl.find("block_1x1_scrap") if bl.has("block_1x1_scrap") else 0
		_click(st.pos + Vector2(0.0, 0.3).rotated(st.angle))
		_check(main.parts.size() >= np0, "clicking a grid part in hand over the deck takes nothing off (%d -> %d parts)" % [np0, main.parts.size()])
		# an empty hand still picks a part up to move it
		_click(at, MOUSE_BUTTON_RIGHT)
		_check(main.build_part() == "", "right click empties the hand")
		var w1: int = main.welds.size()
		_click(at)
		_check(main.welds.size() == w1 - 1 and main.build_part() != "", "with an empty hand, a click picks the panel up to move it")
		print("PLACECHECK OK" if fails.is_empty() else "PLACECHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
