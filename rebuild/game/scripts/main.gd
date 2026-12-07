extends Node
## The game as it stands: the map screen, the garage, and the drive they send the rig on. Loads the data they
## use, swaps between them, and keeps the trip and the rig saved. No game rules live here.

const SOILS := "res://data/soils.json"
const SHIPPED_TUNING := "res://data/soil_tuning.json"
const MAP := "res://data/maps/australia.json"
const ROUTE_RULES := "res://data/route_ground.json"
const TRACK := "res://data/tracks/proving_ground.json"
const PARTS := "res://data/parts.json"
const STARTING_RIG := "res://data/rigs/long_travel_buggy.json"
const DRIVING := preload("res://scenes/driving.tscn")
const TUNING_FILE := "soil_tuning.json"   # the two tuning files are saved beside the game, easy to find and send
const SCALE_FILE := "route_scale.json"
const SAVE := "user://trip.json"
const RIG_SAVE := "user://rig.json"
const RIGS_FOLDER := "rigs"
const PANELS_SAVE := "user://panels.json"
const DIG_SAVE := "user://diggings.json"
const SAVE_EVERY := 5.0  # seconds, while out on a drive

var soils: SoilTable
var map: MapData
var rules: RouteRules
var trip: Trip
var catalog: PartsCatalog
var rig: RigModel          # the player's rig, as built in the garage
var save_path := SAVE
var rig_path := RIG_SAVE
var panels: PanelPlaces    # where the player left the panels on the drive's screen
var dug: DigSites          # every digging the player has made, by its place
var driving: Driving       # null while the map is up
var _route: RouteGround    # the route being driven; null on the map and on the test track
var _save_in := SAVE_EVERY
var _test_driving := false # true on a drive that set off from the garage, and goes back to it
var _rig_marked := false   # the rig was bent or scraped on the drive since it was last saved

@onready var map_layer: CanvasLayer = $Map
@onready var planner: RoutePlanner = $Map/Planner
@onready var garage_layer: CanvasLayer = $Garage
@onready var garage: Garage = $Garage/Garage


func _ready() -> void:
	get_tree().auto_accept_quit = false  # the trip is saved first: see _notification
	soils = SoilTable.load_file(SOILS)
	soils.load_tuning(SHIPPED_TUNING)
	soils.load_tuning(_beside_game(TUNING_FILE))
	map = MapData.load_file(MAP)
	rules = RouteRules.load_file(ROUTE_RULES, soils)
	rules.load_tuning(_beside_game(SCALE_FILE))
	trip = Trip.load_saved(save_path)
	panels = PanelPlaces.load_saved(PANELS_SAVE)
	dug = DigSites.load_saved(DIG_SAVE)
	catalog = PartsCatalog.load_file(PARTS)
	rig = RigModel.load_file(rig_path, catalog)
	if rig == null:
		rig = RigModel.load_file(STARTING_RIG, catalog)
	planner.setup(map, rules, soils, trip, _beside_game(SCALE_FILE))
	planner.drive_requested.connect(drive_route)
	planner.proving_ground_requested.connect(drive_track)
	planner.garage_requested.connect(open_garage)
	garage.setup(rig, rig_path, STARTING_RIG, _rigs_folder())
	garage.done.connect(close_garage)
	garage.test_drive_requested.connect(test_drive)
	garage_layer.visible = false


## Set off along the trip's route from where the rig has got to.
func drive_route() -> void:
	_route = RouteGround.new(planner.survey, map, rules)
	_drive(_route, _route.x_at(trip.at_km))
	driving.show_on_map(map, trip.route)


func drive_track() -> void:
	var track := Track.load_file(TRACK, soils)
	_drive(track, track.start_x)


func open_garage() -> void:
	map_layer.visible = false
	garage_layer.visible = true
	garage.open()


func close_garage() -> void:
	garage_layer.visible = false
	map_layer.visible = true
	planner.show_trip()


## Take the rig as it stands in the garage out on the test track.
func test_drive() -> void:
	_test_driving = true
	garage_layer.visible = false
	drive_track()


## End the drive and go back to where it set off from: the map, or the garage after a test drive.
func back_to_map() -> void:
	if driving == null:
		return
	_keep_place()
	driving.queue_free()
	driving = null
	_route = null
	if _test_driving:
		_test_driving = false
		garage_layer.visible = true
		garage.back_from_a_drive()
	else:
		map_layer.visible = true
		planner.show_trip()


func _drive(ground: GroundSource, x: float) -> void:
	map_layer.visible = false
	driving = DRIVING.instantiate()
	add_child(driving)
	driving.begin(soils, _beside_game(TUNING_FILE), ground, x, rig, panels, dug, trip.clock)
	driving.driver.lamps_on = trip.lamps_on and driving.driver.has_lamps   # the light switch is as it was left
	driving.map_requested.connect(back_to_map)
	driving.rig_marked.connect(func() -> void: _rig_marked = true)


func _process(delta: float) -> void:
	if driving == null:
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
			elif not garage_layer.visible:  # the garage deals with its own Esc
				_quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


func _quit() -> void:
	garage.save()
	_keep_place()
	trip.save(save_path)
	get_tree().quit()


# Note how far along the route the rig is, and save it. Diggings are saved too, wherever they were dug.
func _keep_place() -> void:
	if _rig_marked:
		_rig_marked = false
		rig.save_file(garage.save_path)
	if driving != null:
		driving.keep_diggings()
		trip.lamps_on = driving.driver.lamps_on
	if driving != null and _route != null:
		trip.at_km = _route.km_at(driving.position_x())
		trip.save(save_path)


# Rigs saved by name are kept in a folder beside the game, where the player can find them, copy them and
# hand them on; run from the editor they go with the other saves, not into the project.
func _rigs_folder() -> String:
	return "user://rigs" if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join(RIGS_FOLDER)


# In the editor a file "beside the game" sits in the project folder; in a built game, beside the exe.
func _beside_game(file: String) -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(file)
	return OS.get_executable_path().get_base_dir().path_join(file)
