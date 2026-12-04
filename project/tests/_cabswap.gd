extends SceneTree

## cab swap: a sedan shell set down over the open seat replaces it; a spare cab comes off with a right click

var main: Node

var f := 0

func _initialize() -> void:

	main = load("res://scenes/main.tscn").instantiate()

	root.add_child(main)

func _process(_d: float) -> bool:

	f += 1

	if f == 20:

		main.esc_menu.visible = false

		get_root().get_tree().paused = false

		for id in Catalog.nodes:

			main.research.done[id] = true

		main.dev_free_build = true

		# the starting rig: the open seat sits between the machine gun and the wedge

		main.parts = Parts.starter().map(func(q): q["hp_left"] = Parts.def(q.t).hp; return q)

		main._rebuild()

	if f == 60:

		main._key_event(KEY_B)

		main.build_cat = Parts.CATEGORIES.find("crew")

		main.build_sel = main.build_list().find("cab_rust_sedan")

		var st: Dictionary = main.sim.vehicle_state()

		var PG: float = main.PG

		# aim the sedan (6x2) so its cells cover the seat at (2,1): x 0..5, y 1..2

		main.mouse_override = st.pos + (Vector2((0 + 2.5) * PG, (1 + 0.5) * PG)).rotated(st.angle)

		var g: Dictionary = main._ghost_info(st)

		print("CABSWAP ghost ok=%s why=%s swap=%s at %d,%d" % [g.ok, g.why, g.swap, g.x, g.y])

		main._place_part()

		var cabs: Array = main.parts.filter(func(q): return Parts.def(q.t).role == "cockpit").map(func(q): return q.t)

		var seat_in_stock: bool = main.econ.stock_index("crew_open_seat") >= 0

		print("CABSWAP cabs after: %s -- open seat in stock: %s" % [cabs, seat_in_stock])

		var mg_in_stock: bool = main.econ.stock_index("mg_light") >= 0

		print("CABSWAP mg in stock: %s - parts %d - connected %s" % [mg_in_stock, main.parts.size(), Parts.connected_ok(main.parts)])

		print("CABSWAP " + ("OK" if cabs == ["cab_rust_sedan"] and seat_in_stock and mg_in_stock and Parts.connected_ok(main.parts) else "FAIL"))

		quit()

	return false

