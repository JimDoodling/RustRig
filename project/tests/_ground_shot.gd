extends SceneTree
## dev: screenshots of the generated ground in several biomes (teleport, settle, drive a little, shoot), and a rig
## rutting mud. godot --path project --resolution 1600x900 -s tests/_ground_shot.gd -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var shots := ["mountains", "desert", "tundra", "jungle", "salt_flats", "volcanic", "forest", "grassland", "overhang", "mud"]
var k := -1
var t0 := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--only="):
			shots = Array(a.substr(7).split(","))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

## a spot in `biome` far enough out, where the ground is interesting (steepest spread of heights nearby)
func _spot(biome: String) -> float:
	var x0: float = main.dev_find_biome(biome)
	if is_nan(x0):
		return NAN
	var best := x0
	var score := -1.0
	for i in 60:
		var x := x0 + i * 15.0
		if main.sim.biome_at(x) != biome:
			continue
		var lo := 1e9
		var hi := -1e9
		for j in 9:
			var h: float = main.sim.surface_height(x - 20.0 + j * 5.0)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		if hi - lo > score:
			score = hi - lo
			best = x
	return best

## a ledge: solid at the top, open air a little under it, ground below that
func _overhang() -> float:
	var x := 400.0
	while x < 60000.0:
		var t: float = main.sim.surface_height(x)
		if main.sim.is_solid(Vector2(x, t - 0.3)) and not main.sim.is_solid(Vector2(x, t - 1.6)) and not main.sim.is_solid(Vector2(x, t - 2.4)) and main.sim.surface_height(x + 12.0) < t - 1.0:
			return x + 12.0
		x += 1.0
	return NAN

func _mud() -> float:
	var x := 600.0
	while x < 60000.0:
		var ok := true
		for j in 6:
			var px := x + j * 5.0
			if main.sim.ground_material(Vector2(px, main.sim.surface_height(px) - 0.15)) != "Mud":
				ok = false
				break
		if ok:
			return x
		x += 7.0
	return NAN

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
	if f >= 40 and f == t0:
		root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, shots[k]])
		var st: Dictionary = main.sim.vehicle_state()
		print("GROUNDSHOT %s at %.0f m ground %s" % [shots[k], st.pos.x, main.sim.ground_material(Vector2(st.pos.x, main.sim.surface_height(st.pos.x) - 0.15))])
		main.sim.set_controls(0.0, false, 0.0)
	if f >= 40 and f >= t0:
		k += 1
		if k >= shots.size():
			quit()
			return false
		var x: float = _mud() if shots[k] == "mud" else (_overhang() if shots[k] == "overhang" else _spot("forest" if shots[k] == "rain" else ("tundra" if shots[k] == "blizzard" else ("desert" if shots[k] == "devil" else shots[k]))))
		if is_nan(x):
			print("GROUNDSHOT no %s" % shots[k])
			t0 = f + 1
			return false
		main.dev_teleport(x)
		t0 = f + 160
		if shots[k] == "blizzard":
			main.events.dev_rain(true)
			main.events.blizzard = true
			main.events.rain = 1.0
		if shots[k] == "devil":
			main.events.dev_devil(x + 9.0, -0.6)
		if shots[k] == "blizzard":
			pass
		elif shots[k] == "rain":
			main.events.dev_rain(true)
			main.events.soak = 0.8   # as after a long shower
			main.events.rain = 1.0
		elif main.events.rain > 0.0:
			main.events.dev_rain(false)
			main.events.soak = 0.0
		if shots[k] == "mud":
			t0 = f + 420
	if shots.size() > k and k >= 0 and shots[k] == "mud" and f > t0 - 330 and f < t0:
		main.sim.set_controls(1.0 if (f / 90) % 2 == 0 else -1.0, false, 0.0)   # rock back and forth, churning ruts
	return false
