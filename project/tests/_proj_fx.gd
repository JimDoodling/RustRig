extends SceneTree
## every weapon look firing and landing: a row of shooters above the ground, each with one look, firing down-range
##   godot --path project --resolution 1280x720 [--write-movie x.avi --fixed-fps 30] -s tests/_proj_fx.gd -- [--shot=<png>] [--looks=a,b,c]
var main: Node
var f := 0
var shot := ""
var looks: Array = []
var x0 := 0.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
		elif a.begins_with("--looks="): looks = a.substr(8).split(",")
	if looks.is_empty():
		looks = ["tracer", "gatling", "heavy_mg", "autocannon", "shell", "long_shell", "recoilless", "grenade", "flak", "bolt", "spear", "harpoon", "rocket", "laser", "laser_big", "slug", "flame", "water", "enemy"]
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.dev_clear()
		x0 = main.sim.vehicle_state().pos.x - 6.5
	if f > 30:
		main.combat.raiders.clear()
		main.combat.drones.clear()
		var grp: int = (f - 31) / 75
		if grp * 3 >= looks.size():
			quit()
			return false
		for i in range(grp * 3, mini(grp * 3 + 3, looks.size())):
			var L: Dictionary = WeaponFx.look(String(looks[i]))
			var per := 12 if L.kind in ["tracer", "beam", "flame", "water"] else 40
			if (f + i * 3) % per != 0:
				continue
			var x: float = x0 + (i % 3) * 3.0
			var gy: float = main.sim.surface_height(x)
			var at := Vector2(x, main.sim.surface_height(x0 + 3.0) + 4.6 - (i % 3) * 0.9)
			var dir := Vector2(1.0, -0.62).normalized()
			var spd := 34.0
			match String(L.kind):
				"rocket": spd = 15.0
				"flame", "water": spd = 14.0
				"shell": spd = 30.0
				"grenade", "bolt", "harpoon": spd = 24.0
			var life := 0.6 if L.kind in ["flame", "water"] else 2.0
			if looks[i] == "flak":
				life = 0.25
			main.combat.bullets.append({"pos": at, "vel": dir * spd, "life": life, "own": true, "dmg": 0.0, "big": false, "target": null, "spd": spd, "grav": not L.kind in ["beam", "flame", "rocket"], "look": looks[i]})
			main.combat.fx.fire(String(looks[i]), at, dir, Vector2.ZERO)
		main.zoom = 2.2
	if shot != "" and f == 95:
		root.get_viewport().get_texture().get_image().save_png(shot)
	if f >= 2000:
		quit()
	return false
