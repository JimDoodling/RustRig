extends SceneTree
## dev: the winch hooks a roadside tree and a boulder (foreground verge pieces). Prints WANCHOR lines
var main: Node
var f := 0
var found := {}
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.research.salvage = false
		for id in Catalog.nodes:
			main.research.done[id] = true
		main.dev_free_build = true
		main._key_event(KEY_B)
		var e: Dictionary = {"id": "preset_strongbox", "name": "Strongbox", "json": "preset_strongbox.json"}
		main.load_preset(PresetPicker.rows(e), e.name)
	if f == 60:
		main._key_event(KEY_B)
	if f == 80:
		# find a tree and a boulder on the verge somewhere ahead
		for x0 in range(0, 40000, 400):
			main.dev_teleport(float(x0) + 5.0)
			main.sky.biome = main.sim.biome_at(float(x0) + 200.0)
			if x0 % 4000 == 0:
				var gx: float = float(x0) + 50.0
				print("WANCHOR probe %d %s %s" % [x0, main.sky.biome, main.sim.ground_material(Vector2(gx, main.sim.surface_height(gx) - 0.15))])
			for front in [true, false]:
				for s in main.foreground.slots(front, x0, x0 + 400):
					var k: String = "boulder" if s.rock else "tree"
					if not found.has(k):
						found[k] = s
			if found.size() == 2:
				break
		print("WANCHOR found %s" % [found.keys()])
	if f > 80 and f % 60 == 0 and not found.is_empty():
		var k: String = found.keys()[0]
		var s: Dictionary = found[k]
		found.erase(k)
		main.dev_teleport(float(s.x) - 7.0)
		main.sky.biome = main.sim.biome_at(float(s.x))
		set_meta("pending", [k, s])
	if f > 80 and f % 60 == 30 and has_meta("pending"):
		var pk: Array = get_meta("pending")
		remove_meta("pending")
		var s: Dictionary = pk[1]
		var st: Dictionary = main.sim.vehicle_state()
		var ws: Array = st.get("winches", [])
		if ws.is_empty():
			print("WANCHOR no winch")
			quit()
			return false
		var aim: Vector2 = Vector2(float(s.x), float(s.g) + 0.6) if not s.rock else Vector2(float(s.x), float(s.g) - 0.9 + float(s.h) * 0.45)
		print("WANCHOR %s at %s, anchor_at says '%s', winch at %s" % [pk[0], aim, main.foreground.anchor_at(aim), ws[0].origin])
		main.mouse_override = aim
		main._fire_winch()
		print("WANCHOR attached=%s toast=%s" % [main.sim.vehicle_state().winches[0].attached, main.hud.get("_toast_text") if main.hud.get("_toast_text") != null else "?"])
		if found.is_empty():
			quit()
	if f > 2000:
		quit()
	return false
