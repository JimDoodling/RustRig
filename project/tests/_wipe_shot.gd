extends SceneTree
## dev: a backdrop theme change caught part way: the incoming set sweeping in over the outgoing one behind a soft,
## noise-eroded edge (shaders/backdrop_layer.gdshader), SkyView alone at daylight.
##   godot --path project --resolution 1600x900 -s tests/_wipe_shot.gd -- --out=<dir> [--pairs=dunes:redrock,pinewood:jungle]
## Writes <dir>/wipe_<from>_<to>_<pct>.png at 30% and 60% of the way through.
var sky: SkyView
var out := "."
var pairs: Array = [["dunes", "redrock"], ["pinewood", "jungle"], ["tundra", "snowpeaks"]]
var jobs: Array = []   # [from, to, fade]
var f := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--pairs="):
			pairs = []
			for p in a.substr(8).split(","):
				pairs.append(Array(p.split(":")))
	for p in pairs:
		for fd in [0.3, 0.6]:
			jobs.append([p[0], p[1], fd])
	sky = SkyView.new()
	root.add_child(sky)

func _process(_d: float) -> bool:
	f += 1
	if f < 10:
		return false
	var k: int = (f - 10) / 6
	if k >= jobs.size():
		quit()
		return false
	var j: Array = jobs[k]
	sky.theme_override = j[1]
	sky.biome = "desert"
	sky.theme = j[1]
	sky._prev_theme = j[0]
	sky._fade = j[2]
	sky.cam_x = 52000.0
	if (f - 10) % 6 == 5:
		root.get_viewport().get_texture().get_image().save_png("%s/wipe_%s_%s_%d.png" % [out, j[0], j[1], int(j[2] * 100)])
	return false
