class_name RigModel
extends RefCounted
## A rig as data: frame points, the tubes welded between them, the parts hung on the frame, and the wheel
## stations with the shafts that turn them. It reads and writes rig files (format 1) and can be changed a
## piece at a time. It decides nothing: what holds (RigCheck), what turns what (RigDriveline), what it weighs
## (RigWeights) and how it is sprung (SpringFit) are worked out from it by others.
##
## Positions are metres in the rig's own frame: x toward the nose, y up.

const GRIPS := "tyre_grips"   # the shelf of studs and snow chains (data/parts.json)
const FORMAT := 1
const SHORTEST_TUBE := 0.05   # m
const BRACKET := 0.04         # m a mount can stand off the tube it is welded to
const RIDE_HZ := 1.1          # how a newly fitted axle is sprung: bounces a second on its springs
const DRIVER := "driver"      # the part that is the person in the seat
const RIM_WIDTH_SHARE := 0.72 # a rim's barrel is this much of its tyre's width
const RIM_GYRATION := 0.82    # a rim's weight sits this far out, as a share of its radius
const MOST_SCARS := 60        # the smallest is rubbed out to make room for one more
const SCARS_MERGE := 0.07     # m: a scrape this near another is the same scrape, grown
const BIGGEST_SCAR := 0.3     # m across

var catalog: PartsCatalog
var panels: Array[Dictionary] = []   # sheet cut to an outline: { stock, points, paint, wear, behind, stickers }
var _built := {}   # engine parts as built with their upgrades, by "part|upgrade,upgrade"
var name := "My rig"
var paint := Color("c23b22")
var rust := 0.0    # how far the frame's paint has gone to rust, 0 to 1
var transfer_case := ""   # the transfer case fitted when two axles are driven; "": the one the gearbox comes with
var width := 1.4
var drag_area := 1.6
var tube_stock := "dom_175_120"
var nodes: Dictionary[String, Vector2] = {}
var tubes: Array[PackedStringArray] = []  # [node, node]
var parts: Array[Dictionary] = []         # { part: id, at: Vector2, flip: bool, broken: bool (a bent frame has wrecked it), lashed: m (how far out of shape the frame was when it was lashed back down by the road), used: how many of the spares it carries are gone }, as placed by hand
## Each station: axle, tyre, rim, coilover (ids), final_drive, handbrake_nm (0: no handbrake on these wheels), hub, arm_pivot, shock_top (Vector2),
## shock_on_arm, ride_hz (how many times a second the rig bounces on these springs), shaft (null: not
## driven; or the bends of the prop shaft that drives it, a PackedVector2Array), shaft_out (a bent frame has
## pulled that shaft out of line: it turns nothing until the rig is put right), flats (how many of its tyres
## are flat), blown (how many of its coilovers have lost their oil), snapped (its shaft has broken).
var stations: Array[Dictionary] = []
## The rig's shape as it was built (see _shape), kept from its first bend until it is put right. Empty on
## a rig that has never been bent. Its "kinks" are the points blows have put in the tubes since (see is_bend).
var straight := {}
## Scrapes and dents: { at (rig metres), along (radians: the way the scratches run), size (metres across) }.
var scars: Array[Dictionary] = []
## The rig towed behind this one: its rig file's contents, kept whole (see RigHitch); {} for none.
var trailer := {}
var track_links := ""          # what the crawler track is made of (track_links shelf); "": the first there
var track_tension_kn := 20.0   # how tight its adjuster is set, kN each side
var track_off := ""            # "": the track is on its wheels; "thrown": it ran off them; "snapped": a pin sheared
var track_arm_pivot := Vector2.INF   # where the idler's arm hangs from, from the idler (metres); INF: where RigTrack puts it
var track_adjuster := Vector2.INF    # where the track adjuster is mounted on the frame, from the idler; INF: RigTrack's place
var _next_node := 1


func _init(parts_catalog: PartsCatalog) -> void:
	catalog = parts_catalog


## null if the file is missing, broken or not a rig this build reads.
static func load_file(path: String, parts_catalog: PartsCatalog) -> RigModel:
	if not FileAccess.file_exists(path):
		return null
	var data: Variant = JsonFile.read(path)
	if not data is Dictionary or int(data.get("format", 0)) != FORMAT:
		push_error("%s is not a rig file this build reads (format %d)" % [path, FORMAT])
		return null
	var rig := RigModel.new(parts_catalog)
	rig.read(data)
	return rig


func save_file(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % path)
		return false
	file.store_string(JSON.stringify(to_data(true), "\t"))   # a load it has been given to carry is no part of the rig
	return true


func copy() -> RigModel:
	var rig := RigModel.new(catalog)
	rig.read(to_data())
	return rig


## Become the rig that `data` (a rig file's contents) describes.
func read(data: Dictionary) -> void:
	name = data.get("name", "My rig")
	paint = Color(String(data.get("paint", "c23b22")))
	rust = clampf(data.get("rust", 0.0), 0.0, 1.0)
	transfer_case = data.get("transfer_case", "")
	trailer = RigHitch.readable(data.get("trailer"), catalog)
	if transfer_case != "" and not (catalog.has("parts", transfer_case) and catalog.part(transfer_case).has("transfer")):
		push_warning("Rig '%s': no transfer case '%s' on the shelf; the gearbox's own is fitted" % [name, transfer_case])
		transfer_case = ""
	var track_data: Dictionary = data.get("track", {})
	track_links = track_data.get("links", "")
	if track_links != "" and not catalog.has("track_links", track_links):
		track_links = ""
	track_tension_kn = clampf(track_data.get("tension_kn", 20.0), 0.0, RigTrack.MOST_TENSION_KN)
	track_arm_pivot = _point(track_data["arm_pivot"]) if track_data.has("arm_pivot") else Vector2.INF
	track_adjuster = _point(track_data["adjuster"]) if track_data.has("adjuster") else Vector2.INF
	width = data.get("width", 1.4)
	drag_area = data.get("drag_area", 1.6)
	tube_stock = data.get("tube_stock", "dom_175_120")
	nodes.clear()
	tubes.clear()
	parts.clear()
	stations.clear()
	for key: String in data.get("nodes", {}):
		nodes[key] = JsonFile.vec(data["nodes"][key])
	for pair: Array in data.get("tubes", []):
		if nodes.has(pair[0]) and nodes.has(pair[1]):
			tubes.append(PackedStringArray([pair[0], pair[1]]))
	for placed: Dictionary in data.get("parts", []):
		if placed.get("rig") is Dictionary:   # a rig carried on this one: its part is made from the rig's own file
			placed = placed.duplicate()
			placed["part"] = CarriedRig.stock(catalog, placed["rig"])
		if not catalog.has("parts", placed["part"]):
			push_warning("Rig '%s': no part '%s' in the catalogue any more; left off" % [name, placed["part"]])
			continue
		if catalog.part(placed["part"]).has("transfer"):
			# a transfer case bolts to the back of the gearbox, never loose in the frame: one written into the
			# parts (by hand, or by a helper) is taken as the rig's choice of case, fitted where the gearbox has it
			if transfer_case == "":
				transfer_case = placed["part"]
			continue
		parts.append({ "part": placed["part"], "at": JsonFile.vec(placed["at"]), "flip": placed.get("flip", false), "upgrades": placed.get("upgrades", []).duplicate(),
				"paint": placed.get("paint", ""), "wear": clampf(placed.get("wear", 0.0), 0.0, 1.0), "broken": false, "lashed": 0.0, "used": 0 })
	for saved: Dictionary in data.get("stations", []):
		if not (catalog.has("axles", saved["axle"]) and catalog.has("tyres", saved["tyre"]) and catalog.has("coilovers", saved["coilover"])):
			push_warning("Rig '%s': a wheel station uses parts that are not in the catalogue any more; left off" % name)
			continue
		var station := {
			"axle": saved["axle"],
			"tyre": saved["tyre"],
			# a rig saved before there were rims to choose, or with one no longer made, has the first on the shelf
			"rim": saved["rim"] if catalog.has("rims", saved.get("rim", "")) else catalog.ids("rims")[0],
			"rim_paint": saved.get("rim_paint", ""),
			"rim_wear": clampf(saved.get("rim_wear", 0.0), 0.0, 1.0),
			# track pods on the hub in place of the tyres (TrackPods), "" for none or a pod no longer made
			"pod": saved["pod"] if catalog.has(TrackPods.SHELF, saved.get("pod", "")) else "",
			# studs or snow chains on the tyres ("" none; data/parts.json tyre_grips)
			"grip": saved["grip"] if catalog.has(GRIPS, saved.get("grip", "")) else "",
			"coilover": saved["coilover"],
			"final_drive": saved.get("final_drive", catalog.axle(saved["axle"])["final_drive"]),
			# a rig saved before the handbrake had a strength says only whether these wheels have one
			"handbrake_nm": saved.get("handbrake_nm", catalog.axle(saved["axle"])["handbrake_nm"] if saved.get("handbrake", false) else 0.0),
			"hub": JsonFile.vec(saved["hub"]),
			"arm_pivot": _point(saved["arm_pivot"]),
			"shock_top": _point(saved["shock_top"]),
			"shock_on_arm": saved.get("shock_on_arm", 0.78),
			"ride_hz": saved.get("ride_hz", RIDE_HZ),
			"shaft": null,
			"shaft_out": false, "refit": 0.0, "flats": 0, "blown": 0, "snapped": false,
		}
		if saved.has("shaft"):
			var bends := PackedVector2Array()
			for bend: Array in saved["shaft"]:
				bends.append(JsonFile.vec(bend))
			station["shaft"] = bends
		stations.append(station)
	panels.clear()
	for saved: Dictionary in data.get("panels", []):
		var outline := PackedVector2Array()
		for point: Array in saved.get("points", []):
			outline.append(JsonFile.vec(point))
		if not outline_ok(outline):
			push_warning("Rig '%s': a panel's outline is not a shape; left off" % name)
			continue
		var panel := {
			"stock": saved["stock"] if catalog.has("panel_stock", saved.get("stock", "")) else catalog.ids("panel_stock")[0],
			"points": outline, "paint": saved.get("paint", ""), "wear": _single(clampf(saved.get("wear", 0.0), 0.0, 1.0)),
			"behind": saved.get("behind", false), "stickers": [],
		}
		for stuck: Dictionary in saved.get("stickers", []):
			if catalog.has("stickers", stuck.get("art", "")):
				panel["stickers"].append({ "art": stuck["art"], "at": JsonFile.vec(stuck["at"]), "size": _single(stuck.get("size", 0.3)), "turn": _single(stuck.get("turn", 0.0)), "colour": stuck.get("colour", "ffffff") })
		panels.append(panel)
	_next_node = 1
	straight = {}
	scars.clear()
	var damage: Dictionary = data.get("damage", {})
	var was: Dictionary = damage.get("straight", {})
	# a shape noted for other parts than the rig now has cannot be gone back to: the rig stays as it is
	if not was.is_empty() and was.get("stations", []).size() == stations.size() and was.get("parts", []).size() == parts.size() and was.get("panels", []).size() == panels.size():
		straight = _as_written(was)
		for index: Variant in damage.get("broken_parts", []):
			if int(index) >= 0 and int(index) < parts.size():
				parts[int(index)]["broken"] = true
		for index: Variant in damage.get("shafts_out", []):
			if int(index) >= 0 and int(index) < stations.size():
				stations[int(index)]["shaft_out"] = true
	# what has worn out or broken with no help from the frame: per station [flats, blown, snapped], and the spares used
	var ends: Array = damage.get("wheel_ends", [])
	for i in mini(ends.size(), stations.size()):
		stations[i]["flats"] = int(ends[i][0])
		stations[i]["blown"] = int(ends[i][1])
		stations[i]["snapped"] = bool(ends[i][2])
	track_off = damage.get("track_off", "")
	for pair: Array in damage.get("used", []):
		if int(pair[0]) >= 0 and int(pair[0]) < parts.size():
			parts[int(pair[0])]["used"] = int(pair[1])
	for pair: Array in damage.get("lashed", []):
		if int(pair[0]) >= 0 and int(pair[0]) < parts.size():
			parts[int(pair[0])]["lashed"] = _single(float(pair[1]))
	for pair: Array in damage.get("refit", []):
		if int(pair[0]) >= 0 and int(pair[0]) < stations.size():
			stations[int(pair[0])]["refit"] = _single(float(pair[1]))
	for scar: Dictionary in damage.get("scars", []):
		scars.append({ "at": JsonFile.vec(scar["at"]), "along": _single(scar.get("along", 0.0)), "size": _single(scar.get("size", 0.05)) })


## The rig as a rig file holds it.
func to_data(without_load := false) -> Dictionary:
	var out := {
		"format": FORMAT, "name": name, "paint": paint.to_html(false), "rust": rust, "width": width, "drag_area": drag_area,
		"tube_stock": tube_stock, "nodes": {}, "tubes": [], "parts": [], "stations": [],
	}
	if transfer_case != "":
		out["transfer_case"] = transfer_case
	if track_links != "" or track_tension_kn != 20.0 or track_arm_pivot != Vector2.INF or track_adjuster != Vector2.INF:
		out["track"] = { "links": track_links, "tension_kn": track_tension_kn }
		if track_arm_pivot != Vector2.INF:
			out["track"]["arm_pivot"] = _pair(track_arm_pivot)
		if track_adjuster != Vector2.INF:
			out["track"]["adjuster"] = _pair(track_adjuster)
	if not trailer.is_empty():
		out["trailer"] = trailer.duplicate(true)
	for key in nodes:
		out["nodes"][key] = _pair(nodes[key])
	for tube in tubes:
		out["tubes"].append([tube[0], tube[1]])
	for placed in parts:
		if without_load and catalog.part(placed["part"]).get("freight", false):
			continue
		var saved_part := { "part": placed["part"], "at": _pair(placed["at"]), "flip": placed["flip"] }
		if not placed.get("upgrades", []).is_empty():
			saved_part["upgrades"] = placed["upgrades"].duplicate()
		if CarriedRig.is_one(catalog.part(placed["part"])):   # the rig carried goes in the file whole
			saved_part["rig"] = catalog.part(placed["part"])["carried"]
		if placed.get("paint", "") != "":
			saved_part["paint"] = placed["paint"]
		if placed.get("wear", 0.0) > 0.0:
			saved_part["wear"] = placed["wear"]
		out["parts"].append(saved_part)
	for station in stations:
		var saved := {}
		for key: String in ["axle", "tyre", "rim", "coilover", "final_drive", "handbrake_nm", "shock_on_arm", "ride_hz"]:
			saved[key] = station[key]
		if station["rim_paint"] != "":
			saved["rim_paint"] = station["rim_paint"]
		if station["rim_wear"] > 0.0:
			saved["rim_wear"] = station["rim_wear"]
		if station.get("pod", "") != "":
			saved["pod"] = station["pod"]
		if station.get("grip", "") != "":
			saved["grip"] = station["grip"]
		for key: String in ["hub", "arm_pivot", "shock_top"]:
			saved[key] = _pair(station[key])
		if station["shaft"] != null:
			saved["shaft"] = []
			for bend: Vector2 in station["shaft"]:
				saved["shaft"].append(_pair(bend))
		out["stations"].append(saved)
	if not panels.is_empty():
		out["panels"] = []
	for panel in panels:
		var saved := { "stock": panel["stock"], "points": [], "paint": panel["paint"], "wear": _single(panel["wear"]), "behind": panel["behind"], "stickers": [] }
		for point: Vector2 in panel["points"]:
			saved["points"].append(_pair(point))
		for stuck: Dictionary in panel["stickers"]:
			saved["stickers"].append({ "art": stuck["art"], "at": _pair(stuck["at"]), "size": _single(stuck["size"]), "turn": _single(stuck["turn"]), "colour": stuck["colour"] })
		out["panels"].append(saved)
	if is_damaged():
		out["damage"] = { "straight": straight.duplicate(true), "scars": [] }
		for scar in scars:
			out["damage"]["scars"].append({ "at": _pair(scar["at"]), "along": _single(scar["along"]), "size": _single(scar["size"]) })
		# what the bent frame has broken: the placed parts and the shafts, by their place in the lists
		var broken := []
		for i in parts.size():
			if parts[i].get("broken", false):
				broken.append(i)
		if not broken.is_empty():
			out["damage"]["broken_parts"] = broken
		var out_of_line := []
		for i in stations.size():
			if stations[i]["shaft_out"]:
				out_of_line.append(i)
		if not out_of_line.is_empty():
			out["damage"]["shafts_out"] = out_of_line
		if track_off != "":
			out["damage"]["track_off"] = track_off
		if has_faults():
			out["damage"]["wheel_ends"] = []
			for station in stations:
				out["damage"]["wheel_ends"].append([station["flats"], station["blown"], station["snapped"]])
		var used := []
		var lashed := []
		for i in parts.size():
			if parts[i].get("used", 0) > 0:
				used.append([i, parts[i]["used"]])
			if parts[i].get("lashed", 0.0) > 0.0:
				lashed.append([i, _single(parts[i]["lashed"])])
		if not used.is_empty():
			out["damage"]["used"] = used
		if not lashed.is_empty():
			out["damage"]["lashed"] = lashed
		var refit := []
		for i in stations.size():
			if stations[i].get("refit", 0.0) != 0.0:
				refit.append([i, _single(stations[i]["refit"])])
		if not refit.is_empty():
			out["damage"]["refit"] = refit
	return out


# ---- what it is made of ----

func tube_radius() -> float:
	return catalog.tube_stock(tube_stock)["outside_mm"] / 2000.0


## One length of tube; every tube drawn side-on is a pair, one each side of the rig.
func tube_kg_per_m() -> float:
	var stock := catalog.tube_stock(tube_stock)
	var outside: float = stock["outside_mm"] / 1000.0
	var inside: float = outside - 2.0 * stock["wall_mm"] / 1000.0
	return PI / 4.0 * (outside * outside - inside * inside) * stock["density_kg_m3"]


func tyre_of(station: int) -> Dictionary:
	var pod := TrackPods.of(self, station)
	return TrackPods.as_tyre(pod) if not pod.is_empty() else catalog.tyre(stations[station]["tyre"])


func rim_of(station: int) -> Dictionary:
	return catalog.rim(stations[station]["rim"])


## The colour a station's rims are: what they have been painted, or the colour that rim comes in ("" for
## bare metal).
func rim_paint(station: int) -> String:
	var own: String = stations[station]["rim_paint"]
	return own if own != "" else String(rim_of(station).get("paint", ""))


## kg of one wheel at a station: its tyre and its rim. A rim's weight is its metal's for each square metre
## of disc and barrel, on a barrel RIM_WIDTH_SHARE of the tyre's width.
func wheel_mass(station: int) -> float:
	var pod := TrackPods.of(self, station)
	if not pod.is_empty():   # a pod and its sprocket in place of a wheel
		return TrackPods.side_mass(pod)
	return tyre_of(station)["mass"] + _rim_mass(station) + float(grip_of(station).get("mass", 0.0))


## The studs or chains on a station's tyres ({} none).
func grip_of(station: int) -> Dictionary:
	var id: String = stations[station].get("grip", "")
	return catalog.entry(GRIPS, id) if id != "" and catalog.has(GRIPS, id) else {}


## kg m2 of one wheel about its axle. A rim's weight sits RIM_GYRATION of the way out to its edge.
func wheel_inertia(station: int) -> float:
	if not TrackPods.of(self, station).is_empty():   # the sprocket (the pod turns on its own)
		return tyre_of(station)["inertia_kg_m2"]
	var out: float = tyre_of(station)["rim_radius"] * RIM_GYRATION
	return tyre_of(station)["inertia_kg_m2"] + _rim_mass(station) * out * out


func _rim_mass(station: int) -> float:
	var tyre := tyre_of(station)
	var radius: float = tyre["rim_radius"]
	return rim_of(station)["kg_per_m2"] * (PI * radius * radius + TAU * radius * RIM_WIDTH_SHARE * tyre["width"])


func coilover_of(station: int) -> Dictionary:
	return catalog.coilover(stations[station]["coilover"])


func axle_of(station: int) -> Dictionary:
	# a road wheel rides on an arm of its own, whatever axle the station was first hung on
	if tyre_of(station).get("road_wheel", false) and catalog.has("axles", "road_arm"):
		return catalog.axle("road_arm")
	return catalog.axle(stations[station]["axle"])


## Every part on the rig: the placed ones and what comes bolted to them (the gearbox on its engine, the
## driver in the seat, and the transfer case that is fitted when two axles are driven).
## Each is { id, def, at, flip, of }: `of` is the placed part it belongs to. They come in drawing order.
func fitted() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# a transfer case is fitted when two axles are driven, or a crawler track (which wants a low range)
	var driven := shafted()
	var two_driven := driven.size() >= 2
	if not two_driven and driven.size() == 1:
		var track := RigTrack.of(self)
		two_driven = not track.is_empty() and track["stations"].has(driven[0])
	for i in parts.size():
		var from := out.size()
		_fit(out, parts[i]["part"], parts[i]["at"], parts[i]["flip"], i, two_driven, parts[i].get("upgrades", []))
		for k in range(from, out.size()):  # the placed part is painted; it and all that is bolted to it wear together
			out[k]["wear"] = parts[i].get("wear", 0.0)
			if out[k]["id"] == parts[i]["part"]:
				out[k]["paint"] = parts[i].get("paint", "")
	return out


## Where the driver sits, in the rig's frame. The middle of the frame on a rig with no seat.
func seat() -> Vector2:
	for piece in fitted():
		if piece["id"] == DRIVER:
			return piece["at"]
	return Vector2.ZERO


## How the driver sits (the driver part's "body" in parts.json); {} on a rig with no seat.
func seat_body() -> Dictionary:
	for piece in fitted():
		if piece["id"] == DRIVER:
			return piece["def"].get("body", {})
	return {}


## 1 if the driver faces the rig's nose, -1 if the seat is turned round.
func seat_faces() -> float:
	for piece in fitted():
		if piece["id"] == DRIVER:
			return -1.0 if piece["flip"] else 1.0
	return 1.0


## A part and what comes bolted to it, as fitted() would list them if it were placed at a spot.
func pieces(id: String, at: Vector2, flip: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_fit(out, id, at, flip, -1, false)
	return out


## The stations that have a prop shaft drawn to them.
func shafted() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in stations.size():
		if stations[i]["shaft"] != null:
			out.append(i)
	return out


## What to call each station, by where it is along the rig.
func station_names() -> PackedStringArray:
	var out := PackedStringArray()
	for i in stations.size():
		var ahead := 0
		var behind := 0
		for other in stations:
			ahead += int(other["hub"].x > stations[i]["hub"].x)
			behind += int(other["hub"].x < stations[i]["hub"].x)
		out.append("Axle" if ahead + behind == 0 else ("Front" if ahead == 0 else ("Rear" if behind == 0 else "Middle")))
	return out


## Metres from the rig's rearmost point to its foremost: its frame, what is fitted to it, and its tyres.
func long() -> float:
	var rear := INF
	var nose := -INF
	for key in nodes:
		rear = minf(rear, nodes[key].x)
		nose = maxf(nose, nodes[key].x)
	for piece in fitted():
		var space := rect_of(piece)
		rear = minf(rear, space.position.x)
		nose = maxf(nose, space.end.x)
	for station in stations.size():
		var hub: Vector2 = stations[station]["hub"]
		var radius: float = tyre_of(station)["radius"]
		rear = minf(rear, hub.x - radius)
		nose = maxf(nose, hub.x + radius)
	return maxf(nose - rear, 0.0)


## The space a fitted part takes up.
static func rect_of(piece: Dictionary) -> Rect2:
	var size := JsonFile.vec(piece["def"]["size"])
	return Rect2(piece["at"] - size / 2.0, size)


## A point written in a part's own frame (as drawn facing the nose), turned round if the part is.
static func mirrored(local: Vector2, flip: bool) -> Vector2:
	return Vector2(-local.x, local.y) if flip else local


# ---- where things are ----

func tube_ends(tube: int) -> PackedVector2Array:
	return PackedVector2Array([nodes[tubes[tube][0]], nodes[tubes[tube][1]]])


func tubes_at(node: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in tubes.size():
		if tubes[i].has(node):
			out.append(i)
	return out


## The node within `reach` of a point, or "" if there is none.
func node_near(point: Vector2, reach: float) -> String:
	var best := ""
	var nearest := reach
	for key in nodes:
		var distance := nodes[key].distance_to(point)
		if distance <= nearest:
			nearest = distance
			best = key
	return best


## The nearest spot on any tube (or only on the tubes listed): { tube, share (0 at its first node, 1 at its
## second), at, distance }. tube is -1 if there is no tube to look at.
func nearest_on_tubes(point: Vector2, only := PackedInt32Array()) -> Dictionary:
	var best := { "tube": -1, "share": 0.0, "at": Vector2.ZERO, "distance": INF }
	for i in tubes.size():
		if not only.is_empty() and not only.has(i):
			continue
		var ends := tube_ends(i)
		var at := Geometry2D.get_closest_point_to_segment(point, ends[0], ends[1])
		var distance := at.distance_to(point)
		if distance < best["distance"]:
			best = { "tube": i, "share": ends[0].distance_to(at) / maxf(ends[0].distance_to(ends[1]), 1e-9), "at": at, "distance": distance }
	return best


## How far from a tube's centre line a mount can be and still be welded to it.
func mount_reach() -> float:
	return tube_radius() + BRACKET


func is_on_tube(point: Vector2) -> bool:
	return nearest_on_tubes(point)["distance"] <= mount_reach()


## Where a station's coilover is bolted to its arm.
func shock_bottom(station: int) -> Vector2:
	var s := stations[station]
	return s["arm_pivot"] + (s["hub"] - s["arm_pivot"]) * s["shock_on_arm"]


## Eye to eye, with the rig standing as drawn.
func shock_length(station: int) -> float:
	return shock_bottom(station).distance_to(stations[station]["shock_top"])


## Where the prop shaft meets a station's axle: on the arm, a little inboard of the hub. Under a crawler
## track, the shaft goes to the track's sprocket.
func pinion(station: int) -> Vector2:
	var track := RigTrack.of(self)
	if not track.is_empty() and track["stations"].has(station):
		return track["sprocket"]
	var s := stations[station]
	return s["hub"] - (s["hub"] - s["arm_pivot"]).normalized() * axle_of(station)["pinion_reach"]


# ---- changing the frame ----

func add_node(at: Vector2) -> String:
	while nodes.has("p%d" % _next_node):
		_next_node += 1
	var key := "p%d" % _next_node
	nodes[key] = at
	return key


## Weld a tube between two nodes. False if there is one already or it would be too short to be a tube.
func add_tube(a: String, b: String) -> bool:
	if a == b or nodes[a].distance_to(nodes[b]) < SHORTEST_TUBE:
		return false
	for tube in tubes:
		if tube.has(a) and tube.has(b):
			return false
	tubes.append(PackedStringArray([a, b]))
	return true


## Cut a tube in two at the spot nearest `at` and put a node there. Returns the new node, which is called
## `named` if a name is given.
func split_tube(tube: int, at: Vector2, named := "") -> String:
	var ends := tube_ends(tube)
	var spot := Geometry2D.get_closest_point_to_segment(at, ends[0], ends[1])
	var key := named
	if key == "":
		key = add_node(spot)
	else:
		nodes[key] = spot
	var far := tubes[tube][1]
	tubes[tube] = PackedStringArray([tubes[tube][0], key])
	tubes.append(PackedStringArray([key, far]))
	return key


## Move a node. Arm pivots, shock mounts and shaft bends welded to its tubes go with them.
func move_node(node: String, to: Vector2) -> void:
	var moving := tubes_at(node)
	var carried := []
	if not moving.is_empty():
		for mount in _mounts():
			var here := _mount_at(mount)
			var on := nearest_on_tubes(here, moving)
			if on["distance"] <= mount_reach() and on["distance"] <= nearest_on_tubes(here)["distance"] + 1e-6:
				carried.append([mount, on["tube"], on["share"], here - on["at"]])
	nodes[node] = to
	for c: Array in carried:
		var ends := tube_ends(c[1])
		_set_mount(c[0], ends[0].lerp(ends[1], c[2]) + c[3])


## Move several nodes at once (each name to its new place). Arm pivots, shock mounts and shaft bends
## welded to the tubes that move go with them.
func move_nodes(to: Dictionary) -> void:
	var carried := []
	for mount in _mounts():
		var here := _mount_at(mount)
		var on := nearest_on_tubes(here)
		if on["tube"] >= 0 and on["distance"] <= mount_reach() and (to.has(tubes[on["tube"]][0]) or to.has(tubes[on["tube"]][1])):
			carried.append([mount, on["tube"], on["share"], here - on["at"]])
	for node: String in to:
		nodes[node] = to[node]
	for c: Array in carried:
		var ends := tube_ends(c[1])
		_set_mount(c[0], ends[0].lerp(ends[1], c[2]) + c[3])


func remove_tube(tube: int) -> void:
	tubes.remove_at(tube)
	_drop_loose_nodes()


func remove_node(node: String) -> void:
	for i in range(tubes.size() - 1, -1, -1):
		if tubes[i].has(node):
			tubes.remove_at(i)
	nodes.erase(node)
	_drop_loose_nodes()


# ---- damage ----

func is_damaged() -> bool:
	if not straight.is_empty() or not scars.is_empty() or has_faults():
		return true
	for placed in parts:
		if placed.get("used", 0) > 0 or placed.get("lashed", 0.0) > 0.0:
			return true
	return false


## True if a tyre is flat, a coilover blown or a shaft snapped.
func has_faults() -> bool:
	if track_off != "":
		return true
	for station in stations:
		if station["flats"] > 0 or station["blown"] > 0 or station["snapped"]:
			return true
	return false


## True for a point a blow has put in a tube, where it bends: not a joint the builder welded. Such points
## have a tube each side and nothing else, are kept in the rig's file, and all go when it is put right.
func is_bend(node: String) -> bool:
	return straight.get("kinks", {}).has(node)


## The whole length of tube that a piece of it belongs to: its nodes in order from one welded joint to the
## other, with the bends blows have put in it between.
func run_of(tube: int) -> PackedStringArray:
	var out := PackedStringArray([tubes[tube][0], tubes[tube][1]])
	for forward: bool in [false, true]:
		var last := tube
		var node := out[out.size() - 1] if forward else out[0]
		while is_bend(node):
			var next := -1
			for i in tubes_at(node):
				if i != last:
					next = i
			if next < 0:
				break
			last = next
			node = tubes[next][1] if tubes[next][0] == node else tubes[next][0]
			if forward:
				out.append(node)
			else:
				out.insert(0, node)
	return out


## Every length of tube on the frame, each once (see run_of).
func runs() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var seen := {}
	for i in tubes.size():
		var run := run_of(i)
		var key := run[0] + "|" + run[run.size() - 1] if run[0] < run[run.size() - 1] else run[run.size() - 1] + "|" + run[0]
		if not seen.has(key):
			seen[key] = true
			out.append(run)
	return out


## Note the shape the rig was built in. Call before bending anything; only the first call does anything.
func keep_straight() -> void:
	if straight.is_empty():
		straight = _shape()


## Straighten the frame and everything that went with it, and rub out the scars. False if the rig had no
## damage to put right.
func put_right() -> bool:
	if not is_damaged():
		return false
	if not straight.is_empty():
		_take_shape(straight)
	straight = {}
	scars.clear()
	for placed in parts:
		placed["broken"] = false
		placed["lashed"] = 0.0
		placed["used"] = 0
	for station in stations:
		station["shaft_out"] = false
		station["refit"] = 0.0
		station["flats"] = 0
		station["blown"] = 0
		station["snapped"] = false
	track_off = ""
	return true


## This rig as it was before anything bent it.
func as_built() -> RigModel:
	var rig := copy()
	rig.put_right()
	return rig


## A station, placed part or panel has been taken off: forget where it used to be. what: "stations",
## "parts" or "panels".
func forget_straight(what: String, index: int) -> void:
	if not straight.is_empty() and index < straight[what].size():
		straight[what].remove_at(index)


## Where a point of the bent rig would be on the frame as it was built: it goes back with the tube nearest
## it. The point itself while nothing is bent.
func unbent(point: Vector2) -> Vector2:
	if straight.is_empty():
		return point
	var on := nearest_on_tubes(point)
	if on["tube"] < 0:
		return point
	var a: String = tubes[on["tube"]][0]
	var b: String = tubes[on["tube"]][1]
	var a_by: Vector2 = nodes[a] - RigBend.built_at(self, a)
	var b_by: Vector2 = nodes[b] - RigBend.built_at(self, b)
	return point - a_by.lerp(b_by, on["share"])


## A station, placed part or panel has been put on a rig whose frame is bent, or moved on it: note where it
## will be once the frame is straightened (each point of it goes back with the tube nearest it, a wheel
## with its arm's hinge). what: "stations", "parts" or "panels". key: for a station, the one thing of it
## that was moved ("hub", "arm_pivot", "shock_top", "shaft"), or "" for all of it. Does nothing while the
## frame is straight.
func settle(what: String, index: int, key := "") -> void:
	if straight.is_empty():
		return
	var kept: Array = straight[what]
	while kept.size() <= index:   # whatever was put on since the bend with no note of it goes back as it stands
		kept.append(_settled(what, kept.size(), {}, ""))
	kept[index] = _settled(what, index, kept[index] if kept[index] is Dictionary else {}, key)


func _settled(what: String, index: int, was: Dictionary, key: String) -> Variant:
	match what:
		"parts":
			return _pair(unbent(parts[index]["at"]))
		"stations":
			var station := stations[index]
			var out := was.duplicate(true)
			if key in ["", "arm_pivot"] or not out.has("arm_pivot"):
				out["arm_pivot"] = _pair(unbent(station["arm_pivot"]))
			if key in ["", "shock_top"] or not out.has("shock_top"):
				out["shock_top"] = _pair(unbent(station["shock_top"]))
			out["hub"] = _pair(station["hub"] - (station["arm_pivot"] - JsonFile.vec(out["arm_pivot"])))
			if key in ["", "shaft"]:
				out.erase("shaft")
				if station["shaft"] != null:
					out["shaft"] = []
					for bend: Vector2 in station["shaft"]:
						out["shaft"].append(_pair(unbent(bend)))
			return out
		_:
			var out := { "points": [], "stickers": [] }
			for point: Vector2 in panels[index]["points"]:
				out["points"].append(_pair(unbent(point)))
			for stuck: Dictionary in panels[index]["stickers"]:
				out["stickers"].append(_pair(unbent(stuck["at"])))
			return out


## Leave a scrape at a spot, or grow the one already there.
func add_scar(at: Vector2, along: float, size: float) -> void:
	for scar in scars:
		if scar["at"].distance_to(at) < SCARS_MERGE:
			scar["size"] = minf(BIGGEST_SCAR, sqrt(scar["size"] * scar["size"] + size * size))
			return
	scars.append({ "at": at, "along": along, "size": minf(size, BIGGEST_SCAR) })
	if scars.size() > MOST_SCARS:
		var least := 0
		for i in scars.size():
			if scars[i]["size"] < scars[least]["size"]:
				least = i
		scars.remove_at(least)


# Where everything that a bend can move is, as a rig file would hold it.
func _shape() -> Dictionary:
	var out := { "nodes": {}, "tubes": [], "stations": [], "parts": [], "panels": [] }
	for key in nodes:
		out["nodes"][key] = _pair(nodes[key])
	for tube in tubes:
		out["tubes"].append([tube[0], tube[1]])
	for station in stations:
		var kept := { "hub": _pair(station["hub"]), "arm_pivot": _pair(station["arm_pivot"]), "shock_top": _pair(station["shock_top"]) }
		if station["shaft"] != null:
			kept["shaft"] = []
			for bend: Vector2 in station["shaft"]:
				kept["shaft"].append(_pair(bend))
		out["stations"].append(kept)
	for placed in parts:
		out["parts"].append(_pair(placed["at"]))
	for panel in panels:
		var kept := { "points": [], "stickers": [] }
		for point: Vector2 in panel["points"]:
			kept["points"].append(_pair(point))
		for stuck: Dictionary in panel["stickers"]:
			kept["stickers"].append(_pair(stuck["at"]))
		out["panels"].append(kept)
	return out


func _take_shape(shape: Dictionary) -> void:
	nodes.clear()
	tubes.clear()
	for key: String in shape["nodes"]:
		nodes[key] = JsonFile.vec(shape["nodes"][key])
	for pair: Array in shape["tubes"]:
		tubes.append(PackedStringArray([pair[0], pair[1]]))
	for i in mini(stations.size(), shape["stations"].size()):
		var kept: Dictionary = shape["stations"][i]
		for key: String in ["hub", "arm_pivot", "shock_top"]:
			stations[i][key] = JsonFile.vec(kept[key])
		if stations[i]["shaft"] != null and kept.has("shaft"):
			var bends := PackedVector2Array()
			for bend: Array in kept["shaft"]:
				bends.append(JsonFile.vec(bend))
			stations[i]["shaft"] = bends
	for i in mini(parts.size(), shape["parts"].size()):
		parts[i]["at"] = JsonFile.vec(shape["parts"][i])
	for i in mini(panels.size(), shape["panels"].size()):
		var kept: Dictionary = shape["panels"][i]
		var outline := PackedVector2Array()
		for point: Array in kept["points"]:
			outline.append(JsonFile.vec(point))
		panels[i]["points"] = outline
		for k in mini(panels[i]["stickers"].size(), kept["stickers"].size()):
			panels[i]["stickers"][k]["at"] = JsonFile.vec(kept["stickers"][k])
	_next_node = 1


# ---- changing what is on it ----

func add_part(id: String, at: Vector2, flip: bool) -> int:
	parts.append({ "part": id, "at": at, "flip": flip, "upgrades": [], "paint": "", "wear": 0.0, "broken": false, "lashed": 0.0, "used": 0 })
	settle("parts", parts.size() - 1)
	return parts.size() - 1


## Take a placed part off. With the gearbox gone, the shafts that ran from it go too.
func remove_part(index: int) -> void:
	parts.remove_at(index)
	forget_straight("parts", index)
	for piece in fitted():
		if piece["def"].has("gearbox"):
			return
	for station in stations:
		station["shaft"] = null


## The transfer cases on the shelf, the standard one first.
func transfer_cases() -> PackedStringArray:
	var out := PackedStringArray()
	for id in catalog.ids("parts"):
		if catalog.part(id).has("transfer"):
			out.append(id)
	return out


## The axle gear set on the shelf nearest a station's final drive.
func gears_of(station: int) -> String:
	var best := ""
	for id in catalog.ids("axle_gears"):
		if best == "" or absf(catalog.entry("axle_gears", id)["ratio"] - stations[station]["final_drive"]) < absf(catalog.entry("axle_gears", best)["ratio"] - stations[station]["final_drive"]):
			best = id
	return best


# ---- panels ----

const PANEL_MOST_POINTS := 40     # the picture of a panel takes no more edges than this
const PANEL_LEAST_AREA := 0.005   # m2: smaller than a hand is not a panel


## Whether an outline can be cut from sheet: three points or more, room inside, no edge crossing another.
static func outline_ok(outline: PackedVector2Array) -> bool:
	if outline.size() < 3 or outline.size() > PANEL_MOST_POINTS:
		return false
	if absf(_signed_area(outline)) < PANEL_LEAST_AREA or Geometry2D.triangulate_polygon(outline).is_empty():
		return false
	var count := outline.size()
	for i in count:
		for k in range(i + 2, count):
			if i == 0 and k == count - 1:
				continue  # neighbours round the end
			if Geometry2D.segment_intersects_segment(outline[i], outline[(i + 1) % count], outline[k], outline[(k + 1) % count]) != null:
				return false
	return true


## A new panel cut to an outline (rig metres), in the first sheet on the shelf and the frame's colour.
func add_panel(outline: PackedVector2Array) -> int:
	panels.append({ "stock": catalog.ids("panel_stock")[0], "points": outline.duplicate(), "paint": paint.to_html(false), "wear": 0.0, "behind": false, "stickers": [] })
	settle("panels", panels.size() - 1)
	return panels.size() - 1


## Move a panel and everything stuck on it.
func move_panel(index: int, by: Vector2) -> void:
	var outline: PackedVector2Array = panels[index]["points"]
	for i in outline.size():
		outline[i] += by
	panels[index]["points"] = outline
	for stuck: Dictionary in panels[index]["stickers"]:
		stuck["at"] += by


## m2 of one panel.
func panel_area(index: int) -> float:
	return absf(_signed_area(panels[index]["points"]))


## The middle of a panel's sheet (where its weight is).
func panel_centre(index: int) -> Vector2:
	var outline: PackedVector2Array = panels[index]["points"]
	var area := _signed_area(outline)
	var sum := Vector2.ZERO
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		sum += (a + b) * a.cross(b)
	return sum / (6.0 * area)


## kg of a panel: the sheet's weight for its area. Like a tube, a panel drawn side-on is a pair, one each
## side of the rig.
func panel_mass(index: int) -> float:
	return panel_area(index) * catalog.entry("panel_stock", panels[index]["stock"])["kg_per_m2"] * 2.0


## The panel under a point: the one drawn on top if there are several, or -1.
func panel_at(point: Vector2) -> int:
	for behind: bool in [false, true]:
		for i in range(panels.size() - 1, -1, -1):
			if panels[i]["behind"] == behind and Geometry2D.is_point_in_polygon(point, panels[i]["points"]):
				return i
	return -1


# A number as the rig file keeps it: to a single float's worth, like the points beside it, so that what is
# read back from a file is what was written to it.
# A shape read from a file, with every number as _pair would write it, so that a rig read from its file
# and the rig that was written to it are the same to the last figure.
static func _as_written(value: Variant) -> Variant:
	if value is Dictionary:
		var out := {}
		for key: String in value:
			out[key] = _as_written(value[key])
		return out
	if value is Array:
		var out := []
		for item: Variant in value:
			out.append(_as_written(item))
		return out
	if value is float:
		return snappedf(_single(value), 0.0001)
	return value


static func _single(value: float) -> float:
	return Vector2(value, 0.0).x


static func _signed_area(outline: PackedVector2Array) -> float:
	var sum := 0.0
	for i in outline.size():
		sum += outline[i].cross(outline[(i + 1) % outline.size()])
	return sum / 2.0


## A new wheel station on the given tyre, rim and coilover (or the first of each in the catalogue), sprung
## to suit the weight.
func add_station(hub: Vector2, arm_pivot: Vector2, shock_top: Vector2, tyre: String = "", coilover: String = "", rim: String = "") -> int:
	var axle := "solid_rear" if catalog.ids("axles").has("solid_rear") else catalog.ids("axles")[0]
	stations.append({
		"axle": axle, "tyre": tyre if tyre != "" else catalog.ids("tyres")[0], "rim": rim if rim != "" else catalog.ids("rims")[0], "rim_paint": "", "rim_wear": 0.0, "pod": "", "grip": "", "coilover": coilover if coilover != "" else catalog.ids("coilovers")[0],
		"final_drive": catalog.axle(axle)["final_drive"], "handbrake_nm": catalog.axle(axle)["handbrake_nm"] if stations.is_empty() else 0.0,
		"hub": hub, "arm_pivot": arm_pivot, "shock_top": shock_top, "shock_on_arm": 0.78,
		"ride_hz": RIDE_HZ, "shaft": null, "shaft_out": false, "refit": 0.0, "flats": 0, "blown": 0, "snapped": false,
	})
	settle("stations", stations.size() - 1)
	return stations.size() - 1


func remove_station(index: int) -> void:
	stations.remove_at(index)
	forget_straight("stations", index)


# ---- inside ----

func _fit(out: Array[Dictionary], id: String, at: Vector2, flip: bool, of: int, two_driven: bool, upgrades: Array = []) -> void:
	var def := catalog.part(id)
	if def.has("engine"):
		var key := id + "|" + ",".join(PackedStringArray(upgrades))
		if not _built.has(key):
			_built[key] = EngineBuild.built(def, upgrades, catalog)
		def = _built[key]
	var bolted: Array = def.get("with", []).duplicate()
	if two_driven and def.has("transfer_case"):
		var case: Dictionary = def["transfer_case"].duplicate()
		if transfer_case != "":
			case["part"] = transfer_case
		bolted.append(case)
	for behind: bool in [true, false]:  # the list is in drawing order: what sits behind a part comes before it
		for extra: Dictionary in bolted:
			if extra.get("behind", false) == behind:
				_fit(out, extra["part"], at + mirrored(JsonFile.vec(extra["at"]), flip), flip != bool(extra.get("mirrored", false)), of, two_driven)
		if behind:
			out.append({ "id": id, "def": def, "at": at, "flip": flip, "of": of })


# Every mount welded to the frame, as [station, key, bend]: key is "arm_pivot", "shock_top" or "shaft".
func _mounts() -> Array:
	var out := []
	for i in stations.size():
		out.append([i, "arm_pivot", 0])
		out.append([i, "shock_top", 0])
		if stations[i]["shaft"] != null:
			for bend in stations[i]["shaft"].size():
				out.append([i, "shaft", bend])
	return out


func _mount_at(mount: Array) -> Vector2:
	var value: Variant = stations[mount[0]][mount[1]]
	return value[mount[2]] if mount[1] == "shaft" else value


func _set_mount(mount: Array, at: Vector2) -> void:
	if mount[1] == "shaft":
		stations[mount[0]]["shaft"][mount[2]] = at
	else:
		stations[mount[0]][mount[1]] = at


func _drop_loose_nodes() -> void:
	for key: String in nodes.keys():
		if tubes_at(key).is_empty():
			nodes.erase(key)


# A point in a rig file: [x, y], or the name of a node.
func _point(value: Variant) -> Vector2:
	if value is String:
		if not nodes.has(value):
			push_error("Rig '%s' has no node '%s'" % [name, value])
			return Vector2.ZERO
		return nodes[value]
	return JsonFile.vec(value)


# Positions are kept to a tenth of a millimetre in a rig file.
static func _pair(v: Vector2) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001)]
