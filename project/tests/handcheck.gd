extends SceneTree
## build mode: after a part is placed the hand empties (GitHub issue #1: the cursor loaded another part nobody picked).
## Holding Shift keeps the same part while salvaged stock of it lasts, never a different one, never past the stock.
## Prints HANDCHECK lines and "HANDCHECK OK" / "HANDCHECK FAILED"
var main: Node
var f := 0
var fails := []
const T := "mg_light"
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _check(ok: bool, what: String) -> void:
	print(("HANDCHECK PASS  " if ok else "HANDCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _stock_n() -> int:
	return main.econ.stock.filter(func(e): return String(e.t) == T).size()
func _hold(n: int) -> void:
	main.econ.stock = main.econ.stock.filter(func(e): return String(e.t) != T)
	for k in n:
		main.econ.stock.append(main.stock_ent(T, Parts.def(T).hp, Parts.def(T).hp))
	main.build_all = true
	main.build_sel = main.build_list().find(T)
## put the mouse somewhere the part in hand fits and click
func _place() -> bool:
	var st: Dictionary = main.sim.vehicle_state()
	for y in [1.0, 1.5, 2.0, 2.5, 0.5, 3.0]:
		for x in range(-6, 7):
			main.mouse_override = Vector2(st.pos) + Vector2(x * 0.5, y).rotated(st.angle)
			main._ghost_cache = {}
			var g: Dictionary = main._ghost_info(st)
			if bool(g.get("ok", false)):
				var n0: int = main.parts.size() + main.welds.size()
				main._place_part()
				return main.parts.size() + main.welds.size() > n0
	return false
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.research.salvage = true
		main.research.known[T] = true
		main._key_event(KEY_B)
	if f == 60:
		_hold(1)
		_check(main.build_part() == T, "the one salvaged gun is in hand")
		_check(_place(), "it goes on the rig")
		_check(main.build_sel == -1 and main.build_part() == "", "then the hand is empty (holds '%s')" % main.build_part())
		_hold(2)
		main._keep_hand_test = true
		_check(_place(), "Shift held: the first of two goes on")
		_check(main.build_part() == T, "and the same part stays in hand (holds '%s')" % main.build_part())
		_check(_place(), "the second goes on")
		_check(main.build_part() == "" and _stock_n() == 0, "the stock is used up: the hand empties (holds '%s')" % main.build_part())
		main._keep_hand_test = false
		main.mouse_override = null
		print("HANDCHECK OK" if fails.is_empty() else "HANDCHECK FAILED (%d failures)" % fails.size())
		return true
	return false
