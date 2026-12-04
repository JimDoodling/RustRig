extends SceneTree
## dev: every painted backdrop with one layer's wrap point (where a strip's end meets its next copy's start) put in the
## middle of the screen, the way the game draws it (SkyView alone, at daylight).
##   godot --path project --resolution 1600x900 -s tests/_wrap_shot.gd -- --out=<dir> [--themes=a,b] [--night]
## Writes <dir>/<theme>_<layer>.png (that layer's join at the screen's centre, marked by a small tick at the top
## edge) and <dir>/<theme>_far2.png (far layer's join a third of the way in).
var sky: SkyView
var out := "."
var themes: Array = []
var jobs: Array = []      # [theme, layer, frac]
var f := 0
var night := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--themes="):
			themes = Array(a.substr(9).split(","))
		if a == "--night":
			night = true
	if themes.is_empty():
		var seen := {}
		for b in SkyView.THEMES:
			for t in SkyView.THEMES[b]:
				seen[t] = true
		themes = seen.keys()
		themes.sort()
	for t in themes:
		for ln in SkyView.LAYERS:
			if ResourceLoader.exists("res://art/backdrop/%s_%s.png" % [t, ln]):
				jobs.append([t, ln, 0.5])
	sky = SkyView.new()
	root.add_child(sky)

## the camera x (px) that puts `layer`'s join at `frac` of the screen's width
func _cam_for(theme: String, layer: String, frac: float) -> float:
	var size: Vector2 = root.get_visible_rect().size
	var tex: Texture2D = load("res://art/backdrop/%s_%s.png" % [theme, layer])
	var pl: Dictionary = SkyView.place(theme, layer, tex.get_size())
	var th: float = size.y * float(pl.height)
	var tw: float = tex.get_width() * th / tex.get_height()
	# shift = cam*par - x*size.x (mod tw); the join is drawn at -shift + tw
	var par: float = SkyView.LAYER_PAR[layer]
	return (tw - size.x * frac + float(pl.get("x", 0.0)) * size.x + tw * 3.0) / par

func _process(_d: float) -> bool:
	f += 1
	var k: int = (f - 10) / 6
	if f < 10:
		return false
	if k >= jobs.size():
		quit()
		return false
	var j: Array = jobs[k]
	var step: int = (f - 10) % 6
	if step == 0:
		sky.theme_override = j[0]
		sky.biome = "desert"
		sky.theme = j[0]
		sky._prev_theme = ""
		sky._fade = 1.0
		sky.night = 1.0 if night else 0.0
		sky.cam_x = _cam_for(j[0], j[1], j[2])
		sky.cam_dy = 0.0
	if step == 5:
		var img := root.get_viewport().get_texture().get_image()
		# a tick where the join is
		var cx := int(img.get_width() * float(j[2]))
		for y in 10:
			for x in range(cx - 1, cx + 2):
				img.set_pixel(x, y, Color(1, 0, 0))
		img.save_png("%s/%s_%s.png" % [out, j[0], j[1]])
	return false
