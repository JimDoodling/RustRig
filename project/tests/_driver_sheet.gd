extends SceneTree
## the driver's movement cycle, every state side by side on a treadmill (pose test, not the sim)
##   godot --path project --resolution 1600x900 [--write-movie x.avi --fixed-fps 30] -s tests/_driver_sheet.gd -- [--shot=<png>] [--frames=300]
var shot := ""
var frames := 300
var f := 0
const STATES := ["idle", "walk", "run", "jump", "climb", "swim", "tread", "shoot", "look", "die"]
const COLS := 5
const CW := 320.0
const CH := 450.0
const S := 150.0
var cells: Array = []
var bg: Node2D
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
		elif a.begins_with("--frames="): frames = int(a.substr(9))
	bg = Bg.new()
	root.add_child(bg)
	for i in STATES.size():
		var c := Cell.new()
		c.kind = STATES[i]
		c.position = Vector2((i % COLS) * CW + CW * 0.5, (i / COLS) * CH + CH * 0.8)
		c.scale = Vector2(S, -S)
		root.add_child(c)
		cells.append(c)
func _process(_d: float) -> bool:
	f += 1
	if shot != "" and f == frames / 2:
		root.get_viewport().get_texture().get_image().save_png(shot)
	if f >= frames:
		quit()
	return false

class Bg extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1600, 900), Color("c9b48e"))
		var font := ThemeDB.fallback_font
		for i in STATES.size():
			var o := Vector2((i % COLS) * CW, (i / COLS) * CH)
			draw_rect(Rect2(o + Vector2(3, 3), Vector2(CW - 6, CH - 6)), Color("d8c8a4") if STATES[i] not in ["swim", "tread"] else Color("7fa6b8"))
			draw_rect(Rect2(o + Vector2(3, CH * 0.8), Vector2(CW - 6, CH * 0.2 - 3)), Color("8a6a44"))
			draw_string(font, o + Vector2(10, 24), STATES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.BLACK)

class Cell extends VehicleView:
	var kind := ""
	var tt := 0.0
	var ps := {}
	func _ready() -> void:
		pass
	func _process(delta: float) -> void:
		tt += delta
		t += delta
		var feet := Vector2(0, 0.72)   # the box centre sits 0.72 m over the feet
		ps = {"pos": feet, "vel": Vector2.ZERO, "grounded": true, "swimming": false}
		rifle_aim = NAN
		rifle_flash = false
		player_climb = false
		look_at = Vector2.INF
		match kind:
			"walk": ps.vel = Vector2(1.6, 0)
			"run": ps.vel = Vector2(5.5, 0)
			"jump":
				var c: float = fmod(tt, 1.6)
				if c > 0.2 and c < 1.0:
					var u: float = c - 0.2
					ps.grounded = false
					ps.vel = Vector2(0.8, 4.0 - 10.0 * u)
					ps.pos = feet + Vector2(0, 4.0 * u - 5.0 * u * u)
			"climb":
				player_climb = true
				ps.vel = Vector2(0, 1.2)
			"swim":
				ps.swimming = true
				ps.grounded = false
				ps.vel = Vector2(2.2, 0)
				ps.pos = feet + Vector2(0, 0.4)
			"tread":
				ps.swimming = true
				ps.grounded = false
				ps.pos = feet + Vector2(0, 0.15)
			"shoot":
				rifle_aim = deg_to_rad(15.0 + 30.0 * sin(tt * 0.9)) if fmod(tt, 8.0) < 4.0 else PI - deg_to_rad(15.0 + 30.0 * sin(tt * 0.9))
				rifle_flash = fmod(tt, 0.3) < 0.05
			"look":
				look_at = ps.pos + Vector2(cos(tt * 0.7) * 3.0, 0.5 + sin(tt * 1.3) * 1.2)
			"die":
				if dying.is_empty() or float(dying.t) > 2.1:
					dying = {"pos": feet, "face": 1.0, "t": 0.0}
		queue_redraw()
	func _draw() -> void:
		if ps.is_empty():
			return
		if kind == "die":
			_draw_dying()
			return
		_draw_player(ps)
		if look_at != Vector2.INF:
			draw_circle(look_at, 0.06, Color(1, 0, 0))
