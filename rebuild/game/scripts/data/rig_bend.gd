class_name RigBend
## How a welded tube frame gives way under a blow. A blow lands on a tube with a force and an amount of
## work (RigSim.take_hits). The steel can give in three ways, and the one that takes the least force is the
## one that happens: the tube kinks where it was hit, or the joint at either end of it is driven in,
## folding the tubes that meet there. Each is found by limit analysis: the force at which plastic hinges
## and squashed or buckled tubes can carry no more. A blow harder than that moves the steel, by as far as
## the work it did beyond what the steel carried.
##
## A bend or a scrape is a plain record (see blow and scrape), so the same damage can be done to two
## copies of a rig: the one being driven and the one the player keeps.

const NEAR_A_NODE := 0.12     # m: a blow this near a tube's end falls on the joint there
const LEAST_GRAZE := 0.25     # a blow that runs more along the tube than this (sine of the angle) cannot kink it
const LEAST_LEVER := 0.25     # of a blow's travel, the least share a joint along the tube from it takes
const MOST_AT_ONCE := 0.12    # m one blow can move steel
const MOST_IN_ALL := 0.4      # m a joint can be driven from where it was built
const LEAST := 0.004          # m: less than this springs back
const WELDED_ENDS := 2.0      # a tube welded at both ends takes this many times the load to buckle as one pinned
const SIDES := 2.0            # every tube drawn is a pair, one each side of the rig
const SOFT_REACH := 0.6       # parts and sheet within this share of the longest tube at a joint go part of the way with it
const LEAST_REACH := 0.3      # m
const CRUMPLE_WITHIN := 0.15  # m: a panel's edge this near a driven joint gets a new corner there
const CORNERS_APART := 0.06   # m between a panel's corners, at least
const SCAR_FOR_A_BEND := 1.5  # a bend leaves a scar this many times as long as the steel moved
const LEAST_SCAR := 0.05      # m


## What a rig's tube can take, both sides of the rig together: { hinge (N m to fold it), squash (N along
## it), stiff (N m2, for buckling) }.
static func steel(model: RigModel) -> Dictionary:
	var stock := model.catalog.tube_stock(model.tube_stock)
	var outside: float = stock["outside_mm"] / 1000.0
	var inside: float = outside - 2.0 * stock["wall_mm"] / 1000.0
	var yields: float = stock["yield_mpa"] * 1e6
	return {
		"hinge": SIDES * yields * (outside ** 3 - inside ** 3) / 6.0,
		"squash": SIDES * yields * PI / 4.0 * (outside ** 2 - inside ** 2),
		"stiff": SIDES * stock["stiffness_gpa"] * 1e9 * PI / 64.0 * (outside ** 4 - inside ** 4),
	}


## The lightest blow that could bend anything on this rig, N: a square hit on the middle of its longest tube.
static func weakest(model: RigModel) -> float:
	var longest := 0.0
	for i in model.tubes.size():
		var ends := model.tube_ends(i)
		longest = maxf(longest, ends[0].distance_to(ends[1]))
	return 8.0 * steel(model)["hinge"] / maxf(longest, 0.1)


## The force a joint can take, pushed the way `push` points (unit length), before the tubes that meet at
## it give: each resists along its length by squashing, stretching or buckling, and across it by folding
## at both ends.
static func joint_holds(model: RigModel, node: String, push: Vector2, metal: Dictionary) -> float:
	var holds := 0.0
	var here := model.nodes[node]
	for i in model.tubes_at(node):
		var tube := model.tubes[i]
		var far := model.nodes[tube[1] if tube[0] == node else tube[0]]
		var length := maxf(here.distance_to(far), RigModel.SHORTEST_TUBE)
		var along := push.dot((far - here) / length)
		var takes: float = metal["squash"]
		if along > 0.0:  # pushed toward its far end: it buckles first if it is long
			takes = minf(takes, WELDED_ENDS * PI * PI * metal["stiff"] / (length * length))
		holds += takes * absf(along) + 2.0 * metal["hinge"] / length * sqrt(maxf(0.0, 1.0 - along * along))
	return holds


## What a blow does to the frame. at: where it landed (rig metres); push: the way the ground pushed (unit
## length); force: N at its hardest; work: J it took out of the rig. Returns {} if the steel holds, or the
## bend: { what: "bend", a, b (the nodes of the tube hit), on (the spot on the tube), kink (the name of the
## new node where the tube folds, or ""), node (the node driven in, if not a kink), by (how far, a
## Vector2), held (N the steel carried) }.
static func blow(model: RigModel, at: Vector2, push: Vector2, force: float, work: float) -> Dictionary:
	var on := model.nearest_on_tubes(at)
	if on["tube"] < 0 or work <= 0.0:
		return {}
	var metal := steel(model)
	var tube := model.tubes[on["tube"]]
	var ends := model.tube_ends(on["tube"])
	var length := ends[0].distance_to(ends[1])
	var share: float = on["share"]
	var along := (ends[1] - ends[0]) / length
	var graze := absf(push.cross(along))  # 1: square on to the tube

	# the three ways it can give, each as [the force it takes, how far the steel moves for a metre the blow's own spot travels]
	var gives := { tube[0]: [joint_holds(model, tube[0], push, metal) / maxf(1.0 - share, LEAST_LEVER), 1.0 / maxf(1.0 - share, LEAST_LEVER)],
			tube[1]: [joint_holds(model, tube[1], push, metal) / maxf(share, LEAST_LEVER), 1.0 / maxf(share, LEAST_LEVER)] }
	var from_a := share * length
	var from_b := length - from_a
	if from_a >= NEAR_A_NODE and from_b >= NEAR_A_NODE and graze >= LEAST_GRAZE:
		gives[""] = [2.0 * metal["hinge"] * length / (from_a * from_b) / graze, 1.0 / graze]
	var way := ""
	var first := true
	for key: String in gives:
		if first or gives[key][0] < gives[way][0]:
			way = key
			first = false
	var held: float = gives[way][0]
	if force <= held:
		return {}
	var moves: float = minf(work * (1.0 - held / force) / held * gives[way][1], MOST_AT_ONCE)
	# a kink folds square to its tube; a joint goes the way it is pushed
	var by := push * moves
	if way == "":
		var square := push - along * push.dot(along)
		by = square.normalized() * moves
	var out := { "what": "bend", "a": tube[0], "b": tube[1], "on": on["at"], "kink": "", "node": way, "held": held }
	var began: Vector2 = on["at"]
	if way == "":
		var number := 1
		while model.nodes.has("k%d" % number):
			number += 1
		out["kink"] = "k%d" % number
	else:
		began = _built_at(model, way)
		var now := model.nodes[way] + by
		if now.distance_to(began) > MOST_IN_ALL:  # it has folded as far as it will
			by = began + (now - began).normalized() * MOST_IN_ALL - model.nodes[way]
	if by.length() < LEAST:
		return {}
	out["by"] = by
	return out


## A scrape to leave at a spot: { what: "scar", at (on the nearest tube), along, size }.
static func scrape(model: RigModel, at: Vector2, size: float) -> Dictionary:
	var on := model.nearest_on_tubes(at)
	if on["tube"] < 0:
		return {}
	var ends := model.tube_ends(on["tube"])
	return { "what": "scar", "at": on["at"], "along": (ends[1] - ends[0]).angle(), "size": size }


## Do to a rig what blow() or scrape() described. The rig must have the nodes the record names.
static func apply(model: RigModel, op: Dictionary) -> void:
	if op["what"] == "scar":
		model.add_scar(op["at"], op["along"], op["size"])
		return
	if not (model.nodes.has(op["a"]) and model.nodes.has(op["b"])):
		return
	model.keep_straight()
	var node: String = op["node"]
	if op["kink"] != "":
		var tube := _tube_between(model, op["a"], op["b"])
		if tube < 0:
			return
		node = model.split_tube(tube, op["on"], op["kink"])
		if not model.straight.has("kinks"):
			model.straight["kinks"] = {}
		model.straight["kinks"][node] = RigModel._pair(model.nodes[node])
	var by: Vector2 = op["by"]
	var from := model.nodes[node]
	var reach := LEAST_REACH
	for i in model.tubes_at(node):
		var ends := model.tube_ends(i)
		reach = maxf(reach, SOFT_REACH * ends[0].distance_to(ends[1]))
	var pivots := PackedVector2Array()
	for station in model.stations:
		pivots.append(station["arm_pivot"])
	model.move_node(node, from + by)
	for i in model.stations.size():  # an arm goes with its pivot, whole
		model.stations[i]["hub"] += model.stations[i]["arm_pivot"] - pivots[i]
	for placed in model.parts:
		placed["at"] += by * _share(placed["at"], from, reach)
	for panel in model.panels:
		_crumple(panel, from, by, reach)
	for scar in model.scars:
		scar["at"] += by * _share(scar["at"], from, reach)
	var tube_now := model.nearest_on_tubes(op["on"] + by)
	if tube_now["tube"] >= 0:
		var ends := model.tube_ends(tube_now["tube"])
		model.add_scar(tube_now["at"], (ends[1] - ends[0]).angle(), maxf(LEAST_SCAR, by.length() * SCAR_FOR_A_BEND))


# How much of a joint's move something at `point` shares: all of it at the joint, none at `reach`.
static func _share(point: Vector2, joint: Vector2, reach: float) -> float:
	return maxf(0.0, 1.0 - point.distance_to(joint) / reach)


# Sheet near a driven joint goes with it: its corners move their share, and an edge that runs past the
# joint gets a new corner there, so the dent shows in its outline.
static func _crumple(panel: Dictionary, joint: Vector2, by: Vector2, reach: float) -> void:
	var before: PackedVector2Array = panel["points"]
	var outline := before.duplicate()
	if outline.size() < RigModel.PANEL_MOST_POINTS:
		var nearest := CRUMPLE_WITHIN
		var edge := -1
		var spot := Vector2.ZERO
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			var close := Geometry2D.get_closest_point_to_segment(joint, a, b)
			if close.distance_to(joint) < nearest and close.distance_to(a) >= CORNERS_APART and close.distance_to(b) >= CORNERS_APART:
				nearest = close.distance_to(joint)
				edge = i
				spot = close
		if edge >= 0:
			outline.insert(edge + 1, spot)
	var moved := false
	for i in outline.size():
		var share := _share(outline[i], joint, reach)
		moved = moved or share > 0.0
		outline[i] += by * share
	if not moved or not RigModel.outline_ok(outline):
		return  # sheet that would fold over itself is left as it was
	panel["points"] = outline
	for stuck: Dictionary in panel["stickers"]:
		stuck["at"] += by * _share(stuck["at"], joint, reach)


# Where a node was when the rig was built (or, for a kink, where the tube first folded).
static func _built_at(model: RigModel, node: String) -> Vector2:
	if model.straight.is_empty():
		return model.nodes[node]
	if model.straight["nodes"].has(node):
		return JsonFile.vec(model.straight["nodes"][node])
	if model.straight.get("kinks", {}).has(node):
		return JsonFile.vec(model.straight["kinks"][node])
	return model.nodes[node]


static func _tube_between(model: RigModel, a: String, b: String) -> int:
	for i in model.tubes.size():
		if model.tubes[i].has(a) and model.tubes[i].has(b):
			return i
	return -1
