extends SceneTree
## dev: the backdrop slot picker swaps two pictures' files and keeps each one's placement -- on a throwaway theme
var s: Control
var f := 0
var dir := ""
var fails := 0
func _initialize() -> void:
	dir = ProjectSettings.globalize_path("res://art/backdrop")
	DirAccess.copy_absolute(dir.path_join("paintedhills_far.png"), dir.path_join("zzslot_far.png"))
	DirAccess.copy_absolute(dir.path_join("paintedhills_mid.png"), dir.path_join("zzslot_mid.png"))
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _ok(what: String, c: bool) -> void:
	print("STUDIO %s %s" % ["ok  " if c else "FAIL", what])
	if not c: fails += 1
func _process(_d: float) -> bool:
	f += 1
	match f:
		5:
			s.auto_reimport = false
			s._open_backdrop("zzslot", "far")
		15:
			var far_size: Vector2i = Vector2i(s.canvas.stage[0].doc.w(), s.canvas.stage[0].doc.h())
			s.set_meta("far_size", far_size)
			s.canvas.stage[0].place.height = 0.4
			_ok("opens far + mid, editing far", s.canvas.stage.size() == 2 and s.canvas.stage[s.canvas.stage_active].name == "far")
			s._bd_set_slot(s.canvas.stage[0], "mid")
		20:
			var st: Array = s.canvas.stage
			var ed: Dictionary = st[s.canvas.stage_active]
			_ok("still editing the same picture, now in mid", ed.name == "mid" and Vector2i(ed.doc.w(), ed.doc.h()) == s.get_meta("far_size"))
			_ok("stage in far, mid order", st[0].name == "far" and st[1].name == "mid")
			_ok("its placement went with it", is_equal_approx(float(ed.place.height), 0.4))
			var im := Image.load_from_file(dir.path_join("zzslot_mid.png"))
			_ok("the file was renamed: zzslot_mid.png is the old far", im.get_size() == s.get_meta("far_size"))
			_ok("no temporary file left", not FileAccess.file_exists(dir.path_join("zzslot__slot_tmp.png")))
			_ok("doc path follows", ed.doc.path.ends_with("zzslot_mid.png"))
		22:
			for n in ["zzslot_far.png", "zzslot_mid.png"]: DirAccess.remove_absolute(dir.path_join(n))
			print("STUDIO slot fails: ", fails)
			quit(1 if fails > 0 else 0)
	return false
