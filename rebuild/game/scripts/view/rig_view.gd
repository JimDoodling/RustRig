class_name RigView
extends Node2D
## Draws a rig where the physics says it is (or standing as drawn, in the garage). Everything is built once
## from the rig's model; after that each frame only moves the pieces (and redraws the few that change
## shape: coilovers and prop shafts).

const ART := "res://art/parts/"
const FAR_SIDE_OFFSET := Vector2(0.05, 0.06)  # the far side of the frame peeks out up and ahead of the near side
const PLATE := Color(0.55, 0.57, 0.6)

var _model: RigModel
var _space: ViewSpace
var _frame: Node2D
var _arms: Array[ArmArt] = []
var _wheels: Array[Sprite2D] = []
var _coilovers: Array[CoiloverView] = []
var _shafts: Array[Dictionary] = []  # { station, path (rig frame), spans: Array[ShaftView] }


## Build the picture of a rig. Call again after the rig has changed.
func setup(model: RigModel, space: ViewSpace) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_arms.clear()
	_wheels.clear()
	_coilovers.clear()
	_shafts.clear()
	_model = model
	_space = space

	for drawn in RigDriveline.new(model).shafts:
		var spans: Array[ShaftView] = []
		for k in drawn["path"].size() - 1:
			var span := ShaftView.new()
			add_child(span)
			spans.append(span)
		_shafts.append({ "station": drawn["station"], "path": drawn["path"], "spans": spans })

	_frame = Node2D.new()
	add_child(_frame)
	var far := FrameArt.new()
	far.position = ViewSpace.local(FAR_SIDE_OFFSET)
	far.setup(model, model.paint.darkened(0.45))
	_frame.add_child(far)
	for piece in model.fitted():
		_add_part(piece)
	var near := FrameArt.new()
	near.setup(model, model.paint)
	_frame.add_child(near)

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
		var wheel := _sprite(model.tyre_of(i)["sprite"], false)
		add_child(wheel)
		_wheels.append(wheel)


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
		var pinion: Vector2 = _wheels[station].position - Vector2.from_angle(_arms[station].rotation) \
				* signf(saved["hub"].x - saved["arm_pivot"].x) * _model.axle_of(station)["pinion_reach"] * ViewSpace.PIXELS_PER_METRE
		var turn: float = (bodies[at + 2] - bodies[at + 5]) * saved["final_drive"]
		var path: PackedVector2Array = shaft["path"]
		var from := _frame.transform * ViewSpace.local(path[0])
		for k in shaft["spans"].size():
			var to := pinion if k == path.size() - 2 else _frame.transform * ViewSpace.local(path[k + 1])
			shaft["spans"][k].show_between(from, to, turn)
			from = to


func _add_part(piece: Dictionary) -> void:
	var def: Dictionary = piece["def"]
	if def.has("sprite"):
		var sprite := _sprite(def["sprite"], piece["flip"])
		sprite.position = ViewSpace.local(piece["at"])
		_frame.add_child(sprite)
	elif def.get("plate", false):
		var size := JsonFile.vec(def["size"])
		var plate := Line2D.new()
		plate.points = PackedVector2Array([ViewSpace.local(piece["at"] - Vector2(size.x / 2.0, 0.0)), ViewSpace.local(piece["at"] + Vector2(size.x / 2.0, 0.0))])
		plate.width = maxf(2.0, size.y * ViewSpace.PIXELS_PER_METRE)
		plate.default_color = PLATE
		_frame.add_child(plate)


# A sprite scaled to its real size with its pivot pixel on the node's position.
func _sprite(art: Dictionary, flip: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + art["file"])
	sprite.centered = false
	var pivot := JsonFile.vec(art["pivot"])
	if flip:
		sprite.flip_h = true
		pivot.x = sprite.texture.get_width() - pivot.x
	sprite.offset = -pivot
	sprite.scale = Vector2.ONE * ViewSpace.PIXELS_PER_METRE / art["px_per_m"]
	return sprite
