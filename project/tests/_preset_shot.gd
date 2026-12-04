extends SceneTree
## screenshots of the preset picker, then of the rig after loading the picked preset
##   godot --path project --resolution 1600x900 -s tests/_preset_shot.gd -- --pick=N --out=<prefix>
var main: Node
var f := 0
var out := ""
var pick := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--pick="):
			pick = int(a.substr(7))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		for id in Catalog.nodes:
			main.research.done[id] = true
	if f == 60:
		main._key_event(KEY_B)
		main.preset_picker.open()
		main.preset_picker.scroll = maxi(0, pick - 2)
		main.preset_picker.sel = pick
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_picker.png")
		print("PRESETSHOT needs (no free build): ", main.preset_needs(PresetPicker.rows(main.preset_picker.presets[pick])))
		main.dev_free_build = true
		main.preset_picker._load()
		print("PRESETSHOT loaded %d parts, picker open %s" % [main.parts.size(), main.preset_picker.visible])
	if f == 170:
		root.get_viewport().get_texture().get_image().save_png(out + "_loaded.png")
		quit()
	return false
