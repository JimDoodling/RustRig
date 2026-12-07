class_name ScarArt
extends Node2D
## The scrapes and dents a rig has picked up, drawn over its frame and panels in the rig's own frame: bare
## steel showing through the paint in scratches that run the way the tube does, and on sheet a shadow where
## it has been pushed in.

const BARE := Color(0.8, 0.78, 0.74, 0.92)
const CUT := Color(0.08, 0.07, 0.06, 0.55)
const DENT := Color(0.0, 0.0, 0.0, 0.16)
const SCRATCH_EVERY := 0.035  # m of scar for each scratch in it
const ON_SHEET := 0.32        # a scar on a panel is this wide for its length

var _scars: Array[Dictionary] = []   # { at, along, size, wide } in canvas pixels and radians


func setup(model: RigModel) -> void:
	_scars.clear()
	var tube := model.tube_radius() * ViewSpace.PIXELS_PER_METRE
	for scar in model.scars:
		var size: float = scar["size"] * ViewSpace.PIXELS_PER_METRE
		var at: Vector2 = scar["at"]
		var along: float = scar["along"]
		var panel := model.panel_at(at)
		var on_sheet: bool = panel >= 0 and not model.panels[panel]["behind"]
		var on := model.nearest_on_tubes(at)
		if not on_sheet and on["tube"] >= 0:
			# on a tube the scratches run the way the tube lies now, and none runs off its end
			var ends := model.tube_ends(on["tube"])
			var length := ends[0].distance_to(ends[1])
			var half := minf(scar["size"] * 0.5, length * 0.5)
			at = ends[0].lerp(ends[1], clampf(on["share"], half / length, 1.0 - half / length) if length > 0.0 else 0.0)
			along = (ends[1] - ends[0]).angle()
			size = 2.0 * half * ViewSpace.PIXELS_PER_METRE
		_scars.append({ "at": ViewSpace.local(at), "along": -along, "size": size, "wide": size * ON_SHEET if on_sheet else tube * 0.7, "dent": on_sheet })
	queue_redraw()


func _draw() -> void:
	for scar in _scars:
		var size: float = scar["size"]
		var wide: float = scar["wide"]
		var way := Vector2.from_angle(scar["along"])
		var across := way.orthogonal()
		var at: Vector2 = scar["at"]
		# the same scar always has the same scratches
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(Vector2i(at.round()))
		if scar["dent"]:
			draw_set_transform(at, scar["along"], Vector2(1.0, wide / maxf(size * 0.5, 1.0)))
			draw_circle(Vector2.ZERO, size * 0.5, DENT, true, -1.0, true)
			draw_circle(Vector2(0.0, size * 0.08), size * 0.36, DENT, true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
		for k in 3 + int(scar["size"] / (SCRATCH_EVERY * ViewSpace.PIXELS_PER_METRE)):
			var long := size * dice.randf_range(0.35, 1.0)
			var middle := at + way * dice.randf_range(-0.5, 0.5) * (size - long) + across * dice.randf_range(-1.0, 1.0) * wide
			var turn := way.rotated(dice.randf_range(-0.12, 0.12) if scar["dent"] else dice.randf_range(-0.04, 0.04))
			var from := middle - turn * long * 0.5
			var to := middle + turn * long * 0.5
			draw_line(from + Vector2(0.0, 1.0), to + Vector2(0.0, 1.0), CUT, 1.6, true)
			draw_line(from, to, BARE, dice.randf_range(0.9, 1.8), true)
