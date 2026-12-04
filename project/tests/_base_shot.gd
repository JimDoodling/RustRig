extends SceneTree
## dev: a mobile base on jack stands, and a Titan. godot --path project --resolution 1920x1080 -s tests/_base_shot.gd -- --out=<prefix>
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _fp(t: String) -> Vector2i:
	var d := Parts.def(t)
	return Vector2i(int(d.w), int(d.h))
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var P := [{"t": "chassis_24x2_alloy", "x": -14, "y": 0}, {"t": "cab_war_sleeper", "x": 10, "y": 0}]
		for wx in [-13, -7, 0, 6]:
			P.append({"t": "wheel_offroad_r100", "x": wx, "y": -_fp("wheel_offroad_r100").y})
		var deck := [["module_market", -14], ["crew_crew_quarters", -8], ["drone_dock_m", -4], ["smelter_mk2", 0], ["module_fuel_depot", 4]]
		var tops := {}
		for e in deck:
			P.append({"t": e[0], "x": e[1], "y": 2})
			tops[e[0]] = 2 + _fp(e[0]).y
		P.append({"t": "module_water_tower", "x": -13, "y": tops["module_market"]})
		P.append({"t": "module_crane", "x": -8, "y": tops["crew_crew_quarters"]})
		P.append({"t": "module_lookout", "x": 5, "y": tops["module_fuel_depot"]})
		for p in P:
			p["rot"] = 0
		main.parts = P
		main.dev_free_build = true
		main.set("mode", "build")
		main._rebuild()
	if f == 70:
		main.zoom = 0.75
		main.build_panel.visible = false
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_base.png")
		main.set("mode", "drive")
		main._rebuild()
		main.dev_teleport(30000.0)
	if f == 200:
		var x: float = main.sim.vehicle_state().com.x
		var tw: Dictionary = main.combat.spawn_raider(x + 17.0, null, 2.4, "gunner")
		tw["boss"] = 12
		tw["titan"] = true
		tw.cool = 99.0
		tw.hp = 3000.0
		tw.max = 3000.0
	if f > 200:
		main.hud.banner = []
		for r in main.combat.raiders:
			if r.has("titan"):
				main.sim.set_raider_drive(r.id, 0.0)
	if f == 330:
		root.get_viewport().get_texture().get_image().save_png(out + "_titan.png")
		quit()
	return false
