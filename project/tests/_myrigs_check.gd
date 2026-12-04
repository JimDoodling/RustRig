extends SceneTree
## your own builds in the preset picker: save the current rig (with a weld part), it lists first with a thumbnail, it
## loads back with its weld part, and Delete (twice) removes it; screenshots the picker with the saved build
##   godot --path project --resolution 1600x900 -s tests/_myrigs_check.gd -- --out=<png>
var main: Node
var f := 0
var out := ""
var mine_ok := false
var edit_ok := false
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://my_rigs.json"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		for id in Catalog.nodes:
			main.research.done[id] = true
		main.dev_free_build = true
	if f == 40:
		main._key_event(KEY_B)
		var pp: PresetPicker = main.preset_picker
		var e: Dictionary = pp.presets.filter(func(p): return p.name == "Hook Rig")[0]
		main.load_preset(PresetPicker.rows(e), e.name)
		main.welds.append({"t": "pp_armor_sign", "x": 4.0, "y": 3.0, "a": 20.0, "flip": false, "layer": 1, "hp_left": 50.0})
		main.vehicle_view.welds = main.welds
	if f == 90:
		var pp: PresetPicker = main.preset_picker
		pp.open()
		pp.save_current()
	if f == 100:
		var pp: PresetPicker = main.preset_picker
		var mine: Dictionary = pp.presets[0]
		print("MYRIGS saved '%s' first=%s mine=%s parts=%d welds=%d thumb=%s" % [mine.name, pp.presets[0] == mine, mine.get("mine", false), mine.rows.size(), mine.welds.size(), FileAccess.file_exists(String(mine.thumb))])
	if f == 120:
		root.get_viewport().get_texture().get_image().save_png(out)
		var pp: PresetPicker = main.preset_picker
		# load a ready-made one, then load ours back: the weld part returns
		var other: Dictionary = pp.presets.filter(func(p): return p.name == "Rust Hauler")[0]
		main.load_preset(PresetPicker.rows(other), other.name)
		var w0: int = main.welds.size()
		pp.sel = 0
		pp._load()
		print("MYRIGS loaded back: welds %d -> %d, parts %d" % [w0, main.welds.size(), main.parts.size()])
		pp.open(); pp.sel = 0
		pp._delete_sel(); pp._delete_sel()
		var left: int = pp.mine.size()
		var pp2 := PresetPicker.new(); pp2._load_mine()
		print("MYRIGS after delete: mine %d, on disk %d" % [left, pp2.mine.size()])
		mine_ok = left == 0 and pp2.mine.size() == 0 and main.welds.size() == 1
		# edit a ready-made rig: load Rust Hauler, add a weld part, Save over
		var rh: int = -1
		for i in pp.presets.size():
			if pp.presets[i].name == "Rust Hauler": rh = i
		main.load_preset(PresetPicker.rows(pp.presets[rh]), "Rust Hauler")
		main.welds.append({"t": "pp_armor_hood", "x": 3.0, "y": 3.0, "a": -10.0, "flip": false, "layer": 1, "hp_left": 50.0})
		pp.sel = rh
		pp.save_over()
	if f == 150:
		var pp: PresetPicker = main.preset_picker
		var e: Dictionary = pp.presets[pp.sel]
		var pp3 := PresetPicker.new(); pp3.builtin = pp.builtin; pp3._load_mine()
		var e3: Array = pp3.presets.filter(func(p): return p.name == "Rust Hauler")
		print("MYRIGS edited ready-made: %s edited=%s welds=%d, kept on disk=%s" % [e.name, e.get("edited", false), e.get("welds", []).size(), e3.size() == 1 and e3[0].get("edited", false)])
		edit_ok = e.get("edited", false) and e3.size() == 1 and e3[0].get("edited", false)
		root.get_viewport().get_texture().get_image().save_png(out.replace(".png", "_edit.png"))
		# Delete twice: back to the original; Delete twice again: hidden; Restore: back
		pp._delete_sel(); pp._delete_sel()
		var back: bool = not pp.presets[pp.sel].get("edited", false) and pp.presets[pp.sel].name == "Rust Hauler"
		var n0: int = pp.presets.size()
		pp._delete_sel(); pp._delete_sel()
		var hid: bool = pp.presets.size() == n0 - 1
		pp.restore_hidden()
		var res: bool = pp.presets.size() == n0
		print("MYRIGS original back %s, hidden %s, restored %s" % [back, hid, res])
		print("MYRIGSCHECK " + ("OK" if mine_ok and edit_ok and back and hid and res else "FAIL"))
		quit()
	return false
