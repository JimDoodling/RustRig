extends SceneTree
## screenshots of the painted backdrop in each biome the world reaches: teleport, settle, shoot
##   godot --path project --resolution 1600x900 -s tests/_backdrop_shot.gd -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var biomes := ["jungle", "grassland"]
var k := -1
var t0 := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
	if f >= 40 and f == t0:
		root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, biomes[k]])
		print("BACKDROP %s theme %s" % [biomes[k], main.sky.theme])
	if f >= 40 and f >= t0:
		k += 1
		if k >= biomes.size():
			quit()
			return false
		var x: float = main.dev_find_biome(biomes[k])
		# step region by region until the backdrop there is a wet one
		for tries in 40:
			if is_nan(x) or SkyView.theme_for(biomes[k], x) in ["marsh", "swamp"]: break
			x += SkyView.REGION_M
		if is_nan(x):
			print("BACKDROP no %s" % biomes[k])
			t0 = f + 1
			return false
		main.dev_teleport(x)
		t0 = f + 150
	return false
