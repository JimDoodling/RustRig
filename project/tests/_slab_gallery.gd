extends SceneTree
## dev: every part the game draws itself (no painted art), in a grid on a magenta backdrop, to spot slabs/plates under
## parts.   godot --path project -s tests/_slab_gallery.gd -- --out=<prefix> [--filter=<substring>] [--page=N]
var f := 0
var out := ""
var filt := ""
var page := 0
var v: VehicleView
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--filter="): filt = a.substr(9)
		elif a.begins_with("--page="): page = int(a.substr(7))
	var bg := ColorRect.new()
	bg.color = Color(0.85, 0.3, 0.6)
	bg.size = Vector2(1600, 900)
	root.add_child(bg)
	v = VehicleView.new()
	root.add_child(v)
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		Catalog.ensure()
		var ids: Array = Catalog.parts.keys()
		ids.sort()
		var pick := []
		for t in ids:
			var d: Dictionary = Parts.def(t)
			if d.role == "" or d.has("wheel_r") or d.role == "track":
				continue
			if d.stats.has("art") or d.stats.has("gun_rig"):
				continue
			if filt != "" and not (filt in String(t) or filt == String(d.role) or filt == String(d.sub)):
				continue
			pick.append(t)
		var cell := 130.0
		var cols := 12
		var per := cols * 6
		var th := []
		var lab := []
		for i in range(page * per, mini(pick.size(), (page + 1) * per)):
			var t: String = pick[i]
			var d: Dictionary = Parts.def(t)
			var k := i - page * per
			var s: float = (cell - 22.0) / maxf(float(d.w), float(d.h)) / Parts.PG
			var sz := Vector2(d.w, d.h) * Parts.PG * s
			var o := Vector2((k % cols) * cell + 6.0 + (cell - 12.0 - sz.x) * 0.5, (k / cols) * (cell + 10.0) + 6.0 + (cell - 12.0 + sz.y) * 0.5)
			th.append({"t": t, "origin": o, "s": s, "alpha": 1.0})
			var l := Label.new()
			l.text = t
			l.add_theme_font_size_override("font_size", 11)
			l.position = Vector2((k % cols) * cell + 2.0, (k / cols) * (cell + 10.0) + cell - 6.0)
			root.add_child(l)
		print("GALLERY total=%d page=%d" % [pick.size(), page])
		v.thumbs = th
		v.queue_redraw()
	if f == 30:
		root.get_viewport().get_texture().get_image().save_png(out + "_p%d.png" % page)
		quit()
	return false
