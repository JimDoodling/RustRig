extends SceneTree
## dev: every preset in the index as a new game's rig, driven 3 s from rest: how far each gets
var main: Node
var f := 0
var idx: Array
var k := int(OS.get_environment("PK"))
var x0 := 0.0
var t0 := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _key(on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_D
	ev.physical_keycode = KEY_D
	ev.pressed = on
	Input.parse_input_event(ev)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		idx = Catalog._json("res://art/rig/presets/index.json").presets
	if f >= 20 and t0 == 0:
		if k >= idx.size():
			quit()
			return false
		var rows: Array = []
		for a in Catalog._json("res://art/rig/presets/" + String(idx[k].json)).parts:
			rows.append({"t": a.id, "x": int(a.x), "y": int(a.y), "rot": 0})
		main.parts = rows
		main._rebuild()
		t0 = f
	if t0 > 0 and f == t0 + 40:
		x0 = main.sim.vehicle_state().pos.x
		_key(true)
	if t0 > 0 and f == t0 + 220:
		_key(false)
		print("PDRIVE %-18s %5.1f m in 3 s" % [idx[k].name, main.sim.vehicle_state().pos.x - x0])
		k += 1
		t0 = 0
	return false
