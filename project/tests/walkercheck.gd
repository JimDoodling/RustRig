extends SceneTree
## walkers: a body on two legs (walker joint + leg segments + foot) stands at about its leg height, walks under
## throttle at the joint's speed, holds still without it, and climbs a 1 m step that stops a wheeled rig.
## Run: godot --headless --path project --script res://tests/walkercheck.gd

var fails := []

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

const WALKER := [
	{"t": "block_4x1_scrap", "x": -2, "y": 0, "rot": 0}, {"t": "crew_open_seat", "x": 1, "y": 1, "rot": 0},
	{"t": "diesel_engine_s_scrap", "x": -2, "y": 1, "rot": 0},
	{"t": "walker_joint_s_steel", "x": -2, "y": -1, "rot": 0}, {"t": "leg_segment_4_steel", "x": -2, "y": -5, "rot": 0},
	{"t": "foot_pad", "x": -2, "y": -6, "rot": 0},
	{"t": "walker_joint_s_steel", "x": 1, "y": -1, "rot": 0}, {"t": "leg_segment_4_steel", "x": 1, "y": -5, "rot": 0},
	{"t": "foot_pad", "x": 1, "y": -6, "rot": 0},
]

func _run(parts: Array, x: float, throttle: float, secs: float, sim = null) -> Dictionary:
	var own: bool = sim == null
	if own:
		sim = IronSim.new()
		root.add_child(sim)
		sim.init_world(1337)
	sim.build_vehicle(Parts.to_sim(parts), Vector2(x, sim.surface_height(x) + 4.0), 0.0)
	sim.set_controls(0.0, false, 0.0)
	for i in 180:
		sim.step(1.0 / 60.0)
	var st0: Dictionary = sim.vehicle_state()
	sim.set_controls(throttle, false, 0.0)
	for i in int(secs * 60.0):
		sim.step(1.0 / 60.0)
	var st: Dictionary = sim.vehicle_state()
	var out := {"h0": float(st0.pos.y) - sim.surface_height(st0.pos.x), "dx": float(st.pos.x - st0.pos.x), "angle": float(st.angle), "legs": st.get("legs", []), "y": float(st.pos.y)}
	if own:
		sim.queue_free()
	return out

func _init():
	Catalog.ensure()
	var legs: Array = Parts.legs(WALKER)
	_check(legs.size() == 2, "two legs found (%d)" % legs.size())
	if legs.size() > 0:
		_check(absf(legs[0].len - 2.75) < 0.01 and legs[0].foot >= 0, "leg runs from the joint centre to the sole (%.2f m)" % legs[0].len)
	_check(Parts.to_sim(WALKER).filter(func(e): return e.get("leg_len", 0.0) > 0.0).size() == 2, "the sim gets two hips")
	var stand := _run(WALKER, 60.0, 0.0, 3.0)
	print("  standing: body %.2f m above the ground, drifted %.2f m, angle %.2f" % [stand.h0, stand.dx, stand.angle])
	_check(stand.h0 > 1.6 and stand.h0 < 3.2, "it stands on its legs")
	_check(absf(stand.dx) < 0.3 and absf(stand.angle) < 0.15, "it holds still and level with no throttle")
	_check(stand.legs.size() == 2 and stand.legs.all(func(l): return l.hit), "both feet find the ground")
	var walk := _run(WALKER, 60.0, 1.0, 6.0)
	print("  walking 6 s: %.1f m, angle %.2f" % [walk.dx, walk.angle])
	_check(walk.dx > 6.0, "it walks under throttle")
	_check(absf(walk.angle) < 0.3, "it stays upright while walking")
	var back := _run(WALKER, 60.0, -1.0, 4.0)
	_check(back.dx < -3.0, "it walks backwards (%.1f m)" % back.dx)
	# a 1.2 m ledge: the director's ridge gates are walls like this
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1337)
	sim.add_gate(75.0, 1.2)
	var climb := _run(WALKER, 66.0, 1.0, 10.0, sim)
	print("  at a 1.2 m ledge: walked %.1f m, ended %.1f m up" % [climb.dx, climb.y])
	_check(climb.dx > 12.0, "it steps up the ledge")
	sim.queue_free()
	print("WALKERCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	quit(1 if fails.size() > 0 else 0)
