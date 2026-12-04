extends SceneTree
## the build window's Rebuild: strip the rig to its last part, then Rebuild puts every part and weld back where it
## was, out of the stock the strip filled. Run: godot --headless --path project --script res://tests/rebuildcheck.gd
var main: Node
var f := 0
var fails := []
var n0 := 0
var w0 := 0
func _check(ok: bool, what: String) -> void:
	print(("REBUILDCHECK PASS  " if ok else "REBUILDCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
	if f == 40:
		n0 = main.parts.size()
		w0 = main.welds.size()
		main._key_event(KEY_B)
		main.strip_rig()
		_check(main.parts.size() == 1, "Strip rig leaves one part (%d)" % main.parts.size())
	if f == 60:
		main.welds = []          # and say the welds were shot off
		main.vehicle_view.welds = main.welds
		main.rebuild_last()
		_check(main.parts.size() == n0, "Rebuild puts every part back (%d of %d)" % [main.parts.size(), n0])
		_check(main.welds.size() == w0, "and the welds (%d of %d)" % [main.welds.size(), w0])
		var again: int = main.parts.size()
		main.rebuild_last()
		_check(main.parts.size() == again, "a second Rebuild adds nothing")
	if f == 80:
		print("REBUILDCHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
		quit(1 if not fails.is_empty() else 0)
	return false
