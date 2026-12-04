extends SceneTree
## road content: warlord bosses guard 5 km and drop rich loot; outposts come in fortress and depot variants;
## wrecks carry their biome's materials and better parts further east; sandstorms spoil enemy aim; rockfall drops
## boulders in the mountains; volcanic vents scorch the rig. Run: godot --headless --path project --script res://tests/contentcheck.gd
var main: Node
var f := 0
var fails := []
var vent_x := NAN
var hp0 := 0.0

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	var c = main.combat
	if f == 10:
		var vs := {}
		for k in range(4, 80):
			var o: Dictionary = c.outpost_for(k)
			vs[o.variant] = vs.get(o.variant, 0) + 1
		_check(vs.get("fortress", 0) > 0 and vs.get("depot", 0) > 0, "outposts come as fortresses and depots too %s" % vs)
		_check(vs.get("stronghold", 0) > 0, "past 10 km some are raider strongholds %s" % vs)
		# buried stashes on cave floors, hidden until seen
		main.wrecks.ensure(8000.0)
		var stashes: Array = main.wrecks.list.filter(func(w): return w.kind == "stash")
		_check(stashes.size() >= 3, "buried stashes lie on cave floors along the way (%d in 8 km)" % stashes.size())
		if stashes.size() > 0:
			var sw: Dictionary = stashes[0]
			var depth: float = main.sim.surface_height(sw.x) - float(sw.y)
			_check(depth > 4.0 and not main.sim.is_solid(Vector2(sw.x, float(sw.y) + 0.5)), "a stash sits in open cave %.0f m down" % depth)
			_check(not main.sim.is_revealed(Vector2(sw.x, float(sw.y) + 0.3)), "it stays hidden until the ground there is seen")
			main.sim.reveal(Vector2(sw.x, float(sw.y) + 0.3), 3.0)
			_check(main.sim.is_revealed(Vector2(sw.x, float(sw.y) + 0.3)), "radar or digging reveals it")
		var dx: float = main.dev_find_biome("desert")
		var w: Dictionary = main.wrecks.make_wreck(dx, "field", 2)
		var desert := ["saltpeter", "copper_ore", "sand"]
		var any := false
		for k in 12:
			var ww: Dictionary = main.wrecks.make_wreck(dx + k * 37.0, "field", 2)
			for m in desert:
				if ww.mats.has(m):
					any = true
		_check(any, "desert wrecks carry desert materials")
		var near: Dictionary = main.wrecks.make_wreck(100.0, "field", 2)
		var far: Dictionary = main.wrecks.make_wreck(15000.0, "field", 2)
		_check(far.mats.scrap_metal > near.mats.scrap_metal, "wrecks are richer further east (%d vs %d scrap)" % [far.mats.scrap_metal, near.mats.scrap_metal])
		main.events._storm_left = 30.0
		main.events.storm = 1.0
		_check(c._storm_spread() > 2.5, "a sandstorm spoils enemy aim (x%.1f spread)" % c._storm_spread())
		main.events._storm_left = 0.0
		main.events.storm = 0.0
		main.dev_teleport(4900.0)
	if f == 30:
		c.dev_encounter("warlord")
	if f == 60:
		var boss: Array = c.raiders.filter(func(r): return r.has("boss"))
		_check(boss.size() == 1 and boss[0].max >= 140.0, "a warlord encounter rolls in (random past 2.5 km)")
		if boss.size() > 0:
			boss[0].hp = 0.0
	if f == 70:
		_check(main.road_log.counts.get("warlords", 0) == 1, "killing it counts for the Road Log")
		var wl: Array = main.wrecks.list.filter(func(w): return w.kind == "warlord")
		_check(wl.size() == 1 and wl[0].parts.size() >= 2, "it leaves a war rig full of salvage")
		var mx: float = main.dev_find_biome("mountains")
		main.dev_teleport(mx)
		main.sim.set_vehicle_velocity(Vector2(4, 0))
		main.events._rock_next = 0.0
	if f == 74:
		main.sim.set_vehicle_velocity(Vector2(4, 0))
	if f == 80:
		_check(main.events._rocks.size() >= 2, "rockfall drops boulders ahead in the mountains")
		# a vent on volcanic ground
		var vx: float = main.dev_find_biome("volcanic")
		for i in range(int(vx / main.events.VENT_STEP), int(vx / main.events.VENT_STEP) + 400):
			var x: float = main.events._vent_at(i)
			if not is_nan(x) and main.sim.biome_at(x) == "volcanic":
				vent_x = x
				break
		_check(not is_nan(vent_x), "volcanic ground has vents")
		if not is_nan(vent_x):
			main.dev_teleport(vent_x)
		hp0 = _hp()
	if f == 200:
		_check(_hp() < hp0 - 1.0, "a vent scorches the rig over it (%.1f -> %.1f HP)" % [hp0, _hp()])
		# encounter kinds: back to easy ground, then roll each in
		c.dev_clear()
		main.dev_teleport(4900.0)
		var early := {}
		for i in 300:
			early[c._roll_encounter(400.0)] = true
		_check(not early.has("convoy") and not early.has("swarm") and early.has("raiders") and early.has("scouts"), "the encounter roll opens heavier kinds with distance (near the start: %s)" % [early.keys()])
	if f == 210:
		c.dev_encounter("rammers")
		c.dev_encounter("scouts")
		c.dev_encounter("convoy")
		c.dev_encounter("swarm")
		c.dev_encounter("survivors")
	if f == 212:
		var kinds := {}
		for r in c.raiders:
			kinds[String(r.get("kind", ""))] = int(kinds.get(String(r.get("kind", "")), 0)) + 1
		_check(kinds.has("rammer") and kinds.has("scout") and kinds.has("gunner"), "rammers, scouts and a convoy's gun truck roll in %s" % [kinds])
		_check(c.drones.size() >= 5, "a drone swarm is a cloud of drones (%d)" % c.drones.size())
		_check(c.survivors.size() == 1 and main.wrecks.list.any(func(w): return w.kind == "cache" and absf(w.x - float(c.survivors[0].x)) < 1.0), "survivors leave a salvage cache ahead")
		var ref: Vector2 = main.sim.vehicle_state().com
		ram_d0 = INF
		for r in c.raiders:
			if r.kind == "rammer":
				ram_d0 = minf(ram_d0, absf(r.pos.x - ref.x))
			if r.kind == "scout" and not scout_hurt:
				r.hp = r.max * 0.4
				scout_hurt = true
				scout_id = r.id
		main.combat.set_process(true)
	if f == 300:
		var ref: Vector2 = main.sim.vehicle_state().com
		var d := INF
		for r in c.raiders:
			if r.kind == "rammer":
				d = minf(d, absf(r.pos.x - ref.x))
		var heading: Array = c.raiders.filter(func(r): return r.kind == "rammer" and signf(r.dir) == signf(ref.x - r.pos.x))
		_check(d < ram_d0 - 1.5 or not heading.is_empty() or c.raiders.filter(func(r): return r.kind == "rammer").is_empty(), "rammers charge at the rig (%.0f -> %.0f m, %d heading in)" % [ram_d0, d, heading.size()])
		var hurt: Array = c.raiders.filter(func(r): return r.id == scout_id)
		_check(hurt.is_empty() or hurt[0].flee, "a hurt scout breaks off and runs")
		c.dev_clear()
		c.dev_encounter("ambush")
	if f == 304:
		var amb: Array = c.raiders.filter(func(r): return r.get("ambush", false))
		_check(amb.size() >= 2, "an ambush waits ahead on the high ground (%d raiders)" % amb.size())
		# a blizzard: gusts lean on the rig and spoil enemy aim
		main.events.blizzard = true
		main.events._rain_left = 40.0
		main.events.rain = 1.0
		main.events._update_rain(0.1, "tundra")
		_check(absf(main.events.gust) > 0.0 and c._storm_spread() > 1.5, "a blizzard gusts (%.1f m/s2) and spoils aim (x%.1f)" % [main.events.gust, c._storm_spread()])
		main.events.blizzard = false
		main.events.rain = 0.0
		var rx: float = main.sim.vehicle_state().pos.x
		main.events.dev_devil(rx + 2.0, 0.0)
		main.events._update_devils(0.1, "desert", main.sim.vehicle_state())
		_check(absf(main.events._devil_push) > 1.0, "a dust devil over the rig shoves it (%.1f m/s2)" % main.events._devil_push)
		main.darkness = 0.0
		var wd: float = c._enc_weight(["raiders", 36.0, 0.0])
		main.darkness = 1.0
		var wn: float = c._enc_weight(["raiders", 36.0, 0.0])
		_check(wn > wd, "raiders come more often at night (%.0f vs %.0f)" % [wn, wd])
		main.darkness = 0.0
		c.dev_clear()
		c._revenge(main.sim.vehicle_state().com, Vector2(4, 0))
		_check(c.raiders.size() >= 3 and c.raiders.any(func(r): return r.kind == "gunner"), "a revenge squad is big and brings a gun truck (%d)" % c.raiders.size())
		c.dev_clear()
		var rp: Vector2 = main.sim.vehicle_state().com
		var tw: Dictionary = main.wrecks.make_wreck(rp.x + 70.0, "field", 3)
		main.wrecks.list.append(tw)
		c._spawn_encounter("scavengers", rp, Vector2(4, 0))
		var sc: Array = c.raiders.filter(func(r): return r.get("scavenge") != null)   # (the nearest wreck ahead: maybe not ours)
		_check(sc.size() == 2, "scavengers race the rig to the wreck ahead (%d)" % sc.size())
		if sc.size() > 0:
			sc[0]["loot_mats"] = {"scrap_metal": 9}
			var n0: int = main.wrecks.list.size()
			c.kill_raider(sc[0], true)
			_check(main.wrecks.list.size() > n0 and main.wrecks.list.any(func(w): return int(w.mats.get("scrap_metal", 0)) >= 9 and w.kind == "raider"), "a dead scavenger drops the salvage it stole")
		print("CONTENTCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false

var ram_d0 := INF
var scout_hurt := false
var scout_id := -1

func _hp() -> float:
	var t := 0.0
	for p in main.parts:
		t += float(p.get("hp_left", Parts.def(p.t).hp))
	return t
