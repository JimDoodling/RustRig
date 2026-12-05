class_name RigView
extends Node2D
## Draws a rig where the physics says it is. Everything is built once from the rig's model; after that
## each frame only moves the pieces (and redraws the few that change shape: coilovers and prop shafts).

const ART := "res://art/parts/"
const FAR_SIDE_OFFSET := Vector2(0.05, 0.06)  # the far side of the frame peeks out up and ahead of the near side
const PLATE := Color(0.55, 0.57, 0.6)

var _model: RigModel
var _space: ViewSpace
var _frame := Node2D.new()
var _arms: Array[ArmArt] = []
var _wheels: Array[Sprite2D] = []
var _coilovers: Array[CoiloverView] = []
var _shafts: Array[ShaftView] = []
var _shaft_from: Array[Vector2] = []  # rig frame, where each station's prop shaft leaves the transfer case
var _shaft_turn: Array[float] = []


func setup(model: RigModel, space: ViewSpace) -> void:
	_model = model
	_space = space
	var transfer := model.placed_part(model._driveline["transfer_case"])
	for i in model.stations.size():
		var shaft := ShaftView.new()
		add_child(shaft)
		_shafts.append(shaft)
		var forward: bool = model.stations[i]["hub"].x > transfer["at"].x
		var output: Array = transfer["def"]["transfer"]["front_output" if forward else "rear_output"]
		_shaft_from.append(transfer["at"] + JsonFile.vec(output))
		_shaft_turn.append(0.0)

	add_child(_frame)
	var far := FrameArt.new()
	far.position = ViewSpace.local(FAR_SIDE_OFFSET)
	far.setup(model, model.paint.darkened(0.45))
	_frame.add_child(far)
	for placed in model.parts:
		_add_part(placed)
	var near := FrameArt.new()
	near.setup(model, model.paint)
	_frame.add_child(near)

	for station in model.stations:
		var arm := ArmArt.new()
		arm.setup(station)
		add_child(arm)
		_arms.append(arm)
	for station in model.stations:
		var coilover := CoiloverView.new()
		coilover.setup(station["coilover"])
		add_child(coilover)
		_coilovers.append(coilover)
	for station in model.stations:
		var wheel := _sprite(station["tyre"]["sprite"], false)
		add_child(wheel)
		_wheels.append(wheel)


## bodies: what RigSim.rig_bodies() returns.
func show_bodies(bodies: PackedFloat64Array) -> void:
	if bodies.is_empty():
		return
	_frame.position = _space.point(bodies[0], bodies[1])
	_frame.rotation = -bodies[2]
	for i in _model.stations.size():
		var at := 3 + i * 10
		_arms[i].position = _space.point(bodies[at], bodies[at + 1])
		_arms[i].rotation = -bodies[at + 2]
		var hub := _space.point(bodies[at + 3], bodies[at + 4])
		_wheels[i].position = hub
		_wheels[i].rotation = -bodies[at + 5]
		_coilovers[i].show_between(_space.point(bodies[at + 8], bodies[at + 9]), _space.point(bodies[at + 6], bodies[at + 7]))
		# the prop shaft runs from the transfer case to the axle's pinion, which sits on the arm a little inboard of the hub
		var station := _model.stations[i]
		var pinion: Vector2 = hub - Vector2.from_angle(_arms[i].rotation) * signf(station["hub"].x - station["arm_pivot"].x) \
				* station["axle"]["pinion_reach"] * ViewSpace.PIXELS_PER_METRE
		var turn: float = (bodies[at + 2] - bodies[at + 5]) * station["final_drive"]
		_shafts[i].show_between(_frame.to_global(ViewSpace.local(_shaft_from[i])) - global_position, pinion, turn)


func _add_part(placed: Dictionary) -> void:
	var def: Dictionary = placed["def"]
	if def.has("sprite"):
		var sprite := _sprite(def["sprite"], placed["flip"])
		sprite.position = ViewSpace.local(placed["at"])
		_frame.add_child(sprite)
	elif def.get("plate", false):
		var size := JsonFile.vec(def["size"])
		var plate := Line2D.new()
		plate.points = PackedVector2Array([ViewSpace.local(placed["at"] - Vector2(size.x / 2.0, 0.0)), ViewSpace.local(placed["at"] + Vector2(size.x / 2.0, 0.0))])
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
