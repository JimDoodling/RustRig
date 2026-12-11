extends SceneTree
## Dev probe: pictures of the world globe and of creative drive on the map screen.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_globe_shot.gd -- --no-title --out=/tmp/globe
##   [--look=lon,lat] [--zoom=1.0]   where the globe looks; --creative=seed[,biome[,area]]: an expedition made and laid, the map shown

var _args := {}
var _main: Node
var _frames := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	var planner: RoutePlanner = _main.planner if _main != null else null
	if _frames == 3:
		_main.menu.visible = false
		if _args.has("creative"):
			var parts: PackedStringArray = _args["creative"].split(",")
			planner._creative_box.turn(true)
			planner.creative.maker.take({ "seed": int(parts[0]), "biome": parts[1] if parts.size() > 1 else "any", "area": parts[2] if parts.size() > 2 else "map",
					"length_km": float(_args.get("km", "60")), "twist": _args.get("twist", "winding") })
			planner.creative._show()
			planner.make_expedition(planner.creative.maker)
		else:
			planner.show_globe(true)
			var look: PackedStringArray = _args.get("look", "100,20").split(",")
			planner._globe.look_at_place(float(look[0]), float(look[1]))
			planner._globe.zoom = float(_args.get("zoom", "1.0"))
			if _args.has("hover"):
				var hover: PackedStringArray = _args["hover"].split(",")
				var on := planner._globe.on_screen(float(hover[0]), float(hover[1]))
				var move := InputEventMouseMotion.new()
				move.position = Vector2(on.x, on.y)
				planner._globe._gui_input(move)
	if _frames == 40:
		var image := root.get_texture().get_image()
		image.save_png(_args.get("out", "/tmp/globe") + ".png")
		print("saved")
		quit()
	return false
