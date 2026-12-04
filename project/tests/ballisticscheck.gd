extends SceneTree
## bullets fly straight; lobbed weapons (mortars, grenades, bolts, spears, harpoons, water, bombs, mines) arc and
## fall; enemy shots fly straight; the weapon panel's AUTO switch toggles autofire.
## Run: godot --headless --path project --script res://tests/ballisticscheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("BALLISTICS PASS  " if ok else "BALLISTICS FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		for t in ["pp_mortar", "pp_grenade_launcher", "pp_ballista", "pp_spear_rack", "pp_harpoon", "pp_water_cannon", "pp_mine_dropper"]:
			if Catalog.parts.has(t):
				_check(WeaponFx.lobbed(t), "%s is lobbed" % t)
		for t in ["pp_gatling", "pp_mg", "pp_twin_mg", "pp_heavy_cannon", "pp_long_cannon", "pp_railgun", "pp_laser_turret", "pp_rocket_pod"]:
			if Catalog.parts.has(t):
				_check(not WeaponFx.lobbed(t), "%s fires straight" % t)
		var c = main.combat
		c.bullets.clear()
		var hi := Vector2(main.sim.vehicle_state().pos.x, main.sim.surface_height(main.sim.vehicle_state().pos.x) + 60.0)
		c.bullets.append({"pos": hi, "vel": Vector2(30, 0), "life": 1.0, "own": true, "dmg": 0.0, "big": false, "target": null, "grav": false, "look": "tracer"})
		c.bullets.append({"pos": hi, "vel": Vector2(30, 0), "life": 1.0, "own": true, "dmg": 0.0, "big": false, "target": null, "grav": true, "look": "mortar"})
		c._shoot(hi + Vector2(0, 5), Vector2(-25, 0), 1.0, false, 0.0)
		var straight: Dictionary = c.bullets[0]
		var lob: Dictionary = c.bullets[1]
		var enemy: Dictionary = c.bullets[c.bullets.size() - 1]
		for k in 30:
			c._update_bullets(1.0 / 60.0)
		_check(absf(straight.pos.y - hi.y) < 0.001, "a bullet flies level (dropped %.3f m)" % (hi.y - straight.pos.y))
		_check(lob.pos.y < hi.y - 0.5, "a lobbed round falls (dropped %.2f m)" % (hi.y - lob.pos.y))
		_check(absf(enemy.vel.y) < 0.001 and not enemy.grav, "an enemy bullet flies straight")
		var a0: bool = c.autofire
		main.weapon_panel.toggle_auto()
		_check(c.autofire != a0, "the AUTO switch toggles autofire")
		print("BALLISTICS OK" if fails.is_empty() else "BALLISTICS FAILED (%d failures)" % fails.size())
		quit()
	return false
