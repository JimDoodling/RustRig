class_name RigView
extends Node2D
## Draws a rig where the physics says it is (or standing as drawn, in the garage). Everything is built once
## from the rig's model; after that each frame only moves the pieces (and redraws the few that change
## shape: coilovers and prop shafts).

const FAR_SIDE_OFFSET := Vector2(0.05, 0.06)  # the far side of the frame peeks out up and ahead of the near side
const ASKEW := deg_to_rad(5.0)   # how far an engine torn off its mounts hangs out of line,
const DROPPED := 0.04            # and how far it has dropped, m

var _model: RigModel
var _space: ViewSpace
var _frame: Node2D
var _arms: Array[ArmArt] = []
var _wheels: Array[Node2D] = []
var _coilovers: Array[CoiloverView] = []
var _shafts: Array[Dictionary] = []  # { station, path (rig frame), spans: Array[ShaftView] }
var _driver: Node2D                  # the driver in the seat; null on a rig with no seat
var _driver_at := Vector2.ZERO       # where the driver's picture sits upright, and the hips it sways about
var _driver_hips := Vector2.ZERO
var _driver_faces := 1.0


## Build the picture of a rig. Call again after the rig has changed.
func setup(model: RigModel, space: ViewSpace) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_arms.clear()
	_wheels.clear()
	_coilovers.clear()
	_shafts.clear()
	_driver = null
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
		var picture := PartArt.of(piece)
		if picture != null:
			if model.parts[piece["of"]]["broken"]:   # torn off its mounts, it hangs askew
				var about := ViewSpace.local(model.parts[piece["of"]]["at"])
				picture.position = about + (picture.position - about).rotated(ASKEW) + ViewSpace.local(Vector2(0.0, -DROPPED))
				picture.rotation += ASKEW
			_frame.add_child(picture)
			if piece["id"] == RigModel.DRIVER:
				_driver = picture
				_driver_at = picture.position
				_driver_faces = -1.0 if piece["flip"] else 1.0
				_driver_hips = ViewSpace.local(piece["at"] + RigModel.mirrored(Ragdoll.SEAT_HIPS, piece["flip"]))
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
	for i in model.stations.size():
		var station := model.stations[i]
		var wheel := PartArt.wheel(station["tyre"], model.tyre_of(i), station["rim"], model.rim_paint(i), model.catalog.wheel_art(), station["rim_wear"])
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
func seat_driver(seated: bool) -> void:
	if _driver != null:
		_driver.visible = seated


## The driver sways on the belt: leans forward (radians, positive) or back, about the hips.
func lean_driver(lean: float) -> void:
	if _driver == null:
		return
	var turn := lean * _driver_faces   # forward is clockwise on the screen for a driver facing the nose
	_driver.rotation = turn
	_driver.position = _driver_hips + (_driver_at - _driver_hips).rotated(turn)


## bodies: what RigSim.rig_bodies() returns (or RigPhysics.design_pose()).
func show_bodies(bodies: PackedFloat64Array) -> void:
	if bodies.is_empty():
		return
	_frame.position = _space.point(bodies[0], bodies[1])
	_frame.rotation = -bodies[2]
	for i in _model.stations.size():
		var at := 3 + i * 10
		_arms[i].position = _space.point(bodies[at], bodies[at + 1])
		_arms[i].rotation = -bodies[at + 2]
		_wheels[i].position = _space.point(bodies[at + 3], bodies[at + 4])
		_wheels[i].rotation = -bodies[at + 5]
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
	var saved := _model.stations[station]
	return _wheels[station].position - Vector2.from_angle(_arms[station].rotation) \
			* signf(saved["hub"].x - saved["arm_pivot"].x) * _model.axle_of(station)["pinion_reach"] * ViewSpace.PIXELS_PER_METRE
