extends SceneTree
## the cargo grid: it shows the cargo as stacks (to each item's stack size), keeps your arrangement as cargo comes and
## goes, and the hand works: pick up, put down, swap, merge, split half, put one down, split one, dump; the layout saves.
## Run: godot --headless --path project --script res://tests/invcheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("INVCHECK PASS  " if ok else "INVCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _ids(inv) -> Array:
	return inv.slots.map(func(s): return "" if s == null else "%s:%d" % [s.id, s.n])
func _total(inv, id: String) -> int:
	var t := 0
	for s in inv.slots:
		if s != null and s.id == id:
			t += int(s.n)
	return t
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
	if f == 40:
		var inv = main.inventory
		main.econ.cargo = {"scrap_metal": 120, "coal": 20, "bolts": 8}
		inv.slots = []
		inv.open()
		_check(_total(inv, "scrap_metal") == 120 and _total(inv, "coal") == 20 and _total(inv, "bolts") == 8, "the grid holds what the cargo holds")
		var sm: Array = inv.slots.filter(func(s): return s != null and s.id == "scrap_metal")
		_check(sm.size() == int(ceil(120.0 / InventoryPanel.stack_max("scrap_metal"))), "scrap metal in stacks of %d (%d stacks)" % [InventoryPanel.stack_max("scrap_metal"), sm.size()])
		# move the coal to the last slot of the second row
		var ci: int = inv.slots.find(inv.slots.filter(func(s): return s != null and s.id == "coal")[0])
		inv.click(ci)
		_check(not inv.hand.is_empty() and inv.hand.id == "coal", "click picks the coal up")
		inv.click(15)
		_check(inv.slots[15] != null and inv.slots[15].id == "coal", "click on an empty slot puts it down there")
		var before: Array = _ids(inv)
		main.econ.cargo["scrap_metal"] = 140
		main.econ.cargo["copper_wire"] = 5
		inv.sync()
		_check(inv.slots[15] != null and inv.slots[15].id == "coal", "new cargo doesn't move your stacks")
		_check(_total(inv, "scrap_metal") == 140 and _total(inv, "copper_wire") == 5, "new cargo tops up stacks, then empty slots")
		# swap: pick up the bolts, drop them on the coal
		var bi: int = inv.slots.find(inv.slots.filter(func(s): return s != null and s.id == "bolts")[0])
		inv.click(bi)
		inv.click(15)
		_check(inv.slots[15].id == "bolts" and inv.hand.id == "coal", "dropping on another item swaps them")
		inv.click(bi)
		# right click halves a stack; right click puts one down; shift splits one
		inv.right_click(15)
		_check(inv.hand.id == "bolts" and int(inv.hand.n) == 4 and int(inv.slots[15].n) == 4, "right click picks up half (4 of 8)")
		var e: int = inv.slots.find(null)
		inv.right_click(e)
		_check(inv.slots[e] != null and int(inv.slots[e].n) == 1 and int(inv.hand.n) == 3, "right click with a stack in hand puts one down")
		inv.click(15)
		_check(inv.hand.is_empty() and int(inv.slots[15].n) == 7, "merging into the same item takes it all (7)")
		inv.split_one(15)
		_check(int(inv.hand.n) == 1 and int(inv.slots[15].n) == 6, "shift+click splits one off")
		inv.click(15)
		# dump a whole stack of coal
		var c2: int = inv.slots.find(inv.slots.filter(func(s): return s != null and s.id == "coal")[0])
		inv.click(c2)
		inv._dump_hand()
		_check(int(main.econ.cargo.get("coal", 0)) == 0 and _total(inv, "coal") == 0, "dumping a stack takes it out of the cargo")
		_check(main.wrecks.list.any(func(w): return w.kind == "pile" and w.mats.has("coal")), "and leaves it on the ground as a pile")
		var saved: Array = inv.to_save()
		inv.slots = []
		inv.from_save(saved)
		inv.sync()
		_check(_ids(inv) == saved.map(func(s): return "" if s == null else "%s:%d" % [s.id, s.n]), "the layout saves and loads as it was")
		print("INVCHECK OK" if fails.is_empty() else "INVCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
