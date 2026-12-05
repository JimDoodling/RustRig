extends Node
## The game as it stands: one rig on one track. Loads the data, builds the physics world, and each frame
## passes the physics' results to the things that show them. No game rules live here.

const SOILS := "res://data/soils.json"
const PARTS := "res://data/parts.json"
const RIG := "res://data/rigs/long_travel_buggy.json"
const TRACK := "res://data/tracks/proving_ground.json"
const SHIPPED_TUNING := "res://data/soil_tuning.json"
const TUNING_FILE := "soil_tuning.json"  # saved beside the game, so it is easy to find and send

var sim := RigSim.new()
var soils: SoilTable
var rig: RigModel
var track: Track
var stream: GroundStream
var space := ViewSpace.new()
var _spec: Dictionary
var _station_names := PackedStringArray()

@onready var ground_view: GroundView = $World/GroundView
@onready var water_view: WaterView = $World/WaterView
@onready var rig_view: RigView = $World/RigView
@onready var roost: Roost = $World/Roost
@onready var camera: ChaseCamera = $World/Camera
@onready var driver: DriverInput = $Driver
@onready var engine_audio: EngineAudio = $EngineAudio
@onready var dash: Dash = $Hud/Dash
@onready var telemetry: Telemetry = $Hud/Telemetry
@onready var help: Control = $Hud/Help
@onready var tuning: TuningPanel = $Hud/Tuning


func _ready() -> void:
	soils = SoilTable.load_file(SOILS)
	soils.load_tuning(SHIPPED_TUNING)
	soils.load_tuning(_tuning_path())
	rig = RigModel.load_file(RIG, PartsCatalog.load_file(PARTS))
	track = Track.load_file(TRACK, soils)
	_spec = rig.physics_spec()
	for station in rig.stations:
		_station_names.append(station["name"])

	sim.set_soils(soils.physics_rows())
	stream = GroundStream.new(sim, track)
	stream.load_all_around(track.start_x)
	sim.place_rig(_spec, track.start_x)

	space.follow(track.start_x, track.height(track.start_x))
	ground_view.setup(sim, space, stream, soils)
	water_view.setup(space, track.water)
	rig_view.setup(rig, space)
	roost.setup(sim, space, soils)
	camera.setup(space)
	var engine: Dictionary = _spec["driveline"]["engine"]
	dash.setup(engine["redline"] * 60.0 / TAU)
	engine_audio.setup(engine["idle"] * 60.0 / TAU, engine["redline"] * 60.0 / TAU)
	driver.notice.connect(dash.flash)
	tuning.setup(soils, _tuning_path())
	tuning.visible = false
	soils.changed.connect(func() -> void: sim.set_soils(soils.physics_rows()))
	driver.reset_requested.connect(func() -> void: place_rig_at(sim.rig_bodies()[0]))


func _physics_process(delta: float) -> void:
	driver.drive(sim, sim.rig_readings()["speed"], delta)
	sim.step(delta)
	stream.update(sim.rig_bodies()[0])


func _process(delta: float) -> void:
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
	telemetry.show_readings(readings, bodies, _station_names, track.section_name(bodies[0]), delta)
	engine_audio.update(readings["engine_speed"] * 60.0 / TAU, driver.throttle, delta)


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
		KEY_F11:
			var full := get_window().mode == Window.MODE_FULLSCREEN
			get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
		KEY_ESCAPE:
			get_tree().quit()


# In the editor the tuning file sits in the project folder; in a built game, beside the exe.
func _tuning_path() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(TUNING_FILE)
	return OS.get_executable_path().get_base_dir().path_join(TUNING_FILE)


## Stand the rig upright on the ground at x, stopped. Used for "get me unstuck" and by tests.
func place_rig_at(x: float) -> void:
	stream.load_all_around(x)
	sim.place_rig(_spec, x)
	driver.reversing = false
	camera.snap()
