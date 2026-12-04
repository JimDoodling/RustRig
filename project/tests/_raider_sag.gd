extends SceneTree
## dev: how raider buggies ride. Spawn a few on level ground, settle, then drive, then blast them; print how far each
## wheel sits below the chassis (rest about 0.5 m under its mount) and the chassis angle.
## Run: godot --headless --path project --script res://tests/_raider_sag.gd

func _gap(sim, r: Dictionary) -> String:
	var s := ""
	for w in r.wheels:
		var local: Vector2 = (Vector2(w.pos) - Vector2(r.pos)).rotated(-float(r.angle))
		s += "%.2f " % local.y
	return s + "angle %.2f" % float(r.angle)

func _initialize() -> void:
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1)
	var ids := []
	for k in 3:
		var x := 60.0 + k * 6.0
		ids.append(sim.spawn_raider(Vector2(x, sim.surface_height(x) + 1.6), 1.4 if k == 2 else 1.0))
	for i in 180:
		sim.step(1.0 / 60.0)
	for r in sim.raider_states():
		print("SAG rest      ", _gap(sim, r))
	for id in ids:
		sim.set_raider_drive(id, 1.0)
	for i in 180:
		sim.step(1.0 / 60.0)
	for r in sim.raider_states():
		print("SAG driving   ", _gap(sim, r))
	for r in sim.raider_states():
		sim.explode(Vector2(r.pos) + Vector2(-1.5, -0.5), 3.0, 300.0)
	for i in 60:
		sim.step(1.0 / 60.0)
	for r in sim.raider_states():
		print("SAG blasted   ", _gap(sim, r))
	for i in 240:
		sim.step(1.0 / 60.0)
	for r in sim.raider_states():
		print("SAG after 4 s ", _gap(sim, r))
	quit()
