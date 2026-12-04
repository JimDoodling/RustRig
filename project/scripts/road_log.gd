extends RefCounted
## The Road Log: the game's goal chain. One goal is active at a time; it shows under the minimap with its progress,
## and finishing it pays a reward into cargo and opens the next. The chain teaches the loop (drive, salvage, mine,
## build, research, fight) and then pushes east, era by era, to the old rail terminus at 20 km. The world has no end:
## past the terminus the end-game goals open and a marker every 5 km pays out, for as far as the rig can go.

const END_X := 20000.0   # the old rail terminus: the last goal of the opening chain, not the end of the world

## [id, text, progress function name, target, reward]
const GOALS := [
	["drive", "Drive east 150 m (A/D)", "east", 150.0, {"scrap_plate": 4}],
	["salvage", "Salvage a wreck: E to get out, hold F at the wreck", "salvaged", 1.0, {"iron_gear": 2}],
	["mine", "Dig up 6 stone on foot (left mouse) or with a drill arm (F)", "ore", 6.0, {"diesel": 15, "stone": 20}],
	["workbench", "Build a workbench at camp: B, then G to build on the ground", "workbench", 1.0, {"scrap_plate": 6}],
	["research", "Learn a new part: reverse-engineer one you found in a wreck (U)", "researched", 1.0, {"iron_rod": 4}],
	["build", "Add 3 parts to your rig (B)", "built", 3.0, {"scrap_metal": 20}],
	["raider", "Destroy a raider buggy", "raiders", 1.0, {"ammo_mg": 30}],
	["km1", "Reach 1 km east", "east", 1000.0, {"iron_rod": 6, "diesel": 15}],
	["outpost", "Destroy a raider outpost", "outposts", 1.0, {"iron_rod": 6, "bolts": 6}],
	["research5", "Know 8 new parts (find them, then reverse-engineer them: U)", "researched", 8.0, {"copper_wire": 10}],
	["lake", "Float your rig on a lake (lakes start past 500 m: watch the map strip)", "floated", 1.0, {"rubber": 6}],
	["km3", "Reach 3 km east", "east", 3000.0, {"steel_plate": 12}],
	["research15", "Know 15 new parts", "researched", 15.0, {"steel_plate": 15}],
	["warlord", "Defeat a raider warlord (they hunt the road past 2.5 km)", "warlords", 1.0, {"steel_plate": 20}],
	["km6", "Reach 6 km east", "east", 6000.0, {"steel_plate": 20}],
	["outposts3", "Destroy 3 raider outposts", "outposts", 3.0, {"steel_plate": 20}],
	["km10", "Reach 10 km east: the badlands open up", "east", 10000.0, {"steel_plate": 25}],
	["research25", "Know 25 new parts", "researched", 25.0, {"steel_plate": 25}],
	["drone", "Send out a drone (find and reverse-engineer a drone bay, build it, then Q)", "drones", 1.0, {"copper_wire": 12}],
	["end", "Reach the old rail terminus, 20 km east (the road goes on)", "east", END_X, {}],
]

## after the terminus: the end-game chain (the road goes on forever; these give it a purpose)
const GOALS_BEYOND := [
	["base", "Turn your rig into a MOBILE BASE: a market module, a workshop machine, crew quarters, a drone hangar and 40+ parts", "base", 1.0, {"steel_plate": 40, "copper_wire": 20}],
	["trade15", "Trade 15 parts with caravans, posts or your own market (N)", "traded", 15.0, {"copper_wire": 30}],
	["beasts", "Hunt down 10 dangerous beasts (wolves, dogs, scorpions, beetles)", "beasts", 10.0, {"ammo_mg": 120}],
	["fortress2", "Raze 2 raider fortresses", "fortresses", 2.0, {"steel_plate": 60}],
	["titan", "Destroy a raider TITAN, the land-fortress that hunts past 25 km", "titans", 1.0, {"steel_plate": 100, "copper_wire": 50}],
	["relics", "Find all six landmarks of the old road between 10 and 20 km (drive past them: they stay found)", "landmarks", 6.0, {"steel_plate": 50, "copper_wire": 25}],
	["km40", "Reach 40 km east", "east", 40000.0, {"steel_plate": 120}],
]

## how-to hints shown as each goal opens (by id)
const HINTS := {
	"salvage": "Wrecks show on the map strip as grey marks. Stop next to one, press E to get out, hold F beside it.",
	"mine": "On foot, hold the left mouse button on the ground to dig. Stone lies under the soil: dig down a metre or two to reach it.",
	"workbench": "Press B to build, then G to switch to building on the ground. Pick the workbench and click beside the rig.",
	"research": "Salvaged parts you don't know yet show under U: pick one and your research labs take it apart (you keep it). Then you can build as many as your materials allow.",
	"build": "Press B, pick a part from the bar and click next to the rig. R rotates. Parts must touch the rig.",
	"raider": "Raider buggies roam the road. From the cab, aim with the mouse and hold the left button to fire. Their wrecks carry ammo.",
	"outpost": "Outposts show on the map strip with their level. Bring guns and armour, or come back stronger.",
	"lake": "Lakes start past 500 m. Drive in: the rig floats. Buoyancy tanks float it higher, screws push it.",
	"drone": "Build a drone bay on the rig (B), then press Q. A drone brain lets it mine by itself.",
	"warlord": "Warlords are armoured trucks with twin guns that turn up at random past 2.5 km. Bring armour, a cannon or mines.",
}

var main
var index := 0
var _hinted := -1
var counts := {}      # event counters: salvaged, ore, built, raiders, outposts, floated, drones
var base_research := -1
var finished := false
var beyond := 0          # markers passed beyond the terminus (every 5 km)
var index2 := 0          # the end-game chain's current goal
const BEYOND_STEP := 5000.0
var _t := 0.0

func count(k: String, n: int = 1) -> void:
	counts[k] = int(counts.get(k, 0)) + n

func current() -> Array:
	return GOALS[index] if index < GOALS.size() else []

func progress(g: Array) -> float:
	match String(g[2]):
		"east":
			return maxf(0.0, float(counts.get("max_x", 0.0)))
		"researched":
			# tree technologies (old saves) and parts learned by reverse engineering both count
			return float(main.research.done.size() - maxi(0, base_research)) + float(maxi(0, main.research.known.size() - (Research.START_KNOWN.size() if main.research.salvage else 0)))
		"workbench":
			return 1.0 if main.camp.parts.any(func(p): return String(p.t).begins_with("workbench")) else 0.0
		"base":
			return 1.0 if main.get("mobile_base") != null and main.mobile_base.get("ok", false) else 0.0
	return float(counts.get(String(g[2]), 0))

func tick(dt: float) -> void:
	if base_research < 0:
		base_research = main.research.done.size()
	var st: Dictionary = main.sim.vehicle_state()
	if not st.is_empty():
		counts["max_x"] = maxf(float(counts.get("max_x", 0.0)), float(st.pos.x))
	_t += dt
	if _t < 0.5 or (index >= GOALS.size() and not finished):
		return
	_t = 0.0
	if finished:
		_beyond_tick()
		_beyond_goals()
		return
	# reaching the terminus closes the opening chain whatever goals are still open, and opens the end-game ones
	if float(counts.get("max_x", 0.0)) >= END_X and index < GOALS.size() - 1:
		index = GOALS.size() - 1
	var g := current()
	if _hinted != index:
		_hinted = index
		if HINTS.has(g[0]) and index > 0:
			main.hud.toast(HINTS[g[0]], 9.0)
	if progress(g) >= float(g[3]):
		_complete(g)

func _complete(g: Array) -> void:
	var rew: Dictionary = g[4]
	var bits := []
	for k in rew:
		main.econ.cargo[k] = int(main.econ.cargo.get(k, 0)) + int(rew[k])
		bits.append("+%d %s" % [rew[k], Catalog.item_name(k)])
	index += 1
	if g[0] == "end":
		finished = true
		main.hud.toast("The old rail terminus. The Ironroad runs on east without end, harder the further you go; or start New Game+ from the menu.", 9.0)
		main.hud.banner = ["THE OLD RAIL TERMINUS", "%d km driven · %d technologies · %d outposts razed" % [int(counts.get("max_x", 0.0) / 1000.0), main.research.done.size(), int(counts.get("outposts", 0))], 8.0]
		return
	main.hud.toast("Goal done: %s%s" % [g[1].get_slice(":", 0).get_slice(" (", 0), ("  (" + ", ".join(bits) + ")") if bits.size() > 0 else ""])

func _beyond_goals() -> void:
	if index2 >= GOALS_BEYOND.size():
		return
	var g: Array = GOALS_BEYOND[index2]
	if progress(g) >= float(g[3]):
		var bits := []
		for k in g[4]:
			main.econ.cargo[k] = int(main.econ.cargo.get(k, 0)) + int(g[4][k])
			bits.append("+%d %s" % [g[4][k], Catalog.item_name(k)])
		index2 += 1
		main.hud.toast("End-game goal done: %s  (%s)" % [String(g[1]).get_slice(":", 0).get_slice(" (", 0), ", ".join(bits)], 7.0)
		if index2 >= GOALS_BEYOND.size():
			main.hud.banner = ["MASTER OF THE WASTES", "every end-game goal done · %d km driven" % int(counts.get("max_x", 0.0) / 1000.0), 8.0]

## beyond the terminus the road goes on: a marker every 5 km, each paying more than the last
func next_marker() -> float:
	return END_X + BEYOND_STEP * (beyond + 1)

func _beyond_tick() -> void:
	if float(counts.get("max_x", 0.0)) >= next_marker():
		beyond += 1
		var rew := {"steel_plate": 20 + 10 * beyond, "copper_wire": 10 + 5 * beyond}
		for k in rew:
			main.econ.cargo[k] = int(main.econ.cargo.get(k, 0)) + rew[k]
		main.hud.toast("The open road: %d km marker  (+%d steel plate, +%d copper wire)" % [int(next_marker() / 1000.0) - 5, rew.steel_plate, rew.copper_wire], 6.0)

## the line under the minimap
func status() -> String:
	if (finished or index >= GOALS.size()) and index2 < GOALS_BEYOND.size():
		var g2: Array = GOALS_BEYOND[index2]
		var p2 := progress(g2)
		var t2 := float(g2[3])
		var prog2 := ("  %d / %d m" % [int(minf(p2, t2)), int(t2)]) if g2[2] == "east" else (("  %d / %d" % [int(minf(p2, t2)), int(t2)]) if t2 > 1.0 else "")
		return "END-GAME %d/%d · %s%s" % [index2 + 1, GOALS_BEYOND.size(), g2[1], prog2]
	if finished or index >= GOALS.size():
		return "THE OPEN ROAD · next marker %d km · %d km driven%s" % [int(next_marker() / 1000.0), int(counts.get("max_x", 0.0) / 1000.0), ("  · New Game+ %d" % main.ng_level) if main.ng_level > 0 else ""]
	var g := current()
	var p := progress(g)
	var tgt := float(g[3])
	var prog := ""
	if g[2] == "east":
		prog = "  %d / %d m" % [int(minf(p, tgt)), int(tgt)]
	elif tgt > 1.0:
		prog = "  %d / %d" % [int(minf(p, tgt)), int(tgt)]
	return "GOAL %d/%d · %s%s%s" % [index + 1, GOALS.size(), g[1], prog, _pointer(g)]

## where the goal's target is, from the rig: "  · wreck 40 m ahead"
func _pointer(g: Array) -> String:
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty():
		return ""
	var x: float = st.pos.x
	var best := INF
	var what := ""
	match String(g[0]):
		"salvage":
			for w in main.wrecks.list:
				if w.kind in ["field", "raider", "cache", "outpost"] and Wrecks.has_loot(w) and absf(w.x - x) < absf(best):
					best = w.x - x
			what = "nearest wreck"
		"outpost", "outposts3":
			for o in main.combat.outposts:
				if not o.dead and absf(o.x - x) < absf(best):
					best = o.x - x
			what = "nearest outpost"
		"lake":
			for l in main.sim.lakes_between(x - 3000.0, x + 6000.0):
				var c: float = (l.x0 + l.x1) * 0.5
				if absf(c - x) < absf(best):
					best = c - x
			what = "nearest lake"
	if what == "" or best == INF:
		return ""
	return "  · %s %d m %s" % [what, int(absf(best)), "ahead" if best >= 0.0 else "back"]

func to_save() -> Dictionary:
	return {"index": index, "counts": counts, "base": base_research, "finished": finished, "beyond": beyond, "index2": index2}

func from_save(d: Dictionary) -> void:
	index = int(d.get("index", 0))
	counts = d.get("counts", {})
	base_research = int(d.get("base", -1))
	finished = bool(d.get("finished", false))
	beyond = int(d.get("beyond", 0))
	index2 = int(d.get("index2", 0))
