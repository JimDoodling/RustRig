class_name CarriedRig
extends RefCounted
## A rig carried on another, strapped down. To the rig that carries it it is one more part: put on and moved
## about in the garage's Parts tool, held if it touches a tube (or a part that does), and on a drive so much
## weight where it stands. Its part is made here from the rig's own file, which the carrying rig's file keeps
## whole (a placed part's "rig"), so the rig carried is the rig as it was when it was put on, whatever is
## done to the one on the shelf afterwards. A carried rig carries no rig itself.

const PART := "carried_"           # what the id of a carried rig's part begins with
const STRAP := Color("d9a521")     # webbing
const STRAP_WIDE := 0.035          # m
const STRAP_FOOT := 1.12           # a strap comes down to the deck this many tyre radii either side of the hub

static var _rigs := {}   # the rig behind each part made, by the part's id


## Put a rig (its file's contents) on the catalogue's shelf as a part to be carried, and say the part's id.
## The same rig gets the same part. "" for something that is no rig to carry: nothing to it but air.
static func stock(catalog: PartsCatalog, data: Dictionary) -> String:
	var plain := alone(data)
	if not RigFile.faults(plain, catalog, true).is_empty():
		return ""
	var id := PART + str(JSON.stringify(plain, "", true).hash())
	if catalog.has("parts", id) and _rigs.has(id):
		return id
	var rig := RigModel.new(catalog)
	rig.read(plain)
	var box := outline(rig)
	if box.size.x < RigModel.SHORTEST_TUBE or box.size.y < RigModel.SHORTEST_TUBE:
		return ""
	var weights := RigWeights.new(rig, RigDriveline.new(rig))
	var middle := box.get_center()
	_rigs[id] = rig
	catalog.add_part(id, {
		"name": "%s, carried" % rig.name, "mass": weights.mass, "size": [box.size.x, box.size.y],
		"carried": plain, "middle": [middle.x, middle.y], "mass_at": [weights.centre.x - middle.x, weights.centre.y - middle.y],
		"fitted_only": true, "paints": false,
		"about": "Strapped down where it stands. It rides as so much weight on this rig: %.1f m long, %.1f m tall. F turns it end for end." % [box.size.x, box.size.y],
	})
	return id


## True for a part that is a rig carried.
static func is_one(def: Dictionary) -> bool:
	return def.has("carried")


## A rig's file with any rig it carries itself left off: a carried rig carries nothing.
static func alone(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	out.erase("trailer")   # nor tows one
	var kept := []
	for placed: Variant in out.get("parts", []):
		if placed is Dictionary and not placed.has("rig") and not String(placed.get("part", "")).begins_with(PART):
			kept.append(placed)
	out["parts"] = kept
	return out


## The space a rig takes up standing as drawn, in its own frame: its frame, its wheels, its parts and panels.
static func outline(rig: RigModel) -> Rect2:
	var points := PackedVector2Array()
	var radius := rig.tube_radius()
	for key in rig.nodes:
		points.append(rig.nodes[key] - Vector2(radius, radius))
		points.append(rig.nodes[key] + Vector2(radius, radius))
	for i in rig.stations.size():
		var tyre: float = rig.tyre_of(i)["radius"]
		points.append(rig.stations[i]["hub"] - Vector2(tyre, tyre))
		points.append(rig.stations[i]["hub"] + Vector2(tyre, tyre))
	for piece in rig.fitted():
		if piece["id"] != RigModel.DRIVER:   # nobody sits in a rig that is carried
			var room := RigModel.rect_of(piece)
			points.append(room.position)
			points.append(room.end)
	for panel in rig.panels:
		points.append_array(panel["points"])
	if points.is_empty():
		return Rect2()
	var box := Rect2(points[0], Vector2.ZERO)
	for point in points:
		box = box.expand(point)
	return box


## The picture of a carried rig for the piece it is on the carrying rig: the rig standing as drawn, nobody
## in the seat, a strap over each wheel down to the deck, its body riding on its springs (CarriedBounce).
static func picture(piece: Dictionary) -> Node2D:
	var rig: RigModel = _rigs.get(piece["id"])
	if rig == null:
		return null
	var made := CarriedBounce.new()   # its body rides on its own springs as the deck under it moves
	made.position = ViewSpace.local(piece["at"])
	if piece["flip"]:
		made.scale.x = -1.0
	var stands := Node2D.new()
	stands.position = -ViewSpace.local(JsonFile.vec(piece["def"]["middle"]))
	made.add_child(stands)
	var view := RigView.new()
	stands.add_child(view)
	view.setup(rig, ViewSpace.new())
	view.show_bodies(RigPhysics.design_pose(rig))
	view.seat_driver(false)
	made.setup(rig, view, piece["at"] + RigModel.mirrored(JsonFile.vec(piece["def"]["mass_at"]), piece["flip"]), piece["flip"])
	for i in rig.stations.size():
		var hub: Vector2 = rig.stations[i]["hub"]
		var tyre: float = rig.tyre_of(i)["radius"]
		var strap := Line2D.new()
		strap.width = STRAP_WIDE * ViewSpace.PIXELS_PER_METRE
		strap.default_color = STRAP
		strap.joint_mode = Line2D.LINE_JOINT_ROUND
		var over := tyre + 0.5 * STRAP_WIDE
		strap.add_point(ViewSpace.local(hub + Vector2(-STRAP_FOOT * tyre, -tyre)))
		for step in 13:   # over the top of the tyre, from where the strap meets it to where it leaves it
			strap.add_point(ViewSpace.local(hub + Vector2.from_angle(lerpf(PI * 0.86, PI * 0.14, step / 12.0)) * over))
		strap.add_point(ViewSpace.local(hub + Vector2(STRAP_FOOT * tyre, -tyre)))
		stands.add_child(strap)
		for side in [1.0, -1.0]:   # the ratchet buckle on one side, a plain hook on the other, each on the deck
			var foot := ViewSpace.local(hub + Vector2(side * STRAP_FOOT * tyre, -tyre))
			var leaves := ViewSpace.local(hub + Vector2.from_angle(PI * 0.14 if side > 0.0 else PI * 0.86) * over)
			var buckle := StrapRatchet.new()
			buckle.hook_only = side < 0.0
			buckle.position = foot
			buckle.rotation = (leaves - foot).angle()
			buckle.scale = Vector2.ONE * 1.3   # a big one, as for a vehicle: a 25 cm handle
			stands.add_child(buckle)
	return made
