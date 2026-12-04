extends SceneTree
## dev: a real fight. Logs each raider's wheel offset under its chassis (rest about -0.5 x size) once a second and
## flags any that sag (wheels pushed up into the body) or stretch. godot --headless --path project -s tests/_raider_fight.gd
var main: Node
var f := 0
var bad := 0
var seen := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.dev_teleport(3000.0)
	if f == 60:
		for k in ["raiders", "rammers", "ambush", "convoy"]:
			main.combat.dev_encounter(k)
	if f > 60 and f % 60 == 0:
		for r in main.combat.raiders:
			if r.wheels.size() < 2:
				continue
			seen += 1
			var s := ""
			var worst := 0.0
			for w in r.wheels:
				var ly: float = (Vector2(w.pos) - Vector2(r.pos)).rotated(-float(r.angle)).y / float(r.size)
				var lx: float = (Vector2(w.pos) - Vector2(r.pos)).rotated(-float(r.angle)).x / float(r.size)
				s += "(%.2f,%.2f) " % [lx, ly]
				worst = maxf(worst, maxf(ly + 0.5, -0.5 - ly) if true else 0.0)
				if ly > -0.3 or ly < -0.82 or absf(absf(lx) - 0.78) > 0.2:
					bad += 1
					print("FIGHT bad t=%d %s size %.2f %s angle %.2f hp %.0f" % [f / 60, r.kind, r.size, s, r.angle, r.hp])
	if f == 60 * 40:
		print("FIGHT done: %d samples, %d bad" % [seen, bad])
		quit()
	return false
