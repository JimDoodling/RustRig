extends Node
## The game as it stands: the map screen, the garage, and the drive they send the rig on. Loads the data they
## use, swaps between them, and keeps the trip and the rig saved. No game rules live here.

const SOILS := "res://data/soils.json"
const SHIPPED_TUNING := "res://data/soil_tuning.json"
const ROUTE_RULES := "res://data/route_ground.json"
const TRACK := "res://data/tracks/proving_ground.json"
const PARTS := "res://data/parts.json"
const STARTING_RIG := "res://data/rigs/long_travel_buggy.json"
const DRIVING := preload("res://scenes/driving.tscn")
const TUNING_FILE := "soil_tuning.json"   # the two tuning files are saved beside the game, easy to find and send
const SCALE_FILE := "route_scale.json"
const SAVE := "user://trip.json"   # the first continent's trip; another's is trip_<its folder>.json
const PACK_SAVE := "user://pack.json"   # which continent the map screen was left on
const RIG_SAVE := "user://rig.json"
const RIGS_FOLDER := "rigs"
const MODS_OFF_SAVE := "user://mods_off.json"
const MAKER_SAVE := "user://maker.json"   # the name the player shares what they make under
const MODS_ORDER_SAVE := "user://mods_order.json"   # the player's load order of mods, top first
const MODS_SEEN_SAVE := "user://mods_seen.json"     # the mod formats the game read when last started
const SETTINGS_PUT_BY := "settings_before_mods"   # a folder beside the game: the player's own settings, kept while a mod's are in use
const PANELS_SAVE := "user://panels.json"
const DIG_SAVE := "user://diggings.json"
const HAULAGE := "res://data/haulage.json"
const BOOK_SAVE := "user://haulage.json"   # the driver's haulage book: money, standing with each settlement, the job in hand
const HAND_OVER_EVERY := 0.25  # seconds between looks at whether the load has got where it is bound
const TOLD_FOR := 9.0          # seconds the reckoning of a delivery stays on the dash
const NO_PUMP_FOR := 100.0   # game m a rig must move on from where it found no town before one is looked for again
const SAVE_EVERY := 5.0  # seconds, while out on a drive
const HELPER := "--helper"         # started with this after "--", the game is the helper's own: see RemoteCommands
const HELPER_FOLDER := "user://helper"   # where the helper's game keeps all that is its own

var soils: SoilTable
var packs := PackedStringArray()   # the continents the game has (MapData.packs)
var map: MapData           # the continent the map screen is on
var rules: RouteRules
var trip: Trip
var catalog: PartsCatalog
var rig: RigModel          # the player's rig, as built in the garage
var save_path := SAVE
var rig_path := RIG_SAVE
var panels: PanelPlaces    # where the player left the panels on the drive's screen
var dug: DigSites          # every digging the player has made, by its place
var driving: Driving       # null while the map is up
var report: Report         # the report key: a picture and a page of how the game stands, for whoever mends it
var haulage: Haulage       # the rules of the work the settlements offer
var book: HaulageBook      # the driver's haulage book
var beside := ""           # a folder to keep in what is kept beside the game ("" = beside the game): a test's own
var helper_game := false   # a helper program's own game: its trip, rig, money, settings and reports are not the player's
var commands: RemoteCommands
var settings: GameSettings    # how the game is drawn and heard: the player's own when this is the game, defaults in a test
var menu := GameMenu.new()    # the title page, and the menu Esc brings up on any screen
var slots: SaveSlots          # named saves
var widgets: CustomWidgets    # the widgets the player has made, on every screen
var _hand_over_in := 0.0
var _fuel_low_told := false   # the driver has been told the tank is low, since it was last filled
var _pump_waits := 0.0        # seconds before a rig pulled up in a town is filled: what was just told is read first
var _no_pump_at := INF        # where on the drive the rig last pulled up and found no town (game m)
var _route: RouteGround    # the route being driven; null on the map and on the test track
var _kept_ground: RouteGround   # the ground of the last route driven, kept for the next drive while nothing it was laid from has changed,
var _kept_for := []             # and what it was laid from (_ground_key)
var _save_in := SAVE_EVERY
var _test_driving := false # true on a drive that set off from the garage, and goes back to it
var _rig_marked := false   # the rig was bent or scraped on the drive since it was last saved

@onready var map_layer: CanvasLayer = $Map
@onready var planner: RoutePlanner = $Map/Planner
@onready var garage_layer: CanvasLayer = $Garage
@onready var garage: Garage = $Garage/Garage


func _ready() -> void:
	UiTheme.use()   # every panel, button and slider on every screen takes the one look
	get_tree().auto_accept_quit = false  # the trip is saved first: see _notification
	if HELPER in OS.get_cmdline_user_args():
		if RemoteCommands.helpers_game_up(true):
			# one helper's game is open already: a second would copy the player's settings over the one it plays
			# with as it starts (its obstacles put down, its tuning) and then answer the same commands
			push_warning("The helper's game is open already: this one closes.")
			get_tree().quit()
			return
		_begin_helpers_game()
	soils = SoilTable.load_file(SOILS)
	soils.load_tuning(SHIPPED_TUNING)
	soils.load_tuning(_beside_game(TUNING_FILE))
	packs = MapData.packs()
	Obstacles.shared().load_file(_beside_game(Obstacles.FILE))   # the player's own obstacles, kept beside the game too
	Obstacles.shared().packs = packs
	_load_pack(_pack_left_on())
	panels = PanelPlaces.load_saved(_kept(PANELS_SAVE))
	dug = DigSites.load_saved(_kept(DIG_SAVE))
	catalog = PartsCatalog.load_file(PARTS)
	Mods.home = { "folder": mods_folder(), "folders": PackedStringArray([mods_folder()]), "maker_file": _kept(MAKER_SAVE), "build": Report.build_name(),
			"catalog": catalog, "off_file": _kept(MODS_OFF_SAVE), "order_file": _kept(MODS_ORDER_SAVE), "seen_file": _kept(MODS_SEEN_SAVE) }
	Mods.take_in_zips(mods_folder())   # a mod someone sent as a zip and dropped in the mods folder is read like any other
	var updated := Mods.formats_changed()
	Mods.keep_formats_seen()
	Obstacles.shared().use_collections(Mods.look())   # the parts in mods go on the shelves before any rig built with them is read
	haulage = Haulage.load_file(HAULAGE)
	haulage.stock(catalog)
	book = HaulageBook.load_saved(_book_path())
	rig = RigModel.load_file(rig_path, catalog)
	if rig == null:
		rig = RigModel.load_file(STARTING_RIG, catalog)
	book.fit_tank(haulage.tank_of(rig), haulage)
	if book.rig_at.is_empty() and trip.route.legs() > 0 and trip.at_km > 0.0:   # a trip under way from before the rig's place was kept
		var at := trip.route.place_at(trip.at_km)
		book.rig_at = { "pack": map.pack, "lon": at[0], "lat": at[1] }
	planner.setup(map, rules, soils, trip, _scale_path(), packs, haulage, book, _rig_kg)
	planner.book_changed.connect(func() -> void:
		book.save(_book_path())
		trip.save(_trip_path()))
	planner.pack_requested.connect(change_pack)
	planner.drive_requested.connect(drive_route)
	planner.proving_ground_requested.connect(drive_track)
	planner.garage_requested.connect(open_garage)
	garage.setup(rig, rig_path, STARTING_RIG, _rigs_folder(), Mods.home)
	planner.mods_screen.own_settings = own_settings
	if updated and not helper_game:   # a big update: offer to turn the mods off before they are used
		planner.mods_screen.ask_after_update.call_deferred()
	planner.mods_screen.has_own_put_by = func() -> bool: return DirAccess.dir_exists_absolute(_beside_game(SETTINGS_PUT_BY))
	planner.mods_screen.settings_requested.connect(func(files: Dictionary, from: String) -> void:
		planner.mods_screen.say(use_settings(files, from)))
	planner.mods_screen.own_settings_requested.connect(func() -> void:
		planner.mods_screen.say(put_own_settings_back())
		planner.mods_screen.look())
	garage.charge = func(needs: Dictionary) -> Array:
		var bill := haulage.workshop_bill(needs)
		if bill[0] > 0:
			book.pay_out(bill[0])
			book.save(_book_path())
		return bill
	garage.price = haulage.workshop_bill
	garage.purse = func() -> int: return book.money
	garage.done.connect(close_garage)
	garage.test_drive_requested.connect(test_drive)
	garage_layer.visible = false
	report = Report.new(self, _beside_game(Report.FOLDER))
	add_child(report)
	commands = RemoteCommands.new(self, helper_game)
	add_child(commands)
	_begin_menu()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--perf"):   # a measuring run of the trip as it was left: see PerfRun
			add_child(PerfRun.new(self, float(arg.get_slice("=", 1)) if arg.contains("=") else 8.0))


## Turn the map screen to another continent (a folder name from `packs`). The trip on the one it leaves
## is saved, and the trip last made on the new one comes back.
func change_pack(to: String) -> void:
	if to == map.pack or to not in packs or driving != null:
		return
	trip.save(_trip_path())
	Flora.forget()   # the plants and the map of the continent left behind
	_load_pack(to)
	planner.change_map(map, rules, trip, _scale_path())
	var file := FileAccess.open(_pack_path(), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({ "pack": to }))


# What a route's ground is laid from: the map, the trip's route as it stands, the scales and how wet the
# times are, the day (the seasons) and the obstacles. A drive back onto a route none of these has changed
# for takes the ground it had, at once, instead of laying it all again (Jim's report of 2026-12-11 8:33 PM).
func _ground_key() -> Array:
	return [map.pack, planner.survey.get_instance_id(), trip.route.get_instance_id(), trip.route.to_rows(), rules.get_instance_id(),
			rules.game_m_per_real_km, rules.height_scale, rules.water, floori(trip.clock.elapsed / 24.0), hash(JSON.stringify(Obstacles.shared().kinds))]


## Set off along the trip's route from where the rig has got to.
func drive_route() -> void:
	var from := trip.route.place_at(trip.at_km)
	book.rig_at = { "pack": map.pack, "lon": from[0], "lat": from[1] }   # from here on the rig is where it is driven or delivered
	RiverCrossing.room_for(RigHitch.train_long(rig))   # the barges of this drive are long enough for this rig, and the trailer it tows
	_route = _kept_ground if _kept_ground != null and _kept_for == _ground_key() else RouteGround.new(planner.survey, map, rules)
	_kept_ground = _route
	_kept_for = _ground_key()
	var carrying: bool = book.has_job() and book.job["pack"] == map.pack
	_drive(_route, _route.x_at(trip.at_km), haulage.freight(book.job) if carrying else {})
	driving.show_on_map(map, trip.route)
	driving.count_fuel(haulage.fuel)
	if driving.fuel != null:   # the rig runs from its tank, and stops when that is dry
		book.fit_tank(haulage.tank_of(rig), haulage)
		driving.fuel_book = book
		driving.can_minutes = float(haulage.fuel["can_minutes"])
		driving.can_least_room = float(haulage.fuel["can_least_room"])
		driving.fuel_wanted.connect(_bring_fuel)
		driving.fuel_poured.connect(_show_fuel)
		_fuel_low_told = false
		_no_pump_at = INF
		_pump_waits = 0.0
		_show_fuel()
		if book.dry():
			_run_dry()
	driving.barge_taken.connect(_pay_fare)
	if carrying:
		driving.mini_map.flag(book.job["to"]["lon"], book.job["to"]["lat"], "Bound here")
		driving.load_line = func() -> String: return haulage.line(book.job, book.hours_left(trip.clock.elapsed)) if book.has_job() else ""


func drive_track() -> void:
	var track := Track.load_file(TRACK, soils)
	_drive(track, track.start_x)


func open_garage() -> void:
	map_layer.visible = false
	garage_layer.visible = true
	garage.load = PackedStringArray()
	if book.has_job() and book.job["pack"] == map.pack:   # the load is on the rig in the garage, to be put where the driver wants it
		garage.load = haulage.pieces(book.job)
		Loading.put_on(rig, garage.load, book.job.get("places", []))
	garage.open()


func close_garage() -> void:
	var loose := _stow_load()
	book.fit_tank(haulage.tank_of(rig), haulage)   # the rig may have another tank now
	garage_layer.visible = false
	map_layer.visible = true
	planner.show_trip()
	if loose > 0:
		planner.tell("%s of the load touched nothing that would hold %s: the loaders have put %s where it rides lowest." % ["One piece" if loose == 1 else "%d pieces" % loose,
				"it" if loose == 1 else "them", "it" if loose == 1 else "them"])


# The load comes off the garage's rig, and where the driver put each piece goes in the book with the job.
# Gives how many pieces were held by nothing (those go back where the loaders would put them).
func _stow_load() -> int:
	if garage.load.is_empty():
		return 0
	var places := Loading.places(rig, RigCheck.new(rig).parts)
	var loose := 0
	for place: Array in places:
		if place.is_empty():
			loose += 1
	Loading.take_off(rig)
	garage.load = PackedStringArray()
	if book.has_job():
		book.job["places"] = places
		book.save(_book_path())
	return loose


## Take the rig as it stands in the garage out on the test track.
func test_drive() -> void:
	_test_driving = true
	garage.out_for_a_drive()
	garage_layer.visible = false
	drive_track()


## End the drive and go back to where it set off from: the map, or the garage after a test drive.
func back_to_map() -> void:
	if driving == null:
		return
	_keep_place()
	_settle_place()
	if _route != null:   # (the route may have been changed on the drive: the ground is laid for the route as it is now)
		_kept_ground = _route
		_kept_for = _ground_key()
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


func _drive(ground: GroundSource, x: float, freight := {}) -> void:
	map_layer.visible = false
	driving = DRIVING.instantiate()
	add_child(driving)
	driving.begin(soils, _beside_game(TUNING_FILE), ground, x, rig, panels, dug, trip.clock, freight)
	driving.bar_setup(menu, widgets)
	settings.apply_to_backdrop(driving.backdrop)
	driving.also_told = { "screen": "drive", "helper_game": helper_game, "pack": map.pack if ground is RouteGround else "", "rig": rig.name }
	driving.driver.lamps_on = trip.lamps_on and driving.driver.has_lamps   # the light switch is as it was left
	driving.map_requested.connect(back_to_map)
	driving.rig_marked.connect(func() -> void: _rig_marked = true)
	driving.route_changed.connect(_keep_place)   # a route changed on the drive is the trip's route from then on
	driving.report_wanted.connect(func(words: String) -> void: report.take(words))


func _process(delta: float) -> void:
	if driving == null:
		return
	_save_in -= delta
	if _save_in <= 0.0:
		_save_in = SAVE_EVERY
		_keep_place()
	_hand_over_in -= delta
	if _hand_over_in > 0.0 or _route == null:
		return
	_hand_over_in = HAND_OVER_EVERY
	_count_fuel()
	if driving.load_care != null and book.has_job():
		book.job["condition"] = driving.load_care.condition
		var place := _route.place_of(driving.position_x())
		if haulage.can_hand_over(book.job, place["lon"], place["lat"], driving.sim.rig_readings()["speed"], rules.game_m_per_real_km):
			_hand_over()
			_pump_waits = TOLD_FOR   # the reckoning is read first
	_pump_waits -= HAND_OVER_EVERY
	if _pump_waits <= 0.0:
		_fill_up_in_town()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F11:
			var full := get_window().mode == Window.MODE_FULLSCREEN
			get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
		KEY_ESCAPE:
			if not garage_layer.visible and not menu.visible:  # the garage deals with its own Esc first
				menu.open("title", true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and settings != null:
		settings.focus_changed(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and settings != null:
		settings.focus_changed(true)


# --- The menu ---------------------------------------------------------------------------------------------

# The settings put to use, and the menu made. The game opens on its title page; a test, which puts the game
# in the tree itself, opens on the map with the settings as the game comes (and keeps them nowhere).
func _begin_menu() -> void:
	var is_the_game := get_tree().current_scene == self
	settings = GameSettings.shared() if is_the_game and not helper_game else GameSettings.load_saved("")
	if is_the_game and not FileAccess.file_exists(GameSettings.FILE) and not helper_game:
		settings.use_preset(GameSettings.suggested_preset())   # the first start: a preset for this computer
	settings.apply_all(get_window())
	slots = SaveSlots.new("user://" if not helper_game else HELPER_FOLDER, SaveSlots.FOLDER if not helper_game else HELPER_FOLDER.path_join("saves"))
	menu.main = self
	menu.settings = settings
	menu.slots = slots
	add_child(menu)
	widgets = CustomWidgets.load_saved(CustomWidgets.FILE if is_the_game and not helper_game else "")
	garage.bar_setup(menu, widgets, panels)
	planner.bar_setup(menu, widgets, panels)
	settings.changed.connect(func(key: String) -> void:
		if key == "camera_height" and driving != null:
			driving.camera.rise = float(settings.get_value("camera_height"))
		if key in ["plants", "land_behind", "preset"] and driving != null:
			settings.apply_to_backdrop(driving.backdrop))
	garage.menu_wanted.connect(func() -> void: menu.open("title", true))
	if is_the_game and bool(settings.get_value("title_at_start")) and not OS.get_cmdline_user_args().has("--no-title"):
		menu.open("title", false)


## Which screen is up: map, garage or drive.
func screen_name() -> String:
	return "drive" if driving != null else "garage" if garage_layer.visible else "map"


func trip_under_way() -> bool:
	return trip != null and trip.route.legs() > 0


## What a button on the menu asks for.
func menu_asks(what: String) -> void:
	match what:
		"back_to_map":
			back_to_map()
		"close_garage":
			garage._leave(garage.done)
		"open_garage":
			if driving == null and not garage_layer.visible:
				open_garage()
		"drive_track":
			if driving == null and not garage_layer.visible:
				drive_track()
		"open_mods":
			if driving == null and not garage_layer.visible:
				planner.mods_screen.bring_up()
			else:
				planner.tell("Mods and sharing is on the map screen")
		"open_credits":
			if driving == null and not garage_layer.visible:
				planner.credits.bring_up()
		"quit":
			_quit()


## Saving and loading work anywhere: on a drive the place on the road is kept first.
func can_save() -> bool:
	return true


func save_suggestion() -> String:
	return "%s, %s" % [rig.name if rig != null else "Rig", Time.get_date_string_from_system()]


## Keep the game as it stands under a name. Gives "" or what went wrong.
func save_game(save_name: String) -> String:
	if driving != null:
		_keep_place()   # where the rig is on the road, its diggings, lamps, fuel and the load's state
	else:
		_stow_load()
	garage.save()
	trip.save(_trip_path())
	book.save(_book_path())
	if dug != null and dug.has_method("save"):
		dug.save()
	var about := "%s at km %.0f, %s, $%d" % [map.pack.capitalize().replace("_", " "), trip.at_km, rig.name, book.money] if trip_under_way() else "%s, %s, $%d" % [map.pack.capitalize().replace("_", " "), rig.name, book.money]
	return slots.save(save_name, about)


## Load a save: its files become the game's own and the game starts again from them.
func load_save(save_folder: String) -> String:
	var said := slots.take(save_folder)
	if said != "":
		return said
	if get_tree().current_scene == self:
		get_tree().paused = false   # the menu held the drive; the game starts again from the files
		get_tree().reload_current_scene.call_deferred()
	return ""


## Every panel on every screen back where it began.
func panels_put_back() -> void:
	for panel in get_tree().get_nodes_in_group(FloatingPanel.GROUP):
		(panel as FloatingPanel).put_back()


func _quit() -> void:
	_stow_load()
	garage.save()
	_keep_place()
	_settle_place()
	trip.save(_trip_path())
	get_tree().quit()


# What the engine has burned since this was last asked goes in the book, as if the whole real road had been
# driven the way the short one was.
func _count_fuel() -> void:
	if driving == null or driving.fuel == null or _route == null:
		return
	var burned := driving.fuel.take()
	var marks := book.milestones()
	book.burn(burned[0] * 1000.0 / rules.game_m_per_real_km, burned[1] / rules.game_m_per_real_km, driving.fuel.kind, burned[1])
	if book.milestones() > marks:
		driving.tell("%s m driven in all: milestone %d" % [RoutePlanner._whole(book.milestones() * HaulageBook.MILESTONE_M), book.milestones()], 4.0)
	_show_fuel()
	if book.dry() and not driving.dry:
		_run_dry()
	elif _fuel_is_low() and not _fuel_low_told:
		_fuel_low_told = true
		driving.tell("Fuel is low: %d litres, about %d km" % [roundi(book.in_tank), roundi(book.range_km(haulage))], 5.0)


func _fuel_is_low() -> bool:
	return book.in_tank <= book.tank_holds * float(haulage.fuel["low_share"])


# The dash shows what is in the tank.
func _show_fuel() -> void:
	if driving != null and driving.fuel_book != null:
		driving.show_fuel(book.in_tank, book.tank_holds, _fuel_is_low())


# The nearest town to the rig on its drive, as Settlements gives it ({} on a map with none), "km" its distance.
func _town_by_the_rig() -> Dictionary:
	var place := _route.place_of(driving.position_x())
	return planner.towns().nearest(place["lon"], place["lat"])


# The fuel that can be brought out to the rig where it stands: Haulage.fuel_brought_out, with "from".
func _fuel_on_offer() -> Dictionary:
	var town := _town_by_the_rig()
	var km: float = town["km"] if not town.is_empty() else float(haulage.fuel["brought_out"]["no_town_km"])
	var offer := haulage.fuel_brought_out(km, book.litres_per_100_km(haulage), book.tank_holds, book.fuel_kind)
	offer["from"] = town["name"] if not town.is_empty() else "the nearest roadhouse"
	offer["km"] = km
	return offer


# The tank is empty: the engine stops, and the driver is told the ways out.
func _run_dry() -> void:
	var offer := _fuel_on_offer()
	var words := "Out of fuel."
	if book.in_cans > 0.0:
		words += "  Get out (E) and pour a jerry can in (R beside it)."
	words += "  G: have %d litres brought out from %s, %d km: $%d, %s" % [roundi(offer["litres"]), offer["from"], roundi(offer["km"]), int(offer["dollars"]), Haulage.hours_words(offer["hours"])]
	driving.run_dry(words)
	book.save(_book_path())


# The driver of a dry rig has asked for fuel to be brought out: it comes, at its price and in its time.
func _bring_fuel() -> void:
	if driving == null or not book.dry():
		return
	var offer := _fuel_on_offer()
	book.bring_fuel(offer, offer["from"])
	driving.clock.spend(float(offer["hours"]) * 60.0)
	driving.fuelled()
	_show_fuel()
	_fuel_low_told = false
	driving.tell("Fuel brought out from %s: %d litres, $%d.  %s gone, it is %s" % [offer["from"], roundi(offer["litres"]), int(offer["dollars"]),
			Haulage.hours_words(offer["hours"]), driving.clock.words()], 8.0)
	book.save(_book_path())


# Pulled up in a town on a drive, the rig is filled up: tank and cans, paid for there.
func _fill_up_in_town() -> void:
	if driving == null or driving.fuel_book == null or _route == null or book.room() < float(haulage.fuel["least_to_fill_on_a_drive"]):
		return
	if absf(driving.sim.rig_readings()["speed"]) > float(haulage.near["stopped_m_s"]):
		return
	if absf(driving.position_x() - _no_pump_at) < NO_PUMP_FOR:
		return
	var town := _town_by_the_rig()
	if town.is_empty() or town["km"] > haulage.town_km(rules.game_m_per_real_km):
		_no_pump_at = driving.position_x()   # no town here: not looked for again until the rig has moved on
		return
	var litres := book.room()
	var dollars := book.fill_up(haulage, town["name"], float(haulage.fuel["least_to_fill_on_a_drive"]))
	driving.fuelled()
	_show_fuel()
	_fuel_low_told = false
	driving.tell("Filled up at %s: %d litres of %s, $%d" % [town["name"], roundi(litres), book.fuel_kind, dollars], 5.0)
	book.save(_book_path())


# A barge has cast off with the rig: its fare comes out of the book.
func _pay_fare(water_m: float) -> void:
	var fare := haulage.barge_fare(water_m / rules.game_m_per_real_km)
	book.pay_out(fare)
	driving.tell("The barge is taking you over.  The fare is $%d" % fare, 4.0)


# The load has got where it was bound: it comes off the rig, the reckoning goes in the book and is told.
func _hand_over() -> void:
	var done := book.deliver(haulage, trip.clock.elapsed)
	driving.unload()
	driving.mini_map.flag(0.0, 0.0, "")
	var told := "Delivered: $%d.  %s" % [int(done["pay"]), ".  ".join(PackedStringArray(done["lines"]).slice(1))]
	if done.has("standing"):
		told += ".  %s now knows you as: %s" % [done["town"], done["standing"]]
	if not book.drop.is_empty() and not haulage.backload(book.drop, rules.game_m_per_real_km, trip.clock.day_minutes).is_empty():
		told += ".  There is a load here to take back to %s: it is on the map screen" % book.drop["town"]["name"]
	driving.tell(told, TOLD_FOR)
	book.save(_book_path())


# What the rig weighs as it would leave the garage, kg.
func _rig_kg() -> float:
	var held := RigCheck.new(rig).held_copy()
	return RigWeights.new(held, RigDriveline.new(held)).mass


# Note how far along the route the rig is, and save it. Diggings are saved too, wherever they were dug.
func _keep_place() -> void:
	if _rig_marked:
		_rig_marked = false
		rig.save_file(garage.save_path)
	if driving != null:
		driving.keep_diggings()
		trip.lamps_on = driving.driver.lamps_on
		_count_fuel()
	if driving != null and _route != null:
		trip.at_km = _route.km_at(driving.position_x())
		trip.save(_trip_path())
		var place := _route.line_place(_route.line_km(driving.position_x()))   # past the route's end and before its start too
		book.rig_at = { "pack": map.pack, "lon": place[0], "lat": place[1] }
		if driving.load_care != null and book.has_job():
			book.job["condition"] = driving.load_care.condition
		book.save(_book_path())


# A drive that went on past the end of its route, or back before its start, ends with the route reaching to
# where the rig stands: the journey is a true one, and the next leg goes on from there.
func _settle_place() -> void:
	if driving == null or _route == null:
		return
	var x := driving.position_x()
	var km := _route.line_km(x)
	var metre := 1.0 / rules.game_m_per_real_km
	if km > trip.route.length_km() + 2.0 * metre:
		for turn in _route.turns():   # the way on turned where it met the sea: the route turns there too
			if turn < x - 1.0:
				var corner := _route.line_place(turn * metre)
				trip.route.add(corner[0], corner[1])
		var place := _route.line_place(km)
		trip.route.add(place[0], place[1])
		trip.at_km = trip.route.length_km()
	elif km < -2.0 * metre:
		var place := _route.line_place(km)
		var rows := trip.route.to_rows()
		rows.push_front([place[0], place[1]])
		trip.route.take(Route.from_rows(rows))
		trip.at_km = 0.0
	else:
		return
	trip.save(_trip_path())
	book.save(_book_path())


# A continent's map, its ground rules and the trip last made on it.
func _load_pack(pack: String) -> void:
	map = MapData.load_pack(pack)
	rules = RouteRules.load_file(ROUTE_RULES, soils, map.beside("ground.json"))
	rules.load_tuning(_scale_path())
	soils.use_looks(rules.looks)   # the soils are drawn this pack's way, and no longer the last pack's
	var dry := []   # the surfaces an obstacle can be kept off: this continent's dry ones
	for surface in rules.surfaces:
		if not surface["ford"]:
			dry.append([surface["id"], surface["name"]])
	Obstacles.shared().surfaces = dry
	trip = Trip.load_saved(_trip_path())


# Each continent keeps its own scale sliders (its mountains may call for others): the first in route_scale.json
# as ever, another in route_scale_<its folder>.json.
func _scale_path() -> String:
	if packs.is_empty() or map == null or map.pack == packs[0]:
		return _beside_game(SCALE_FILE)
	return _beside_game("%s_%s.%s" % [SCALE_FILE.get_basename(), map.pack, SCALE_FILE.get_extension()])


# Each continent keeps its own trip: the first in the save file itself, the others beside it.
func _trip_path() -> String:
	if packs.is_empty() or map == null or map.pack == packs[0]:
		return save_path
	return "%s_%s.%s" % [save_path.get_basename(), map.pack, save_path.get_extension()]


# Where the haulage book is kept. A test or a probe, which keeps its own trip, keeps its own.
func _book_path() -> String:
	return BOOK_SAVE if save_path == SAVE else save_path.get_basename() + "_haulage.json"


# Where the continent the map was left on is kept. A test or a probe, which keeps its own trip, keeps its own.
func _pack_path() -> String:
	return PACK_SAVE if save_path == SAVE else save_path.get_basename() + "_pack.json"


func _pack_left_on() -> String:
	if FileAccess.file_exists(_pack_path()):
		var kept: Variant = JsonFile.read(_pack_path())
		if kept is Dictionary and kept.get("pack", "") in packs:
			return kept["pack"]
	return packs[0]


# Rigs saved by name are kept in a folder beside the game, where the player can find them, copy them and
# hand them on; run from the editor they go with the other saves, not into the project.
func _rigs_folder() -> String:
	return HELPER_FOLDER.path_join(RIGS_FOLDER) if helper_game else players_rigs_folder()


## The player's own shelf of rigs, whoever's game this is. A helper may read it, and never writes there.
func players_rigs_folder() -> String:
	return "user://rigs" if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join(RIGS_FOLDER)


## The player's own settings files: { file name: where it is kept }, whether or not each is there yet.
func own_settings() -> Dictionary:
	var out := {}
	for file: String in [SettingsFile.SOILS, SettingsFile.LAND, SettingsFile.DAMAGE, SettingsFile.SCALE]:
		out[file] = _beside_game(file)
	for pack in packs.slice(1):
		var file := "%s_%s.%s" % [SCALE_FILE.get_basename(), pack, SCALE_FILE.get_extension()]
		out[file] = _beside_game(file)
	return out


## Take up settings that came in a mod: { file name: contents } (cleaned by SettingsFile). Only the files
## the mod holds change. The player's own, as they were before the first mod's were taken up, are put by
## (SETTINGS_PUT_BY) for `put_own_settings_back`. Returns what to tell the player.
func use_settings(files: Dictionary, from: String) -> String:
	if driving != null:
		return "Settings are changed from the map, not on a drive."
	var mine := own_settings()
	var put_by := _beside_game(SETTINGS_PUT_BY)
	if not DirAccess.dir_exists_absolute(put_by):
		DirAccess.make_dir_recursive_absolute(put_by)
		for file: String in mine:
			if FileAccess.file_exists(mine[file]):
				DirAccess.copy_absolute(mine[file], put_by.path_join(file))
	var taken := []
	for file: String in files:
		if not (mine.has(file) and files[file] is Dictionary):
			continue   # a continent this game has not got
		var out := FileAccess.open(mine[file], FileAccess.WRITE)
		if out == null:
			return "Could not write %s." % mine[file]
		out.store_string(JSON.stringify(files[file], "\t"))
		out.close()   # written before it is read back below
		taken.append(file)
	_read_settings()
	return "Now using the %s from \"%s\". \"Put my own back\" undoes it." % [SettingsFile.words(taken), from] if not taken.is_empty() else "Those settings are for maps this game has not got."


## Put the player's own settings back as they were before a mod's were taken up.
func put_own_settings_back() -> String:
	var put_by := _beside_game(SETTINGS_PUT_BY)
	if driving != null or not DirAccess.dir_exists_absolute(put_by):
		return "Your own settings are already in use."
	var mine := own_settings()
	for file: String in mine:
		if FileAccess.file_exists(put_by.path_join(file)):
			DirAccess.copy_absolute(put_by.path_join(file), mine[file])
			DirAccess.remove_absolute(put_by.path_join(file))
		elif FileAccess.file_exists(mine[file]):
			DirAccess.remove_absolute(mine[file])   # there was none before: the game's own values
	DirAccess.remove_absolute(put_by)
	_read_settings()
	return "Your own settings are back."


# Read the settings files afresh, on the map: the soils, and this continent's scale and water. (The land
# and the damage are read at the start of each drive.)
func _read_settings() -> void:
	for soil in soils.ids.size():
		soils.reset(soil)
	soils.load_tuning(SHIPPED_TUNING)
	soils.load_tuning(_beside_game(TUNING_FILE))
	rules = RouteRules.load_file(ROUTE_RULES, soils, map.beside("ground.json"))
	rules.load_tuning(_scale_path())
	soils.use_looks(rules.looks)
	planner.change_map(map, rules, trip, _scale_path())


## Where mods are kept: a folder beside the game, as the saved rigs are. Each mod is a folder in it (Mods).
func mods_folder() -> String:
	if helper_game:
		return HELPER_FOLDER.path_join(Mods.FOLDER)
	return "user://mods" if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join(Mods.FOLDER)


# Where a file the player can find and send is kept: beside the game. The helper's game keeps its own.
func _beside_game(file: String) -> String:
	if beside != "":
		return beside.path_join(file)
	return HELPER_FOLDER.path_join(file) if helper_game else _beside_exe(file)


# In the editor a file "beside the game" sits in the project folder; in a built game, beside the exe.
func _beside_exe(file: String) -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(file)
	return OS.get_executable_path().get_base_dir().path_join(file)


# Where one of the game's own saves is kept. The helper's game keeps its own.
func _kept(path: String) -> String:
	return HELPER_FOLDER.path_join(path.get_file()) if helper_game else path


# This is the helper's own game: all it keeps goes in a folder of its own, and it plays with the player's
# settings as they stand today. Those are copied in: the player's own files are read and never written.
func _begin_helpers_game() -> void:
	helper_game = true
	DirAccess.make_dir_recursive_absolute(HELPER_FOLDER)
	save_path = _kept(SAVE)
	rig_path = _kept(RIG_SAVE)
	MapLayers.save_path = _kept(MapLayers.save_path)
	var settings: Array[String] = [TUNING_FILE, Driving.LAND_TUNING, DamageTuning.FILE, Obstacles.FILE]
	var put_by := HELPER_FOLDER.path_join(SETTINGS_PUT_BY)   # settings put by while a mod's were in use: the helper starts from the player's again
	if DirAccess.dir_exists_absolute(put_by):
		for file in DirAccess.get_files_at(put_by):
			DirAccess.remove_absolute(put_by.path_join(file))
		DirAccess.remove_absolute(put_by)
	for file in settings:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_beside_game(file)))   # one the player has since thrown away
	for file in DirAccess.get_files_at(_beside_exe("")):
		var copy := ProjectSettings.globalize_path(_beside_game(file))
		var scale := file.begins_with(SCALE_FILE.get_basename()) and file.get_extension() == "json"   # the helper's scale, once set, is its own
		if file in settings or (scale and not FileAccess.file_exists(copy)):
			DirAccess.copy_absolute(_beside_exe(file), copy)
	get_window().title = "RustRig: the helper's game"
