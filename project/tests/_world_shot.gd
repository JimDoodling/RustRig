extends SceneTree
## dev: the game itself in a few lands, each at several spots and zooms, for reviewing the backdrops, foreground and
## atmospherics. -- --out=<dir> [--lands=forest,desert] [--night] [--zooms=0.6,1,1.6] [--step=37]
## Each land: find it, teleport there, show its backdrop theme, then three spots `step` m apart, each at every zoom.
## Writes <dir>/<land>_<spot>_z<zoom>.png
var main: Node
var f := 0
var out := "."
var lands: Array = ["forest", "desert", "grassland", "tundra", "jungle", "volcanic"]
var zooms: Array = [0.6, 1.0, 1.6]
var night := false
var step := 37.0
var shots: Array = []     # [land, x, spot, zoom]
var k := -1
var t_next := 0
var x0 := {}
var wild: Array = []       # --wild=boar,ox,...: one of each spawned beside the rig at every spot

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--lands="):
			lands = Array(a.substr(8).split(","))
		elif a.begins_with("--zooms="):
			zooms = Array(a.substr(8).split(",")).map(func(s): return float(s))
		elif a.begins_with("--step="):
			step = float(a.substr(7))
		elif a.begins_with("--wild="):
			wild = Array(a.substr(7).split(","))
		elif a == "--night":
			night = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _hide_panels() -> void:
	for c in main.get_tree().root.find_children("*", "Control", true, false):
		if c is Control and c != main.hud and c.visible and c.size.x > 600.0:
			c.visible = false

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		if main.get("trade") != null:
			main.trade.set_process(false)
		for land in lands:
			var x: float = main.dev_find_biome(land)
			if is_nan(x):
				print("WORLD no ", land)
				continue
			for s in 3:
				for z in zooms:
					shots.append([land, x + s * step, s, z])
		t_next = 30
	if f < 30 or f < t_next:
		return false
	if k >= 0 and f == t_next:
		_hide_panels()
		var sh: Array = shots[k]
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%d_z%.1f.png" % [out, sh[0], sh[2], sh[3]])
		print("WORLD %s spot %d zoom %.1f theme %s biome %s" % [sh[0], sh[2], sh[3], main.sky.theme, main.sky.biome])
	k += 1
	if k >= shots.size():
		quit()
		return false
	var s2: Array = shots[k]
	var prev: Array = shots[k - 1] if k > 0 else []
	if prev.is_empty() or prev[1] != s2[1]:
		main.dev_teleport(float(s2[1]))
		t_next = f + 110
		if not wild.is_empty():
			main.wildlife.animals.clear()
			for i in wild.size():
				main.wildlife.spawn(String(wild[i]), float(s2[1]) + 4.0 + i * 2.6, 1)
	else:
		t_next = f + 30
	main.zoom = float(s2[3])
	if night:
		main.set("day_t", 0.0)
	return false
