class_name RigBend
## How a welded tube frame gives way under a blow: limit analysis of a frame of rigid-plastic tubes.
##
## A blow lands on a tube with a push (its direction), a force and an amount of work (RigSim.take_hits).
## The work is the energy the blow took out of the rig's motion: half the mass behind it times the square
## of the speed it closed at. The force is that mass's momentum, stopped in one step of the physics. So a
## heavy rig landing on its roof brings more of both than a light one tapping a rock.
##
## The steel can give in three ways, and the one that takes the least force is the one that happens:
##   - the tube folds where it was hit: a plastic hinge there and one beside each of its welded ends;
##   - the joint at either end of it is driven in, which folds, squashes or buckles the tubes that meet there.
## A blow harder than the steel holds moves it, and is spent a centimetre at a time (STEP): what the steel
## first stores as a spring it gives back, the rest is work done at the force the steel holds. What holds
## is found afresh each centimetre, because giving changes it:
##   - a fold has to stretch its tube like a rope, so it stiffens the deeper it goes;
##   - a tube driven end-on keeps its length, so it bows out sideways at a new point, and a bowed strut
##     holds less the further it bows: once a strut goes, it goes a long way;
##   - a hinge turned past the angle at which a round tube's wall buckles in has flattened, and carries half.
## The blow stops moving steel when its work is used up, when what holds has grown past its force, when it
## has moved MOST_AT_ONCE, or when steel meets steel.
##
## The points a blow puts in a tube (RigModel.is_bend) are not the builder's: a fold goes in as three, a
## hinge's length apart, so a light blow leaves a bow and a heavy one a kink; a buckled strut gets one.
##
## A bend or a scrape is a plain record (see blow and scrape), so the same damage can be done to two
## copies of a rig: the one being driven and the one the player keeps.

const NEAR_A_NODE := 0.12     # m: a blow this near a joint or a bend falls on it
const LEAST_GRAZE := 0.25     # a blow that runs more along the tube than this (sine of the angle) cannot fold it
const LEAST_LEVER := 0.25     # of a blow's travel, the least share a joint along the tube from it takes
const STEP := 0.01            # m the steel moves between one look at what holds and the next
const MOST_AT_ONCE := 0.12    # m one blow can move steel
const MOST_IN_ALL := 0.4      # m a joint can be driven from where it was built
const LEAST := 0.004          # m: less than this is not worth a mark
const WELDED_ENDS := 2.0      # a tube welded at both ends takes this many times the load to buckle as one pinned
const SIDES := 2.0            # every tube drawn is a pair, one each side of the rig
const HINGE_DIAMETERS := 3.0  # a plastic hinge in a round tube spreads along about this many diameters
const WALL_BUCKLES := [0.5, -0.0025]  # squeeze (strain) at which a bent tube's wall buckles in: 0.5 x wall / diameter - 0.0025
const FLATTENED := 0.5        # of its moment, what a hinge still carries once the tube has flattened there
const BUCKLES_AT := 0.005     # a straight tube squashed by more than this share of its length bows instead
const LEAST_CHORD := 0.6      # a tube folds no further than its ends this share of its length apart
const SHORTEST_PIECE := 0.03  # m of tube between two bends, at least
const SOFT_REACH := 0.6       # parts and sheet within this share of the longest tube at a moved point go part of the way with it
const LEAST_REACH := 0.3      # m
const CRUMPLE_WITHIN := 0.15  # m: a panel's edge this near the point that moved most gets a new corner there
const CORNERS_APART := 0.06   # m between a panel's corners, at least
const SCAR_FOR_A_BEND := 1.5  # a bend leaves a scar this many times as long as the steel moved
const LEAST_SCAR := 0.05      # m


## What a rig's tube can take, both sides of the rig together: { hinge (N m to fold it), squash (N along
## it), stiff (N m2, for buckling and spring), flat (radians a hinge turns before the tube flattens there),
## half_hinge (m from the middle of a hinge to its end), springs (the stretch steel gives back: yield over
## stiffness) }.
static func steel(model: RigModel) -> Dictionary:
	var stock := model.catalog.tube_stock(model.tube_stock)
	var outside: float = stock["outside_mm"] / 1000.0
	var inside: float = outside - 2.0 * stock["wall_mm"] / 1000.0
	var yields: float = stock["yield_mpa"] * 1e6
	# the wall buckles at a squeeze of about half its thickness over the diameter; a hinge three diameters
	# long has turned by twice that squeeze for each diameter of its length when its outside reaches it
	var squeeze: float = maxf(0.005, WALL_BUCKLES[0] * (outside - inside) * 0.5 / outside + WALL_BUCKLES[1])
	return {
		"hinge": SIDES * yields * (outside ** 3 - inside ** 3) / 6.0,
		"squash": SIDES * yields * PI / 4.0 * (outside ** 2 - inside ** 2),
		"stiff": SIDES * stock["stiffness_gpa"] * 1e9 * PI / 64.0 * (outside ** 4 - inside ** 4),
		"flat": 2.0 * squeeze * HINGE_DIAMETERS,
		"half_hinge": 0.5 * HINGE_DIAMETERS * outside,
		"springs": yields / (stock["stiffness_gpa"] * 1e9),
	}


## The lightest blow that could bend anything on this rig as it was built, N: a square hit on the middle
## of its longest tube. (A frame already folded can give to a lighter one: see FLATTENED.)
static func weakest(model: RigModel) -> float:
	var longest := 0.0
	for i in model.tubes.size():
		var ends := model.tube_ends(i)
		longest = maxf(longest, ends[0].distance_to(ends[1]))
	return 8.0 * steel(model)["hinge"] / maxf(longest, 0.1)


## How far a tube turns at a bend in it, radians: 0 where it runs straight through.
static func turn_at(model: RigModel, node: String) -> float:
	var at := model.tubes_at(node)
	if at.size() != 2:
		return 0.0
	var here := model.nodes[node]
	var one := model.tubes[at[0]]
	var other := model.tubes[at[1]]
	var back := here - model.nodes[one[1] if one[0] == node else one[0]]
	var on := model.nodes[other[1] if other[0] == node else other[0]] - here
	return absf(back.angle_to(on))


## Whether a bend has turned so far that the tube has flattened there: a kink, not a bow.
static func is_kink(model: RigModel, node: String, metal: Dictionary) -> bool:
	return turn_at(model, node) > metal["flat"] * 0.5


## The force a welded joint can take, pushed the way `push` points (unit length), before the tubes that
## meet at it give. Each resists along its length by squashing or stretching (or, pushed end-on, by
## buckling if it is long, and by folding further if it is already bowed), and across it by turning on a
## hinge at each end.
static func joint_holds(model: RigModel, node: String, push: Vector2, metal: Dictionary) -> float:
	var holds := 0.0
	var here := model.nodes[node]
	for run in _runs_from(model, node):
		var chord := model.nodes[run[run.size() - 1]] - here
		var length := maxf(chord.length(), RigModel.SHORTEST_TUBE)
		var along := push.dot(chord / length)
		var takes: float = metal["squash"]
		var bowed := 0.0
		var hinge: float = metal["hinge"]
		for k in range(1, run.size() - 1):
			bowed = maxf(bowed, absf((model.nodes[run[k]] - here).cross(chord / length)))
			if is_kink(model, run[k], metal):
				hinge = metal["hinge"] * FLATTENED
		if bowed > 0.0:  # a hinge at each end and one, turning twice as far, at the bow
			takes = minf(takes, 4.0 * hinge / bowed)
		elif along > 0.0:
			takes = minf(takes, WELDED_ENDS * PI * PI * metal["stiff"] / (length * length))
		holds += takes * absf(along) + 2.0 * metal["hinge"] / length * sqrt(maxf(0.0, 1.0 - along * along))
	return holds


## What a blow does to the frame. at: where it landed (rig metres); push: the way the ground pushed (unit
## length); force: N at its hardest; work: J it took out of the rig. Returns {} if the steel holds, or the
## bend: { what: "bend", cuts (the points it puts in tubes, in order: each [node, node, the new point's
## name, how far from the first to the second it goes in, 0 to 1]), moves (each [node, how far it goes, a
## Vector2]), way ("fold", or the joint that gave first), held (N the steel carried when it first gave),
## at (where the blow's mark is left), size (m the steel moved) }. wound: the steel here gave a step ago to
## the same blow, so its spring is already wound up and takes none of this work.
static func blow(model: RigModel, at: Vector2, push: Vector2, force: float, work: float, wound := false) -> Dictionary:
	var on := model.nearest_on_tubes(at)
	if on["tube"] < 0 or work <= 0.0:
		return {}
	var metal := steel(model)
	var frame := _frame_of(model)
	var run := frame.run_of(on["tube"])
	var first := run[0]
	var last := run[run.size() - 1]
	var spot: Vector2 = on["at"]
	# what the blow fell on: a bend already in the tube (it folds there again), a welded joint (only the
	# joints can give), or a fresh stretch of tube (it can fold there, at a new point)
	var apex := ""
	var nearest := NEAR_A_NODE
	for node in run:
		if frame.nodes[node].distance_to(spot) < nearest:
			nearest = frame.nodes[node].distance_to(spot)
			apex = node
	var can_fold := apex == "" or frame.is_bend(apex)
	if not can_fold:
		apex = ""
	# how far along the tube it fell: the joint at each end takes its share of the blow, as a lever would give it
	var before := 0.0
	var whole := 0.0
	var off := INF
	for k in run.size() - 1:
		var a := frame.nodes[run[k]]
		var nearer := Geometry2D.get_closest_point_to_segment(spot, a, frame.nodes[run[k + 1]])
		if nearer.distance_to(spot) < off:
			off = nearer.distance_to(spot)
			before = whole + a.distance_to(nearer)
		whole += a.distance_to(frame.nodes[run[k + 1]])
	var share := before / maxf(whole, 1e-6)
	var levers := { first: maxf(1.0 - share, LEAST_LEVER), last: maxf(share, LEAST_LEVER) }

	var built := {}        # where each welded joint was built
	var middle := Vector2.ZERO
	var crossed := {}      # the tubes that cross as the blow lands: built that way, or already driven together
	var cuts := []
	var locked := {}       # the ways of giving that have met steel or gone as far as steel goes
	var left := work
	var moved := 0.0
	var travelled := 0.0   # m the blow's own spot has gone
	var way := ""
	var held := 0.0
	while moved < MOST_AT_ONCE - 1e-6:
		# the ways it can give now, each as [the force it takes, how far the steel moves for a metre of the blow's travel]
		var gives := {}
		var point := frame.nodes[apex] if apex != "" else _along(frame, run, share)
		if can_fold and not locked.has("fold"):
			var folds := _fold_takes(frame, run, apex, point, push, metal)
			if not folds.is_empty():
				gives["fold"] = folds
		for end: String in levers:
			if not locked.has(end):
				gives[end] = [joint_holds(frame, end, push, metal) / levers[end], 1.0 / levers[end]]
		var least := ""
		for key: String in gives:
			if least == "" or gives[key][0] < gives[least][0]:
				least = key
		if least == "" or gives[least][0] >= force:
			break
		var takes: float = gives[least][0]
		var gearing: float = gives[least][1]
		if way == "":
			way = least
			held = takes
			# what the steel stores as a spring before it gives, the blow gets back: a tube welded at both
			# ends and pressed at a point springs by its load over 3 E I L3 / a3 b3; a joint, by its tube's stretch
			var springs: float = metal["springs"] * whole
			if least == "fold":
				var a := maxf(run_chord(frame, run).normalized().dot(point - frame.nodes[first]), 0.01)
				var b := maxf(run_chord(frame, run).length() - a, 0.01)
				springs = 2.0 * metal["hinge"] * a * a * b * b / (3.0 * metal["stiff"] * (a + b) * (a + b))
			if not wound:
				left -= 0.5 * takes / gearing * springs
			if left <= 0.0:
				break
			for key: String in model.nodes:
				if not model.is_bend(key):
					built[key] = built_at(model, key)
					middle += model.nodes[key]
			middle /= maxf(1.0, built.size())
			for whole_run in frame.runs():
				for k in range(1, whole_run.size() - 1):
					frame.straight["kinks"][whole_run[k]] = _pair_name(whole_run[0], whole_run[whole_run.size() - 1])
			crossed = _crossings(frame, {}, true)
		var step := minf(minf(STEP, MOST_AT_ONCE - moved), left * gearing / takes)
		if step < 1e-5:
			break
		var kept_nodes := frame.nodes.duplicate()
		var kept_tubes := frame.tubes.duplicate()
		var kept_kinks: Dictionary = frame.straight["kinks"].duplicate()
		var kept_cuts := cuts.size()
		var kept_apex := apex
		var sound := true
		if least == "fold":
			if apex == "":
				apex = _cut_fold(frame, cuts, point, metal)
				run = _run_between(frame, first, last)
			_fold(frame, run, apex, push, step, metal)
		else:
			var to := frame.nodes[least] + push * step
			var from_built: Vector2 = to - built[least]
			if from_built.length() > MOST_IN_ALL:  # it has gone as far as it will
				to = built[least] + from_built.normalized() * MOST_IN_ALL
				step = to.distance_to(frame.nodes[least])
				sound = step > 1e-4
			if sound:
				_drive(frame, cuts, least, to, push, built, middle)
				run = _run_between(frame, first, last)
		if not (sound and _still_sound(frame, kept_nodes, crossed)):
			# steel has met steel, or folded as far as steel folds: this way is shut
			frame.nodes = kept_nodes
			frame.tubes = kept_tubes
			frame.straight["kinks"] = kept_kinks
			cuts.resize(kept_cuts)
			apex = kept_apex
			run = _run_between(frame, first, last)
			locked[least] = true
			continue
		moved += step
		travelled += step / gearing
		left -= takes * step / gearing
		if left <= 1e-9:
			break
	if moved < LEAST:
		return {}
	# the record: the points cut in, and how far each point went from where it was (a new one, from where it went in)
	var began := model.nodes.duplicate()
	for cut: Array in cuts:
		began[cut[2]] = (began[cut[0]] as Vector2).lerp(began[cut[1]], cut[3])
	var moves := []
	for key: String in frame.nodes:
		var by: Vector2 = frame.nodes[key] - began[key]
		if by.length() > 1e-6:
			moves.append([key, by])
	return { "what": "bend", "cuts": cuts, "moves": moves, "way": way, "held": held, "size": moved,
			"at": frame.nodes[apex] if apex != "" else spot + push * travelled }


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
	model.keep_straight()
	if not model.straight.has("kinks"):
		model.straight["kinks"] = {}
	for cut: Array in op["cuts"]:
		var tube := _tube_between(model, cut[0], cut[1]) if model.nodes.has(cut[0]) and model.nodes.has(cut[1]) else -1
		if tube < 0 or model.nodes.has(cut[2]):
			return
		var built := built_at(model, cut[0]).lerp(built_at(model, cut[1]), cut[3])   # where this spot of the tube was when the rig was built
		var point := model.split_tube(tube, model.nodes[cut[0]].lerp(model.nodes[cut[1]], cut[3]), cut[2])
		model.straight["kinks"][point] = RigModel._pair(built)
	# every point that moves pulls what is near it part of the way: [where it was, how far it goes, how far it reaches]
	var pulls := []
	var to := {}
	var most := -1
	for move: Array in op["moves"]:
		var node: String = move[0]
		if not model.nodes.has(node):
			continue
		var reach := LEAST_REACH
		for i in model.tubes_at(node):
			var ends := model.tube_ends(i)
			reach = maxf(reach, SOFT_REACH * ends[0].distance_to(ends[1]))
		if most < 0 or (move[1] as Vector2).length() > (pulls[most][1] as Vector2).length():
			most = pulls.size()
		pulls.append([model.nodes[node], move[1], reach])
		to[node] = model.nodes[node] + move[1]
	if pulls.is_empty():
		return
	var pivots := PackedVector2Array()
	for station in model.stations:
		pivots.append(station["arm_pivot"])
	model.move_nodes(to)
	for i in model.stations.size():  # an arm goes with its pivot, whole
		model.stations[i]["hub"] += model.stations[i]["arm_pivot"] - pivots[i]
	for placed in model.parts:
		placed["at"] += carried(placed["at"], pulls)
	for panel in model.panels:
		_crumple(panel, pulls, most)
	for scar in model.scars:
		scar["at"] += carried(scar["at"], pulls)
	var marked := model.nearest_on_tubes(op["at"])
	if marked["tube"] >= 0:
		var ends := model.tube_ends(marked["tube"])
		model.add_scar(marked["at"], (ends[1] - ends[0]).angle(), maxf(LEAST_SCAR, op["size"] * SCAR_FOR_A_BEND))


## How far something at `point` goes when points of the frame move: all the way with one it sits on, none
## of the way with one further off than its reach, and between several, their mean. pulls: each [where the
## point was, how far it went, how far it reaches].
static func carried(point: Vector2, pulls: Array) -> Vector2:
	var sum := Vector2.ZERO
	var weight := 0.0
	for pull: Array in pulls:
		var share := maxf(0.0, 1.0 - point.distance_to(pull[0]) / pull[2])
		sum += pull[1] * share
		weight += share
	return sum / maxf(1.0, weight)


## From one welded end of a length of tube to the other.
static func run_chord(model: RigModel, run: PackedStringArray) -> Vector2:
	return model.nodes[run[run.size() - 1]] - model.nodes[run[0]]


# ---- inside: the frame as a blow works on it ----

# A rig's frame alone, to try a blow on: its points, its tubes and which points are bends.
static func _frame_of(model: RigModel) -> RigModel:
	var frame := RigModel.new(model.catalog)
	frame.tube_stock = model.tube_stock
	frame.nodes = model.nodes.duplicate()
	frame.tubes = model.tubes.duplicate()
	frame.straight = { "kinks": model.straight.get("kinks", {}).duplicate() }
	return frame


# The length of tube between two welded joints, as its nodes from the first to the second.
static func _run_between(frame: RigModel, first: String, last: String) -> PackedStringArray:
	for run in _runs_from(frame, first):
		if run[run.size() - 1] == last:
			return run
	return PackedStringArray([first, last])


# The spot a share of the way along a length of tube.
static func _along(frame: RigModel, run: PackedStringArray, share: float) -> Vector2:
	var whole := 0.0
	for k in run.size() - 1:
		whole += frame.nodes[run[k]].distance_to(frame.nodes[run[k + 1]])
	var to_go := share * whole
	for k in run.size() - 1:
		var piece := frame.nodes[run[k]].distance_to(frame.nodes[run[k + 1]])
		if to_go <= piece or k == run.size() - 2:
			return frame.nodes[run[k]].lerp(frame.nodes[run[k + 1]], clampf(to_go / maxf(piece, 1e-6), 0.0, 1.0))
		to_go -= piece
	return frame.nodes[run[0]]


# What a length of tube is called while a blow is worked out: its two welded ends. Each bend carries the
# name of the length it is in (in place of where that spot of the tube was built, which a frame being tried has no use for).
static func _pair_name(a: String, b: String) -> String:
	return a + "~" + b if a < b else b + "~" + a


static func _name_of(frame: RigModel, tube: PackedStringArray) -> String:
	var kinks: Dictionary = frame.straight["kinks"]
	if kinks.has(tube[0]):
		return kinks[tube[0]]
	return kinks[tube[1]] if kinks.has(tube[1]) else _pair_name(tube[0], tube[1])


# The lengths of tube that meet at a welded joint, each as its nodes from the joint outward.
static func _runs_from(model: RigModel, node: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for i in model.tubes_at(node):
		var run := model.run_of(i)
		if run[0] != node:
			run.reverse()
		out.append(run)
	return out


# What it takes to fold a length of tube at `point` (where its bend `apex` is, or where one would go in):
# [the force, how far the steel moves for a metre of the blow's travel], or [] if the blow only grazes it.
# A hinge beside each welded end and one at the point; and the deeper the fold already is, the more the
# blow has to stretch the tube as well (added to the bending, which errs a little on the stiff side).
static func _fold_takes(frame: RigModel, run: PackedStringArray, apex: String, point: Vector2, push: Vector2, metal: Dictionary) -> Array:
	var chord := run_chord(frame, run)
	var along := chord.normalized()
	var graze := absf(push.cross(along))
	var a := (point - frame.nodes[run[0]]).dot(along)
	var b := chord.length() - a
	if graze < LEAST_GRAZE or a < SHORTEST_PIECE or b < SHORTEST_PIECE:
		return []
	var levers := 1.0 / a + 1.0 / b
	var hinge: float = metal["hinge"] * (FLATTENED if apex != "" and is_kink(frame, apex, metal) else 1.0)
	var deep := (point - frame.nodes[run[0]]).cross(along) * signf(push.cross(along))  # how deep it is folded the way the blow pushes
	return [(metal["hinge"] * levers + hinge * levers + metal["squash"] * maxf(0.0, deep) * levers) / graze, 1.0 / graze]


# Put the points of a fold into the tube at a spot: the one the blow lands on and, where there is room,
# one a hinge's half length each side of it. Returns the middle one.
static func _cut_fold(frame: RigModel, cuts: Array, spot: Vector2, metal: Dictionary) -> String:
	var on := frame.nearest_on_tubes(spot)
	var a := frame.tubes[on["tube"]][0]
	var b := frame.tubes[on["tube"]][1]
	var apex := _cut(frame, cuts, a, b, on["share"])
	for side: String in [a, b]:
		var room := frame.nodes[side].distance_to(frame.nodes[apex])
		var half: float = metal["half_hinge"]
		if room >= 2.0 * half and half >= SHORTEST_PIECE:
			_cut(frame, cuts, apex, side, half / room)
	return apex


# Put a point in the tube between two nodes, `share` of the way from the first to the second.
static func _cut(frame: RigModel, cuts: Array, a: String, b: String, share: float) -> String:
	var number := 1
	while frame.nodes.has("k%d" % number):
		number += 1
	var tube := _tube_between(frame, a, b)
	var named := _name_of(frame, frame.tubes[tube])
	var point := frame.split_tube(tube, frame.nodes[a].lerp(frame.nodes[b], share), "k%d" % number)
	frame.straight["kinks"][point] = named
	cuts.append([a, b, point, share])
	return point


# Fold a length of tube `step` further at its bend `apex`, square to the line between its welded ends:
# each side of the bend turns about its own end, taking the bends already in it along. While the fold is
# still a bow, its three points share the turn; once it has kinked, the middle one takes it all.
static func _fold(frame: RigModel, run: PackedStringArray, apex: String, push: Vector2, step: float, metal: Dictionary) -> void:
	var from := frame.nodes[run[0]]
	var chord := run_chord(frame, run)
	var along := chord.normalized()
	var square := (push - along * push.dot(along)).normalized()
	var a := (frame.nodes[apex] - from).dot(along)
	var b := chord.length() - a
	var at := run.find(apex)
	var back := 0.0
	if at >= 2 and at <= run.size() - 3 and turn_at(frame, apex) < metal["flat"] / 3.0:
		var before := frame.nodes[apex].distance_to(frame.nodes[run[at - 1]])
		var after := frame.nodes[apex].distance_to(frame.nodes[run[at + 1]])
		if maxf(before, after) <= 1.5 * metal["half_hinge"]:
			back = 2.0 / 3.0 * step * (1.0 / a + 1.0 / b) * before * after / (before + after)
	for k in range(1, run.size() - 1):
		var reach := (frame.nodes[run[k]] - from).dot(along)
		var goes := step * clampf(reach / a if reach <= a else (chord.length() - reach) / b, 0.0, 1.0)
		frame.nodes[run[k]] += square * (goes - back if k == at else goes)


# Drive a welded joint to a new place. The tubes that meet there keep their length: one whose far end is
# now nearer bows out sideways (at the bends it has, or at a new one in its middle); one pulled straight
# and then further is stretched.
static func _drive(frame: RigModel, cuts: Array, node: String, to: Vector2, push: Vector2, built: Dictionary, middle: Vector2) -> void:
	var from := frame.nodes[node]
	var runs := _runs_from(frame, node)
	var shapes := []   # for each run: its length, and where each of its bends sits: x along the line between its ends (0 to 1), y metres off it
	for run in runs:
		var chord := frame.nodes[run[run.size() - 1]] - from
		var across := chord.normalized().orthogonal()
		var length := 0.0
		var bends := PackedVector2Array()
		for k in run.size() - 1:
			length += frame.nodes[run[k]].distance_to(frame.nodes[run[k + 1]])
			if k > 0:
				var off := frame.nodes[run[k]] - from
				bends.append(Vector2(off.dot(chord) / chord.length_squared(), off.dot(across)))
		shapes.append([length, bends])
	frame.nodes[node] = to
	for r in runs.size():
		var run := runs[r]
		var far := frame.nodes[run[run.size() - 1]]
		var chord := far - to
		var across := chord.normalized().orthogonal()
		var length: float = shapes[r][0]
		var bends: PackedVector2Array = shapes[r][1]
		# which side a straight tube bows to: the way the blow shoves it, or else in toward the middle of the frame
		var side := push.dot(across)
		if absf(side) < 0.2:
			side = (middle - (to + far) * 0.5).dot(across)
		if bends.is_empty():
			length = maxf(length, (built[node] as Vector2).distance_to(built[run[1]]))
			if chord.length() >= length * (1.0 - BUCKLES_AT):
				continue  # squashed a little, or stretched: it stays straight
			run = PackedStringArray([node, _cut(frame, cuts, node, run[1], 0.5), run[1]])
			bends.append(Vector2(0.5, signf(side) if side != 0.0 else 1.0))
		else:
			var deepest := 0
			var mid := 0
			for k in bends.size():
				if absf(bends[k].y) > absf(bends[deepest].y):
					deepest = k
				if absf(bends[k].x - 0.5) < absf(bends[mid].x - 0.5):
					mid = k
			if absf(bends[deepest].y) < 1e-4:  # pulled straight earlier: it bows again at its middle bend
				bends[mid].y = signf(side) if side != 0.0 else 1.0
		# how much deeper (or shallower) the bends must sit for the tube to be as long as it was
		var scale := 0.0
		if chord.length() < length:
			var low := 0.0
			var high := 1.0
			while _length_with(to, chord, across, bends, high) < length and high < 1e6:
				high *= 2.0
			for halving in 40:
				scale = 0.5 * (low + high)
				if _length_with(to, chord, across, bends, scale) < length:
					low = scale
				else:
					high = scale
		for k in bends.size():
			frame.nodes[run[k + 1]] = to + chord * bends[k].x + across * bends[k].y * scale


static func _length_with(from: Vector2, chord: Vector2, across: Vector2, bends: PackedVector2Array, scale: float) -> float:
	var length := 0.0
	var last := from
	for bend in bends:
		var next := from + chord * bend.x + across * bend.y * scale
		length += last.distance_to(next)
		last = next
	return length + last.distance_to(from + chord)


# Whether the frame can be as it now is: no length of tube folded up past LEAST_CHORD, no piece of tube
# crushed to nothing, and no tube that has moved now crossing one it did not cross when the blow landed.
static func _still_sound(frame: RigModel, was: Dictionary, crossed: Dictionary) -> bool:
	var moved := {}
	for key: String in frame.nodes:
		if not was.has(key) or was[key] != frame.nodes[key]:
			moved[key] = true
	for i in frame.tubes.size():
		var tube := frame.tubes[i]
		if not (moved.has(tube[0]) or moved.has(tube[1])):
			continue
		if frame.nodes[tube[0]].distance_to(frame.nodes[tube[1]]) < SHORTEST_PIECE:
			return false
		var run := frame.run_of(i)
		var length := 0.0
		for k in run.size() - 1:
			length += frame.nodes[run[k]].distance_to(frame.nodes[run[k + 1]])
		if run_chord(frame, run).length() < LEAST_CHORD * length:
			return false
	for pair: String in _crossings(frame, moved, false):
		if not crossed.has(pair):
			return false
	return true


# The lengths of tube that cross one another, as "length|length". all: look at every tube; else only at
# those with an end among `moved`.
static func _crossings(frame: RigModel, moved: Dictionary, all: bool) -> Dictionary:
	var names := PackedStringArray()
	for tube in frame.tubes:
		names.append(_name_of(frame, tube))
	var out := {}
	for i in frame.tubes.size():
		var one := frame.tubes[i]
		if not (all or moved.has(one[0]) or moved.has(one[1])):
			continue
		for k in frame.tubes.size():
			var other := frame.tubes[k]
			if names[i] == names[k] or one[0] == other[0] or one[0] == other[1] or one[1] == other[0] or one[1] == other[1]:
				continue
			if Geometry2D.segment_intersects_segment(frame.nodes[one[0]], frame.nodes[one[1]], frame.nodes[other[0]], frame.nodes[other[1]]) != null:
				out[names[i] + "|" + names[k] if names[i] < names[k] else names[k] + "|" + names[i]] = true
	return out


# Sheet near the points that moved goes with them: its corners go their share, and an edge that runs past
# the point that moved most gets a new corner there, so the dent shows in its outline.
static func _crumple(panel: Dictionary, pulls: Array, most: int) -> void:
	var outline: PackedVector2Array = panel["points"].duplicate()
	var joint: Vector2 = pulls[most][0]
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
		var by := carried(outline[i], pulls)
		moved = moved or by != Vector2.ZERO
		outline[i] += by
	if not moved or not RigModel.outline_ok(outline):
		return  # sheet that would fold over itself is left as it was
	panel["points"] = outline
	for stuck: Dictionary in panel["stickers"]:
		stuck["at"] += carried(stuck["at"], pulls)


## Where a point of the frame was when the rig was built: a welded joint, or the spot along its tube where
## a bend has since gone in.
static func built_at(model: RigModel, node: String) -> Vector2:
	if model.is_bend(node):
		return JsonFile.vec(model.straight["kinks"][node])
	if not model.straight.is_empty() and model.straight["nodes"].has(node):
		return JsonFile.vec(model.straight["nodes"][node])
	return model.nodes[node]


static func _tube_between(model: RigModel, a: String, b: String) -> int:
	for i in model.tubes.size():
		if model.tubes[i].has(a) and model.tubes[i].has(b):
			return i
	return -1
