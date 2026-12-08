class_name Loading
## Puts a load on a rig and takes it off. A piece of freight is a part like any other (it weighs on the
## frame and is drawn). It rides where the driver put it in the garage; a piece they have not placed is put
## where it rides lowest: resting on whatever is highest under it, behind the seat if there is room there,
## on top of the pieces already loaded if there is not.

const STEP := 0.05          # m between the spots tried along the rig, and between the columns looked down
const CLEAR_OF_SEAT := 0.3  # m a piece is kept behind the driver


## Put these parts (each a piece of freight: Haulage.pieces) on the rig. places: where the driver has put
## each, in the same order ([x, y, turned round], as places() gives them); a piece with none, or with
## anything else there, is put where the loaders would.
static func put_on(rig: RigModel, pieces: PackedStringArray, places: Array = []) -> void:
	for n in pieces.size():
		var place: Variant = places[n] if n < places.size() else null
		if place is Array and place.size() == 3:
			rig.add_part(pieces[n], Vector2(place[0], place[1]), bool(place[2]))
		else:
			rig.add_part(pieces[n], _place_for(rig, JsonFile.vec(rig.catalog.part(pieces[n])["size"])), false)


## Where each piece of freight rides on a rig, in the order it was put on: [x, y, turned round] each. held:
## for each of the rig's parts "" if it is held on (RigCheck.parts); a piece that is not held has [] for
## its place, and goes back where the loaders would put it.
static func places(rig: RigModel, held := PackedStringArray()) -> Array:
	var out := []
	for i in rig.parts.size():
		var placed := rig.parts[i]
		if rig.catalog.part(placed["part"]).get("freight", false):
			out.append([placed["at"].x, placed["at"].y, placed["flip"]] if i >= held.size() or held[i] == "" else [])
	return out


## The pieces of freight on a rig, in the order they were put on.
static func pieces_on(rig: RigModel) -> PackedStringArray:
	var out := PackedStringArray()
	for placed in rig.parts:
		if rig.catalog.part(placed["part"]).get("freight", false):
			out.append(placed["part"])
	return out


## Take every piece of freight off the rig. True if there was any.
static func take_off(rig: RigModel) -> bool:
	var any := false
	for i in range(rig.parts.size() - 1, -1, -1):
		if rig.catalog.part(rig.parts[i]["part"]).get("freight", false):
			rig.parts.remove_at(i)
			rig.forget_straight("parts", i)
			any = true
	return any


## The freight on a rig: { kg, at }: what it weighs and where its weight is centred, in the rig's frame.
static func carried(rig: RigModel) -> Dictionary:
	var kg := 0.0
	var moment := Vector2.ZERO
	for placed in rig.parts:
		var def := rig.catalog.part(placed["part"])
		if def.get("freight", false):
			kg += float(def["mass"])
			moment += (placed["at"] as Vector2) * float(def["mass"])
	return { "kg": kg, "at": moment / kg if kg > 0.0 else Vector2.ZERO }


# Where the middle of a piece this size comes to rest.
static func _place_for(rig: RigModel, size: Vector2) -> Vector2:
	var from := INF
	var to := -INF
	for key in rig.nodes:
		from = minf(from, rig.nodes[key].x)
		to = maxf(to, rig.nodes[key].x)
	if from > to:
		return Vector2(0.0, size.y / 2.0)
	var boxes: Array[Rect2] = []
	var seat_x := INF
	for piece in rig.fitted():
		boxes.append(RigModel.rect_of(piece))
		if piece["id"] == RigModel.DRIVER:
			seat_x = piece["at"].x
	var tops := PackedFloat32Array()   # the highest thing in each column along the rig; -INF where there is nothing
	var columns := ceili((to - from) / STEP) + 1
	for n in columns:
		tops.append(_top(rig, boxes, from + n * STEP))
	var across := maxi(1, ceili(size.x / STEP))   # columns a piece covers
	var middle := (from + to) / 2.0
	var best := Vector2(middle, size.y / 2.0)
	for behind: bool in [true, false]:   # behind the seat first; anywhere along the rig if nothing there will bear it
		var best_rest := INF
		for n in maxi(1, columns - across):
			var left := from + n * STEP
			if behind and left + size.x > seat_x - CLEAR_OF_SEAT:
				break
			var rest := -INF
			for k in range(n, mini(n + across + 1, columns)):
				rest = maxf(rest, tops[k])
			if rest == -INF:
				continue
			var centre := left + size.x / 2.0
			if rest < best_rest - 0.005 or (rest < best_rest + 0.005 and absf(centre - middle) < absf(best.x - middle)):
				best_rest = rest
				best = Vector2(centre, rest + size.y / 2.0)
		if best_rest < INF:
			break
	return best


# The top of the highest tube, part or panel in the column at x; -INF if the column is empty.
static func _top(rig: RigModel, boxes: Array[Rect2], x: float) -> float:
	var top := -INF
	var radius := rig.tube_radius()
	for i in rig.tubes.size():
		var ends := rig.tube_ends(i)
		var low := minf(ends[0].x, ends[1].x)
		var high := maxf(ends[0].x, ends[1].x)
		if x < low - radius or x > high + radius:
			continue
		var share := clampf((x - ends[0].x) / (ends[1].x - ends[0].x), 0.0, 1.0) if high - low > 1e-6 else 0.0
		top = maxf(top, (maxf(ends[0].y, ends[1].y) if high - low <= 1e-6 else lerpf(ends[0].y, ends[1].y, share)) + radius)
	for box in boxes:
		if x >= box.position.x and x <= box.end.x:
			top = maxf(top, box.end.y)
	for panel in rig.panels:
		var outline: PackedVector2Array = panel["points"]
		for k in outline.size():
			var a := outline[k]
			var b := outline[(k + 1) % outline.size()]
			if x >= minf(a.x, b.x) and x <= maxf(a.x, b.x):
				top = maxf(top, maxf(a.y, b.y) if absf(b.x - a.x) <= 1e-6 else lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	return top
