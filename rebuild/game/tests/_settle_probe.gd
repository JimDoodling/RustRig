extends SceneTree
## Dev probe: throw a seated body many ways onto flat ground, a 35 degree bank and a 1 m face; how long until it
## lies still (8 = never), and how high it bounces after first touching the ground (a sound body barely does).
## godot --headless --path . -s tests/_settle_probe.gd
const TICK := 1.0 / 120.0
const SITTING := { "size": 0.78, "hips": [0.0, 0.0], "back_deg": 8, "hands": [0.45, 0.2], "feet": [0.75, -0.35] }

class Land extends GroundSource:
	var kind := 0
	func height(x: float) -> float:
		if kind == 1 and x > 2.0:
			return (x - 2.0) * 0.7
		if kind == 2 and x > 2.0:
			return 1.0
		return 0.0

func _initialize() -> void:
	var never := 0
	var total := 0.0
	var worst_bounce := 0.0
	var n := 0
	for kind in 3:
		var land := Land.new()
		land.kind = kind
		var ground := FrontGround.new(RigSim.new(), land, SoilTable.load_file("res://data/soils.json"))
		for vx in [-6.0, 5.0, 12.0, 21.0]:
			for vy in [-10.0, -2.0, 3.0]:
				for h in [0.8, 3.0]:
					var body := Ragdoll.new()
					var v := Vector2(vx, vy)
					var start := 1.0 + (land.height(1.0) if kind == 1 else 0.0)
					body.go_limp(SeatedBody.pose(SITTING, 0.0, 0.0, 0.0), Vector2(start, h), 0.0, 1.0, func(_at: Vector2) -> Vector2: return v, TICK)
					var t := 8.0
					var touch_y := NAN
					var top := -INF
					var fastest := 0.0
					for k in roundi(10.0 / TICK):
						body.step(ground, TICK)
						fastest = maxf(fastest, body.speed(TICK).length())
						if body.touched and is_nan(touch_y):
							touch_y = body.hips().y - land.height(body.hips().x)
						if not is_nan(touch_y):
							top = maxf(top, body.hips().y - land.height(body.hips().x))
						if body.still_for >= Ragdoll.STILL_FOR:
							t = k * TICK
							break
					var bounce := top - touch_y
					worst_bounce = maxf(worst_bounce, bounce)
					n += 1
					if t >= 8.0:
						never += 1
					total += t
					print("ground %d v %s h %.1f: %s bounce %.2f m, fastest %.1f m/s (start %.1f)" % [kind, v, h, "never" if t >= 8.0 else "%.1f s" % t, bounce, fastest, v.length()])
	print("never settled: %d of %d, mean %.1f s, worst bounce %.2f m" % [never, n, total / n, worst_bounce])
	quit()
