class_name Driving
extends Node
## The drive: one rig on one stretch of ground. Builds the physics world and each frame passes the physics'
## results to the things that show them. No game rules live here.

signal map_requested

const PARTS := "res://data/parts.json"
const RIG := "res://data/rigs/long_travel_buggy.json"
const PROGRESS_EVERY := 0.25  # seconds between updates of the line at the top

var sim := RigSim.new()
var soils: SoilTable
var rig: RigModel
var ground: GroundSource
var stream: GroundStream
var space := ViewSpace.new()
var _spec: Dictionary
var _station_names := PackedStringArray()
var _progress_in := 0.0
var _arrived := false

@onready var ground_view: GroundView = $World/GroundView
@onready var water_view: WaterView = $World/WaterView
@onready var rig_view: RigView = $World/RigView
@onready var roost: Roost = $World/Roost
@onready var camera: ChaseCamera = $World/Camera
@onready var driver: DriverInput = $Driver
@onready var engine_audio: EngineAudio = $EngineAudio
@onready var dash: Dash = $Hud/Dash
@onready var progress: Label = $Hud/Progress
@onready var telemetry: Telemetry = $Hud/Telemetry
@onready var help: Control = $Hud/Help
@onready var tuning: TuningPanel = $Hud/Tuning


## Start driving `on` (a track or a route) from x. Call once, after the scene is in the tree.
func begin(soil_table: SoilTable, tuning_path: String, on: GroundSource, x: float) -> void:
	soils = soil_table
	ground = on
	rig = RigModel.load_file(RIG, PartsCatalog.load_file(PARTS))
	_spec = rig.physics_spec()
	for station in rig.stations:
		_station_names.append(station["name"])

	sim.set_soils(soils.physics_rows())
	stream = GroundStream.new(sim, ground)
	stream.load_all_around(x)
	sim.place_rig(_spec, x)

	space.follow(x, ground.height(x))
	ground_view.setup(sim, space, stream, soils)
	water_view.setup(space, ground.water)
	rig_view.setup(rig, space)
	roost.setup(sim, space, soils)
	camera.setup(space)
	var engine: Dictionary = _spec["driveline"]["engine"]
	dash.setup(engine["redline"] * 60.0 / TAU)
	engine_audio.setup(engine["idle"] * 60.0 / TAU, engine["redline"] * 60.0 / TAU)
	driver.notice.connect(dash.flash)
	tuning.setup(soils, tuning_path)
	tuning.visible = false
	soils.changed.connect(_soils_changed)
	driver.reset_requested.connect(func() -> void: place_rig_at(position_x()))
	_arrived = x >= ground.end_x


## Where the rig is along the ground, in metres.
func position_x() -> float:
	return sim.rig_bodies()[0]


func _physics_process(delta: float) -> void:
	if ground == null:
		return
	driver.drive(sim, sim.rig_readings()["speed"], delta)
	sim.step(delta)
	stream.update(position_x())


func _process(delta: float) -> void:
	if ground == null:
		return
	var bodies := sim.rig_bodies()
	var readings := sim.rig_readings()
	space.follow(bodies[0], bodies[1])
	rig_view.show_bodies(bodies)
	camera.track(bodies[0], bodies[1], readings["speed"], delta)
	roost.add_throws(sim.take_throws())
	var under := PackedStringArray()
	for station: Dictionary in readings["stations"]:
		under.append(soils.names[station["soil"]])
	dash.show_readings(readings, driver, under, delta)
	if readings["stations"][0]["load"] > 50.0:
		tuning.rig_is_on(readings["stations"][0]["soil"])
	telemetry.show_readings(readings, bodies, _station_names, ground.place_name(bodies[0]), delta)
	engine_audio.update(readings["engine_speed"] * 60.0 / TAU, driver.throttle, delta)
	_progress_in -= delta
	if _progress_in <= 0.0:
		_progress_in = PROGRESS_EVERY
		progress.text = ground.progress(bodies[0])
	if not _arrived and bodies[0] >= ground.end_x:
		_arrived = true
		dash.flash("You have arrived.  M: the map")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F1:
			telemetry.visible = not telemetry.visible
		KEY_H:
			help.visible = not help.visible
		KEY_T:
			tuning.visible = not tuning.visible
		KEY_M:
			map_requested.emit()


func _exit_tree() -> void:
	if soils != null and soils.changed.is_connected(_soils_changed):
		soils.changed.disconnect(_soils_changed)


func _soils_changed() -> void:
	sim.set_soils(soils.physics_rows())


## Stand the rig upright on the ground at x, stopped. Used for "get me unstuck" and by tests.
func place_rig_at(x: float) -> void:
	stream.load_all_around(x)
	sim.place_rig(_spec, x)
	driver.reversing = false
	camera.snap()
