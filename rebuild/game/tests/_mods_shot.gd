extends SceneTree
## Dev probe: a picture of the map's "Mods and sharing" screen, with a few mods made for it in a folder of
## its own. xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_mods_shot.gd -- --out=/tmp/mods.png

const MODS := "user://mods_shot"

var _main: Node
var _frames := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		Mods.home = { "folder": MODS, "folders": PackedStringArray([MODS]), "maker_file": MODS.path_join("maker.json"), "build": "shot", "catalog": _main.catalog,
				"off_file": MODS.path_join("mods_off.json"), "order_file": MODS.path_join("mods_order.json") }
		DirAccess.make_dir_recursive_absolute(MODS)
		Mods.keep_maker("Jim")
		Mods.share_rig(_main.rig, "Jim", MODS, null, "shot")
		Mods.share_obstacles([Obstacles.shared().kinds[0]], Obstacles.shared().kinds[0]["name"], "Jim", MODS, "shot")
		Mods.share_settings(_main.own_settings(), "Jim's outback tune", "Jim", MODS, "shot")
		for kit: Array in [["sam.big_tyres", "Big tyres", "Sam", { "tyres": { "mud_40": { "like": "mud_37", "name": "40 in mud terrain", "radius": 0.508 } },
				"parts": { "i6_hot": { "like": "i6_49", "name": "Hot six", "mass": 260 } } }], ["sam.desert_pack", "Desert pack", "Sam", {}]]:
			DirAccess.make_dir_recursive_absolute(MODS.path_join(kit[0]))
			FileAccess.open(MODS.path_join(kit[0]).path_join("mod.json"), FileAccess.WRITE).store_string(JSON.stringify({ "format": 1, "id": kit[0], "name": kit[1], "author": kit[2] }))
			FileAccess.open(MODS.path_join(kit[0]).path_join("parts.json"), FileAccess.WRITE).store_string(JSON.stringify(kit[3]))
		Mods.turn("sam.desert_pack", false)
		var old_rig: Dictionary = _main.rig.as_built().to_data(true)   # an old mod whose rig needs a part this game lacks: flagged outdated
		old_rig["name"] = "Rocket buggy"
		old_rig["parts"].append({ "part": "kim.rocket", "at": [0.0, 0.0], "flip": false })
		DirAccess.make_dir_recursive_absolute(MODS.path_join("kim.old_buggy/rigs"))
		FileAccess.open(MODS.path_join("kim.old_buggy/mod.json"), FileAccess.WRITE).store_string(JSON.stringify({ "format": 1, "id": "kim.old_buggy", "name": "Old buggy", "author": "Kim", "game": "a1b2c3d" }))
		FileAccess.open(MODS.path_join("kim.old_buggy/rigs/rocket.json"), FileAccess.WRITE).store_string(JSON.stringify(old_rig))
		Mods.keep_order(PackedStringArray(["sam.big_tyres", "kim.old_buggy"]))
		DirAccess.make_dir_recursive_absolute(MODS.path_join("broken_one"))
		FileAccess.open(MODS.path_join("broken_one/mod.json"), FileAccess.WRITE).store_string("{ not a mod")
		_main.planner.mods_screen.bring_up()
	if _frames == 8:
		var out := "/tmp/mods.png"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--out="):
				out = arg.trim_prefix("--out=")
		root.get_texture().get_image().save_png(out)
		for id in DirAccess.get_directories_at(MODS):
			for sub in DirAccess.get_directories_at(MODS.path_join(id)):
				for file in DirAccess.get_files_at(MODS.path_join(id).path_join(sub)):
					DirAccess.remove_absolute(MODS.path_join(id).path_join(sub).path_join(file))
				DirAccess.remove_absolute(MODS.path_join(id).path_join(sub))
			for file in DirAccess.get_files_at(MODS.path_join(id)):
				DirAccess.remove_absolute(MODS.path_join(id).path_join(file))
			DirAccess.remove_absolute(MODS.path_join(id))
		DirAccess.remove_absolute(MODS.path_join("maker.json"))
		DirAccess.remove_absolute(MODS.path_join("mods_off.json"))
		DirAccess.remove_absolute(MODS)
		return true
	return false
