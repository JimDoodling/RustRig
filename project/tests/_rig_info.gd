extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("user://ironroad_save.dat"), ProjectSettings.globalize_path("user://ironroad_probe.dat"))
		main.save_path = "user://ironroad_probe.dat"
		main.load_game()
	if f == 60:
		var kg := 0.0
		var kw := 0.0
		var nm := 0.0
		for p in main._sim_parts():
			kg += float(p.get("mass", 0))
			kw += float(p.get("power", 0))
			nm += float(p.get("torque", 0))
			if float(p.get("power", 0)) > 0 or float(p.get("mass", 0)) > 300:
				print("RIG part %s mass %.0f kW %.0f torque %.0f" % [p.get("t"), float(p.get("mass", 0)), float(p.get("power", 0)), float(p.get("torque", 0))])
		print("RIG total parts %.0f kg, cargo %.0f kg, %.0f kW, torque %.0f" % [kg, main.econ.cargo_mass(), kw, nm])
		print("RIG cargo ", main.econ.cargo)
		print("RIG gearbox ", main.sim.gearbox_state())
		quit()
	return false
