extends SceneTree
## dev: every animal in a row on the grassland by day, walking on the spot (their gait advanced by hand, the herd AI
## off), shot at a few points of the stride; and the soaring vulture mid-beat.
##   godot --path project --resolution 1600x900 -s tests/_wild_shot.gd -- --out=<dir> [--speed=2.0] [--zoom=2.2]
## Writes <dir>/wild_<k>.png
var main: Node
var f := 0
var out := "."
var speed := 2.0
var zoom := 2.2
const KINDS := ["ox", "boar", "wolf", "dog", "rat", "lizard", "beetle", "scorpion", "snake"]
var x0 := 0.0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--speed="):
			speed = float(a.substr(8))
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(dt: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var x: float = main.dev_find_biome("grassland")
		main.dev_teleport(x)
		x0 = x
	if f < 20:
		return false
	main.day_t = 0.0
	main.foreground.trees_front.visible = false
	main.zoom = zoom
	if f == 120:
		main.wildlife.set_process(false)
		main.wildlife.animals.clear()
		var px: float = x0 - 7.5
		for k in KINDS:
			var g: Array = main.wildlife.spawn(k, px, 1)
			for a in g:
				a.pos = Vector2(px, main.sim.surface_height(px))
				a.dir = 1.0
			px += 1.6 if k != "ox" else 2.4
		var v: Array = main.wildlife.spawn("vulture", x0 + 5.0, 1)
		for a in v:
			a.pos = Vector2(x0 + 6.0, main.sim.surface_height(x0) + 5.0)
	if f > 120:
		for a in main.wildlife.animals:
			if a.kind != "vulture":
				a.vel = Vector2(speed, 0.0)
				a.gait = fmod(float(a.get("gait", 0.0)) + dt * speed / (WorldArt.height("wild", a.kind) * 1.6), 1.0)
			else:
				a.vel = Vector2(1.0, 0.0)
		main.wildlife._t += dt
		main.wildlife.queue_redraw()
	for s in [160, 167, 174, 181]:
		if f == s:
			for c in main.get_tree().root.find_children("*", "Control", true, false):
				if c is Control and c != main.hud and c.visible and c.size.x > 600.0:
					c.visible = false
			root.get_viewport().get_texture().get_image().save_png("%s/wild_%d.png" % [out, (s - 160) / 7])
	if f > 182:
		quit()
	return false
