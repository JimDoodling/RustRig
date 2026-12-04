extends SceneTree
## dev: a preset card thumbnail (and a full shot). godot --path project --resolution 1600x900 -s tests/_preset_thumb.gd -- --preset=<id> --out=<prefix>
var main: Node
var f := 0
var out := ""
var pid := "preset_bastion"
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--preset="):
			pid = a.substr(9)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var d: Dictionary = Catalog._json("res://art/rig/presets/%s.json" % pid)
		var P := []
		for r in d.parts:
			P.append({"t": r.id, "x": int(r.x), "y": int(r.y), "rot": 0})
		main.parts = P
		main.dev_free_build = true
		main.set("mode", "build")
		main._rebuild()
	if f == 70 or f == 110 or f == 118:
		main.build_panel.visible = false
		main.build_panel.modulate = Color(1, 1, 1, 0)
	if f == 120:
		var img: Image = main.rig_snapshot()
		print("THUMB ", img.get_size() if img else "none")
		if img:
			img.convert(Image.FORMAT_RGBA8)
			var s: float = minf(440.0 / img.get_width(), 176.0 / img.get_height())
			img.resize(maxi(1, int(img.get_width() * s)), maxi(1, int(img.get_height() * s)), Image.INTERPOLATE_LANCZOS)
			var c := Image.create(440, 176, false, Image.FORMAT_RGBA8)
			c.fill(Color(0, 0, 0, 0))
			c.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((440 - img.get_width()) / 2, (176 - img.get_height()) / 2))
			c.save_png("res://art/rig/presets/%s.png" % pid)
		root.get_viewport().get_texture().get_image().save_png(out + "_" + pid + ".png")
		quit()
	return false
