class_name Driving
extends Node
## The drive: one rig on one stretch of ground. Builds the physics world and each frame passes the physics'
## results to the things that show them. No game rules live here.

signal map_requested

const PROGRESS_EVERY := 0.25  # seconds between updates of the line at the top

var sim := RigSim.new()
var soils: SoilTable
var rig: RigModel  # what was held on the rig that came out of the garage
var ground: GroundSource
var stream: GroundStream
var space := ViewSpace.new()
var _spec: Dictionary
var _station_names := PackedStringArray()
var _has_engine := false
var _progress_in := 0.0
var _arrived := false

@onready var sky: ColorRect = $Sky/Fill
@onready var backdrop: Backdrop = $Land/Backdrop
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


## Start driving the rig as built on `on` (a track or a route) from x. Whatever on the rig is not held on
## stays behind. Call once, after the scene is in the tree.
func begin(soil_table: SoilTable, tuning_path: String, on: GroundSource, x: float, built: RigModel) -> void:
	soils = soil_table
	ground = on
	rig = RigCheck.new(built).held_copy()
	_spec = RigPhysics.spec(rig)
	_station_names = rig.station_names()
	var driveline := RigDriveline.new(rig)
	_has_engine = not driveline.engine.is_empty()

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
	var land := ground.beside()
	if land != null:
		backdrop.setup(land)
		sky.material.set_shader_parameter("horizon", backdrop.haze)
		sky.material.set_shader_parameter("horizon_at", 0.5)  # the backdrop's eye looks level
	driver.has_transfer_case = driveline.has_transfer_case()
	if _has_engine:
		var engine: Dictionary = driveline.engine["def"]["engine"]
		dash.setup(engine["redline_rpm"], _station_names, driver.has_transfer_case)
		engine_audio.setup(engine["idle_rpm"], engine["redline_rpm"])
	else:
		dash.setup(Dash.NO_ENGINE_DIAL, _station_names, false)
	driver.notice.connect(dash.flash)
	tuning.setup(soils, tuning_path)
	tuning.visible = false
	tuning.ground_shape_changed.connect(relay_ground)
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
	backdrop.look_from(camera.centre_x(), camera.centre_y(), camera.view_metres())
	roost.add_throws(sim.take_throws())
	var under := PackedStringArray()
	for station: Dictionary in readings["stations"]:
		under.append(soils.names[station["soil"]])
	dash.show_readings(readings, driver, under, delta)
	if not under.is_empty() and readings["stations"][0]["load"] > 50.0:
		tuning.rig_is_on(readings["stations"][0]["soil"])
	telemetry.show_readings(readings, bodies, _station_names, ground.place_name(bodies[0]), delta)
	if _has_engine:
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


## Lay the ground again from its source, whose shape has been retuned, and set the rig down where it was.
func relay_ground() -> void:
	stream.relay()
	backdrop.relay()
	place_rig_at(position_x())


## Stand the rig upright on the ground at x, stopped. Used for "get me unstuck" and by tests.
func place_rig_at(x: float) -> void:
	stream.load_all_around(x)
	sim.place_rig(_spec, x)
	driver.reversing = false
	camera.snap()
