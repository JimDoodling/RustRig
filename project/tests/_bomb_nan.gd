extends SceneTree
## dev: raider bombs on the starter rig at the start of the road (as a bomber drone drops them); report NaN
var main: Node
var f := 0
var offs := [Vector2(0.0, 1.2), Vector2(-1.5, 0.6), Vector2(1.6, 0.4), Vector2(0.3, 0.0), Vector2(-2.5, -0.3), Vector2(2.2, -0.2), Vector2(0.0, -0.4)]
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _fin(v) -> bool:
	return v is Vector2 and is_finite(v.x) and is_finite(v.y)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
	if f >= 40 and f % 30 == 10 and (f - 40) / 30 < offs.size():
		var st: Dictionary = main.sim.vehicle_state()
		var o: Vector2 = offs[(f - 40) / 30]
		main.combat.explode(st.pos + o, 1.1, {"pdmg": 4.0, "enemy": true})
		print("BOMB at offset %s" % o)
	if f > 40:
		var st: Dictionary = main.sim.vehicle_state()
		if not _fin(st.get("pos")):
			print("BOMB NaN at f=%d: pos %s bodies %s parts %d" % [f, st.pos, str(st.get("bodies", []).map(func(b): return b.pos)), main.parts.size()])
			quit()
	if f == 400:
		print("BOMB no NaN; parts %d" % main.parts.size())
		quit()
	return false
