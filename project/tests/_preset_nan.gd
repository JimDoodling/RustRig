extends SceneTree
## dev: load every preset (from the cab and from on foot), leave build mode and step it; report any NaN
var main: Node
var f := 0
var presets: Array = []
var k := 0
var foot := false
var phase := 0
var t0 := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _fin(v) -> bool:
	return v is Vector2 and is_finite(v.x) and is_finite(v.y)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_free_build = true
		for id in Catalog.nodes:
			main.research.done[id] = true
		presets = main.preset_picker.presets
		print("PNAN presets %d" % presets.size())
	if f < 30:
		return false
	if k >= presets.size():
		if not foot:
			foot = true
			k = 0
		else:
			quit()
			return false
	match phase:
		0:
			if foot and main.mode == "drive":
				main._key_event(KEY_E)
			main._key_event(KEY_B)
			var e: Dictionary = presets[k]
			var wr: Array = e.get("welds", [])
			var r: String = main.load_preset(PresetPicker.rows(e), e.name, wr)
			main._key_event(KEY_B)
			if foot and main.mode == "foot":
				main._key_event(KEY_E)
			phase = 1
			t0 = f
		1:
			var st: Dictionary = main.sim.vehicle_state()
			var ps: Dictionary = main.sim.player_state()
			var bad: bool = not st.is_empty() and not _fin(st.get("pos"))
			if bad or f - t0 > 90:
				print("PNAN %s %s foot=%s mass %.0f pos %s %s" % ["BAD" if bad else "ok ", presets[k].name, foot, float(st.get("mass", 0)), st.get("pos"), "" if not bad else str(main.parts.map(func(p): return p.t))])
				k += 1
				phase = 0
	return false
