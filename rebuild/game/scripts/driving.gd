class_name Driving
extends Node
## The drive: one rig on one stretch of ground, and its driver, who can get out and walk. Builds the physics
## world and each frame passes the physics' results to the things that show them. No game rules live here.

signal map_requested
signal rig_marked   # the rig was bent or scraped: it wants saving
signal route_changed   # the player has changed the route ahead on the mini map: it wants saving
signal barge_taken(water_m: float)   # a barge has cast off with the rig, to carry it over so many metres of water
signal fuel_wanted   # the driver of a dry rig asks for fuel to be brought out (G)
signal fuel_poured   # a jerry can went into the tank
signal report_wanted(words: String)   # the game, driving for a helper, wants a report made of where it could not get on

const PROGRESS_EVERY := 0.25  # seconds between updates of the line at the top
const LAND_TUNING := "land_tuning.json"  # kept beside the soil tuning file
const SEASON_SETTLES_S := 0.6  # seconds the Date slider rests before the season follows it
const DOOR_SPEED := 0.5       # m/s: the rig must be going slower than this to get out
const DOOR_REACH := 2.0       # metres from the seat within which the person can get in
const FOOT_VIEW := 7.0        # metres of world top to bottom when the person steps out
const THROWN_VIEW := 12.0     # and when they are thrown out: wide enough to see where they and the rig went
const UPTURNED_PAST := deg_to_rad(110.0)   # a rig lying over further than this, still,
const UPTURNED_FOR := 1.5     # for this many seconds, drops its driver out onto the ground (they unbuckle)
const NO_SEAT_BODY := { "size": 1.0, "hips": [0.0, 0.0], "back_deg": 10, "hands": [0.45, 0.15], "feet": [0.6, -0.4] }   # how a driver sits on a rig with no seat
const FLUNG := 2.5            # m/s a thrown driver is flung up out of the seat (the belt gives, and the body goes on out of the side)
const SPIN_KEPT := 2.0        # m/s at most that the rig's spin adds to a thrown limb beyond the seat's own speed
const JOLTS_FROM := 1.0       # seconds into a drive before a jolt can throw the driver out (the rig settles onto its wheels)
const REDRAW_AFTER := 0.06    # seconds from a mark to the rig being drawn again (blows come in bursts)
const WATER_TENDED_EVERY := 0.25   # seconds between looks at whether the water near the rig has new ground to lie over (GroundStream.tend_water),
const WATER_TENDED_WITHIN := 60.0  # and metres either side of the rig, or of the driver on foot, that are looked at
const WATER_OWN_EVERY := 40.0   # metres driven before the colour of the water about the rig is looked up again
const WATER_OWN_EASE := 1.5     # seconds over which the water behind takes most of a new water's colour
const MEND_REACH := 1.2       # metres along the ground from a broken thing within which the person can work on it
var can_minutes := 5.0          # what pouring a jerry can in takes, and the room the tank must have for it (Haulage.fuel)
var can_least_room := 5.0
const OBSTACLE_UNDER := 3.0   # metres from the rig's middle within which an obstacle is under the rig,
const OBSTACLE_AHEAD := 25.0  # and how far ahead the next one is named
const KEYS_PANEL := "keys"   # the list of keys, in the file of where the panels were left
const SAY_FOR := 4.0          # seconds a line said to the person on foot stays up
const SWAMPED_FOR := 1.5       # seconds wholly under a river before the rig is hauled out
const BARGE_SEEN_FROM := 60.0  # metres from a river's landings within which its barge is drawn
const PATCH_WORTH_SAYING := 0.1   # the dash names a patch this much softer or harder than the soil's usual self
const CHANGE_LEAD_M := 300.0      # the route can be changed from this far ahead of the rig: further than a change reaches back (a washout is found from the ground 240 m either way of it),
const CHANGE_LEAD_S := 12.0       # and as much further as it goes in this many seconds: the time a change takes to draw
const CHANGE_KEPT_M := 40.0       # a change is not taken once the rig is this near where it leaves the route as it was; and whatever it has altered, the ground is never laid again nearer the rig than this
const CHANGE_CLEAR_M := 400.0     # nor with diggings from this far before there on: they would be left on ground that has gone
const LOAD_TOLD_EVERY := 0.03     # the driver is told of the load each time it is this much less whole
const HITCH_REACH := 0.35         # m from the ball within which a trailer's coupling can be hitched again
const TRAILER_LEFT_FAR := 150.0   # m: a trailer left further behind than this is taken back to the yard (the ground under it is gone)

var sim := RigSim.new()
var soils: SoilTable
var rig: RigModel  # what was held on the rig that came out of the garage
var towed: RigModel   # the rig towed behind it on its hitch (RigHitch); null with none
var train: Array[Dictionary] = []   # every rig towed, in a row: { rig, hitch } (RigHitch.train); towed is the first
var trailer_view := RigView.new()   # the first of trailer_views
var trailer_views: Array[RigView] = []   # one for each of the row, in its order
var _lag := 0.0   # m the view sits back of the rig, toward its trailer
var blows: Blows       # what the ground does to the frame
var damage := DamageTuning.new()   # how easily the rig is hurt, as the player has set it
var damage_panel := DamagePanel.new()   # shown and hidden with the tuning panel
var jolts := SeatJolts.new()            # what the driver feels in the seat: the jolt that may throw them out, and the sway
var thrown_at := 0.0                    # g of the jolt that last threw the driver out (0: never)
var _upturned := 0.0                    # seconds the rig has lain upturned and still with the driver in it
var bar := ScreenBar.new()   # the strip along the top: the menu, where the rig is and the time, the map, panels
var tuning_box: FloatingPanel   # the drive's panels, each in a widget the player can move, size and fold
var damage_box: FloatingPanel
var day_box: FloatingPanel
var numbers_box: FloatingPanel
var help_box: FloatingPanel
var dash_box: FloatingPanel
var _settings: GameSettings   # the player's settings (the camera height is kept there)
var day_panel := SliderPanel.new()      # the land behind and the time of day: under the damage panel, shown with it
var obstacle_panel := ObstaclePanel.new()   # the player's own obstacles: drawn and given their rules here (F3),
var obstacle_box := FloatingPanel.new()     # in a panel put where the player likes
var _spec_stale := false
var _water_tended := 0.0   # seconds since the pools about the rig were last fitted to the ground as it is now
var _water_own_at := INF   # where the colour of the water about the rig was last looked up
var _water_own_goal := Color(0, 0, 0, 0)    # that colour,
var _water_own_shown := Color(0, 0, 0, 0)   # and the colour the water behind shows now, easing toward it (a 0: none shown yet)
var _redraw_in := -1.0
var last_told := ""   # the last line told to the driver (a helper's command reads what C did from it)
var _said := ""        # a line for the person on foot (the dash is put away then)
var _said_left := 0.0
var ground: GroundSource
var stream: GroundStream
var space := ViewSpace.new()
var _spec: Dictionary
var _station_names := PackedStringArray()
var _has_engine := false
var _progress_in := 0.0
var _arrived := false
var _on_a_map := false  # true once show_on_map has given the mini map a route
var _panels: PanelPlaces
var land_starts: HSlider  # the day panel's slider for where the land behind begins; null with no land to show
var _seat := Vector2.ZERO   # where the driver sits, in the rig's frame
var _seat_faces := 1.0      # 1 if the driver faces the rig's nose
var _seat_body := {}        # how the driver sits (SeatedBody)
var _drive_view := 0.0      # the view the player had before stepping out, to go back to
var front: FrontGround      # the ground a person on foot stands on
var _dug: DigSites          # every digging, kept by its place
var _dug_since_kept := false
var clock := DayClock.new()     # the time of day; the trip's own when the drive is given it
var _day_tint := CanvasModulate.new()   # the daylight on the rig, the road and all that stands by them
var lamps := LampLight.new()    # the light of the rig's lamps, on the drive and on the land beside it
var winching := Winching.new()  # the rig's winch: its rope, and the hand that carries the hook
var barges := BargeRide.new()   # the barges that carry the rig over the drive's rivers
var barge_view := BargeView.new()
var _swamped := 0.0             # seconds the rig has been wholly under a river
var load_care: LoadCare         # how the load on the rig fares; null with none on
var load_line := Callable()     # gives the line about the load for the top of the screen ("" for none)
var _load_told_at := 1.0        # how whole the load was when the driver was last told of it
var fuel: FuelUse               # what the engine burns; null until the drive is told what fuel costs (count_fuel)
var fuel_book: HaulageBook      # whose tank and cans the rig runs from; null where fuel is not counted
var remote := RemoteDrive.new()   # a helper program that may have the pedals
var also_told := {}               # what the game adds to what a helper is told of the drive (which screen, whose game)
var _drive_s := 0.0             # seconds this drive has run
var dry := false                # the tank is empty: the engine gets nothing (run_dry, fuelled)
var _dry_words := ""            # what the driver of a dry rig is told, and told again when they ask it to go

@onready var sky: ColorRect = $Sky/Fill
@onready var backdrop: Backdrop = $Land/Backdrop
var weather := Weather.new(randi())   # the passing weather (rain, snow, fog, cloud, wind) and how wet it has made the ground
var weather_view := ColorRect.new()   # the rain, snow and near fog over the view (shaders/weather.gdshader), under the dash
var _weather_here := {}           # the season where the rig is, for the weather (looked up every WEATHER_LOOK_S)
var _weather_look_in := 0.0
var _wet_told := 0.0              # how wet the ground was when its grip was last given to the physics
const WEATHER_LOOK_S := 3.0
const WET_STEP := 0.05            # the grip is given again when the ground's wetness has changed by this much
var leaf_fall := LeafFall.new()   # autumn leaves drifting down from the trees beside the road (on the land, behind the rig)
@onready var ground_view: GroundView = $World/GroundView
@onready var water_view: WaterView = $World/WaterView
@onready var rig_view: RigView = $World/RigView
@onready var roost: Roost = $World/Roost
@onready var diggings_view: DiggingsView = $World/Diggings
@onready var on_foot: OnFoot = $World/OnFoot
@onready var camera: ChaseCamera = $World/Camera
@onready var driver: DriverInput = $Driver
@onready var engine_audio: EngineAudio = $EngineAudio
@onready var dash: Dash = $Hud/Dash
@onready var progress: Label = $Hud/Progress
@onready var prompt: Label = $Hud/Prompt
@onready var telemetry: Telemetry = $Hud/Telemetry
@onready var help: Control = $Hud/Help
@onready var tuning: TuningPanel = $Hud/Tuning
@onready var mini_map_panel: FloatingPanel = $Hud/MiniMapPanel
@onready var mini_map: MiniMap = $Hud/MiniMapPanel/MiniMap
@onready var top_map_panel: FloatingPanel = $Hud/TopMapPanel
@onready var top_map: TopMap = $Hud/TopMapPanel/TopMap


## Start driving the rig as built on `on` (a track or a route) from x. Whatever on the rig is not held on
## stays behind. Call once, after the scene is in the tree.
## freight: a load to put on the rig for this drive: { pieces (the parts: Haulage.pieces), takes_g, loss,
## spill (LoadCare's numbers for it), condition (how whole it is so far) }.
func begin(soil_table: SoilTable, tuning_path: String, on: GroundSource, x: float, built: RigModel, panels: PanelPlaces, dug: DigSites, day: DayClock = null, freight := {}) -> void:
	if day != null:
		clock = day
	$World.add_child(_day_tint)
	soils = soil_table
	ground = on
	rig = RigCheck.new(built).held_copy()
	if not freight.is_empty():
		Loading.put_on(rig, freight["pieces"], freight.get("places", []))
		load_care = LoadCare.new()
		load_care.setup(Loading.carried(rig)["at"], freight["takes_g"], freight["loss"], freight["spill"], freight["condition"])
		_load_told_at = load_care.condition
	_spec = RigPhysics.spec(rig)
	_station_names = rig.station_names()
	var driveline := RigDriveline.new(rig)
	_has_engine = not driveline.engine.is_empty()

	_give_soils()
	if ground is RouteGround:   # the water of the fords about where the drive sets off, before the physics is given the water
		(ground as RouteGround).lay_water_near(x)
	stream = GroundStream.new(sim, ground)
	x = ground.set_down_at(x)   # a trip left off in what is now a river begins on its bank
	stream.load_all_around(x)
	sim.place_rig(_spec, x)
	train = RigHitch.train(rig)
	towed = train[0]["rig"] if not train.is_empty() else null
	for k in train.size():   # each on the hitch of the one in front
		var spec := RigHitch.trailer_spec(train[k]["rig"])
		var hung := RigHitch.hitch_spec(train[k]["hitch"], train[k]["rig"])
		if k == 0:
			sim.set_trailer(spec, hung)
		else:
			sim.add_trailer(spec, hung)
	blows = Blows.new(sim, [rig, built])  # what marks the rig on the drive marks the player's own rig too

	space.follow(x, ground.height(x))
	ground_view.setup(sim, space, stream, soils)
	water_view.setup(space, ground)
	water_view.floor_now = func(at: float) -> float:   # as dug, less the rocks and logs standing loose in the water
		var high := _ground_now(at)
		return high if is_nan(high) else high - (ground.height(at) - ground.water_floor(at))
	rig_view.setup(rig, space)
	for k in train.size():   # behind the rig, as its far side is
		var view := trailer_view if k == 0 else RigView.new()
		$World.add_child(view)
		$World.move_child(view, rig_view.get_index())
		view.setup(train[k]["rig"], space)
		view.seat_driver(false)
		trailer_views.append(view)
	# the lamps: drawn over the rig and under the ground, so the lit dust before them is not seen through the earth
	$World.add_child(lamps)
	$World.move_child(lamps, rig_view.get_index() + 1)
	lamps.setup(rig, space)
	driver.has_lamps = lamps.any()
	# a barge: its far rail behind the rig, its hull and near rail before the rig and under the water's sheet
	$World.add_child(barge_view)
	$World.move_child(barge_view, rig_view.get_index())
	$World.add_child(barge_view.front)
	$World.move_child(barge_view.front, water_view.get_index())
	barge_view.setup(space)
	barges.setup(ground.rivers, x)
	barges.told.connect(func(line: String) -> void: dash.flash(line))
	barges.cast_off.connect(func(river: int) -> void: barge_taken.emit(ground.rivers[river].ride()))
	_seat = rig.seat()
	_seat_faces = rig.seat_faces()
	_seat_body = rig.seat_body()
	front = FrontGround.new(sim, ground, soils)
	_dug = dug
	dug.lay_on(ground, front)
	front.diggings.changed.connect(func(_cell: Vector2i) -> void: _dug_since_kept = true)
	on_foot.setup(front, space, soils)
	on_foot.got_up.connect(func() -> void: _say("Back on your feet.  Walk to the seat and press E to get back in"))
	$World.add_child(winching)   # last, so the hand that takes the hook is asked before the hand that digs
	winching.setup(rig, sim, space, ground, front, soils)
	winching.told.connect(_tell)
	diggings_view.setup(front, space, ground_view, soils)
	roost.setup(sim, space, soils, stream)
	camera.setup(space)
	var land := ground.beside()
	if land != null:
		backdrop.setup(land)
		backdrop.follow_ground(stream.changes, stream.soils_bared, soils.bared_colours())
		leaf_fall.setup(land, ground)
		if leaf_fall.get_parent() == null:
			$Land.add_child(leaf_fall)   # after the backdrop: over the land, under the rig
		sky.material.set_shader_parameter("horizon", backdrop.haze)
		sky.material.set_shader_parameter("horizon_at", 0.5)  # the backdrop's eye looks level
	_start_weather()
	driver.has_transfer_case = driveline.has_transfer_case()
	driver.has_crawl_range = driveline.crawl() > 0.0
	driver.driven = driveline.driven()
	driver.tracked = not RigTrack.of(rig).is_empty()
	if _has_engine:
		var engine: Dictionary = driveline.engine["def"]["engine"]
		dash.setup(engine["redline_rpm"], _station_names, driver.has_transfer_case)
		engine_audio.setup(engine["idle_rpm"], engine["redline_rpm"])
	else:
		dash.setup(Dash.NO_ENGINE_DIAL, _station_names, false)
	driver.notice.connect(dash.flash)
	dash.set_faults(RigHarm.words(rig))
	tuning.setup(soils, tuning_path, on.pack())
	day_panel.setup("Land and day")
	if land != null:
		var land_path := tuning_path.get_base_dir().path_join(LAND_TUNING)
		backdrop.load_tuning(land_path)
		land_starts = day_panel.add_slider({ "label": "Land behind starts", "hint": "this far under the road's edge", "min": 0.0,
				"max": Backdrop.STARTS_BELOW_MOST, "step": 0.25, "unit": " m lower", "value": backdrop.starts_below,
				"book": backdrop.starts_below_shipped }, backdrop.start_below, backdrop.save_tuning.bind(land_path))
		# (the ground detail is in Settings, Detail, now: it is the player's, not the drive's)
	day_panel.add_slider({ "label": "Time of day", "hint": "0 is midnight, 12 midday", "min": 0.0, "max": 23.75, "step": 0.25, "unit": " h",
			"value": snappedf(clock.hour, 0.25), "book": DayClock.START_HOUR }, func(to: float) -> void: clock.hour = to, func() -> void: pass)
	day_panel.add_slider({ "label": "Date", "hint": "the sun, the leaves, the snow and the mud go by it",
			"min": 0.0, "max": DayClock.YEAR_DAYS - 1.0, "step": 1.0, "unit": "", "value": clock.day, "book": clock.day, "plain": true,
			"words": func(to: float) -> String: return DayClock.date_words(int(to)) }, _set_date, func() -> void: pass)
	day_panel.add_slider({ "label": "Weather", "hint": "rain, snow, fog and wind; wet ground grips less",
			"min": 0.0, "max": Weather.NAMES.size() - 1.0, "step": 1.0, "unit": "", "value": weather.chosen, "book": Weather.AS_PLACE, "plain": true,
			"words": func(to: float) -> String: return Weather.NAMES[int(to)] }, func(to: float) -> void: set_weather(int(to)), func() -> void: pass)
	day_panel.add_slider({ "label": "A day lasts", "hint": "0 stops the clock", "min": 0.0, "max": 120.0, "step": 5.0, "unit": " min",
			"value": clock.day_minutes, "book": DayClock.DAY_MINUTES }, func(to: float) -> void: clock.day_minutes = to, func() -> void: pass)
	var damage_path := tuning_path.get_base_dir().path_join(DamageTuning.FILE)
	damage.load_file(damage_path)
	blows.retune(damage)
	damage_panel.setup(damage, damage_path)
	damage_panel.changed.connect(func() -> void: blows.retune(damage))
	_wrap_panels()
	show_tuning(false)
	tuning.ground_shape_changed.connect(relay_ground)
	obstacle_panel.setup(Obstacles.shared(), soils, ground, position_x)
	obstacle_panel.changed.connect(relay_ground)
	obstacle_panel.go_to.connect(place_rig_at)
	obstacle_box.id = "obstacles"
	obstacle_box.title = "Obstacles"
	obstacle_box.starts_size = Vector2(ObstaclePanel.WIDTH + 58.0, 990.0)
	obstacle_box.starts_at = Vector2(0.0, 0.5)
	obstacle_box.smallest = Vector2(ObstaclePanel.WIDTH + 58.0, 260.0)
	obstacle_box.scrolls = false   # the panel scrolls itself: a second scroller round it squeezed it to nothing
	obstacle_box.add_child(obstacle_panel)
	$Hud.add_child(obstacle_box)
	obstacle_box.setup(panels)
	obstacle_box.visible = false   # put away at the start of every drive
	soils.changed.connect(_soils_changed)
	top_map.setup(ground, soils)
	top_map_panel.setup(panels)
	_panels = panels
	for box: FloatingPanel in [tuning_box, damage_box, day_box, numbers_box, help_box, dash_box]:
		box.setup(panels)
	show_tuning(false)   # the tuning panels are put away at the start of every drive
	numbers_box.visible = false
	help = help_box   # H shows and hides the panel of keys
	mini_map_panel.visible = false  # until there is a map to show: see show_on_map
	driver.reset_requested.connect(func() -> void: place_rig_at(position_x()))
	_arrived = x >= ground.end_x


## The drive is along a route on this map: show it on the mini map. Without this the mini map stays empty.
func show_on_map(map: MapData, route: Route) -> void:
	mini_map.setup_route(map, route)
	var on := ground as RouteGround
	if on != null and on.route == route:
		mini_map.let_change(route, route_to_change, change_route, on.takes_waypoint).told.connect(_tell)
	mini_map_panel.visible = true
	mini_map_panel.setup(_panels)
	mini_map.mark(_dug.on_map())
	_on_a_map = true


## A copy of the route for the player to change ahead of the rig, as RouteGround.route_to_change gives it:
## from far enough ahead that the ground the rig stands on stays as it is, and that the rig has not got
## there by the time the change is made. Empty, with the reason told, when the way cannot be changed now.
func route_to_change() -> Dictionary:
	var on := ground as RouteGround
	if on == null:
		return {}
	if barges.holding():
		_tell("The way cannot be changed from a barge")
		return {}
	var x := _furthest_on()
	if x < 0.0:
		_tell("Back before the start of the route the way cannot be changed from here")
		return {}
	var by_then: float = absf(sim.rig_readings()["speed"]) * CHANGE_LEAD_S
	var change := on.route_to_change(x + CHANGE_LEAD_M + by_then, x + CHANGE_LEAD_M, x + 2.0 * CHANGE_LEAD_M + by_then)
	if change["at_x"] - x < CHANGE_KEPT_M:
		_tell("Past the end of the route the way cannot be changed from here: M for the map")
		return {}
	return change


## Take a changed copy of the route (from route_to_change) as the route. The ground from where it leaves
## the old way is laid again along it, and the land beside it read again; the rig stays as it stands, on
## ground that has not changed. False, with the reason told, if the change cannot be taken.
func change_route(change: Dictionary) -> bool:
	var on := ground as RouteGround
	var x := _furthest_on()
	var at_x: float = change["at_x"]
	if on == null or barges.holding():
		return false
	if at_x - x < CHANGE_KEPT_M:
		_tell("Too late: the rig has reached where that change began. Make it again.")
		return false
	for column in front.diggings.columns():
		if Diggings.middle(column) > at_x - CHANGE_CLEAR_M:
			_tell("There are diggings on the way ahead: it cannot be changed across them")
			return false
	backdrop.hold_for_change()
	var from := maxf(on.take_route(change), x + CHANGE_KEPT_M)
	stream.relay_from(from)
	water_view.forget()
	ground_view.relay()
	backdrop.land_changed(from)
	barges.setup(on.rivers, position_x())
	top_map.relay()
	mini_map.route_changed()
	_arrived = position_x() >= ground.end_x
	_progress_in = 0.0
	route_changed.emit()
	_tell("The way ahead is changed: %d km to its end" % roundi(on.route.length_km() - on.km_at(position_x())))
	return true


## Count the fuel the engine burns from here on (FuelUse). fuels: Haulage.fuel. Nothing is counted for a
## rig with no engine.
func count_fuel(fuels: Dictionary) -> void:
	var engine: Dictionary = RigDriveline.new(rig).engine
	if not engine.is_empty():
		fuel = FuelUse.new()
		fuel.setup(engine["def"]["engine"], fuels)


## The tank is empty: the engine stops and will not start. words: what to tell the driver, with the way out.
func run_dry(words: String) -> void:
	dry = true
	_dry_words = words
	sim.set_ignition(false)
	tell(words, 8.0)


## There is fuel in the tank again: the engine runs, if someone is in the seat to start it.
func fuelled() -> void:
	if not dry:
		return
	dry = false
	if not on_foot.out:
		sim.set_ignition(true)
		if _has_engine:
			engine_audio.crank()


## The fuel in the tank, for the dash: litres, what it holds, and whether that is low.
func show_fuel(litres: float, holds: float, low: bool) -> void:
	dash.set_fuel(litres, holds, low)


## The load is handed over: it comes off the rig, which stands where it is, the lighter for it.
func unload() -> void:
	load_care = null
	if Loading.take_off(rig):
		_spec_stale = true
		_redraw_in = REDRAW_AFTER
		place_rig_at(position_x())


## Say a line to whoever is there to read it, for `seconds` if they are at the dash.
func tell(line: String, seconds: float = 2.0) -> void:
	if on_foot.out:
		_say(line)
	else:
		dash.flash(line, seconds)


# How far along the ground the rig is, or the person on foot if they have walked on ahead of it.
func _furthest_on() -> float:
	return maxf(position_x(), _focus().x)


## Save the diggings, if any have been dug or have moved since they were last saved. True if they were saved.
func keep_diggings() -> bool:
	if not _dug_since_kept:
		return false
	_dug_since_kept = false
	_dug.take_from(ground, front)
	_dug.save()
	if _on_a_map:
		mini_map.mark(_dug.on_map())
	return true


## Where the rig is along the ground, in metres.
func position_x() -> float:
	return sim.rig_bodies()[0]


## Where the driver's seat is in the world: [x, y].
func seat_place() -> Vector2:
	var bodies := sim.rig_bodies()
	return Vector2(bodies[0], bodies[1]) + _seat.rotated(bodies[2])


## How big the driver is drawn, times a 1.75 m person: the size the rig's seat has them, in the seat and on foot.
func driver_size() -> float:
	return float((_seat_body if not _seat_body.is_empty() else Driving.NO_SEAT_BODY)["size"])


## The driver gets out and stands on the ground beside the seat. The rig is left parked, engine off.
## False if the rig is still moving.
func step_out() -> bool:
	if on_foot.out or absf(sim.rig_readings()["speed"]) > DOOR_SPEED:
		return false
	on_foot.step_out(seat_place().x, driver_size())
	rig_view.seat_driver(false)
	sim.set_ignition(false)
	dash.visible = false
	_drive_view = camera.view_height
	camera.glide_to(FOOT_VIEW)
	return true


## The person climbs back into the seat and starts the engine. False if they are not beside the rig.
func get_in() -> bool:
	if not on_foot.out or on_foot.limp or not _beside_the_seat():
		return false
	on_foot.get_in()
	rig_view.seat_driver(true)
	sim.set_ignition(true)
	if _has_engine:
		engine_audio.crank()
	dash.visible = true
	prompt.text = ""
	camera.glide_to(_drive_view)
	return true


## A helper's driver, who cannot walk round to the door, is put back in the seat from wherever they are (on
## foot, or lying where a jolt threw them), and the engine started. False while the rig is still moving.
func back_in_seat() -> bool:
	if not on_foot.out:
		return true
	if absf(sim.rig_readings()["speed"]) > DOOR_SPEED:
		return false
	on_foot.get_in()
	rig_view.seat_driver(true)
	if RigHarm.engine_runs(rig) and not dry:
		sim.set_ignition(true)
		if _has_engine:
			engine_audio.crank()
	dash.visible = true
	prompt.text = ""
	camera.glide_to(_drive_view)
	return true


## The driver is thrown out of the seat by a jolt (or drops out of a rig lying on its roof): they go limp at
## the speed they had just before it, and the rig, with nobody at the wheel, is left to stop by itself, engine off.
func throw_out(upturned := false) -> void:
	if on_foot.out:
		return
	var bodies := sim.rig_bodies()
	var faces := _seat_faces
	var at := Vector2(bodies[0], bodies[1]) + _seat.rotated(bodies[2])
	var body := _seat_body if not _seat_body.is_empty() else Driving.NO_SEAT_BODY
	thrown_at = jolts.belt
	var flung := Vector2.ZERO if upturned else Vector2(0.0, FLUNG).rotated(bodies[2])
	on_foot.go_limp(SeatedBody.pose(body, jolts.lean, jolts.nod, jolts.bob), at, bodies[2], faces,
			func(point: Vector2) -> Vector2: return _thrown_speed(point, at) + flung, get_physics_process_delta_time(), body["size"])
	rig_view.seat_driver(false)
	sim.set_ignition(false)
	dash.visible = false
	_drive_view = camera.view_height
	camera.glide_to(THROWN_VIEW)
	_say("Upside down: you unbuckle and drop out" if upturned else "Thrown from the rig by a %d g jolt" % roundi(thrown_at))


## The speed a point of the driver leaves the seat with: the seat's own speed just before the jolt, and only
## a little of the rig's spin about it (the seat and belt give, and a body is not bolted to a tumbling rig).
func _thrown_speed(point: Vector2, seat: Vector2) -> Vector2:
	var at_seat := jolts.speed_before(seat)
	return at_seat + (jolts.speed_before(point) - at_seat).limit_length(SPIN_KEPT)


## The roadside job (RigHarm.jobs) the person on foot stands beside, the nearest if there are several; {} if none.
func job_in_reach() -> Dictionary:
	var out := {}
	if not on_foot.out or on_foot.limp:
		return out
	var bodies := sim.rig_bodies()
	var nearest := MEND_REACH
	for job in RigHarm.jobs(rig):
		var at: Vector2 = Vector2(bodies[0], bodies[1]) + (job["at"] as Vector2).rotated(bodies[2])
		var away := absf(on_foot.walker.x - at.x)
		if away <= nearest:
			nearest = away
			out = job
	if fuel_book != null and fuel_book.in_cans > 0.0 and out.is_empty():   # a jerry can to pour in, if the tank has room for some of it
		var cans := Haulage.tanks_on(rig)
		var at: Vector2 = Vector2(bodies[0], bodies[1]) + (cans["can_at"] as Vector2).rotated(bodies[2])
		if cans["cans"] > 0 and absf(on_foot.walker.x - at.x) <= MEND_REACH and fuel_book.tank_holds - fuel_book.in_tank >= can_least_room:
			out = { "what": "can", "station": -1, "at": cans["can_at"], "words": "pour a jerry can into the tank", "minutes": can_minutes, "cannot": "" }
	return out


## The person does the job they stand beside, if the rig carries what it needs: the work takes its time
## off the day. True if something was mended.
func mend_in_reach() -> bool:
	var job := job_in_reach()
	if job.is_empty():
		return false
	if job["what"] == "can":
		var poured := fuel_book.pour_can()
		clock.spend(job["minutes"])
		fuelled()
		fuel_poured.emit()
		_say("Done: %d litres poured in, %d in the tank. %d minutes gone" % [roundi(poured), roundi(fuel_book.in_tank), roundi(job["minutes"])])
		return true
	var why := blows.mend(job)
	var words: String = job["words"]
	if why != "":
		_say("Cannot %s: %s" % [words, why])
		return false
	clock.spend(job["minutes"])
	_spec_stale = true
	_redraw_in = REDRAW_AFTER   # the rig is drawn again and saved
	_say("Done: %s. %d minutes gone, it is %s" % [words, roundi(job["minutes"]), clock.words()])
	return true


func _say(line: String) -> void:
	_said = line
	_said_left = SAY_FOR


# A line for whoever is there to read it: the driver at the dash, or the person on foot.
func _tell(line: String) -> void:
	last_told = line
	if on_foot.out:
		_say(line)
	else:
		dash.flash(line)


func _beside_the_seat() -> bool:
	if on_foot.limp:
		return false
	var seat := seat_place()
	return absf(on_foot.walker.x - seat.x) <= DOOR_REACH and absf(on_foot.walker.y - seat.y) <= DOOR_REACH + Walker.HEIGHT


func _physics_process(delta: float) -> void:
	if ground == null:
		return
	Prof.start()
	if FootInput.door() and not barges.holding():
		if on_foot.out:
			get_in()
		elif not step_out():
			dash.flash("Stop to get out")
	if on_foot.out:
		driver.park(sim)
		on_foot.walk(delta)
		if FootInput.mend() and not on_foot.limp:
			mend_in_reach()
	winching.work(not on_foot.out)
	driver.winching_in = winching.motor > 0
	var carried := barges.step(sim, delta)   # a barge that has the rig carries it as it stands: the physics waits
	if barges.leapt != 0.0:
		# a long crossing: the open water in the middle is passed in one go, and the hours it took go by
		var minutes := barges.minutes_leapt()
		barges.leapt = 0.0
		stream.load_all_around(position_x())
		camera.snap()
		clock.spend(minutes)
		dash.flash("A long crossing: %s on the water" % ("%d hours" % roundi(minutes / 60.0) if minutes >= 90.0 else "%d minutes" % roundi(minutes)))
	_cruise(delta, carried)
	remote.look(delta)
	_drive_s += delta
	if not on_foot.out and not carried:
		driver.drive(sim, sim.rig_readings()["speed"], delta, remote)
	blows.hold()   # what a bent frame has broken stays broken
	if dry:
		sim.set_ignition(false)   # and an empty tank stays empty
	Prof.mark("physics: driver and winch")
	if carried:
		jolts.forget()
	if carried and load_care != null:
		load_care.forget()
	if fuel != null and not carried:
		fuel.burn(sim.rig_readings(), delta)
	if not carried:
		sim.step(delta)
		jolts.feel(sim.rig_bodies(), _seat, _seat_faces, delta)
		if not on_foot.out and _drive_s > JOLTS_FROM and damage.throws(jolts.belt):
			throw_out()
		var lying: float = absf(wrapf(sim.rig_bodies()[2], -PI, PI))
		_upturned = _upturned + delta if not on_foot.out and lying > UPTURNED_PAST and absf(sim.rig_readings()["speed"]) < DOOR_SPEED else 0.0
		if _upturned >= UPTURNED_FOR and damage.thrown:
			_upturned = 0.0
			throw_out(true)
		_haul_out_if_swamped(delta)
		if load_care != null and load_care.feel(sim.rig_bodies(), delta) and load_care.condition <= _load_told_at - LOAD_TOLD_EVERY:
			_load_told_at = load_care.condition
			_tell("The load took that hard: %d%% whole" % roundi(load_care.condition * 100.0))
	Prof.mark("physics: rig and soil")
	var marked := blows.take()
	if Input.is_action_just_pressed("go"):
		blows.remind()   # a driver who asks a dead engine to go is told again why it will not
		if dry:
			dash.flash(_dry_words, 6.0)
	if not blows.news.is_empty():
		dash.flash(blows.tell())
	if marked > 0 and _redraw_in < 0.0:
		_redraw_in = REDRAW_AFTER
	_spec_stale = _spec_stale or marked > 0
	front.diggings.settle()
	Prof.mark("physics: breaks and diggings")
	_leave_trailer_if_far()
	if ground is RouteGround:   # the fords' water is worked out as the drive comes near it, one ford a frame at most
		(ground as RouteGround).lay_water_near(position_x(), RouteGround.WATER_AHEAD, RouteGround.WATER_BEHIND, 1)
	stream.update(_focus().x, position_x())
	_water_tended += delta
	if _water_tended >= WATER_TENDED_EVERY:   # water lies over ground dug below it, beside where it stood
		_water_tended = 0.0
		var spread := stream.tend_water(position_x(), WATER_TENDED_WITHIN, _ground_now)
		if absf(_focus().x - position_x()) > WATER_TENDED_WITHIN:   # the driver digs somewhere else
			spread = stream.tend_water(_focus().x, WATER_TENDED_WITHIN, _ground_now) or spread
		if spread:
			water_view.pools_changed()
			_water_own_at = INF
	Prof.mark("physics: new ground ahead")


# The height of the ground at x as it is now: where wheels have rutted it, and where the driver has dug in
# front of it. NAN where none is laid.
func _ground_now(x: float) -> float:
	var high := sim.ground_height(x)
	return high if is_nan(high) else minf(high, front.top(x))


# The game is driving for a helper (Cruise): it is told how the rig stands, and what it asks for is done.
func _cruise(delta: float, carried: bool) -> void:
	var cruise := remote.cruise
	if not cruise.on:
		return
	if on_foot.out:
		cruise.end("player")
		return
	var bodies := sim.rig_bodies()
	var x := bodies[0]
	var span := Vector2(INF, -INF)
	for wheel in range(6, bodies.size(), 10):
		span = Vector2(minf(span.x, bodies[wheel]), maxf(span.y, bodies[wheel]))
	# the obstacle ahead, from the front wheels, and under the rig until the last wheel is off it
	var obstacles: Array[Vector2] = []   # each: metres to it, and how tall or deep it stands
	var wheels := span if span.x <= span.y else Vector2(x, x)
	for one in ground.obstacles_between(wheels.x, wheels.y + Cruise.LOOKS_AHEAD):
		if one["to"] > wheels.x:
			obstacles.append(Vector2(maxf(one["from"] - wheels.y, 0.0), float(one["kind"]["tall"]) * float(one["size"]) * Obstacles.shared().severe))
	var readings := sim.rig_readings()
	var slip := 0.0
	for station: Dictionary in readings["stations"]:
		if station["load"] > 50.0:
			slip = maxf(slip, absf(station["slip_speed"]))
	var now := { "x": x, "speed": readings["speed"], "slip": slip, "span": span, "carried": carried, "dry": dry, "broken": not RigHarm.jobs(rig).is_empty(),
			"obstacles": obstacles, "where": ground.progress(x) }
	var river := barges.river_by(x)
	if river >= 0 and span.x <= span.y:
		var deck := barges.deck_from(river)
		now["deck"] = Vector2(deck, deck + RiverCrossing.deck_long)
	cruise.step(delta, now)
	for ask: Array in cruise.asks:
		match ask[0]:
			"fuel":
				if dry:
					fuel_wanted.emit()
			"mend":
				for line in mend_all():
					cruise.note(line)
			"report":
				report_wanted.emit(ask[1])
			"carry":
				place_rig_at(minf(ask[1], ground.far_x() - 5.0) if ground.far_x() < INF else ask[1])
	cruise.asks.clear()


## Mend all that the rig's own spares and tools can mend, the day paying each job's minutes: a helper's driver
## is not walked round the rig. Gives what was done and what could not be, in words.
func mend_all() -> PackedStringArray:
	var out := PackedStringArray()
	var mended := false
	var dead := not RigHarm.engine_runs(rig)
	for n in 16:
		var jobs := RigHarm.jobs(rig)
		var did := false
		for job in jobs:
			if blows.mend(job) == "":
				clock.spend(job["minutes"])
				out.append("Done: %s (%d minutes)" % [job["words"], roundi(job["minutes"])])
				did = true
				break
		mended = mended or did
		if not did:
			for job in jobs:
				out.append("Cannot %s: %s" % [job["words"], job["cannot"] if job["cannot"] != "" else "it cannot be done"])
			break
	if mended:
		_spec_stale = true
		_redraw_in = REDRAW_AFTER   # the rig is drawn again and saved
		if dead and RigHarm.engine_runs(rig) and not dry and not on_foot.out:
			sim.set_ignition(true)   # an engine lashed back down is started again, as getting back in the seat starts it
			if _has_engine:
				engine_audio.crank()
	if out.is_empty():
		out.append("Nothing on the rig needs mending.")
	return out


# A rig that has gone wholly under a river (driven off a bank where no barge lay, or over a barge's end) is
# hauled out and set down on the nearer bank.
func _haul_out_if_swamped(delta: float) -> void:
	if ground.rivers.is_empty():
		return
	var x := position_x()
	var river := barges.river_by(x)
	var under := ground.rivers[river].wet(x)
	if under:
		for station: Dictionary in sim.rig_readings()["stations"]:
			under = under and station["submerged"] >= 0.99
	_swamped = _swamped + delta if under else 0.0
	if _swamped >= SWAMPED_FOR:
		_swamped = 0.0
		place_rig_at(x)
		dash.flash("Swamped.  Hauled out onto the bank")


# Where the player is: the person when they are out on foot, otherwise the rig.
func _focus() -> Vector2:
	if on_foot.out:
		return Vector2(on_foot.walker.x, on_foot.walker.y)
	var bodies := sim.rig_bodies()
	return Vector2(bodies[0], bodies[1])


var _season_in := -1.0         # seconds until the season follows the date set on the drive (-1: it does)


func _process(delta: float) -> void:
	if ground == null:
		return
	Prof.start()
	if _season_in >= 0.0:
		_season_in -= delta
		if _season_in < 0.0:
			change_season(clock.day)
	if _redraw_in >= 0.0:
		_redraw_in -= delta
		if _redraw_in < 0.0:
			rig_view.setup(rig, space)
			lamps.setup(rig, space)   # a lamp may have moved with the frame
			winching.setup(rig, sim, space, ground, front, soils)   # and the winch, or its rope may have parted
			rig_view.seat_driver(not on_foot.out)
			_seat = rig.seat()
			_seat_faces = rig.seat_faces()
			_seat_body = rig.seat_body()
			dash.set_faults(RigHarm.words(rig))
			rig_marked.emit()
	var bodies := sim.rig_bodies()
	var readings := sim.rig_readings()
	var focus := _focus()
	space.follow(focus.x, focus.y)
	rig_view.show_pods(readings.get("stations", []))
	rig_view.show_bodies(bodies)
	rig_view.show_track(sim.track_loop(), readings.get("track", {}).get("recoil", 0.0))
	rig_view.pose_driver(jolts.lean, jolts.nod, jolts.bob)
	for k in mini(trailer_views.size(), sim.trailer_count()):
		var towed_bodies := sim.trailer_bodies(k)
		trailer_views[k].show_bodies(towed_bodies)
		trailer_views[k].stow_jockey(sim.hitched(k))
		if sim.hitched(k):   # a towbar on its nose points at the ball it is coupled to
			var front := bodies if k == 0 else sim.trailer_bodies(k - 1)
			trailer_views[k].aim_towbars(Vector2(front[0], front[1]) + (train[k]["hitch"]["at"] as Vector2).rotated(front[2]), towed_bodies)
		else:
			trailer_views[k].rest_towbars()
	var rope := winching.show_line(readings)
	Prof.mark("rig drawn")
	dash.set_winch(rope)
	var lag := 0.0   # towing, the view sits back between the rig and its trailer
	if towed != null and not on_foot.out and sim.hitched():
		var last := 0
		while last + 1 < sim.trailer_count() and sim.towing(last + 1):
			last += 1
		lag = 0.4 * (bodies[0] - sim.trailer_bodies(last)[0]) / sqrt(last + 1.0)
	_lag = lerpf(_lag, lag, 1.0 - exp(-2.0 * delta))
	camera.track(focus.x - _lag, focus.y, on_foot.walker.speed if on_foot.out else readings["speed"], delta)
	if on_foot.out:
		_said_left -= delta
		var lines := PackedStringArray()
		if _said_left > 0.0:
			lines.append(_said)
		elif winching.dragging:
			lines.append(rope)
		else:
			var job := job_in_reach()
			if not job.is_empty():
				var words: String = job["words"]
				lines.append("Cannot %s: %s" % [words, job["cannot"]] if job["cannot"] != "" else "R: %s (%d minutes)" % [words, roundi(job["minutes"])])
		if rope != "" and not winching.dragging:
			lines.append(rope)
		if _beside_the_seat():
			lines.append("E: get in")
		prompt.text = "\n".join(lines)
	backdrop.ground_moved_near(position_x())
	backdrop.look_from(camera.centre_x(), camera.centre_y(), camera.view_metres())
	leaf_fall.light = _day_tint.color
	leaf_fall.show_about(camera.centre_x(), get_viewport().get_visible_rect().size.y / camera.view_metres(), delta)
	Prof.mark("land behind: the rest")
	clock.pass_time(delta)
	_show_weather(delta)
	_show_the_day(ground.on_map(focus.x))
	lamps.show_from(bodies, driver.lamps_on, _day_tint.color, camera.centre_x())   # as left when the driver got out
	Prof.mark("day and lamps")
	_show_barge(focus.x, delta)
	water_view.show_about(camera.centre_x())
	roost.add_throws(sim.take_throws())
	var under := PackedStringArray()
	var wading: Array[Vector3] = []
	for n in readings["stations"].size():
		var station: Dictionary = readings["stations"][n]
		under.append(_patch_words(station))
		if station["submerged"] > 0.0:
			var pool := ground.pool_at(bodies[n * 10 + 6])
			if not pool.is_empty():
				roost.add_spray(bodies[n * 10 + 6], pool["level"], station["submerged"], readings["speed"], station["slip_speed"], delta)
				# the wheel pushes the water before it, the more of it the deeper it is in
				var bed: float = sim.ground_height(bodies[n * 10 + 6])
				wading.append(Vector3(bodies[n * 10 + 6], readings["speed"] * minf(station["submerged"] * 2.5, 1.0), 1.0 if is_nan(bed) else pool["level"] - bed))
	water_view.waded(wading, delta)
	dash.show_readings(readings, driver, under, delta, remote.chip())
	remote.tell(delta, func() -> Dictionary: return _state_for_a_helper(readings, bodies, under))
	if not under.is_empty() and readings["stations"][0]["load"] > 50.0:
		tuning.rig_is_on(readings["stations"][0]["soil"])
	telemetry.show_readings(readings, bodies, _station_names, ground.place_name(bodies[0]), delta)
	top_map.follow(focus.x, focus.y, delta)
	if _on_a_map and mini_map_panel.visible:
		if mini_map.editing != null:
			mini_map.editing.rig_km = (ground as RouteGround).km_at(bodies[0])
		mini_map.follow(ground.on_map(focus.x))
	if _has_engine:
		engine_audio.update(readings["engine_speed"] * 60.0 / TAU, driver.throttle, delta)
	_progress_in -= delta
	if _progress_in <= 0.0:
		_progress_in = PROGRESS_EVERY
		var obstacle := obstacle_words()
		progress.text = "%s    %s%s    %s" % [ground.progress(bodies[0]), obstacle + "    " if obstacle != "" else "", clock.words(), weather.words()]
		var about_load: String = load_line.call() if load_line.is_valid() else ""
		if about_load != "":
			progress.text += "    " + about_load
		var about_trailer := trailer_words()
		if about_trailer != "":
			progress.text += "    " + about_trailer
	Prof.mark("dash, maps, sound and words")
	if not _arrived and bodies[0] >= ground.end_x:
		_arrived = true
		dash.flash("You have arrived.  Drive on if you like, or M for the map")


# The barge of the river nearest x, if that is near enough to be seen, and the wash at its bow when it is under way.
func _show_barge(x: float, delta: float) -> void:
	var at := barges.river_by(x)
	if at < 0 or x < ground.rivers[at].near - BARGE_SEEN_FROM or x > ground.rivers[at].far + BARGE_SEEN_FROM:
		barge_view.show_barge(false)
		return
	var deck := barges.deck_from(at)
	barge_view.show_barge(true, deck, ground.rivers[at].deck, barges.ramps(at))
	if barges.speed != 0.0:
		roost.add_spray(deck + (RiverCrossing.deck_long + 0.3 if barges.speed > 0.0 else -0.3), ground.rivers[at].level, 0.5, barges.speed * 0.5, 0.0, delta)


# What a wheel is on, for the dash: the soil's name, with a word before it where the patch under the wheel is
# far enough from the soil's usual self to feel. Soft or hard for a soil; slick or grippy for rock and ice,
# which only grip.
func _patch_words(station: Dictionary) -> String:
	var soil: int = station["soil"]
	var word := ""
	if soils.is_rock(soil):
		var grip: float = station["patch_grip"] - 1.0
		if absf(grip) >= 0.5 * PATCH_WORTH_SAYING:
			word = "Slick" if grip < 0.0 else "Grippy"
	else:
		var firm: float = station["patch_firm"] - 1.0
		if absf(firm) >= PATCH_WORTH_SAYING:
			word = "Soft" if firm < 0.0 else "Hard"
	return soils.names[soil] if word == "" else "%s %s" % [word, soils.names[soil].to_lower()]


# Light the land, the sky and everything on the drive for the time of day at a place on the map
# ([longitude, latitude, east, north], the last two the way the drive runs; empty for ground on no map).
func _show_the_day(place: PackedFloat64Array) -> void:
	var latitude := place[1] if place.size() >= 4 else DayClock.NO_PLACE
	var daylight := clock.daylight(latitude)
	var haze_light := clock.haze_light(latitude)
	# under cloud the light is dimmer and greyer, the more so in rain and snow (Weather)
	var dim := 1.0 - 0.26 * weather.cloud - 0.1 * maxf(weather.rain, weather.snow)
	daylight = _greyed(daylight, weather.cloud * 0.5) * dim
	haze_light = _greyed(haze_light, weather.cloud * 0.5) * dim
	daylight.a = 1.0
	haze_light.a = 1.0
	_day_tint.color = daylight
	RenderingServer.global_shader_parameter_set("daylight", Vector3(daylight.r, daylight.g, daylight.b))
	RenderingServer.global_shader_parameter_set("haze_light", Vector3(haze_light.r, haze_light.g, haze_light.b))
	var look: ShaderMaterial = sky.material
	var screen := sky.get_viewport_rect().size
	var height := clock.sun_height(latitude)
	var sky_foot := backdrop.haze * haze_light
	var sky_top := clock.zenith(latitude)
	look.set_shader_parameter("horizon", sky_foot)
	look.set_shader_parameter("zenith", sky_top)
	# water in the land behind mirrors the sky
	RenderingServer.global_shader_parameter_set("sky_foot", Vector3(sky_foot.r, sky_foot.g, sky_foot.b))
	RenderingServer.global_shader_parameter_set("sky_top", Vector3(sky_top.r, sky_top.g, sky_top.b))
	if absf(position_x() - _water_own_at) > WATER_OWN_EVERY:   # and shows the colour of the water the rig wades
		_water_own_at = position_x()
		_water_own_goal = water_view.own_about(_water_own_at)
		if _water_own_shown.a <= 0.0:   # the first look: shown at once
			_water_own_shown = _water_own_goal
			RenderingServer.global_shader_parameter_set("water_own", Vector3(_water_own_shown.r, _water_own_shown.g, _water_own_shown.b))
	# it eases from one water's colour to the next, not at once: looked up again as the rig neared a river,
	# the river behind changed colour in a blink (Jim's 9:24 AM report)
	if _water_own_shown != _water_own_goal:
		_water_own_shown = _water_own_shown.lerp(_water_own_goal, 1.0 - exp(-get_process_delta_time() / WATER_OWN_EASE))
		RenderingServer.global_shader_parameter_set("water_own", Vector3(_water_own_shown.r, _water_own_shown.g, _water_own_shown.b))
	var aspect := screen.x / screen.y
	look.set_shader_parameter("aspect", aspect)
	look.set_shader_parameter("sun_at", _on_the_sky(clock.on_screen_at(latitude), aspect))
	look.set_shader_parameter("moon_at", _on_the_sky(clock.on_screen_at(latitude, true), aspect))   # a full moon, opposite the sun
	look.set_shader_parameter("sun_colour", Color(1.0, 0.5, 0.22).lerp(Color(1.0, 0.96, 0.86), smoothstep(0.0, 14.0, height)))
	look.set_shader_parameter("glow", 1.0 - smoothstep(4.0, 20.0, absf(height)))
	look.set_shader_parameter("night", clock.night(latitude))
	water_view.lit_by(clock.sun(latitude), clock.on_screen_at(latitude).x, clock.night(latitude))


func _greyed(colour: Color, by: float) -> Color:
	var grey := colour.r * 0.3 + colour.g * 0.6 + colour.b * 0.1
	return colour.lerp(Color(grey, grey * 1.01, grey * 1.04), by)


# Where the sun or the moon shows on the screen (DayClock.on_screen_at), in screen heights right of the
# middle and above the horizon. It comes from the clock, the date and the latitude and nothing else: a bend
# in the route does not move it. Far off the screen while it is down.
func _on_the_sky(at: Vector2, aspect: float) -> Vector2:
	return Vector2(at.x * aspect, at.y) if at.y > -DayClock.SKY_UNDER else Vector2(-99.0, -99.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F1:
			numbers_box.turn(not numbers_box.visible)
		KEY_H:
			help_box.turn(not help_box.visible)   # put away, the keys stay away: on the next drive too
			if help_box.visible:
				help_box.fold_to(false)
		KEY_T:
			show_tuning(not tuning.visible)
		KEY_F3:
			if not obstacle_box.visible:
				var here := obstacle_here()
				if not here.is_empty():
					obstacle_panel.show_lying(here)   # it opens on the obstacle the rig is at
			obstacle_box.turn(not obstacle_box.visible)
		KEY_N:
			if _on_a_map:
				mini_map_panel.turn(not mini_map_panel.visible)
		KEY_B:
			top_map_panel.turn(not top_map_panel.visible)
		KEY_M:
			map_requested.emit()
		KEY_G:
			if dry:
				fuel_wanted.emit()
		KEY_C:
			hitch_or_unhitch()


## C: let the last trailer still pulled off its hitch where it stands (the rig must be stopped), or hitch one
## again whose coupling a ball has been backed up to (the rig's, or a trailer's still pulled). True if it was
## done; the driver is told either way.
func hitch_or_unhitch() -> bool:
	if towed == null or not sim.has_trailer():
		return false
	for i in sim.trailer_count():   # one let off, within reach of the ball in front of it
		if not sim.hitched(i) and (i == 0 or sim.towing(i - 1)) and sim.rehitch(HITCH_REACH, i):
			_tell("Hitched" if sim.trailer_count() == 1 else "%s hitched" % _name_of(i))
			return true
	var last := -1   # the last one pulled along
	while last + 1 < sim.trailer_count() and sim.towing(last + 1):
		last += 1
	if last >= 0:
		if absf(sim.rig_readings()["speed"]) > DOOR_SPEED:
			_tell("Stop to let the trailer off the hitch")
			return false
		sim.unhitch(last)
		var one: RigModel = train[last]["rig"]
		_tell("%s is off the hitch, on its %s. Back the ball up to its coupling and press C to hitch it again" % ["The trailer" if sim.trailer_count() == 1 else one.name,
				"jockey wheel" if RigHitch.carries(one, "jockey") else "nose"])
		return true
	var gap := sim.coupling_gap(0)
	_tell("The ball is %s from the trailer's coupling: back up to it" % ("%.1f m" % gap if gap < 20.0 else "%d m" % roundi(gap)))
	return false


func _name_of(i: int) -> String:
	return (train[i]["rig"] as RigModel).name if i < train.size() else "The trailer"


## The trailers, for the line at the top: "Towing Box trailer, 66 kg on the ball", "Towing 3: ...", or where
## one was left.
func trailer_words() -> String:
	if towed == null:
		return ""
	if not sim.has_trailer():
		return "%s left in the yard" % towed.name if train.size() == 1 else "the trailers left in the yard"
	var pulled := 0
	while pulled < sim.trailer_count() and sim.towing(pulled):
		pulled += 1
	var read := sim.trailer_readings(0)
	var worst := 0.0   # the most strained hitch of those pulled
	for i in pulled:
		var one := sim.trailer_readings(i)
		worst = maxf(worst, one["strain"] / one["strength"] if one["strength"] > 0.0 else 0.0)
	var strained := ", a hitch at %d%% of what it bears" % roundi(worst * 100.0) if worst > 0.5 else ""
	if pulled == sim.trailer_count():
		if pulled == 1:
			return "Towing %s, %d kg on the ball%s" % [towed.name, roundi(read["down"] / 9.81), strained]
		return "Towing %d in a row, %d kg on the ball%s" % [pulled, roundi(read["down"] / 9.81), strained]
	var left := pulled   # the first not pulled along
	var about := sim.trailer_readings(left)
	var called := _name_of(left)
	var towing := "" if pulled == 0 else "Towing %d; " % pulled
	if about["gap"] < 5.0:   # backing up to it: how far the ball has to go
		return "%s%s %s: the ball is %.1f m from its coupling%s" % [towing, called, "torn off" if about["torn"] else "off the hitch", about["gap"], ", C to hitch it" if about["gap"] <= HITCH_REACH else ""]
	var x_at: float = sim.trailer_bodies(left)[0]
	return "%s%s %s, %d m %s" % [towing, called, "torn off" if about["torn"] else "off the hitch", roundi(absf(x_at - position_x())), "back" if x_at < position_x() else "ahead"]


# Trailers let off the hitch and left far behind are gone from the drive: the ground under them is no longer
# laid. They wait in the yard, and come on the next drive. Those behind one taken go with it.
func _leave_trailer_if_far() -> void:
	if towed == null or not sim.has_trailer():
		return
	for i in sim.trailer_count():
		if sim.towing(i) or absf(sim.trailer_bodies(i)[0] - position_x()) <= TRAILER_LEFT_FAR:
			continue
		sim.drop_trailers_from(i)
		for k in range(i, trailer_views.size()):
			trailer_views[k].visible = false
		_tell("The trailer left behind has been taken back to the yard: it comes with you next time" if i == 0 and train.size() == 1 else "The trailers left behind have been taken back to the yard: they come with you next time")
		return


## The drive as a report tells it (Report): where the rig is, what it stands on, the day and the view.
func report_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	var bodies := sim.rig_bodies()
	var readings := sim.rig_readings()
	var x := position_x()
	var place := ground.place_of(x)
	if place.has("lon"):
		lines.append("Place: %s    longitude %.5f, latitude %.5f" % [MapData.gps(place["lon"], place["lat"], 2), place["lon"], place["lat"]])
	lines.append("Along: %.1f game m from the start    the rig's body is %.2f m up" % [x, bodies[1]])
	lines.append("The line at the top: %s" % progress.text)
	lines.append("Ground here: %s%s" % [ground.place_name(x), "" if ground.floor_about(x) == "" else "    the country's floor: %s" % ground.floor_about(x)])
	if ground is RouteGround and place.has("lon"):
		var map: MapData = (ground as RouteGround).beside().map()
		if map.seasons != null:
			var now := map.seasons.at(place["lon"], place["lat"])
			var dressed: Vector2 = (ground as RouteGround).season_at(x)
			lines.append("Season here on %s: %s; wet %.2f, snow %.2f, frozen %.2f, drought to flood %.2f    on the ground: snow over %.2f of it, mud %.2f" % [
					DayClock.date_words(map.seasons.day), now["name"] if now["name"] != "" else "no climate region", now["wet"], now["snow"], now["frozen"], now["flood"], dressed.x, dressed.y])
	var pools := ground.pools_between(x - 300.0, x + 300.0)
	for pool in pools:
		lines.append("Water within 300 m: from %.1f to %.1f game m, standing at %.2f m" % [pool["from"], pool["to"], pool["level"]])
	for one in ground.obstacles_between(x - 300.0, x + 300.0):
		lines.append("Obstacle of the player's within 300 m: %s, from %.1f to %.1f game m, %.2f times the size drawn%s" % [one["kind"]["name"], one["from"], one["to"],
				one["size"], ", put down by hand" if one["placed"] else ""])
	for river in ground.rivers:
		if river.to > x - 2000.0 and river.from < x + 2000.0:
			lines.append("River with a barge within 2 km: banks at %.1f and %.1f game m, water at %.2f m" % [river.from, river.to, river.level])
	var latitude: float = place.get("lat", DayClock.NO_PLACE)
	var sun_up := clock.sun_hours(latitude)
	lines.append("Time of day: %s (hour %.2f, a day lasts %s minutes)    date %s (day %d of the year), sun up %.2f to %.2f h, %.1f degrees high    lamps %s" % [clock.words(), clock.hour,
			clock.day_minutes, clock.date(), clock.day, sun_up.x, sun_up.y, clock.sun_height(latitude),
			"on" if driver.lamps_on else "off" if driver.has_lamps else "none on the rig"])
	lines.append("View: %.1f m of world top to bottom, centred %.1f m along and %.1f m up    %s" % [camera.view_metres(), camera.centre_x(), camera.centre_y(),
			"the driver is out on foot" if on_foot.out else "the driver is in the seat"])
	if towed != null:
		lines.append("Trailer: %s    %s" % [trailer_words(), str(sim.trailer_readings()) if sim.has_trailer() else "not on this drive"])
		for i in range(1, train.size()):
			lines.append("Trailer %d in the row: %s    %s" % [i + 1, _name_of(i), str(sim.trailer_readings(i)) if i < sim.trailer_count() else "not on this drive"])
	lines.append("Rig: %.0f kg    speed %.1f km/h    pitch %+.1f degrees    engine %.0f rpm" % [readings["mass"], readings["speed"] * 3.6, rad_to_deg(bodies[2]), readings["engine_speed"] * 60.0 / TAU])
	var stations: Array = readings["stations"]
	for n in stations.size():
		var station: Dictionary = stations[n]
		lines.append("  %s wheel: on %s, rut %.1f cm, load %.0f N, slip %+.2f m/s%s" % [_station_names[n] if n < _station_names.size() else str(n),
				soils.names[station["soil"]] if station["soil"] >= 0 and station["soil"] < soils.names.size() else "nothing", station["sinkage"] * 100.0,
				station["load"], station["slip_speed"], ", under water" if station["submerged"] > 0.0 else ""])
	for fault in RigHarm.words(rig):
		lines.append("  Broken: %s" % fault)
	if fuel != null:
		if fuel_book != null:
			lines.append("Tank: %.1f of %.0f litres    cans %.0f litres%s" % [fuel_book.in_tank, fuel_book.tank_holds, fuel_book.in_cans, "    DRY" if dry else ""])
		lines.append("Fuel: burns %s    %.2f litres burned and %.0f game m driven since last counted" % [fuel.kind, fuel.litres, fuel.metres])
	if load_care != null:
		var load := Loading.carried(rig)
		lines.append("Load: %.0f kg riding at %.2f, %.2f on the rig    %d%% whole    feels %.1f g now, %.1f g at the worst    %s" % [load["kg"], load["at"].x, load["at"].y,
				roundi(load_care.condition * 100.0), load_care.felt, load_care.worst, load_line.call() if load_line.is_valid() else ""])
		lines.append("  its worst knock: at %.0f game m, the load going %.0f km/h, the rig pitched %+.0f degrees    harmed for %.1f s of this drive" % [load_care.worst_at,
				load_care.worst_pace * 3.6, rad_to_deg(load_care.worst_pitch), load_care.hurt_for])
	var up := PackedStringArray()
	for panel: Array in [[tuning, "tuning"], [telemetry, "numbers"], [help, "keys"], [mini_map_panel, "mini map"], [top_map_panel, "top map"], [obstacle_box, "obstacles"]]:
		if panel[0].visible:
			up.append(panel[1])
	lines.append("Panels up: %s" % (", ".join(up) if not up.is_empty() else "none"))
	return lines


func _exit_tree() -> void:
	if soils != null and soils.changed.is_connected(_soils_changed):
		soils.changed.disconnect(_soils_changed)


func _soils_changed() -> void:
	_give_soils()


# The soils to the physics, their rubber grip as wet as the weather has made the ground.
func _give_soils() -> void:
	_wet_told = weather.wet
	soils.wet = weather.wet
	if ground is RouteGround:
		(ground as RouteGround).rain_wet = weather.wet
	sim.set_soils(soils.physics_rows())


# The weather a drive sets off in, from the season where it starts (clear where there are no seasons, as in
# the checks, so they come out the same whatever the weather).
func _start_weather() -> void:
	if weather_view.get_parent() == null:
		var layer := CanvasLayer.new()
		layer.name = "Weather"
		layer.layer = 1
		add_child(layer)
		move_child(layer, $Hud.get_index())   # under the dash and panels
		$Hud.layer = 2
		weather_view.set_anchors_preset(Control.PRESET_FULL_RECT)
		weather_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var look := ShaderMaterial.new()
		look.shader = load("res://shaders/weather.gdshader")
		weather_view.material = look
		layer.add_child(weather_view)
	if Seasons.left_out:
		weather.chosen = Weather.CLEAR
	_weather_here = _season_here()
	weather.start(_weather_here)
	_give_soils()


func _season_here() -> Dictionary:
	var land := ground.beside() if ground != null else null
	var map: MapData = land.map() if land != null else null
	if map == null or map.seasons == null:
		return {}
	var place := ground.on_map(position_x())
	return map.seasons.at(place[0], place[1]) if place.size() >= 2 else {}


## The Weather slider: hold one kind of weather (Weather.CLEAR..FOG), or let it go by the place (Weather.AS_PLACE).
## at_once: shown at once, not eased in (for pictures and checks).
func set_weather(to: int, at_once := false) -> void:
	weather.choose(to, _weather_here)
	if at_once:
		weather.start(_weather_here)
		_give_soils()


# The weather moves on, and the drive shows it: the light, the sky, the fog, the rain and snow, the wind in
# the plants; and the grip of wet ground.
func _show_weather(delta: float) -> void:
	_weather_look_in -= delta
	if _weather_look_in <= 0.0:
		_weather_look_in = WEATHER_LOOK_S
		_weather_here = _season_here()
	weather.step(delta, _weather_here)
	if absf(weather.wet - _wet_told) >= WET_STEP or (weather.wet == 0.0 and _wet_told > 0.0):
		_give_soils()
	var fog_colour := _fog_colour()
	var per_m := 0.0 if weather.fog < 0.01 else 3.0 / weather.seen_m()
	RenderingServer.global_shader_parameter_set("fog", Vector4(fog_colour.r, fog_colour.g, fog_colour.b, per_m))
	RenderingServer.global_shader_parameter_set("gust", clampf(weather.wind / 0.25, 0.3, 4.0))
	leaf_fall.gust = clampf(weather.wind / 0.25, 0.3, 4.0)
	var look: ShaderMaterial = weather_view.material
	look.set_shader_parameter("rain", weather.rain)
	look.set_shader_parameter("snow", weather.snow)
	look.set_shader_parameter("fog", weather.fog)
	look.set_shader_parameter("wind", weather.wind)
	look.set_shader_parameter("fog_colour", fog_colour)
	look.set_shader_parameter("light", _day_tint.color)
	var screen := weather_view.get_viewport_rect().size
	look.set_shader_parameter("screen", screen)
	look.set_shader_parameter("scroll", Vector2(camera.centre_x() * screen.y / camera.view_metres(), 0.0))
	var sky_look: ShaderMaterial = sky.material
	sky_look.set_shader_parameter("cloud", weather.cloud)
	sky_look.set_shader_parameter("wind", weather.wind)
	sky_look.set_shader_parameter("fog", smoothstep(0.3, 0.9, weather.fog))
	sky_look.set_shader_parameter("fog_colour", fog_colour)


# The colour of the fog and the falling weather's murk: the grey of the sky's foot, lit as the day is.
func _fog_colour() -> Color:
	var lit := _day_tint.color
	var grey := Color(0.78, 0.8, 0.82) * Color(lit.r, lit.g, lit.b)
	return Color(grey.r, grey.g, grey.b, 1.0)


# What a helper program at the wheel is told of the drive (RemoteDrive.HELP lists it).
func _state_for_a_helper(readings: Dictionary, bodies: PackedFloat64Array, under: PackedStringArray) -> Dictionary:
	var wheels := []
	var stations: Array = readings["stations"]
	for n in stations.size():
		var station: Dictionary = stations[n]
		wheels.append({ "on": under[n] if n < under.size() and station["load"] > 50.0 else "in the air", "sunk_cm": snappedf(station["sinkage"] * 100.0, 0.1), "slipping": absf(station["slip_speed"]) > Dash.SLIP_LAMP })
	var build: Variant = JsonFile.read(Report.BUILD) if FileAccess.file_exists(Report.BUILD) else null
	var out := also_told.duplicate()
	out.merge({
		"t": snappedf(_drive_s, 0.01), "at_m": snappedf(bodies[0], 0.01), "km": snappedf((ground as RouteGround).km_at(bodies[0]), 0.0001) if ground is RouteGround else 0.0,
		"height_m": snappedf(bodies[1], 0.01), "pitch_deg": snappedf(rad_to_deg(bodies[2]), 0.1),
		"speed_kmh": snappedf(readings["speed"] * 3.6, 0.1), "rpm": roundi(readings["engine_speed"] * 60.0 / TAU), "gear": readings["gear"],
		"selector": ["drive", "first", "second"][[RigSim.SELECT_DRIVE, RigSim.SELECT_FIRST, RigSim.SELECT_SECOND].find(driver.forward_selector)] if driver.forward_selector in [RigSim.SELECT_DRIVE, RigSim.SELECT_FIRST, RigSim.SELECT_SECOND] else "",
		"reversing": driver.reversing, "range": "crawl" if driver.crawl_range else "low" if driver.low_range else "high", "four_wheel": driver.four_wheel_drive,
		"handbrake": driver.handbrake, "lamps": driver.lamps_on, "throttle": snappedf(driver.throttle, 0.01), "brake": snappedf(driver.brake, 0.01),
		"wheels": wheels, "top_line": progress.text, "obstacle": obstacle_words(), "broken": Array(RigHarm.words(rig)),
		"fuel_l": snappedf(fuel_book.in_tank, 0.1) if fuel_book != null else -1.0, "tank_l": fuel_book.tank_holds if fuel_book != null else -1.0, "dry": dry,
		"on_foot": on_foot.out, "on_barge": barges.holding(), "build": build.get("commit", "") if build is Dictionary else "",
		"cruise": remote.cruise.told(), "day": clock.words(), "weather": weather.words(), "towing": towing_told(),
		"pedals_read": { "go": snappedf(remote.go, 0.01), "back": snappedf(remote.back, 0.01), "brake": snappedf(remote.brake, 0.01), "live": remote.live, "lost": remote.lost,
				"quiet_s": snappedf(minf(remote._quiet, 999.0), 0.1), "hold_for": remote.hold_for,
				"engage_refused": remote._refused != null and remote._engage == remote._refused },
	})
	return out


## The rigs towed, in their row, for a helper: each one's name, whether its own hitch is coupled ("hitched")
## and whether it is pulled along ("towing": every hitch in front of it coupled too), how far its coupling is
## from its ball (m, beyond a towbar's length), kg its coupling bears down on the ball (- lifts it), the
## pull along the hitch (N), the hitch's strain as a share of what tears it off, torn off, and on a towbar.
func towing_told() -> Array:
	var out := []
	for i in train.size():
		var one := { "name": (train[i]["rig"] as RigModel).name, "on_drive": i < sim.trailer_count(),
				"towbar": not RigHitch.towbar(train[i]["rig"]).is_empty() }
		if i < sim.trailer_count():
			var read := sim.trailer_readings(i)
			one.merge({ "hitched": sim.hitched(i), "towing": sim.towing(i), "gap_m": snappedf(read["gap"], 0.001),
					"ball_kg": roundi(read["down"] / 9.81), "pull_n": roundi(read["pull"]),
					"strain": snappedf(read["strain"] / read["strength"], 0.001) if read["strength"] > 0.0 else 0.0, "torn": read["torn"],
					"at_m": snappedf(sim.trailer_bodies(i)[0], 0.01), "pitch_deg": snappedf(rad_to_deg(sim.trailer_bodies(i)[2]), 0.1) })
		out.append(one)
	return out


## The obstacle the rig is at, as the ground tells of it (GroundSource.obstacles_between): the one under the
## rig, else the nearest one coming within OBSTACLE_AHEAD; empty where there is none.
func obstacle_here() -> Dictionary:
	var x := position_x()
	var here := {}
	var nearest := INF
	for one in ground.obstacles_between(x - OBSTACLE_UNDER, x + OBSTACLE_AHEAD):
		var off := maxf(maxf(one["from"] - x, x - one["to"]), 0.0)
		if off < nearest:
			nearest = off
			here = one
	return here


## Its name for the line at the top: "On: Gully", or "Ahead: Gully, 12 m"; nothing where there is none.
func obstacle_words() -> String:
	var here := obstacle_here()
	if here.is_empty():
		return ""
	var off: float = here["from"] - position_x()
	return "On: %s" % here["kind"]["name"] if off <= OBSTACLE_UNDER else "Ahead: %s, %d m" % [here["kind"]["name"], roundi(off)]


## Show or put away the panels a drive is tuned from: the surfaces', the damage settings and the day's.
func show_tuning(on: bool) -> void:
	tuning.visible = on
	damage_panel.visible = on
	day_panel.visible = on
	for box: FloatingPanel in [tuning_box, damage_box, day_box]:
		if box.visible != on:
			box.turn(on)
		if on:
			box.fold_to(false, false)


# Every panel of the drive in a widget of its own, so each moves, sizes, folds and fades; and the top bar.
func _wrap_panels() -> void:
	tuning_box = _wrap(tuning, "drive_tuning", "Surface tuning", Vector2(TuningPanel.WIDTH + 70.0, 0.0), Vector2(0.0, 0.0))
	damage_box = _wrap(damage_panel, "drive_damage", "Damage", Vector2(520.0, 0.0), Vector2(1.0, 0.0))
	day_box = _wrap(day_panel, "drive_day", "Land and day", Vector2(520.0, 0.0), Vector2(0.6, 0.0))   # (beside the damage panel: under it, with the date and weather sliders in it, it ran into the mini map)
	numbers_box = _wrap(telemetry, "drive_numbers", "Numbers (F1)", Vector2(560.0, 0.0), Vector2(0.32, 0.0))
	help_box = _wrap($Hud/Help, KEYS_PANEL, "Keys (H)", Vector2(560.0, 0.0), Vector2(0.0, 1.0))
	help_box.fold_to(true, false)   # just its bar, until the player opens it
	dash_box = _wrap(dash, "drive_dash", "Dash", dash.size, Vector2(0.5, 1.0), { "bar_always": false, "scrolls": false, "can_close": false, "smallest": dash.size })
	$Hud.add_child(bar)
	bar.set_title("On the road")
	progress.get_parent().remove_child(progress)
	progress.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress.label_settings = null
	progress.add_theme_font_override("font", UiTheme.FONT_STRONG)
	progress.add_theme_font_size_override("font_size", 19)
	progress.clip_text = true
	bar.middle.add_child(progress)
	bar.right.add_child(PanelKit.button("Map (M)", func() -> void: map_requested.emit()))
	bar.right.move_child(bar.right.get_child(0), bar.right.get_child_count() - 1)   # Panels last


func _wrap(held: Control, box_id: String, words: String, starts: Vector2, at: Vector2, more := {}) -> FloatingPanel:
	var box := FloatingPanel.new()
	box.id = box_id
	box.title = words
	box.starts_size = starts
	box.starts_at = at
	box.smallest = Vector2(minf(starts.x, 300.0), 90.0)
	for key: String in more:
		box.set(key, more[key])
	if held.get_parent() != null:
		held.get_parent().remove_child(held)
	held.mouse_filter = Control.MOUSE_FILTER_PASS
	held.position = Vector2.ZERO
	held.set_anchors_preset(Control.PRESET_TOP_LEFT)
	box.add_child(held)
	$Hud.add_child(box)
	return box


## The top bar's menu and the player's widgets, once the drive has begun.
func bar_setup(menu: GameMenu, widgets: CustomWidgets) -> void:
	_settings = menu.settings
	camera.rise = float(_settings.get_value("camera_height"))
	# Jim, F2 on 2026-12-09: "I want to try a tuning slider for camera height"
	day_panel.add_slider({ "label": "Camera height", "hint": "how far above the rig the view is centred", "min": GameSettings.CAMERA_LOWEST,
			"max": GameSettings.CAMERA_HIGHEST, "step": 0.1, "unit": " m", "value": camera.rise, "book": ChaseCamera.RISE },
			func(to: float) -> void: camera.rise = to, func() -> void: _settings.set_value("camera_height", camera.rise))
	bar.setup("drive", "On the road", menu, widgets, _panels, ui_elements, $Hud)


## The pieces of the drive a widget of the player's can hold.
func ui_elements() -> Array[Dictionary]:
	var shown := func(key: String) -> Variant: return dash._shown.get(key)
	return [
		UiElements.element("speed", "Speed", "Dash", func() -> Control: return UiElements.readout("km/h", func() -> String: return str(shown.call("kmh")), true)),
		UiElements.element("revs", "Engine revs", "Dash", func() -> Control: return UiElements.readout("Revs", func() -> String: return "%d rpm" % int(shown.call("rpm")) if shown.call("rpm") != null else "-")),
		UiElements.element("gear", "Gear", "Dash", func() -> Control: return UiElements.readout("Gear", func() -> String: return str(shown.call("gear")))),
		UiElements.element("range", "Range (high, low, crawl)", "Dash", func() -> Control: return UiElements.readout("Range", func() -> String:
			return "crawl" if shown.call("crawl") else "low" if shown.call("low") else "high")),
		UiElements.element("ground", "Ground under the wheels", "Dash", func() -> Control: return UiElements.readout("Under the wheels", func() -> String:
			var lines := PackedStringArray()
			for row: Array in (shown.call("ground") if shown.call("ground") != null else []):
				lines.append("%s %d cm" % [row[0], row[1]])
			return ", ".join(lines))),
		UiElements.element("where", "Where you are and the time", "The drive", func() -> Control: return UiElements.readout("", func() -> String: return progress.text)),
		UiElements.element("time", "Time of day", "The drive", func() -> Control: return UiElements.readout("Time", func() -> String: return clock.words())),
		UiElements.element("date", "Date", "The drive", func() -> Control: return UiElements.readout("Date", func() -> String: return clock.date())),
		UiElements.element("four", "Four wheel drive", "Switches", func() -> Control: return UiElements.toggle("Four wheel drive (F)",
				func() -> bool: return driver.four_wheel_drive, func(on: bool) -> void: driver.four_wheel_drive = on)),
		UiElements.element("lamps", "Lamps", "Switches", func() -> Control: return UiElements.toggle("Lamps (K)",
				func() -> bool: return driver.lamps_on, func(on: bool) -> void: driver.lamps_on = on and driver.has_lamps)),
		UiElements.element("tuning", "Surface tuning panels", "Panels", func() -> Control: return UiElements.action("Tuning (T)", func() -> void: show_tuning(not tuning.visible))),
		UiElements.element("obstacles", "Obstacles panel", "Panels", func() -> Control: return UiElements.action("Obstacles (F3)", func() -> void: obstacle_box.turn(not obstacle_box.visible))),
		UiElements.element("mini_map", "Mini map", "Panels", func() -> Control: return UiElements.action("Mini map (N)", func() -> void:
			if _on_a_map:
				mini_map_panel.turn(not mini_map_panel.visible))),
		UiElements.element("top_map", "Top map", "Panels", func() -> Control: return UiElements.action("Top map (B)", func() -> void: top_map_panel.turn(not top_map_panel.visible))),
		UiElements.element("to_map", "Back to the map", "The drive", func() -> Control: return UiElements.action("Back to the map (M)", func() -> void: map_requested.emit())),
		UiElements.element("camera_height", "Camera height slider", "The drive", func() -> Control: return UiElements.slider("Camera height", GameSettings.CAMERA_LOWEST, GameSettings.CAMERA_HIGHEST, 0.1,
				func() -> float: return camera.rise, func(to: float) -> void:
					camera.rise = to
					_settings.set_value("camera_height", to), func(to: float) -> String: return "%.1f m" % to)),
		UiElements.element("day_slider", "Time of day slider", "The drive", func() -> Control: return UiElements.slider("Time of day", 0.0, 23.75, 0.25,
				func() -> float: return clock.hour, func(to: float) -> void: clock.hour = to, func(to: float) -> String: return "%d:%02d" % [int(to), int(fmod(to, 1.0) * 60.0)])),
		UiElements.element("date_slider", "Date slider", "The drive", func() -> Control: return UiElements.slider("Date", 0.0, DayClock.YEAR_DAYS - 1.0, 1.0,
				func() -> float: return clock.day, _set_date, func(to: float) -> String: return DayClock.date_words(int(to)))),
	]


## The date is set on the drive (a Date slider): the sun goes by it at once, and once the slider has rested
## a moment the season does too (change_season). Jim's F2 of 2026-12-11 9:05 PM: "changing the date doesn't
## seem to change the season".
func _set_date(to: float) -> void:
	clock.day = int(to)
	_season_in = SEASON_SETTLES_S


## The season on the drive becomes that of `to_day` (a day of the year): snow, mud, leaves and the ground's
## soils are worked out again for it and the ground laid again under the rig, which is set down where it was.
## Ruts and diggings go with the old ground. Nothing changes on a drive with no seasons.
func change_season(to_day: int) -> void:
	var on := ground as RouteGround
	if on == null or barges.holding():
		return
	var map := on.beside().map()
	if map.seasons == null or map.seasons.day == to_day:
		return
	map.seasons = Seasons.for_map(map, to_day)
	backdrop.hold_for_change()
	on.set_seasons(map.seasons)
	var here := on.on_map(position_x())
	on._rules.season_water = map.seasons.at(here[0], here[1])["flood"]   # the rivers rise and fall with it (as the season)
	backdrop.land_changed(-INF)
	relay_ground()
	_tell("The season is that of %s now" % DayClock.date_words(to_day))


## Lay the ground again from its source, whose shape has been retuned, and set the rig down where it was.
func relay_ground() -> void:
	stream.relay()
	water_view.forget()
	ground_view.relay()
	backdrop.relay()
	place_rig_at(position_x())


## Stand the rig upright on the ground at x, stopped. Used for "get me unstuck" and by tests.
func place_rig_at(x: float) -> void:
	x = ground.set_down_at(x)   # not in a river
	stream.load_all_around(x)
	if _spec_stale:
		_spec_stale = false
		_spec = RigPhysics.spec(rig)
	sim.place_rig(_spec, x)
	if load_care != null:
		load_care.forget()   # being stood somewhere is no knock to the load
	barges.wait_by(x)   # each river's barge is on the rig's side of it
	sim.take_hits()
	jolts.forget()   # being stood somewhere is no jolt to the driver
	driver.reversing = false
	camera.snap()
	if on_foot.out:
		on_foot.step_out(seat_place().x, driver_size())   # the person goes where the rig goes
