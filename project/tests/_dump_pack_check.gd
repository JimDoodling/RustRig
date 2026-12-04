extends SceneTree
## dev: V on foot tips the stone out of the pack as a pile; SHIFT+V all the ore too (dirt and charges stay)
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
		main._toggle_foot()
	if f == 40:
		main.econ.pack["stone"] = 12
		main.econ.pack["iron_ore"] = 3
		main.econ.pack.dirt = 5
		var n0: int = main.wrecks.list.size()
		main.dump_pack(false)
		var a: bool = int(main.econ.pack.stone) == 0 and int(main.econ.pack.iron_ore) == 3 and int(main.econ.pack.dirt) == 5 and main.wrecks.list.size() == n0 + 1 and int(main.wrecks.list[-1].mats.get("stone", 0)) == 12
		main.dump_pack(true)
		var b: bool = int(main.econ.pack.iron_ore) == 0 and int(main.econ.pack.dirt) == 5 and main.wrecks.list.size() == n0 + 1 and int(main.wrecks.list[-1].mats.get("iron_ore", 0)) == 3
		print("DUMPPACK stone %s all %s" % ["ok" if a else "FAIL", "ok" if b else "FAIL"])
		quit()
	return false
