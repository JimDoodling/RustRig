class_name RigView
extends Node2D
## Draws a rig where the physics says it is (or standing as drawn, in the garage). Everything is built once
## from the rig's model; after that each frame only moves the pieces (and redraws the few that change
## shape: coilovers and prop shafts).

const FAR_SIDE_OFFSET := Vector2(0.05, 0.06)  # the far side of the frame peeks out up and ahead of the near side
const ASKEW := deg_to_rad(5.0)   # how far an engine torn off its mounts hangs out of line,
const DROPPED := 0.04            # and how far it has dropped, m
# The seated driver is whole painted pictures (WalkerFrames clip "seat") rendered at these leans (radians, rows)
# and nods, lifted SEAT_LIFT (in a 1.75 m body's metres) so the feet stay in the picture
# (tests/_export_poses.gd --seat, then rebuild/artmaker/driver_body/frames.py --no-tank).
const SEAT_LEANS: Array[float] = [-0.35, -0.233, -0.117, 0.0, 0.117, 0.233, 0.35]
const SEAT_NODS: Array[float] = [-0.3, 0.0, 0.3]
const SEAT_LIFT := 0.65
const SEAT_BOB_SHOWN := 0.5     # share of the sink and lift into the cushion the picture moves by (the hands stay on the wheel)

var _model: RigModel
var _space: ViewSpace
var _frame: Node2D
var _arms: Array[ArmArt] = []
var _wheels: Array[Node2D] = []
var _coilovers: Array[CoiloverView] = []
var _shafts: Array[Dictionary] = []  # { station, path (rig frame), spans: Array[ShaftView] }
var _driver: RagdollView            # the driver in the seat, a body with joints; null on a rig with no seat
var _driver_at := Vector2.ZERO       # where the driver part is, in the rig's frame
var _driver_body := {}               # how the driver sits (the driver part's "body")
var _driver_faces := 1.0
var _seat_pic: WalkerFrames = null   # the driver in the seat as a whole picture (in _driver), if there are seat pictures
var _seat_at: Node2D = null
var _near_pic: WalkerFrames = null  # the near arm and leg again, over the steering wheel and column (seat_near)
var _near_at: Node2D = null
var _track: TrackArt                 # the crawler track's belt; null on a rig with none
var _track_loop := PackedVector2Array()   # its outside as it stands in the garage, rig frame
var _track_wheels: Array[TrackWheelArt] = []   # the sprocket, idler and rollers, turned as the belt runs
var _live_track := false             # the physics lays the belt (show_track), not the rig as drawn
var _track_front: Node2D             # the track's wheels and the idler's arm, over the belt, moving with the frame
var _idler_arm: IdlerArmArt
var _track_info := {}                # RigTrack.of the rig
var _pods := {}                      # station: its PodArt, for the stations with track pods in place of tyres
var _pod_angles := {}                # station: the pod's angle the physics last gave (show_pods), radians, y up
var _jockeys: Array[Dictionary] = [] # { art, position, rotation, about, turn }: jockey wheels, swung up when hitched
var _jockeys_up := false
var _towbars: Array[TowbarArt] = []  # towbars on its nose, pointed at the ball it is towed by
var _swaying: Array[Sway] = []      # what moves of itself as the frame is thrown about (whip antennas, carried rigs)

const JOCKEY_CLAMP := 0.07           # m above the jockey part's place: its clamp on the drawbar, which it swivels on


## Build the picture of a rig. Call again after the rig has changed.
func setup(model: RigModel, space: ViewSpace) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_arms.clear()
	_swaying.clear()
	_wheels.clear()
	_coilovers.clear()
	_shafts.clear()
	_driver = null
	_track = null
	_track_wheels.clear()
	_live_track = false
	_track_front = null
	_idler_arm = null
	_pods.clear()
	_pod_angles.clear()
	_jockeys.clear()
	_towbars.clear()
	_jockeys_up = false
	_model = model
	_space = space

	for drawn in RigDriveline.new(model).shafts:
		var spans: Array[ShaftView] = []
		for k in drawn["path"].size() - 1:
			var span := ShaftView.new()
			add_child(span)
			spans.append(span)
		_shafts.append({ "station": drawn["station"], "path": drawn["path"], "spans": spans, "before": drawn["before"] })

	_frame = Node2D.new()
	add_child(_frame)
	var far := FrameArt.new()
	far.position = ViewSpace.local(FAR_SIDE_OFFSET)
	far.setup(model, model.paint.darkened(0.45))
	_frame.add_child(far)
	_add_panels(model, true)
	for piece in model.fitted():
		if piece["id"] == RigModel.DRIVER and piece["def"].has("body"):
			# the driver: a body with joints, sat in the seat with hands on the wheel and feet on the pedals
			_driver = RagdollView.new()
			_driver_at = piece["at"]
			_driver_body = piece["def"]["body"]
			_driver_faces = -1.0 if piece["flip"] else 1.0
			_frame.add_child(_driver)
			if WalkerFrames.has("seat"):   # the pieces stay for when they are thrown out; the seat shows a picture
				for bone in _driver.get_children():
					bone.visible = false
				_seat_at = Node2D.new()
				_seat_pic = WalkerFrames.new()
				_seat_at.add_child(_seat_pic)
				_driver.add_child(_seat_at)
			pose_driver(0.0, 0.0, 0.0)
			continue
		var picture := PartArt.of(piece)
		if picture is Sway:
			_swaying.append(picture)
		if picture is TowbarArt:
			_towbars.append(picture)
		if picture is TrackWheelArt:
			_track_wheels.append(picture)
			picture.home = picture.position
		if picture != null:
			if model.parts[piece["of"]]["broken"]:   # torn off its mounts, it hangs askew
				var about := ViewSpace.local(model.parts[piece["of"]]["at"])
				picture.position = about + (picture.position - about).rotated(ASKEW) + ViewSpace.local(Vector2(0.0, -DROPPED))
				picture.rotation += ASKEW
			_frame.add_child(picture)
			if piece["def"].get("jockey", false):
				# it swings up about its clamp to lie along the drawbar, the wheel back, away from the coupling
				var back := -1.0 if RigHitch.coupling(model).x > piece["at"].x else 1.0
				_jockeys.append({ "art": picture, "position": picture.position, "rotation": picture.rotation,
					"about": ViewSpace.local(piece["at"] + Vector2(0.0, JOCKEY_CLAMP)), "turn": -back * PI / 2.0 })
	for piece in model.fitted():
		if _driver != null and piece["def"].has("over_driver"):
			# what is nearer than the driver (the steering wheel and the seat's near side bar) drawn again over them
			var wheel_def: Dictionary = piece["def"].duplicate()
			wheel_def["sprite"] = (wheel_def["sprite"] as Dictionary).duplicate()
			wheel_def["sprite"]["file"] = wheel_def["over_driver"]
			var over := piece.duplicate()
			over["def"] = wheel_def
			over["paint"] = ""
			over["wear"] = 0.0
			_frame.add_child(PartArt.of(over))
			if _seat_pic != null and WalkerFrames.has("seat_near") and wheel_def.has("over_near"):
				# the near arm and leg are nearer than the wheel and its column; the seat's near side bar nearer still
				_near_at = Node2D.new()
				_near_pic = WalkerFrames.new()
				_near_at.add_child(_near_pic)
				_near_at.visible = _driver.visible
				_frame.add_child(_near_at)
				var bar := over.duplicate()
				bar["def"] = wheel_def.duplicate()
				bar["def"]["sprite"] = (wheel_def["sprite"] as Dictionary).duplicate()
				bar["def"]["sprite"]["file"] = wheel_def["over_near"]
				_frame.add_child(PartArt.of(bar))
				pose_driver(0.0, 0.0, 0.0)
	var near := FrameArt.new()
	near.setup(model, model.paint)
	_frame.add_child(near)
	_add_panels(model, false)
	if not model.scars.is_empty():
		var scars := ScarArt.new()
		scars.setup(model)
		_frame.add_child(scars)

	for i in model.stations.size():
		var station := model.stations[i]
		var arm := ArmArt.new()
		arm.setup(station["hub"] - station["arm_pivot"], station["shock_on_arm"], model.axle_of(i)["housing_radius"])
		add_child(arm)
		_arms.append(arm)
	for i in model.stations.size():
		var coilover := CoiloverView.new()
		coilover.setup(model.coilover_of(i))
		add_child(coilover)
		_coilovers.append(coilover)
	var track := RigTrack.of(model)
	_track_info = track
	if not track.is_empty():   # the belt goes over the frame and the arms, under the road wheels it runs round
		_track = TrackArt.new()
		_track.setup(track["link"], track["links"])
		add_child(_track)
		_track_loop = RigTrack.loop(model)
		# the sprocket, idler and rollers go over the belt as the road wheels do, the idler on its arm
		_track_front = Node2D.new()
		add_child(_track_front)
		_idler_arm = IdlerArmArt.new()
		_idler_arm.show_arm(RigTrack.idler_arm(track))
		_track_front.add_child(_idler_arm)
		for wheel in _track_wheels:
			wheel.setup(wheel.role, wheel.radius / ViewSpace.PIXELS_PER_METRE, track["link"]["pitch"], track["link"]["thickness"], track["links"])
			wheel.get_parent().remove_child(wheel)
			_track_front.add_child(wheel)
	for i in model.stations.size():
		var station := model.stations[i]
		var pod := TrackPods.of(model, i)
		if not pod.is_empty():   # track pods in place of the tyres, turning about the hub
			var pod_art := PodArt.new()
			pod_art.setup(station["pod"], pod)
			add_child(pod_art)
			_wheels.append(pod_art)
			_pods[i] = pod_art
			continue
		var wheel := PartArt.wheel(station["tyre"], model.tyre_of(i), station["rim"], model.rim_paint(i), model.catalog.wheel_art(), station["rim_wear"], station.get("grip", ""))
		add_child(wheel)
		_wheels.append(wheel)


# The panels on the near side (over the frame) or on the far side (behind the parts).
func _add_panels(model: RigModel, behind: bool) -> void:
	for panel in model.panels:
		if panel["behind"] == behind:
			var sheet := PanelArt.new()
			sheet.setup(panel, model.catalog)
			_frame.add_child(sheet)


## Show the driver in the seat, or the seat empty while they are out on foot.
## A trailer's jockey wheels: swung up along the drawbar while it is on the hitch, down to stand on when let off.
func stow_jockey(up: bool) -> void:
	if up == _jockeys_up:
		return
	_jockeys_up = up
	for jockey in _jockeys:
		var art: Node2D = jockey["art"]
		var turn: float = jockey["turn"] if up else 0.0
		art.position = jockey["about"] + (jockey["position"] - jockey["about"]).rotated(turn)
		art.rotation = jockey["rotation"] + turn


func seat_driver(seated: bool) -> void:
	if _driver != null:
		_driver.visible = seated
	if _near_at != null:
		_near_at.visible = seated


## The driver moves in the seat (see SeatedBody.pose): leans forward (radians, positive) or back from the
## seat's back, nods the head, and sits up off the seat (metres, positive) or down into it. Hands stay on the
## wheel and feet on the pedals.
func pose_driver(lean: float, nod: float, bob: float) -> void:
	if _driver == null:
		return
	if _seat_pic != null:
		var size: float = _driver_body["size"]
		var row := _nearest(SEAT_LEANS, lean)
		var col := _nearest(SEAT_NODS, nod)
		_seat_pic.show_frame("seat", row * SEAT_NODS.size() + col, _driver_faces, size / WalkerFrames.clip_scale("seat"))
		var at := _driver_at + Vector2(0.0, (bob * SEAT_BOB_SHOWN - SEAT_LIFT * size))   # the picture's ground is SEAT_LIFT below the part
		_seat_at.position = Vector2(at.x, -at.y) * ViewSpace.PIXELS_PER_METRE
		if _near_pic != null:
			_near_pic.show_frame("seat_near", row * SEAT_NODS.size() + col, _driver_faces, size / WalkerFrames.clip_scale("seat"))
			_near_at.position = _seat_at.position
		return
	_driver.show_points(driver_points(lean, nod, bob), _driver_faces, _driver_body["size"], Transform2D(0.0, Vector2(1.0, -1.0) * ViewSpace.PIXELS_PER_METRE, 0.0, Vector2.ZERO))


static func _nearest(steps: Array[float], value: float) -> int:
	var best := 0
	for i in steps.size():
		if absf(steps[i] - value) < absf(steps[best] - value):
			best = i
	return best


## The seated driver's points (Ragdoll's order) in the rig's frame, metres. Empty with no driver.
func driver_points(lean: float, nod: float, bob: float) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if _driver == null:
		return points
	for p in SeatedBody.pose(_driver_body, lean, nod, bob):
		points.append(_driver_at + Vector2(p.x * _driver_faces, p.y))
	return points


## loop: what RigSim.track_loop() returns: the belt as the physics lays it (empty: the track is off its wheels);
## recoil: metres the idler's arm has been pushed back (the track readings' "recoil").
func show_track(loop: PackedFloat64Array, recoil := 0.0) -> void:
	if _track == null:
		return
	_live_track = true
	var drawn := PackedVector2Array()
	var travel := 0.0
	if loop.size() >= 7:
		travel = loop[0]
		for k in range(1, loop.size() - 1, 2):
			drawn.append(_space.point(loop[k], loop[k + 1]))
	_track.show_loop(drawn, travel)
	for wheel in _track_wheels:
		wheel.turn_with(travel)
	if _idler_arm != null:
		var arm := RigTrack.idler_arm(_track_info, recoil)
		_idler_arm.show_arm(arm)
		for wheel in _track_wheels:
			if wheel.role == "idler":
				wheel.position = ViewSpace.local(arm["hub"])


## stations: the rig readings' "stations"; each with track pods has a "pod" reading (its angle and how far
## its band has run round). Call before show_bodies.
func show_pods(stations: Array) -> void:
	for i in _pods:
		if i < stations.size() and stations[i].has("pod"):
			var reading: Dictionary = stations[i]["pod"]
			_pod_angles[i] = reading["angle"]
			_pods[i].show_travel(reading["travel"])


## Point any towbar on this rig at the ball it is coupled to: `ball` in world metres, `bodies` this rig's pose
## (its frame's x, y and angle first).
func aim_towbars(ball: Vector2, bodies: PackedFloat64Array) -> void:
	if _towbars.is_empty() or bodies.size() < 3:
		return
	var local := (ball - Vector2(bodies[0], bodies[1])).rotated(-bodies[2])
	for bar in _towbars:
		bar.aim(local)


## Off the ball, a towbar's tip rests down on the ground in front of the vehicle.
func rest_towbars() -> void:
	for bar in _towbars:
		bar.aim(bar.pin + Vector2(0.95, -0.31) * bar.long)


## bodies: what RigSim.rig_bodies() returns (or RigPhysics.design_pose()).
func show_bodies(bodies: PackedFloat64Array) -> void:
	if bodies.is_empty():
		return
	_frame.position = _space.point(bodies[0], bodies[1])
	_frame.rotation = -bodies[2]
	for one in _swaying:
		one.carrier_at(Vector3(bodies[0], bodies[1], bodies[2]))
	if _track_front != null:
		_track_front.position = _frame.position
		_track_front.rotation = _frame.rotation
	if _track != null and not _live_track:
		var drawn := PackedVector2Array()
		for point in _track_loop:
			drawn.append(_frame.transform * ViewSpace.local(point))
		_track.show_loop(drawn, 0.0)
	for i in _model.stations.size():
		var at := 3 + i * 10
		_arms[i].position = _space.point(bodies[at], bodies[at + 1])
		_arms[i].rotation = -bodies[at + 2]
		_wheels[i].position = _space.point(bodies[at + 3], bodies[at + 4])
		_wheels[i].rotation = -bodies[at + 5]
		if _pods.has(i):   # a pod is not turned by the hub: it lies as the physics tips it, or level with the frame
			_wheels[i].rotation = -_pod_angles[i] if _pod_angles.has(i) else _frame.rotation
		_coilovers[i].show_between(_space.point(bodies[at + 8], bodies[at + 9]), _space.point(bodies[at + 6], bodies[at + 7]))
	for shaft in _shafts:
		# A shaft runs along the frame from bend to bend, then out to the axle's pinion, which rides on the
		# arm a little inboard of the hub and moves with the suspension.
		var station: int = shaft["station"]
		var at := 3 + station * 10
		var saved := _model.stations[station]
		var pinion := _pinion_now(station)
		var turn: float = (bodies[at + 2] - bodies[at + 5]) * saved["final_drive"]
		var path: PackedVector2Array = shaft["path"]
		# a shaft to an axle driven through the one before it starts at that axle's pinion, wherever it now rides
		var from := _frame.transform * ViewSpace.local(path[0]) if shaft["before"] < 0 else _pinion_now(shaft["before"])
		for k in shaft["spans"].size():
			var to := pinion if k == path.size() - 2 else _frame.transform * ViewSpace.local(path[k + 1])
			shaft["spans"][k].show_between(from, to, turn)
			from = to


# Where a station's pinion is on the screen now: on its arm, a little inboard of the hub.
func _pinion_now(station: int) -> Vector2:
	if not _track_info.is_empty() and _track_info["stations"].has(station):   # a track is driven at its sprocket, on the frame
		return _frame.transform * ViewSpace.local(_track_info["sprocket"])
	var saved := _model.stations[station]
	return _wheels[station].position - Vector2.from_angle(_arms[station].rotation) \
			* signf(saved["hub"].x - saved["arm_pivot"].x) * _model.axle_of(station)["pinion_reach"] * ViewSpace.PIXELS_PER_METRE
