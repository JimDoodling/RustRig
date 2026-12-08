class_name RigCheck
extends RefCounted
## Works out what on a rig is really held on, from where things are and nothing else: a part is held if it
## touches a tube (or a part that is held), a wheel station if its arm and its coilover are both welded to
## a tube and the coilover fits between its eyes, a shaft if it runs from a gearbox to wheels that are held.
## Whatever is not held stays behind in the garage.

const TOUCH := 0.02           # m: this close is touching
const LEAST_LEVERAGE := 0.2   # a coilover that sees less than this share of the wheel's travel holds nothing up

var parts := PackedStringArray()     # for each placed part: "" if it is held, else why not
var stations := PackedStringArray()  # for each station: "" if it is held, else why not
var shafts := PackedStringArray()    # for each station: "" if its shaft is sound or it has none, else why not
var panels := PackedStringArray()    # for each panel: "" if it is held, else why not
var _model: RigModel   # the rig as it was built: a bend in the field does not unbolt anything
var _given: RigModel


func _init(model: RigModel) -> void:
	_given = model
	_model = model if model.straight.is_empty() else model.as_built()
	_check_parts()
	_check_stations()
	_check_shafts()
	_check_panels()


## A rig needs a frame before it can be put on the ground at all.
func can_drive() -> bool:
	return not _model.tubes.is_empty()


## In plain words: what is not held, and what the rig as it stands cannot do.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	if _model.tubes.is_empty():
		out.append("No frame yet. Weld some tubes.")
		return out
	var names := _model.station_names()
	for i in parts.size():
		if parts[i] != "":
			out.append("%s: %s." % [_model.catalog.part(_model.parts[i]["part"])["name"], parts[i]])
	for i in stations.size():
		if stations[i] != "":
			out.append("%s wheels: %s." % [names[i], stations[i]])
	for i in shafts.size():
		if shafts[i] != "":
			out.append("Shaft to the %s wheels: %s." % [names[i].to_lower(), shafts[i]])
	for i in panels.size():
		if panels[i] != "":
			out.append("Panel %d: %s." % [i + 1, panels[i]])
	var held := held_copy()
	var driveline := RigDriveline.new(held)
	if held.stations.is_empty():
		out.append("No wheels: it will sit on its frame.")
	if driveline.engine.is_empty():
		out.append("No engine: it will only roll.")
	elif driveline.shafts.is_empty() and not held.stations.is_empty():
		out.append("No shaft from the gearbox to a wheel: the engine drives nothing.")
	return out


## The rig with everything that is not held taken off: the rig that goes out of the garage door.
func held_copy() -> RigModel:
	var out := _given.copy()
	for i in range(stations.size() - 1, -1, -1):
		if stations[i] != "":
			out.stations.remove_at(i)
			out.forget_straight("stations", i)
		elif shafts[i] != "":
			out.stations[i]["shaft"] = null
	for i in range(parts.size() - 1, -1, -1):
		if parts[i] != "":
			out.parts.remove_at(i)
			out.forget_straight("parts", i)
	for i in range(panels.size() - 1, -1, -1):
		if panels[i] != "":
			out.panels.remove_at(i)
			out.forget_straight("panels", i)
	return out


func _check_parts() -> void:
	var fitted := _model.fitted()
	var held: Array[bool] = []
	held.resize(_model.parts.size())
	var reach := _model.tube_radius() + TOUCH
	for piece in fitted:
		if touches_a_tube(RigModel.rect_of(piece).grow(reach)):
			held[piece["of"]] = true
	var found_more := true
	while found_more:  # and whatever touches something that is held
		found_more = false
		for piece in fitted:
			if held[piece["of"]]:
				continue
			for other in fitted:
				if held[other["of"]] and RigModel.rect_of(piece).grow(TOUCH).intersects(RigModel.rect_of(other), true):
					held[piece["of"]] = true
					found_more = true
					break
	for ok in held:
		parts.append("" if ok else "touches no tube")


# A panel is held if a tube runs along or across it: an edge within a weld's reach of a tube, or a tube
# passing behind the sheet.
func _check_panels() -> void:
	var reach := _model.tube_radius() + TOUCH
	for panel in _model.panels:
		var outline: PackedVector2Array = panel["points"]
		var held := false
		for i in _model.tubes.size():
			var ends := _model.tube_ends(i)
			if Geometry2D.is_point_in_polygon(ends[0], outline) or Geometry2D.is_point_in_polygon(ends[1], outline):
				held = true
			for k in outline.size():
				var a := outline[k]
				var b := outline[(k + 1) % outline.size()]
				var closest := Geometry2D.get_closest_points_between_segments(a, b, ends[0], ends[1])
				if closest[0].distance_to(closest[1]) <= reach:
					held = true
					break
			if held:
				break
		panels.append("" if held else "touches no tube")


func _check_stations() -> void:
	for i in _model.stations.size():
		var station := _model.stations[i]
		var shock := _model.coilover_of(i)
		var length := _model.shock_length(i)
		var why := ""
		if not _model.is_on_tube(station["arm_pivot"]):
			why = "the arm's pivot is not on a tube"
		elif not _model.is_on_tube(station["shock_top"]):
			why = "the coilover's top mount is not on a tube"
		elif length > shock["extended"]:
			why = "the coilover cannot reach its mount (%.2f m away, it is %.2f m fully out)" % [length, shock["extended"]]
		elif length < shock["compressed"] + shock["bump_stop"]:
			why = "the coilover is squashed flat (%.2f m to its mount, it needs %.2f m)" % [length, shock["compressed"] + shock["bump_stop"]]
		elif SpringFit.leverage(_model, i) < LEAST_LEVERAGE:
			why = "the coilover lies along the arm and cannot hold it up"
		stations.append(why)


func _check_shafts() -> void:
	var driveline := RigDriveline.new(_model)
	for i in _model.stations.size():
		var bends: Variant = _model.stations[i]["shaft"]
		var why := ""
		if bends == null:
			pass
		elif stations[i] != "":
			why = "the wheels are not held on the rig"
		elif driveline.gearbox.is_empty() or parts[driveline.gearbox["of"]] != "":
			why = "there is no engine on the rig to turn it"
		elif driveline.spare.has(i):
			why = "one shaft from the gearbox can turn only one axle"
		else:
			for bend: Vector2 in bends:
				if not _model.is_on_tube(bend):
					why = "a bend has no tube to hang its bearing on"
		shafts.append(why)


## True if any tube of the frame crosses or lies in a box.
func touches_a_tube(rect: Rect2) -> bool:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in _model.tubes.size():
		var ends := _model.tube_ends(i)
		if rect.has_point(ends[0]) or rect.has_point(ends[1]):
			return true
		for k in 4:
			if Geometry2D.segment_intersects_segment(ends[0], ends[1], corners[k], corners[(k + 1) % 4]) != null:
				return true
	return false
