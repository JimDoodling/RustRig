extends Node
## The game as it stands: the map screen, and the drive it sends the rig on. Loads the data both use, swaps
## between the two, and keeps the trip saved. No game rules live here.

const SOILS := "res://data/soils.json"
const SHIPPED_TUNING := "res://data/soil_tuning.json"
const MAP := "res://data/maps/australia.json"
const ROUTE_RULES := "res://data/route_ground.json"
const TRACK := "res://data/tracks/proving_ground.json"
const DRIVING := preload("res://scenes/driving.tscn")
const TUNING_FILE := "soil_tuning.json"   # the two tuning files are saved beside the game, easy to find and send
const SCALE_FILE := "route_scale.json"
const SAVE := "user://trip.json"
const SAVE_EVERY := 5.0  # seconds, while driving a route

var soils: SoilTable
var map: MapData
var rules: RouteRules
var trip: Trip
var save_path := SAVE
var driving: Driving       # null while the map is up
var _route: RouteGround    # the route being driven; null on the map and on the test track
var _save_in := SAVE_EVERY

@onready var map_layer: CanvasLayer = $Map
@onready var planner: RoutePlanner = $Map/Planner


func _ready() -> void:
	get_tree().auto_accept_quit = false  # the trip is saved first: see _notification
	soils = SoilTable.load_file(SOILS)
	soils.load_tuning(SHIPPED_TUNING)
	soils.load_tuning(_beside_game(TUNING_FILE))
	map = MapData.load_file(MAP)
	rules = RouteRules.load_file(ROUTE_RULES, soils)
	rules.load_tuning(_beside_game(SCALE_FILE))
	trip = Trip.load_saved(save_path)
	planner.setup(map, rules, soils, trip, _beside_game(SCALE_FILE))
	planner.drive_requested.connect(drive_route)
	planner.proving_ground_requested.connect(drive_track)


## Set off along the trip's route from where the rig has got to.
func drive_route() -> void:
	_route = RouteGround.new(planner.survey, map, rules)
	_drive(_route, _route.x_at(trip.at_km))


func drive_track() -> void:
	var track := Track.load_file(TRACK, soils)
	_drive(track, track.start_x)


func back_to_map() -> void:
	if driving == null:
		return
	_keep_place()
	driving.queue_free()
	driving = null
	_route = null
	map_layer.visible = true
	planner.show_trip()


func _drive(ground: GroundSource, x: float) -> void:
	map_layer.visible = false
	driving = DRIVING.instantiate()
	add_child(driving)
	driving.begin(soils, _beside_game(TUNING_FILE), ground, x)
	driving.map_requested.connect(back_to_map)


func _process(delta: float) -> void:
	if _route == null:
		return
	_save_in -= delta
	if _save_in <= 0.0:
		_save_in = SAVE_EVERY
		_keep_place()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F11:
			var full := get_window().mode == Window.MODE_FULLSCREEN
			get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
		KEY_ESCAPE:
			if driving != null:
				back_to_map()
			else:
				_quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


func _quit() -> void:
	_keep_place()
	trip.save(save_path)
	get_tree().quit()


# Note how far along the route the rig is, and save it.
func _keep_place() -> void:
	if driving != null and _route != null:
		trip.at_km = _route.km_at(driving.position_x())
		trip.save(save_path)


# In the editor a file "beside the game" sits in the project folder; in a built game, beside the exe.
func _beside_game(file: String) -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(file)
	return OS.get_executable_path().get_base_dir().path_join(file)
