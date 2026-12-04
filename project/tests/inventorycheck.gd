extends SceneTree
## the inventory (J): everything you own by location (cargo, installed parts, backpack, spare parts, packed crates,
## camp), with group chips, search, sorting and a grid view; dumping from it takes cargo out.
## Run: godot --headless --path project --script res://tests/inventorycheck.gd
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
func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	main._unhandled_input(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		var B: ItemBrowser = main.items_win
		main.econ.stock.append({"t": main.parts[0].t, "stars": 2, "contents": {"iron_ore": 7}})
		main.econ.pack["charges"] = 3
		_key(KEY_J)
		_check(B.visible, "J opens the inventory")
		var locs := {}
		for r in B.rows:
			locs[r.loc] = true
		_check(locs.has("cargo") and locs.has("rig") and locs.has("pack") and locs.has("hangar") and locs.has("crates"), "it lists cargo, installed parts, backpack, spare parts and crate contents")
		_check(B.shown.size() == B.rows.size(), "All items shows every entry")
		B.set_loc("cargo")
		_check(not B.shown.is_empty() and B.shown.all(func(r): return r.loc == "cargo"), "a location shows only what is there")
		B.set_loc("rig_all")
		_check(B.shown.all(func(r): return r.loc in ["cargo", "rig", "pack"]), "a parent location holds its children")
		B.set_loc("all")
		B.toggle_group("Parts")
		_check(not B.shown.is_empty() and B.shown.all(func(r): return r.part), "the Parts chip shows only parts")
		B.toggle_group("Ammo")
		_check(B.shown.any(func(r): return r.group == "Ammo") and B.shown.any(func(r): return r.part), "chips add up")
		B.toggle_group("")
		B.search.text = "coal"
		B.refresh()
		_check(not B.shown.is_empty() and B.shown.all(func(r): return String(r.name).to_lower().contains("coal") or String(r.id).contains("coal")), "search narrows the list")
		B.search.text = ""
		B.sort_by("n")
		B.refresh()
		_check(B.shown.size() < 2 or int(B.shown[0].n) >= int(B.shown[-1].n), "sorting by quantity puts the most first")
		B.set_loc("cargo")
		var coal: int = int(main.econ.cargo.get("coal", 0))
		B.sel_key = "cargo:coal"
		B._do("dump", 5)
		_check(int(main.econ.cargo.get("coal", 0)) == coal - 5, "Dump 5 takes five out of the cargo")
		B._do("view", null)
		_check(B.grid, "the grid view switches on")
		_key(KEY_J)
		_check(not B.visible, "J closes it again")
		print("INVCHECK OK" if fails.is_empty() else "INVCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
