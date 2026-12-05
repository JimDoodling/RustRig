extends SceneTree
## dev: still pictures of a few preset rigs (and the rock crawler) for before/after checks of drawing changes.
## Run with --fixed-fps 60 so every run draws the same frames: -- --out=<prefix>
var main: Node
var f := 0
var out := "/tmp/pshot"
const PRESETS := ["starter", "bench", "crawler"]
var k := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _load(nm: String) -> void:
	if nm == "crawler":
		main.dev_free_build = true
		main._key_event(KEY_B)
		main.frame_builder.load_crawler()
		main._key_event(KEY_B)
		return
	var ps: Array = Parts.new_game_rig() if nm == "new_game" else Parts.starter()
	if nm == "bench":   # the benchmark's 70-part rig
		for y in range(2, 9):
			for x in range(2, 10):
				ps.append({"t": "crate_s_scrap" if (x + y) % 3 else "block_1x1_scrap", "x": x, "y": y, "rot": 0})
		for x in [4, 6, 8]:
			ps.append({"t": "plate_2x1_scrap", "x": x, "y": 0, "rot": 0})
		ps.append({"t": "wheel_salvage_r50", "x": 6, "y": -2, "rot": 0})
		ps.append({"t": "mg_light", "x": 2, "y": 9, "rot": 0})
	for p in ps:
		p["hp_left"] = Parts.def(p.t).hp
	main.parts = ps
	main.dev_free_build = true
	main._rebuild()
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.zoom = 1.6
	if f >= 30 and (f - 30) % 60 == 0:
		if k > 0:
			root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, PRESETS[k - 1]])
		if k >= PRESETS.size():
			quit()
			return false
		_load(PRESETS[k])
		k += 1
	return false
