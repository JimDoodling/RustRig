extends SceneTree
## a contact sheet of every weapon look, close up: muzzle flash at the left, the round in flight, the impact on the right
##   godot --path project --resolution 1500x900 -s tests/_proj_sheet.gd -- --shot=<png> [--t=0.05] [--what=ground|metal|air]
var shot := ""
var tt := 0.05
var what := "ground"
var f := 0
var canvas: Node2D
const COLS := 4
const CW := 375.0
const CH := 180.0
const S := 70.0   # px per metre
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
		elif a.begins_with("--t="): tt = float(a.substr(4))
		elif a.begins_with("--what="): what = a.substr(7)
	canvas = Sheet.new()
	canvas.tt = tt
	canvas.what = what
	root.add_child(canvas)
func _process(_d: float) -> bool:
	f += 1
	if f == 6 and shot != "":
		root.get_viewport().get_texture().get_image().save_png(shot)
	if f >= 8:
		quit()
	return false

class Sheet extends Node2D:
	var tt := 0.05
	var what := "ground"
	var cells: Array = []   # [look id, fx, bullet]
	var puff: GradientTexture2D
	func _ready() -> void:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.75))
		puff = GradientTexture2D.new()
		puff.gradient = g
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(1.0, 0.5)
		for id in WeaponFx.LOOKS:
			var fx := WeaponFx.new()
			var L: Dictionary = WeaponFx.look(id)
			var dir := Vector2(1, 0.08).normalized()
			var spd := 30.0
			var b := {"pos": Vector2(2.6, 0.55), "vel": dir * spd, "life": 0.3, "own": not String(id).begins_with("enemy"), "look": id}
			fx.fire(id, Vector2(0.3, 0.4), dir, Vector2.ZERO)
			var hit := {"pos": Vector2(4.6, 0.0), "vel": Vector2(1, -0.5).normalized() * spd, "look": id, "own": true}
			fx.impact(hit, Vector2(4.6, 0.0), what)
			# the round's own trail over the last few frames
			for k in 6:
				var tb := b.duplicate()
				tb.pos = b.pos - b.vel * 0.016 * (6 - k)
				fx.trail(tb, 0.016)
			var t := 0.0
			while t < tt:
				fx.step(0.016)
				t += 0.016
			cells.append([id, fx, b])
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1500, 900), Color("8a9aa8"))
		var font := ThemeDB.fallback_font
		for i in cells.size():
			var c: Array = cells[i]
			var o := Vector2((i % COLS) * CW, (i / COLS) * CH)
			draw_rect(Rect2(o + Vector2(2, 2), Vector2(CW - 4, CH - 4)), Color("b8a888"))
			draw_rect(Rect2(o + Vector2(2, CH * 0.72), Vector2(CW - 4, CH * 0.28 - 2)), Color("7a5a3a"))
			draw_string(font, o + Vector2(8, 18), String(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.BLACK)
			# world: origin on the ground line, 70 px a metre, y up
			draw_set_transform(o + Vector2(10, CH * 0.72), 0.0, Vector2(S, -S))
			draw_rect(Rect2(Vector2(0.0, 0.0), Vector2(0.5, 0.35)), Color("4a4640"))
			draw_rect(Rect2(Vector2(0.15, 0.36), Vector2(0.35, 0.08)), Color("2a2824"))
			(c[1] as WeaponFx).draw(self, [c[2]], puff)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
