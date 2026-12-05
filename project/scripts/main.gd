extends Node
## RustRig vertical slice. Physics and terrain live in the C++ sim core (IronSim); this script handles
## input, the rig economy, salvage, the mining drone, rendering and UI. World units are metres with y up;
## the world root is scaled by PPM with a flipped y so everything below it works in metres.

const PPM := 34.0
const CHUNK_W := 8.0  # metres per terrain chunk (32 cells x 0.25 m)
const PG := 0.5

const BODY_HIT_MIN := 4.5   # m/s approach speed before a body part takes damage
const BODY_HIT_K := 1.6
const WHEEL_HIT_MIN := 6.5
const WHEEL_HIT_K := 0.7
const HIT_COOLDOWN := 0.45
const WINCH_RANGE := 16.0
# drone (prototype tuning)
const DRONE_SPEED := 7.0
const DRONE_RANGE := 40.0
const DRONE_CAP := 20
const ALLY_DRONE_COST := {"iron_plate": 18, "copper_wire": 10}
const ALLY_TURRET_COST := {"iron_plate": 20, "copper_wire": 8}
const DRONE_REACH := 3.4
const REPAIR_RATE := 9.0      # HP per second
const DMG_GUN := 0.075        # drone gun module dps -> damage per shot scale (as Parts.DMG_SCALE)
const REPAIR_HP_PER_IRON := 2.0   # HP restored per scrap plate

var sim: IronSim
var econ := Economy.new()
var research := Research.new()
var production := Production.new()
var logic := Logic.new()
var logic_open := false
var logic_sel := 0
## the ground camp: catalog parts placed on the terrain, {"t", "x", "y" (world cells, bottom-left), "rot", "hp_left", "sid"}
var camp := {"parts": [], "origin": Vector2.INF}
## the build window's filter: one category (a chip), or every part at once (build_all, the default). Setting a
## category from code (picking a part, tests) shows just that category
var build_cat := 0:
	set(v):
		build_cat = v
		build_all = false
var build_all := true
var build_query := ""           # the build window's search box (name or category)
var build_ready := false        # the build window lists only what can be built right now (in stock, or machine and materials there)
var frame := FrameRig.empty()   # the tube frame (no-snap tube builder, FrameRig / FrameBuilder): points and the tubes between them
var frame_builder_on := false   # build mode: the tube builder is open (its own panel; the parts panel hides)
var frame_builder: FrameBuilder
var welds: Array = []           # free-placed welded panels: {t, x, y (cells, float, rig-local centre), a (degrees), flip, hp_left}
var weld_angle := 0.0
var weld_flip := false
var dev_no_snap := false        # dev: no snapping at all: any part goes on anywhere, at any angle, as a free (weld) part
var snap_on := false            # build snap is disabled for good: wheels, weapons, lights and panels always go on freely
var weld_layer := 1             # weld parts: 1 = front (over the rig's parts), 0 = back (behind them)
var painted_group := ""         # Painted tab sub-group ("" = all of them)
var build_target := "rig"     # rig | ground
var prod_open := false
var prod_sel := 0
var research_open := false
## fight and loot: no ore in the ground for now (the terrain still deforms and digs); scrap and parts come from
## fights and wrecks, scrap is reclaimed into raw materials, and found parts are reverse-engineered to make more
const MINING := false
var sim_src: Array = []       # sim part index -> index into parts (tracks expand into several road wheels)
var sim_wheel_t := {}         # sim part index -> part id, for free-placed (weld) wheels: they have no grid part
var sim_wheel_w := {}         # sim part index -> that wheel's weld dict (its draw order)
var part_body: Array = []     # parts index -> rig body (multi-body rigs with joints)
var wrecks: Wrecks
var derelicts: Derelicts
var combat: Combat
var player_hp := 100.0
var ref_pos := Vector2.ZERO
var craft_open := false
var tool := 1               # on foot: 1 pickaxe, 2 rifle
var tool_tier := 2.0       # catalog: hand tools dig hardness <= 2
var tool_power := 6.0
var tool_name := "Pickaxe"
var rifle_cool := 0.0
var drone_tier := 3.0
var drone_power := 8.0
var cmd_on := false
var cmd_drag = null         # screen-space drag start
const SAVE_PATH := "user://rustrig_save.dat"
const TEST_SAVE_PATH := "user://rustrig_test_save.dat"   # automated runs save here, never over the player's game
const AUTOSAVE_S := 180.0
const SITE_REACH := 25.0        # m: on foot you can have the rig brought to you (and move the build site) this far
const BUILD_LIFT := 1.0          # m the rig floats above the ground in build mode
var save_path := SAVE_PATH
var testing := false             # an automated run (autotest, playtest, soak, or a -s test script)
var _autosave_t := 0.0
## the save on disk couldn't be read at startup: autosaves and save-on-quit must not write a fresh world over it
## (a save the player asks for themself still goes through)
var _save_blocked := false
var _build_cam_off = null   # build mode: where the camera looks, from the rig's frame (set on entering build mode)
var _build_lift := 0.0   # px the camera drops in build mode, so the rig sits above the docked part panel
const SAVE_VERSION := 3  # 2: catalog parts, camp, research · 3: water, bridges, goals, sections, warlords (2 still loads)
const SAVE_MIN_VERSION := 2
const TERRAIN_GEN := 10   # 10: lakes before 3.5 km are wadeable fords · 9: old-world lands (highway, town, ruined city) · 8: biomes ~5 min apart, firm grassland start · 1: zoned road terrain · 2: seeded natural terrain (1.1.0) · 3: layered noise, overhangs, mud/sand/snow · 4: gentler first km · 5: frozen lakes · 6: tar pits · 7: creeks
const SAVE_REQUIRED := ["seed", "parts", "pos", "angle", "cargo", "pack", "fuel", "stock", "tool", "drone", "wrecks", "wreck_next_x",
	"gates", "gate_next_x", "outposts", "bands", "band_next_x", "allies", "terrain", "player_hp", "research", "camp"]
const SEED := 1337
static var fresh_start := false  # Delete save and start over: the next scene starts a new world, never loading a save
static var skip_title := false   # New game reloads the scene straight into play, past the title screen
static var dev_seed := -1        # dev panel: the world seed to build after a scene reload
static var dev_carry := {}       # dev panel: rig, research and cargo carried into that world
static var ng_carry := {}        # New Game+: research, the rig's design and the level, carried into a fresh world
var ng_level := 0                # New Game+ level (0: first run); enemies are tougher by half per level
var world_seed := SEED
var mud_clip := 1.0               # dev: how far the physics tyre sinks into soft ground below the drawn one (sim.set_mud_clip)
var dev_tire_sink := 0.0          # dev: metres the tyres settle into the ground (physics radius smaller, drawing unchanged)
var dev_free_build := false      # dev panel: build anything anywhere, free
var dev_panel: DevPanel
var drive_tuner: DriveTuner
var shield := {"hp": 0.0, "max": 0.0, "regen": 0.0, "radius": 0.0, "flash": 0.0}
var emp_cool := 0.0
var anchored := false
var paused := false
var help_open := false
var zoom := 1.0
var build_zoom_mul := 1.0   # build mode: + / - zoom in and out from the framing that fits the rig
var _build_light := 0.0     # 0..1: eases up in build mode, lighting the scene so the rig is easy to see
const BUILD_ZOOM_MAX := 2.6
const ARM_REACH := 2.4
const SHAFT_MAX := 30.0
var gates: Array = []
var gate_next_x := 420.0
var gpr_t := 0.0
var world_root: Node2D
var terrain_root: Node2D
const WaterView = preload("res://scripts/water_view.gd")
const RoadLog = preload("res://scripts/road_log.gd")
const Landmarks = preload("res://scripts/landmarks.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Events = preload("res://scripts/events.gd")
const Keys = preload("res://scripts/keys.gd")
var keys = Keys.new()
var events
var sfx
var road_log = RoadLog.new()
var career = null   # the career bot (--career=MINUTES), see scripts/career.gd
var water_back: Node2D
var water_front: Node2D
var _was_afloat := false
var ballast := 0.0             # 0 blown .. 1 flooded: ballast tanks (alloy and better floats) dive and surface the rig
var _sink_warned := false
var vehicle_view: VehicleView
var camera: Camera2D
var hud: Hud
var sky: SkyView
var chunk_nodes := {}  # chunk index -> [MeshInstance2D fill, MeshInstance2D lines]

var parts: Array = []
var mode := "drive"     # drive | build | foot | drone
var build_sel := -1   # the part in hand from the build window (-1: an empty hand)
var build_rot := 0
var carry_cab := -1   # build mode: index of the crew cab being moved (-1: none)
var build_panel: BuildPanel
var preset_picker: PresetPicker
var trade: Trade
var story: Story
var frontier: Frontier
var city: MobileCity
var props: Props
var cam_dy := 0.0          # the view's recent vertical drop in screen px (+ down): for parallax
var _cam_ref := NAN
var roadside: Roadside
var falls: Falls
var hitch: Hitch
var inventory: InventoryPanel
var items_win: ItemBrowser
var machine_win: MachinePanel
var part_popup: PartPopup
var menu_wins: Array = []       # the drawn Workshop, Research and Logic windows
var foreground: Foreground
var wildlife: Wildlife
var trade_panel: TradePanel
var _trade_hint := -1.0   # x of the trader we last hinted about
var mobile_base := {}     # MobileBase.check(parts), refreshed every second
var _mb_t := 0.0
var esc_menu: EscMenu
var toolbar: Toolbar
var settings := GameSettings.new()
var ground_dressing: GroundDressing
# ---- night and lamps: the world dims from dusk into night and back (an 8 minute cycle, or fixed by the Time of day
# setting); rig lamps come on by themselves at nightfall, and I switches them by hand
const NIGHT_CYCLE_S := 480.0
var canvas_mod: CanvasModulate
var rig_lights: RigLights
var day_t := 0.0
var darkness := 0.0
var lights_lit := false
var _lights_user = null        # null: follow nightfall; true/false: the player's choice
var winch_sel := 0
var rotor_on := false
var piston_out := [false, false, false, false]
var dump_open := false
var salvage_t := 0.0
var autotest := false
var frame_count := 0
var test_log := {}
var sim_time := 0.0

# drone
var drone := {"state": "docked", "batt": 100.0, "hold": {}, "prev": "drive", "beam": null, "rbeam": null, "repair_acc": 0.0}

func _ready() -> void:
	UserDirMove.run()   # the first start after the rename from IRONROAD: bring the old saves and settings across
	# Godot's font remembers only the last 64 strings it laid out; the HUD, dash and panels draw a few hundred each frame,
	# so every one of them was laid out again (HarfBuzz shaping, a font search for symbols like ▲ and ←) every frame
	ThemeDB.fallback_font.set_cache_capacity(2048, 256)
	autotest = "--autotest" in OS.get_cmdline_user_args()
	var ua := OS.get_cmdline_user_args()
	testing = autotest or "--playtest" in ua or "--bench" in ua or Array(ua).any(func(a): return String(a).begins_with("--career")) or Array(ua).any(func(a): return String(a).begins_with("--soak")) or get_tree().get_script() != null
	PanelGrip.testing = testing   # tests start every panel in its default place and save no layout
	if testing:
		save_path = TEST_SAVE_PATH
		# parallel test runs each save to their own file (run_tests.sh passes --test-save=<suite>)
		for a in ua:
			if String(a).begins_with("--test-save="):
				save_path = "user://rustrig_test_%s.dat" % String(a).substr(12)
	if "--smoke" in ua:
		# release smoke test: a real start (title screen and all) on its own save file
		save_path = "user://rustrig_smoke_save.dat"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		add_child.call_deferred(preload("res://scripts/smoke.gd").new())
	else:
		get_tree().set_auto_accept_quit(false)        # save on the way out (see _notification)
	if not ng_carry.is_empty():
		_ng_restore.call_deferred()
	elif not dev_carry.is_empty():
		_dev_restore.call_deferred()                   # arriving in a dev-panel world: bring the rig along
	elif not testing and FileAccess.file_exists(save_path) and not fresh_start:
		_startup_load.call_deferred()
	elif not testing:
		_welcome.call_deferred()
	if (not testing or "--title" in ua) and not skip_title and dev_carry.is_empty():
		call_deferred("_open_title")
	skip_title = false
	fresh_start = false
	WorldArt.warm()          # painted camps, posts, caravans and beasts: loaded now, not on first sight (a hitch)
	_soak_init()
	if Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--career")):
		career = preload("res://scripts/career.gd").new()
		add_child(career)
	if "--bench" in OS.get_cmdline_user_args():
		add_child(preload("res://scripts/bench.gd").new())
	sim = IronSim.new()
	add_child(sim)
	sfx = Sfx.new()
	add_child(sfx)
	keys.load_file()
	world_seed = dev_seed if dev_seed >= 0 else SEED
	for a in ua:
		if a.begins_with("--seed="):
			world_seed = int(a.substr(7))   # automated runs on other worlds
	if not ng_carry.is_empty():
		world_seed = int(ng_carry.seed)
		ng_level = int(ng_carry.ng)
	sim.init_world(world_seed)
	Wrecks.world_seed = world_seed
	sim_accum = 0.0
	sim.set_ore_table(Catalog.earth_ore_table() if MINING else [])

	sky = SkyView.new()
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	sky_layer.add_child(sky)
	add_child(sky_layer)

	world_root = Node2D.new()
	world_root.scale = Vector2(PPM, -PPM)
	add_child(world_root)
	water_back = WaterView.new()
	water_back.main = self
	world_root.add_child(water_back)
	terrain_root = Node2D.new()
	world_root.add_child(terrain_root)
	var marks = Landmarks.new()
	marks.main = self
	world_root.add_child(marks)
	course = preload("res://scripts/test_course.gd").new()
	course.main = self
	world_root.add_child(course)
	events = Events.new()
	events.main = self
	ground_dressing = GroundDressing.new()
	ground_dressing.main = self
	world_root.add_child(ground_dressing)
	canvas_mod = CanvasModulate.new()
	add_child(canvas_mod)
	wrecks = Wrecks.new()
	wrecks.sim = sim
	world_root.add_child(wrecks)
	derelicts = Derelicts.new()   # abandoned rigs: drawn as rigs, taken over with E (derelicts.gd)
	derelicts.main = self
	world_root.add_child(derelicts)
	combat = Combat.new()
	combat._raider_art()     # the painted raider sprites, loaded up front for the same reason
	combat.main = self
	combat.sim = sim
	world_root.add_child(combat)
	vehicle_view = VehicleView.new()
	vehicle_view.material = grade_material()
	wrecks.material = grade_material()
	combat.material = grade_material()
	city = MobileCity.new()
	city.main = self
	world_root.add_child(city)     # the mobile cities: behind the rig and the raiders
	world_root.move_child(city, combat.get_index())
	world_root.add_child(vehicle_view)
	var dl_tool := DrivelineTool.new(); dl_tool.main = self; vehicle_view.add_child(dl_tool)
	frame_builder = FrameBuilder.new(); frame_builder.main = self; vehicle_view.add_child(frame_builder)   # the tube builder   # build mode: the driveline bar
	props = Props.new()
	props.main = self
	world_root.add_child(props)    # ground scatter (generated art): behind the rig
	world_root.move_child(props, vehicle_view.get_index())
	hitch = Hitch.new()
	hitch.main = self
	world_root.add_child(hitch)      # hitchhikers by the road
	world_root.move_child(hitch, vehicle_view.get_index())
	falls = Falls.new()
	falls.main = self
	world_root.add_child(falls)      # waterfalls and lava falls on real ledges: behind the rig
	world_root.move_child(falls, vehicle_view.get_index())
	roadside = Roadside.new()
	roadside.main = self
	world_root.add_child(roadside)   # roadside camps: the far side of the road, behind the rig
	world_root.move_child(roadside, vehicle_view.get_index())
	world_root.add_child(roadside.front)   # and the near side, over the rig
	soft_pile = SoftPile.new()
	soft_pile.sim = sim
	world_root.add_child(soft_pile)
	soft_pile.set_ppm(PPM)
	soft_pile.visible = false   # no drawn cover over the tyres: vehicle_view clips the tyre at the ground line instead
	water_front = WaterView.new()
	water_front.main = self
	water_front.front = true
	world_root.add_child(water_front)
	world_root.add_child(events)   # vents, boulders and the dust veil over the rig
	trade = Trade.new()
	trade.main = self
	world_root.add_child(trade)    # trading posts and parked caravans
	story = Story.new()
	story.main = self
	world_root.add_child(story)    # the named landmarks between 10 and 20 km
	frontier = Frontier.new()
	frontier.main = self
	frontier.z_index = 50
	world_root.add_child(frontier) # the land behind the frontier: dark, and dangerous
	wildlife = Wildlife.new()
	wildlife.main = self
	world_root.add_child(wildlife) # animals

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	add_child(camera)
	camera.make_current()

	hud = Hud.new()
	# the foreground silhouettes: in front of the world, under the HUD
	var fg_layer := CanvasLayer.new()
	fg_layer.layer = 1
	foreground = Foreground.new()
	foreground.main = self
	fg_layer.add_child(foreground)
	add_child(fg_layer)
	world_root.add_child(foreground.tufts)   # its grass along the ground line, in front of the rig
	world_root.add_child(foreground.trees_front)   # roadside trees on the near verge, over the rig
	world_root.add_child(foreground.trees_back)    # and on the far verge, behind it
	world_root.move_child(foreground.trees_back, props.get_index())
	var hud_layer := CanvasLayer.new()
	hud_layer.add_child(hud)
	for nm in ["status", "cargo", "map"]:
		hud_layer.add_child(HudHandle.new(hud, nm))   # grab plates: the HUD's panels move and scale too
	build_panel = BuildPanel.new()
	build_panel.main = self
	hud_layer.add_child(build_panel)
	preset_picker = PresetPicker.new()
	preset_picker.main = self
	hud_layer.add_child(preset_picker)
	trade_panel = TradePanel.new()
	trade_panel.main = self
	hud_layer.add_child(trade_panel)
	inventory = InventoryPanel.new()
	inventory.main = self
	hud_layer.add_child(inventory)   # the cargo grid (Cargo grid in the inventory)
	items_win = ItemBrowser.new()
	items_win.main = self
	hud_layer.add_child(items_win)   # everything you own (J)
	machine_win = MachinePanel.new()
	machine_win.main = self
	hud_layer.add_child(machine_win)   # the Machines window (K)
	part_popup = PartPopup.new()
	part_popup.main = self
	hud_layer.add_child(part_popup)   # NEW PART DISCOVERED / Found pop-ups
	for w in [WorkshopPanel.new(), ResearchPanel.new(), LogicPanel.new()]:   # C, U, O
		w.main = self
		hud_layer.add_child(w)
		menu_wins.append(w)
	dev_panel = DevPanel.new()
	dev_panel.main = self
	hud_layer.add_child(dev_panel)
	drive_tuner = DriveTuner.new()
	drive_tuner.main = self
	hud_layer.add_child(drive_tuner)   # dev: driving feel, sliders and typed values (F11)
	toolbar = Toolbar.new()
	toolbar.main = self
	hud_layer.add_child(toolbar)
	gear_panel = GearPanel.new()
	gear_panel.main = self
	hud_layer.add_child(gear_panel)   # the gearbox on the dash: gear, revs, shift and range buttons
	weapon_panel = WeaponPanel.new()
	weapon_panel.main = self
	hud_layer.add_child(weapon_panel)   # fuel, and each gun's ammo and whether it's armed
	dash_gauges = DashGauges.new()
	dash_gauges.main = self
	hud_layer.add_child(dash_gauges)   # the dash, left: rev counter and speed, fuel / hull / power dials, tilt
	dash_controls = DashControls.new()
	dash_controls.main = self
	hud_layer.add_child(dash_controls)   # the dash, right: shifter, AUTO / PARK, 2H-4H-4L, shocks, height, springs
	susp_widget = preload("res://scripts/suspension_widget.gd").new()
	susp_widget.main = self
	hud_layer.add_child(susp_widget)
	road_map = RoadMap.new()
	road_map.main = self
	hud_layer.add_child(road_map)   # the road log (Tab): everything you have seen, the fuel range, pins and charts
	fork_card = ForkCard.new()
	fork_card.main = self
	hud_layer.add_child(fork_card)   # coming up to a fork: which way
	esc_menu = EscMenu.new()
	esc_menu.main = self
	hud_layer.add_child(esc_menu)   # last, so it draws over everything
	for n in [part_popup, road_map, fork_card, esc_menu]:
		n.set_meta("stay_on_top", true)   # a panel brought to the front (PanelGrip) stays under these
	add_child(hud_layer)
	settings.load_file()
	settings.apply(self)

	production.main = self
	logic.main = self
	road_log.main = self
	parts = Parts.starter() if testing else Parts.new_game_rig()
	for p in parts:
		p["hp_left"] = Parts.def(p.t).hp
	ensure_steering()   # the new rig's steering wheel, welded on in front of its seat
	if econ.stock.is_empty() and not testing:
		econ.stock.append({"t": "wheel_salvage_r50", "stars": 1})   # the spare tyre: fit it (B) when a wheel is lost
		for t in ["mg_light", "pp_winch", "crate_s_scrap"]:   # the old starter's kit, to fit to the random starter car
			econ.stock.append({"t": t, "stars": 1})
	econ.update_stats(working_parts())
	research.note_items(econ.cargo)
	sim.build_vehicle(_sim_parts(), Vector2(0, sim.surface_height(0) + spawn_clearance()), 0.0)

func _process(delta: float) -> void:
	var _t_main := Time.get_ticks_usec()
	keys.poll(delta, get_viewport())   # gamepad: triggers as buttons, right stick moves the cursor
	_defence_tick(delta)
	if not testing and mode == "drive":
		_autosave_t += delta
		if _autosave_t >= AUTOSAVE_S:
			save_game(true)
	if is_frozen():
		delta = 0.0   # the controls sheet, the map and build mode pause the game while they are up
	frame_count += 1
	sim_time += delta
	_cull_t += delta
	if _cull_t >= 5.0:
		_cull_t = 0.0
		cull_behind()
	if hiding and mode != "foot":
		hiding = false
		vehicle_view.player_hidden = false
	var throttle := 0.0
	var tilt := 0.0
	var brake := false
	var thrust := false
	if cmd_on:
		brake = true
	elif mode == "drive":
		throttle = clampf(_key(KEY_D) - _key(KEY_A) + keys.stick().x, -1.0, 1.0)
		tilt = clampf(_key(KEY_W) - _key(KEY_S) + keys.stick().y, -1.0, 1.0)
		brake = keys.held(KEY_SPACE)
		# no steering wheel or levers on the rig: it can't be driven (it is still a rig: build one on, B)
		if (throttle != 0.0 or tilt != 0.0) and not has_steering():
			throttle = 0.0
			tilt = 0.0
			brake = true
			if frame_count % 150 == 0:
				hud.toast("No steering: weld a steering wheel (or levers for tracks) onto the rig to drive it (B, Steering tab)", 4.0)
		thrust = keys.held(KEY_SHIFT)
	elif mode == "foot" and not cmd_on and hiding:
		# crouched behind cover: still and out of sight; moving (A/D, Space) breaks cover
		sim.set_player_input(0, false, false)
		hide_t += delta
		if _key(KEY_D) - _key(KEY_A) + keys.stick().x != 0.0 or keys.held(KEY_SPACE):
			toggle_hide()
		elif hide_t > 4.0 and int(hide_t * 10.0) % 60 == 0 and not combat.raiders.any(func(r): return absf(r.pos.x - ref_pos.x) < 90.0):
			hud.toast("The raiders have gone. Come out from cover (X) and see what's left", 4.0)
	elif mode == "foot" and not cmd_on:
		var space := keys.held(KEY_SPACE)
		# no jetpack (it may come back as an upgrade): Space jumps; W against the rig climbs it (see the climb below)
		sim.set_player_input(clampf(_key(KEY_D) - _key(KEY_A) + keys.stick().x, -1.0, 1.0), space, false)
	elif mode == "drone":
		brake = true
		if drone.prev == "foot":
			sim.set_player_input(0, false, false)
	if autotest:
		throttle = _autotest_controls()
	# logic network: sensors -> logic parts -> controls and actuator channels
	var _t_logic := Time.get_ticks_usec()
	logic.tick(sim.vehicle_state(), delta)
	prof_add("logic", Time.get_ticks_usec() - _t_logic)
	if logic.drives("throttle"):
		throttle = clampf(logic.out("throttle"), -1.0, 1.0)
	if logic.drives("brake"):
		brake = logic.out("brake") > 0.5
	if logic.drives("thrust"):
		thrust = logic.out("thrust") > 0.5
	for k in 4:
		if logic.drives("ch%d" % (k + 1)):
			sim.set_piston(k + 1, logic.out("ch%d" % (k + 1)) > 0.5)
	_ballast_tick(delta)
	_welder_tick(delta)
	if not autotest:
		road_log.tick(delta)
	road_map.tick(delta)
	var flap: float = clampf(logic.out("flap"), -1.0, 1.0) if logic.drives("flap") else (tilt if mode == "drive" else 0.0)
	var gyro_on: bool = logic.out("gyro") > 0.5 if logic.drives("gyro") else true
	sim.set_flight(flap, gyro_on, 0.0)
	if "--playtest" in OS.get_cmdline_user_args():
		_playtest_step()
	if soak_minutes > 0.0:
		throttle = _soak_step(delta)
	if career != null and not paused:
		throttle = -1.0 if career.back_off() else career.step(delta)
	if throttle != 0.0 and not rig_can_drive():
		throttle = 0.0
		if frame_count % 120 == 0:
			if tube_rig() and _has_engine() and not tube_drive_ok():
				hud.toast("No drive: run the driveline from the engine to every wheel (B, Tube builder, Driveline)")
			else:
				hud.toast("No drive: the engine needs diesel (salvage wrecks, or distil coal, coke or wood at a workbench: K)" if _has_engine() else "No engine fitted")
	# the parking brake (PARK on the gearbox, or its key): holds the rig wherever it is, driven or left standing
	if bool(drivetrain.get("park", false)):
		brake = true
		if throttle != 0.0 and mode == "drive":
			throttle = 0.0
			if frame_count % 150 == 0:
				hud.toast("Parking brake is on: click PARK on the gearbox (or press %s) to let it off" % keys.key_name(KEY_PERIOD), 3.0)
	sim.set_controls(throttle, brake, tilt)
	_bog_hint(delta, throttle)
	if sfx != null and mode == "drive":
		sfx.brakes(brake, vstate().get("vel", Vector2.ZERO).length())
	sim.set_actuators(thrust, (logic.out("rotors") > 0.5) if logic.drives("rotors") else (rotor_on and mode == "drive"))
	var _t_drone := Time.get_ticks_usec()
	_drone_update(delta)
	prof_add("drone", Time.get_ticks_usec() - _t_drone)
	sim.set_cargo_mass(econ.cargo_mass())
	var t_sim0 := Time.get_ticks_usec()
	sim.step(delta)
	_track_sim_accum(delta)
	prof_add("sim.step", Time.get_ticks_usec() - t_sim0)
	_apply_impacts()
	var _t_production := Time.get_ticks_usec()
	for m in production.tick(delta, throttle != 0.0 or thrust):
		hud.toast(m)
	prof_add("production", Time.get_ticks_usec() - _t_production)

	var st: Dictionary = sim.vehicle_state()
	var ps: Dictionary = sim.player_state()
	if _nan_guard(st, ps):
		return
	var ref: Vector2 = ps.pos if mode == "foot" or (mode == "drone" and drone.prev == "foot") else st.com
	var ref_vel: Vector2 = ps.vel if not ps.is_empty() and ref == ps.pos else st.vel
	ref_pos = ref
	var _t_director := Time.get_ticks_usec()
	_update_director(ref, st)
	prof_add("director", Time.get_ticks_usec() - _t_director)
	var t_cb0 := Time.get_ticks_usec()
	if not (autotest and test_log.get("no_combat", false)):
		combat.update(delta, ref, ref_vel, st)
	prof_add("combat", Time.get_ticks_usec() - t_cb0)
	_update_drills(delta, st)
	_update_diggers(delta, st)
	if mode == "foot" and not cmd_on and not ps.is_empty():
		var on_ladder: bool = _ladder_at(ps.pos) or _ladder_at(ps.pos + Vector2(0, -0.38))
		# climbing the rig: hold W with the rig's side (any part) at your shoulder or knee, and you haul yourself up it
		# to the deck and the cab
		if not on_ladder and (keys.held(KEY_W) or keys.stick().y > 0.5 or float(test_log.get("climb", 0.0)) > 0.0):
			for o in [Vector2(0.45, 0.2), Vector2(-0.45, 0.2), Vector2(0.45, -0.3), Vector2(-0.45, -0.3)]:
				if rig_part_at(ps.pos + o) >= 0:
					on_ladder = true
					break
		sim.set_player_climb(on_ladder, test_log.get("climb", 0.0) if autotest else clampf(_key(KEY_W) - _key(KEY_S) + keys.stick().y, -1.0, 1.0))
		vehicle_view.player_climb = on_ladder
	st = sim.vehicle_state()
	if not ps.is_empty():
		player_hp = minf(100.0, player_hp + delta * 2.0)
	if mode == "foot" and not ps.is_empty() and ps.pos.distance_to(st.com) < 3.0 and Economy.ore_count(econ.pack) > 0:
		var n: int = econ.unload_pack()
		if n > 0:
			hud.toast("Unloaded %d ore into the rig" % n)
	_salvage_tick(delta, mode == "foot" and (keys.held(KEY_F) or test_log.get("hold_f", false)))
	_track_safe(st, delta)
	_water_hints(st)
	_stuck_hint(st, delta)
	_sound_tick(st, throttle, delta)
	wrecks.ensure(st.pos.x)
	_pileup_scavengers(st)
	var _t_wrecks := Time.get_ticks_usec()
	wrecks.sync(st.com)
	derelicts.tick(delta, ref_pos)
	prof_add("wrecks", Time.get_ticks_usec() - _t_wrecks)
	wrecks.queue_redraw()

	# draw where things are now, not where the last 120 Hz physics step left them (see _track_sim_accum)
	var vst: Dictionary = _ahead_vehicle(st)
	var vps: Dictionary = _ahead_point(ps)
	var vdr: Dictionary = _ahead_point(sim.drone_state())
	vehicle_view.state = vst
	vehicle_view.tire_sink = dev_tire_sink
	soft_pile.tire_sink = dev_tire_sink
	soft_pile.wheels = vst.get("wheels", [])
	soft_pile.lips = _soft_ground_lips(vst)
	vehicle_view.player = vps
	rifle_flash = maxf(0.0, rifle_flash - delta)
	vehicle_view.rifle_aim = (mouse_world() - (Vector2(vps.pos) + RIFLE_SHOULDER)).angle() if mode == "foot" and tool == 2 and not vps.is_empty() else NAN
	vehicle_view.rifle_flash = rifle_flash > 0.0
	vehicle_view.look_at = mouse_world() if mode == "foot" and not testing else Vector2.INF
	vehicle_view.drone = vdr
	_update_night(delta, vst)
	vehicle_view.drone_beam = drone.beam
	vehicle_view.drone_rbeam = drone.rbeam
	vehicle_view.parts = parts
	vehicle_view.welds = welds
	vehicle_view.camp = camp.parts
	vehicle_view.bridges = bridges
	vehicle_view.sim_src = sim_src
	vehicle_view.sim_wheel_t = sim_wheel_t
	vehicle_view.sim_wheel_w = sim_wheel_w
	vehicle_view.part_body = part_body
	vehicle_view.build_target = build_target
	vehicle_view.thrusting = thrust
	vehicle_view.engine_load = absf(throttle)
	vehicle_view.rotor_on = rotor_on
	vehicle_view.winch_sel = winch_sel
	vehicle_view.drone_docked = drone.state == "docked"
	vehicle_view.build_mode = mode == "build"
	vehicle_view.ghost = _ghost_info(st) if mode == "build" and not build_panel.mouse_over() and not preset_picker.mouse_over() and not toolbar.mouse_over() and not dev_panel.mouse_over() else {}
	var _t_view := Time.get_ticks_usec()
	vehicle_view.queue_redraw()
	prof_add("view", Time.get_ticks_usec() - _t_view)

	var target: Vector2 = vst.get("com", Vector2.ZERO)
	var lead: float = st.get("vel", Vector2.ZERO).x * 8.0 if settings.get_value("cam_lead") else 0.0
	if mode == "foot":
		target = vps.pos
		lead = 0.0
		_foot_guard(delta)
	elif mode == "drone":
		target = vdr.pos
		lead = 0.0
	elif mode == "build" and vst.has("pos"):
		# building: the view holds still on the rig. It follows the rig's frame, not its centre of mass, which moves
		# with every part set down or picked up (the whole rig used to jump on screen at each click)
		if _build_cam_off == null:
			_build_cam_off = target - Vector2(vst.pos)
		target = Vector2(vst.pos) + _build_cam_off
	if mode != "build":
		_build_cam_off = null
	# in build mode the docked part panel covers the bottom of the screen: centre the rig in the view above it
	var want_lift := 0.0
	if mode == "build" and build_panel != null and build_panel.visible:
		# docked or dragged: if the panel sits in the lower part of the screen, centre the rig in the space above it
		var vh: float = get_viewport().get_visible_rect().size.y
		if build_panel.position.y > vh * 0.3:
			want_lift = maxf(0.0, vh * 0.5 - build_panel.position.y * 0.5) / maxf(0.1, camera.zoom.y)
	elif mode == "build" and frame_builder_on and frame_builder != null and frame_builder.panel_top() > 0.0:
		var vh2: float = get_viewport().get_visible_rect().size.y
		want_lift = maxf(0.0, vh2 * 0.5 - frame_builder.panel_top() * 0.5) / maxf(0.1, camera.zoom.y)   # the tube builder's panel
	_build_lift = lerpf(_build_lift, want_lift, minf(1.0, delta * 8.0)) if delta > 0.0 else want_lift
	camera.position = Vector2(target.x * PPM + lead, -(target.y + 1.5) * PPM + _build_lift)
	# vertical parallax for the screen-pinned layers (backdrops, foreground trees): how far the view has dropped
	# (+) or risen (-) from where it has been lately, in screen px; it eases back over a few seconds, so a long
	# climb or descent never carries them off screen
	var vc: float = camera.get_screen_center_position().y
	if is_nan(_cam_ref):
		_cam_ref = vc
	_cam_ref = lerpf(_cam_ref, vc, 1.0 - exp(-delta * 0.35))
	cam_dy = clampf((vc - _cam_ref) * camera.zoom.y, -260.0, 260.0)
	if not cmd_on:
		var want_zoom: float = _build_zoom() if mode == "build" else zoom
		camera.zoom = camera.zoom.lerp(Vector2(want_zoom, want_zoom), 0.15)
	var t_ter0 := Time.get_ticks_usec()
	# generate one chunk of terrain ahead (and behind) per frame, so new chunks never arrive all at once
	var vx: float = st.get("vel", Vector2.ZERO).x
	sim.prewarm(st.get("pos", Vector2.ZERO).x, st.get("pos", Vector2.ZERO).x - 48.0 + minf(vx, 0.0) * 3.0, st.get("pos", Vector2.ZERO).x + 64.0 + maxf(vx, 0.0) * 3.0)
	_update_terrain_view()
	prof_add("terrain_view", Time.get_ticks_usec() - t_ter0)
	rifle_cool -= delta
	var swinging := false
	if mode == "foot" and not cmd_on and world_held(MOUSE_BUTTON_LEFT):
		if tool == 2:
			_fire_rifle()
		else:
			_dig_on_foot(delta)
			swinging = mouse_world().distance_to(sim.player_state().pos) <= 3.6
	_pick_swing(delta, swinging)
	if mode == "foot" and world_held(MOUSE_BUTTON_RIGHT) and econ.pack.dirt > 0:
		_place_dirt_at_cursor()
	sky.cam_x = camera.position.x
	sky.cam_dy = cam_dy
	sky.cam_m = camera.position.x / PPM
	sky.biome = sim.biome_at(sky.cam_m)
	_land_banner(delta)
	terrain_root.modulate = Color.WHITE.lerp(Color(0.74, 0.74, 0.78), events.soak)   # soaked ground looks dark and wet
	_mb_t -= delta
	if _mb_t <= 0.0:
		_mb_t = 1.0
		var mb: Dictionary = MobileBase.check(parts)
		if mb.ok and not mobile_base.get("ok", false) and frame_count > 120:
			hud.toast("Your rig is now a MOBILE BASE: market, workshop, quarters and hangar on the move. Caravans will seek you out.", 8.0)
		mobile_base = mb
	if mode == "drive" and not st.is_empty() and Vector2(st.vel).length() < 1.5 and not trade_panel.visible:
		var trh: Dictionary = trade.trader_at(float(st.pos.x))
		if not trh.is_empty() and trh.kind != "market" and absf(float(trh.x) - _trade_hint) > 1.0:
			_trade_hint = float(trh.x)
			hud.toast(({"post": "Trading post", "city": "Mobile city", "camp": "Roadside camp · %s" % String(trh.get("name", ""))}.get(trh.kind, "Trader caravan")) + ": press N to trade" + (" and hear their news" if trh.kind == "camp" else ""), 5.0)
	sky.overcast = events.rain
	sky.queue_redraw()
	var _t_hud := Time.get_ticks_usec()
	hud.refresh(self, st)
	prof_add("hud", Time.get_ticks_usec() - _t_hud)
	prof_add("main_total", Time.get_ticks_usec() - _t_main)

func _key(k: Key) -> float:
	return 1.0 if keys.held(k) else 0.0

func world_to_screen(w: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * (w * Vector2(PPM, -PPM))

## mouse buttons whose press reached the world (no panel or HUD button took it): held-button digging, firing and
## dirt placing only act while the press that started them was meant for the world
var _world_press := {}

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed:
		_world_press.erase(event.button_index)

## the world holds still: paused (P), the controls sheet or map open, or build mode (the rig on jack stands: raiders,
## traffic and the clock wait while you build)
func is_frozen() -> bool:
	return paused or help_open or (road_map != null and road_map.visible) or (mode == "build" and not testing)

func world_held(button: int) -> bool:
	return _world_press.has(button) and Input.is_mouse_button_pressed(button)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_world_press[event.button_index] = true
	# gamepad buttons stand in for keys; rebound keys arrive as their action's default key
	if event is InputEventJoypadButton:
		var pe = keys.pad_event(event, get_viewport())
		if pe != null:
			_unhandled_input(pe)
		return
	if event is InputEventKey:
		var te = keys.translate(event)
		if te == null:
			return
		event = te
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_N and mode == "drive" and not cmd_on and not trade_panel.visible:
		var st: Dictionary = sim.vehicle_state()
		var tr: Dictionary = trade.trader_at(float(st.get("pos", Vector2.ZERO).x)) if not st.is_empty() else {}
		if tr.is_empty() and not st.is_empty() and Vector2(st.vel).length() < 1.5 and hitch.talk(float(st.pos.x)):
			return   # a hitchhiker by the road
		if tr.is_empty():
			hud.toast("No trader here: trading posts and caravans show on the map strip")
		elif Vector2(st.vel).length() > 1.5:
			hud.toast("Stop beside the trader to trade")
		else:
			trade_panel.open(tr)
		return
	# Esc closes help, then lets an open panel close itself (below); with nothing open it brings up the Esc menu
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if carry_cab >= 0:
			carry_cab = -1
			hud.toast("Move cancelled: the part stays where it was")
			return
		if mode == "build" and build_sel >= 0:
			build_sel = -1
			return
		if help_open:
			help_open = false
			return
		if inventory.visible:
			inventory.close()
			return
		if items_win.visible:
			items_win.close()
			return
		if not (prod_open or logic_open or research_open or craft_open or dump_open or cmd_on):
			esc_menu.open()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F5:
				save_game()
				return
			KEY_F9:
				load_game()
				return
			KEY_P:
				paused = not paused
				hud.toast("Paused (P to resume)" if paused else "Resumed")
				return
			KEY_H, KEY_F1:
				help_open = not help_open
				return
	if paused:
		return
	if cmd_on:
		_command_input(event)
		return
	if event is InputEventMouseButton and event.pressed and mode != "build":
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = minf(1.6, zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = maxf(0.3, zoom / 1.1)   # far enough out to take in a mobile city
	if event is InputEventKey and event.pressed and mode == "build" and not prod_open and event.keycode in [KEY_EQUAL, KEY_MINUS, KEY_KP_ADD, KEY_KP_SUBTRACT]:
		var zin: bool = event.keycode in [KEY_EQUAL, KEY_KP_ADD]
		build_zoom_mul = clampf(build_zoom_mul * (1.15 if zin else 1.0 / 1.15), 0.4, 3.0)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if prod_open:
			var ms := all_machines()
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				prod_sel = mini(event.keycode - KEY_1, maxi(0, ms.size() - 1))
				return
			if (event.keycode == KEY_BRACKETRIGHT or event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_0) and prod_sel < ms.size():
				cycle_recipe(ms[prod_sel][1], 0 if event.keycode == KEY_0 else (1 if event.keycode == KEY_BRACKETRIGHT else -1))
				return
			if event.keycode == KEY_K or event.keycode == KEY_ESCAPE:
				prod_open = false
				return
		if logic_open:
			var lp: Array = logic_parts()
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				logic_sel = mini(event.keycode - KEY_1, maxi(0, lp.size() - 1))
				return
			if logic_sel < lp.size():
				var c: Dictionary = logic.cfg(lp[logic_sel])
				var srcs: Array = logic.sources()
				match event.keycode:
					KEY_TAB:
						c.slot = (int(c.get("slot", 0)) + 1) % (4 if lp[logic_sel].t.begins_with("controller") else 2)
						return
					KEY_ENTER, KEY_KP_ENTER:
						if lp[logic_sel].t.begins_with("controller"):
							_edit_script(c)
						return
					KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
						var f: String = "b" if event.shift_pressed else Logic.SLOTS[int(c.get("slot", 0))]
						var step: int = 1 if event.keycode == KEY_BRACKETRIGHT else -1
						c[f] = srcs[(srcs.find(c[f]) + step + srcs.size()) % srcs.size()]
						return
					KEY_MINUS, KEY_EQUAL:
						var step2: int = 1 if event.keycode == KEY_EQUAL else -1
						c.out = Logic.TARGETS[(Logic.TARGETS.find(c.out) + step2 + Logic.TARGETS.size()) % Logic.TARGETS.size()]
						return
					KEY_COMMA, KEY_PERIOD:
						c.k = float(c.k) + (0.5 if event.keycode == KEY_PERIOD else -0.5) * (10.0 if event.shift_pressed else 1.0)
						return
					KEY_SEMICOLON:
						c.op = int(c.op) + 1
						return
			if event.keycode == KEY_O or event.keycode == KEY_ESCAPE:
				logic_open = false
				return
		if research_open:
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				var av: Array = research.options(econ, parts + camp.parts)
				var i: int = event.keycode - KEY_1
				if i < av.size():
					var o: Dictionary = av[i]
					var err: String = research.start_reverse(o.part) if o.kind == "re" else research.select(o.id, econ)
					hud.toast(err if err != "" else ("Started: " + o.name if o.kind == "re" else "Researching: " + o.name))
				return
			if event.keycode == KEY_U or event.keycode == KEY_ESCAPE:
				research_open = false
				return
		if craft_open:
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				craft(event.keycode - KEY_1)
				return
			if event.keycode == KEY_C or event.keycode == KEY_ESCAPE:
				craft_open = false
				return
		if dump_open:
			if event.keycode >= KEY_1 and event.keycode <= KEY_7:
				_dump(econ.dump_items()[event.keycode - KEY_1], event.shift_pressed)
				return
			if event.keycode == KEY_J or event.keycode == KEY_ESCAPE:
				dump_open = false
				return
		# driving: the number keys arm or safe the rig's guns (the weapons panel on the dash)
		if mode == "drive" and event.keycode >= KEY_1 and event.keycode <= KEY_9 and weapon_panel != null:
			if weapon_panel.toggle(event.keycode - KEY_1):
				return
		match event.keycode:
			KEY_F3:
				if gear_panel != null:
					gear_panel.telemetry = not gear_panel.telemetry   # the drivetrain's numbers over the gearbox
			KEY_PERIOD:
				if mode in ["drive", "foot"]:
					gear_panel.act("park")
			KEY_B:
				if mode == "drone":
					return
				# build from the cab or on foot: leaving build mode puts you back where you were
				if mode == "build":
					if LooseParts.shed(self) < 0:   # what isn't joined on falls; nothing joined at all: stay
						return
					_rebuild()
					remember_rig()   # the rig as you built it: the Rebuild button puts it back after a wreck
					mode = "foot" if _build_from_foot else "drive"
				else:
					_build_from_foot = mode == "foot"
					mode = "build"
					build_sel = -1   # start with an empty hand: click a rig part to move it, pick from the window to build
				sim.set_jacked(mode == "build")
				anchored = false
				if mode == "build":
					# lift the rig clear of the ground and stand it upright while it's being built on; leaving build
					# mode drops it back onto its wheels. On foot, it's built where you stand: the rig comes to the
					# ground in front of you (if it's within reach); M moves the build site
					var bst: Dictionary = sim.vehicle_state()
					var bx: float = bst.pos.x
					var by: float = float(bst.pos.y)
					var ps0: Dictionary = sim.player_state()
					if _build_from_foot and not ps0.is_empty() and Vector2(ps0.pos).distance_to(Vector2(bst.pos)) < SITE_REACH:
						bx = float(ps0.pos.x) + vehicle_view._facing * 3.2
						by = float(ps0.pos.y)
					sim.build_vehicle(_sim_parts(), Vector2(bx, _floor_under(bx, by) + spawn_clearance() + BUILD_LIFT), 0.0)
					LooseParts.lift(self)   # the pieces you left lying here float back up above the rig
				site_pick = false
				carry_cab = -1
			KEY_E:
				_toggle_foot()
			KEY_Q:
				_toggle_drone()
			KEY_V:
				if mode == "drive":
					rotor_on = not rotor_on
					hud.toast("Rotors " + ("on" if rotor_on else "off"))
				elif mode == "foot":
					dump_pack(event.shift_pressed)
			KEY_J:
				# the inventory: everything you own, by location, with filters (its Cargo grid button: the stack grid)
				if inventory.visible:
					inventory.close()
				else:
					items_win.toggle()
				craft_open = false
			KEY_C:
				if mode != "build":
					craft_open = true
					dump_open = false
					prod_open = false
					research_open = false
			KEY_K:
				if mode != "build":
					prod_open = true
					craft_open = false
					dump_open = false
					research_open = false
			KEY_O:
				if mode != "build":
					logic_open = true
				else:
					cycle_window()
					research_open = false
					prod_open = false
					craft_open = false
					dump_open = false
			KEY_U:
				if mode != "build":
					research_open = true
					craft_open = false
					dump_open = false
					prod_open = false
			KEY_F:
				if mode == "drive":
					_toggle_drill()
				elif mode == "build" and free_place():
					weld_flip = not weld_flip
					hud.toast("Flipped" if weld_flip else "Unflipped")
				elif mode == "build":
					build_flip = not build_flip
					if carry_cab >= 0 and carry_cab < parts.size():
						parts[carry_cab]["flip"] = build_flip
						_rebuild()
					hud.toast("Flipped: the part goes on mirrored, left to right" if build_flip else "Unflipped")
			KEY_Z:
				if mode == "drive" or mode == "foot":
					_toggle_command()
			KEY_T:
				if mode == "drive":
					_fire_winch()
			KEY_N:
				pass   # (was the build snap toggle: snap is gone, wheels, guns, lights and panels always go on freely)
			KEY_L:
				if mode == "drive":
					toggle_latch()
				elif mode == "build" and free_place():
					weld_layer = (weld_layer + 1) % Parts.LAYERS.size()
					hud.toast("Parts in hand go on the %s layer: %s ([ and ] push and pull any part)" % [Parts.LAYERS[weld_layer], Parts.LAYER_DESC[weld_layer]])
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				if mode == "build":
					bump_part(1 if event.keycode == KEY_BRACKETRIGHT else -1)
			KEY_M:
				if mode == "drive":
					lay_mine()
				elif mode == "build":
					start_site_move()
			KEY_Y:
				if mode == "drive":
					pop_smoke()
			KEY_SLASH:
				hud.toast(TurnAround.run(self))
			KEY_X:
				if mode == "drive":
					toggle_bridge()
				elif mode == "foot":
					toggle_hide()
			KEY_TAB:
				if mode == "drive" or mode == "foot":
					road_map.toggle()
					return
				if mode == "build":
					# All, then each category, then back to All
					var nc: int = (-1 if build_all else build_cat) + (-1 if event.shift_pressed else 1)
					if nc == -2:
						nc = Parts.CATEGORIES.size() - 1
					if nc < 0 or nc >= Parts.CATEGORIES.size():
						build_all = true
					else:
						build_cat = nc
					build_sel = -1
					return
			KEY_G:
				if mode == "build":
					build_target = "ground" if build_target == "rig" else "rig"
					build_sel = -1
					hud.toast("Building " + ("on the ground (camp)" if build_target == "ground" else "on the rig"))
					return
				if mode == "foot":
					if econ.pack.charges <= 0:
						hud.toast("No charges. Craft some (C)")
					else:
						econ.pack.charges -= 1
						combat.throw_charge(sim.player_state().pos, mouse_world())
					return
				var n: int = sim.vehicle_state().get("winches", []).size()
				if n > 0:
					winch_sel = (winch_sel + 1) % n
					hud.toast("Winch %d selected" % (winch_sel + 1))
			KEY_BACKSPACE:
				recover_rig(false)
			KEY_HOME:
				recover_rig(true)
			KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT:
				# the gearbox: up/down shift (manual), left = LO range, right = HI range
				if mode == "drive":
					gear_panel.act({KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "low", KEY_RIGHT: "high"}[event.keycode])
			KEY_I:
				_lights_user = not lights_lit
				hud.toast("Lights " + ("on" if _lights_user else "off"))
			KEY_F11:
				if settings.get_value("dev_tools") or testing:
					drive_tuner.toggle()
				else:
					hud.toast("Developer tools are off (Esc > Settings > Developer tools)")
			KEY_F12:
				if settings.get_value("dev_tools") or testing:
					dev_panel.visible = not dev_panel.visible
				else:
					hud.toast("Developer tools are off (Esc > Settings > Developer tools)")
			KEY_END:
				toggle_anchors()
			KEY_F when false:   # (merged into the KEY_F branch above: a match runs only its first matching branch)
				if mode == "build" and free_place():
					weld_flip = not weld_flip
				elif mode == "build":
					build_flip = not build_flip
					if carry_cab >= 0 and carry_cab < parts.size():
						parts[carry_cab]["flip"] = build_flip
						_rebuild()
					hud.toast("Flipped: the part goes on mirrored, left to right" if build_flip else "Unflipped")
			KEY_DELETE:
				fire_decouplers()
			KEY_R:
				if mode == "build" and free_place():
					var step: float = 1.0 if event.ctrl_pressed else 15.0   # Ctrl: fine, a degree at a time
					weld_angle = fposmod(weld_angle + (-step if event.shift_pressed else step), 360.0)
				elif mode == "build":
					rotate_in_hand(-1 if event.shift_pressed else 1, false)   # Shift+R turns the other way
				elif mode == "drive":
					try_set_low(not bool(drivetrain.get("low", false)))
			_:
				if event.keycode >= KEY_1 and event.keycode <= KEY_9:
					var n: int = event.keycode - KEY_1
					if mode == "build":
						build_sel = n
					elif mode == "foot" and n < 2:
						tool = n + 1
						hud.toast("Rifle" if tool == 2 else tool_name)
					elif mode == "drive" and n < 4:
						piston_out[n] = not piston_out[n]
						sim.set_piston(n + 1, piston_out[n])
				elif event.keycode == KEY_0 and mode == "build":
					build_sel = 9
	# build mode, moving parts: drag one and let go where it goes (or click it, then click its new place)
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and mode == "build":
		if carry_cab >= 0 and event.position.distance_to(_carry_press) > 10.0:
			_place_part()
	if event is InputEventMouseButton and event.pressed:
		if mode == "build":
			match event.button_index:
				MOUSE_BUTTON_LEFT when site_pick:
					_move_site(mouse_world())
				MOUSE_BUTTON_RIGHT when site_pick:
					site_pick = false
					hud.toast("Build site stays where it is")
				MOUSE_BUTTON_LEFT:
					# an empty hand picks up the part under the cursor to move it; with a part in hand, the click
					# places that part (it never lifts off what is already there: empty your hand with a right click)
					if carry_cab < 0 and not event.shift_pressed and build_part() == "" and _lift_part_at_cursor():
						_carry_press = event.position
					else:
						_place_part()
				MOUSE_BUTTON_RIGHT:
					if build_sel >= 0 and carry_cab < 0:
						build_sel = -1
						hud.toast("Hand empty: click a part on the rig to move it, right click one to take it off")
					else:
						_remove_part()
				MOUSE_BUTTON_MIDDLE:
					_pick_sample()
				# the wheel turns the part in hand, either way (Shift: by 5 degrees for a free part); Ctrl+wheel steps
				# through the parts list
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
					var up: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
					if event.alt_pressed:
						bump_part(1 if up else -1)   # Alt+wheel: the part under the mouse one step forward / back
					elif event.ctrl_pressed:
						build_sel = (maxi(0, build_sel - 1) if build_sel >= 0 else 0) if up else mini(build_list().size() - 1, build_sel + 1)
					else:
						rotate_in_hand(1 if up else -1, event.shift_pressed)
		elif mode == "drive" and event.button_index == MOUSE_BUTTON_MIDDLE:
			_fire_winch()

# ---------------- driver on foot ----------------
var _foot_safe := Vector2.ZERO   # last spot the driver stood on solid footing, clear of terrain
var _foot_bad := 0.0             # seconds the driver has spent embedded in terrain

## true when the driver's box (sim P_HW 0.18 x P_HH 0.72) centred at `p` overlaps no solid terrain
func _player_fits(p: Vector2) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(-0.17, -0.7), Vector2(0.17, -0.7), Vector2(-0.17, 0.7), Vector2(0.17, 0.7), Vector2(-0.17, 0), Vector2(0.17, 0)]:
		if sim.is_solid(p + o):
			return false
	return true

## the nearest clear spot to put the driver at `near`: itself if it fits, else the first clear spot straight up (out
## of a hole the wreck sank into), else a little to either side, else standing on the surface
func _player_spot(near: Vector2) -> Vector2:
	if _player_fits(near):
		return near
	for k in range(1, 81):
		for dx: float in [0.0, -0.5, 0.5, -1.0, 1.0]:
			var p := near + Vector2(dx, k * 0.25)
			if _player_fits(p):
				return p
	return Vector2(near.x, sim.surface_height(near.x) + 0.6)

## keeps the driver in the world: remembers safe footing, and if they end up stuck inside terrain or falling far
## past where they last stood (through the world), puts them back on that footing
func _foot_guard(delta: float) -> void:
	var ps: Dictionary = sim.player_state()
	if ps.is_empty():
		return
	var pos: Vector2 = ps.pos
	if ps.grounded and _player_fits(pos):
		_foot_safe = pos
	_foot_bad = _foot_bad + delta if sim.is_solid(pos) else 0.0
	var lost: bool = pos.y < _foot_safe.y - 60.0 or pos.y < sim.surface_height(pos.x) - 400.0
	if _foot_bad > 0.3 or lost:
		var back := _player_spot(_foot_safe if _foot_safe != Vector2.ZERO else Vector2(pos.x, sim.surface_height(pos.x) + 0.6))
		sim.spawn_player(back, false)
		_foot_bad = 0.0
		hud.toast("Pulled you back onto solid ground")
func _toggle_foot() -> void:
	var st: Dictionary = sim.vehicle_state()
	if mode == "drive":
		var cp: Vector2 = st.pos
		# out where the driver sits: his seat, else beside the steering (straight up, even if the rig lies on its side)
		var dv: Node = vehicle_view
		if dv.driver_seat >= 0 and dv.driver_seat < parts.size():
			cp = st.pos + Parts.center(parts[dv.driver_seat]).rotated(st.angle) + Vector2(0, 0.85)
		elif dv.driver_at != Vector2.INF:
			cp = st.pos + Vector2(dv.driver_at).rotated(st.angle) + Vector2(0, 0.85)
		var safe := _player_spot(cp)
		sim.spawn_player(safe, safe.is_equal_approx(cp))   # don't inherit a wreck's fall speed when moved clear
		_foot_safe = safe
		_foot_bad = 0.0
		mode = "foot"
		if sfx != null:
			sfx.play("door_open", 0.7, 0.5)
		hud.toast("On foot: E to board when close, hold F to salvage")
	elif mode == "foot":
		var ps: Dictionary = sim.player_state()
		if derelicts.take_over():
			return   # beside an abandoned rig: you take it over (Derelicts)
		if not near_rig(Vector2(ps.pos), 1.6):
			hud.toast("Too far from the rig: walk up alongside it (or climb it, W) and press E")
			return
		var n: int = econ.unload_pack()
		if n > 0:
			hud.toast("Unloaded %d ore into the rig" % n)
		sim.remove_player()
		mode = "drive"
		if sfx != null:
			sfx.play("door_slam", 0.8, 0.5)

## the pickaxe's swing on foot (the dig itself runs every frame; this is its look): a slow wind-up, a fast blow,
## a moment at the strike. At each strike the ground throws chips in the colours of what is being dug (sparks and a
## clang off rock too hard for the tool)
const PICK_SWING := 0.55
var _pick_ph := -1.0
var _dig_cols: Array = []
var _dig_got := false
var _dig_dry := 0     # strikes in a row that brought nothing out (too hard for the tool: it sparks)
func _pick_swing(delta: float, on: bool) -> void:
	var vv = vehicle_view
	vv.pick_on = mode == "foot" and tool == 1
	if not on:
		# let a blow finish rather than freeze mid-air
		if _pick_ph >= 0.0 and _pick_ph < 0.75:
			_pick_ph += delta / PICK_SWING
		else:
			_pick_ph = -1.0
		vv.pick_phase = _pick_ph
		return
	var was: float = _pick_ph
	_pick_ph = fmod(maxf(0.0, _pick_ph) + delta / PICK_SWING, 1.0)
	vv.pick_phase = _pick_ph
	var w: Vector2 = mouse_world()
	vv.pick_at = w
	if was < 0.62 and _pick_ph >= 0.62 and sim.is_solid(w):
		# chips in the ground's own colour, and in the colours of what came out of it lately
		var gm: String = String(sim.ground_material(w)).to_lower()
		var cols: Array = [ItemIcon.colour(gm if gm != "" else "dirt"), ItemIcon.colour(gm if gm != "" else "dirt").darkened(0.3)]
		cols.append_array(_dig_cols)
		_dig_dry = 0 if _dig_got else _dig_dry + 1
		if _dig_dry < 8:
			vv.pick_debris(w, cols, false)
			if sfx != null:
				sfx.play("dig", 0.8, 0.05, 0.92 + randf() * 0.16)
		else:
			vv.pick_debris(w, [Color("ffd27a"), Color("c8c0b0")], true)   # nothing comes off: too hard, sparks
			if sfx != null:
				sfx.play("clang", 0.3, 0.05, 1.4)
		_dig_got = false

func _dig_on_foot(delta: float) -> void:
	var w: Vector2 = mouse_world()
	if w.distance_to(sim.player_state().pos) > 3.6:
		return
	var got: Dictionary = sim.dig(w, 0.4, delta * tool_power * GameTune.g("mining_speed"), tool_tier)
	if not got.is_empty():
		_dig_got = true
		_dig_cols = []
		for k in got:
			if k != "dirt":
				_dig_cols.append(ItemIcon.colour(String(k)))
	note_items(got, true)
	var left: Dictionary = econ.add_pack(got)
	for k in got:
		if k != "dirt":
			hud.toast("+%d %s" % [got[k] - left.get(k, 0), Catalog.item_name(k)])
	for k in left:
		if k != "dirt":
			hud.toast("Pack full: carry ore back to the rig")

func _place_dirt_at_cursor() -> void:
	var w: Vector2 = mouse_world()
	var pp: Vector2 = sim.player_state().pos
	if w.distance_to(pp) > 3.6 or w.distance_to(pp) < 1.0 or sim.is_solid(w):
		return
	sim.place_dirt(w, 0.4)
	econ.pack.dirt -= 1

# ---------------- engines and discoveries ----------------
## how high above the ground the chassis origin must start so no wheel or part is buried
func spawn_clearance() -> float:
	var low := 0.0
	var droop: float = -float(sim.get_tuning().get("susp_lower", -0.55))
	for p in parts:
		var d := Parts.def(p.t)
		var c: Vector2 = Parts.center(p)
		if d.has("wheel_r"):
			# wheels and track wheels hang from the bottom of their part and can droop below it on the suspension
			low = minf(low, Parts.rig_rect(p).position.y - droop)
		else:
			low = minf(low, c.y - Parts.dims(p).y * PG * 0.5)
	for wd in welds:   # wheels on swinging arms (the tube builder) hang at their hub, down to their arm's droop
		if FrameRig.has_arm(wd):
			var dr: float = float(FrameRig.coil_def(String(wd.get("coil", "coil"))).dn)
			low = minf(low, Parts.mount_center(wd).y - float(Parts.def(String(wd.t)).get("wheel_r", 0.4)) - dr)
	for v in frame.get("nodes", []):   # the tube frame
		low = minf(low, Vector2(v).y - FrameRig.SIM_HH)
	return -low + 0.15

## every part that works on the rig: its grid parts and the parts welded on. A welded part keeps its function wherever
## it sits (an engine drives, a tank holds, a machine runs, a lab researches, a winch fires); only body panels, steering
## (it has its own rules) and decor are just plate. The welds come as themselves, so a machine's state (its recipe,
## running) stays with it
func working_parts() -> Array:
	var out: Array = parts.duplicate()
	for wd in welds:
		var t := String(wd.get("t", ""))
		if Parts.live_weld(wd) and not Parts.weld_only(t) and not Parts.is_decor(t) and not Parts.is_wheel(t):
			out.append(wd)
	return out

func _has_engine() -> bool:
	return working_parts().any(func(p): return Parts.def(p.t).role in ["engine", "emotor", "leg"] or Parts.def(p.t).has("torque"))

## the rig can drive when some engine has fuel (or an electric motor has power)
## a rig with no steering (an old save, a preset, the new-game rig) gets one welded on free where its cab or seat
## is, just ahead of the driver: a steering wheel, or steering levers on a tracked rig. Returns true if it added one
func ensure_steering() -> bool:
	if has_steering() or parts.is_empty():
		return false
	var at := -1
	for k in parts.size():
		if Parts.def(parts[k].t).role == "cockpit":
			at = k
			break
	if at < 0:
		at = Parts.root_part(parts)
	if at < 0:
		return false
	var tracked: bool = parts.any(func(q): return Parts.def(q.t).role == "track")
	var t: String = "pp_ctl_levers_tank" if tracked else "pp_ctl_wheel_column"
	if not Catalog.parts.has(t):
		return false
	# where his hands are: 0.38 m ahead of his hips and 0.2 m up (VehicleView.STEER_REACH); on the back layer,
	# behind any body panels, with him
	var c: Vector2 = (Parts.center(parts[at]) + Vector2(0.0, -0.03) + VehicleView.STEER_REACH) / PG
	# the wheel column's art leans away from the seat: flipped, it rakes back toward the driver's hands
	welds.append({"t": t, "x": snappedf(c.x, 0.01), "y": snappedf(c.y, 0.01), "a": 0.0, "flip": t == "pp_ctl_wheel_column", "layer": 0, "hp_left": Parts.def(t).hp})
	if vehicle_view != null:
		vehicle_view.welds = welds
	return true

## a guarded pileup: scavengers are already stripping it when you come within 70 m (they make off with what they
## strip, so stop them, or lose it)
func _pileup_scavengers(st: Dictionary) -> void:
	if testing or st.is_empty():
		return
	for pu in wrecks.pileups:
		if not pu.guard or pu.sprung or absf(float(pu.x) - float(st.pos.x)) > 70.0:
			continue
		pu.sprung = true
		var marks: Array = wrecks.list.filter(func(w): return w.get("pileup", false) and absf(float(w.x) - float(pu.x)) < 30.0 and Wrecks.has_loot(w))
		var n: int = 2 + int(Wrecks.h1(float(pu.x), 1607) * 2.0)
		for i in n:
			var q: Dictionary = combat.spawn_raider(float(pu.x) + 6.0 + float(i) * 4.0, null, 1.0, combat._squad_kind(absf(float(pu.x))))
			if not marks.is_empty():
				q["scavenge"] = marks[i % marks.size()]
		hud.toast("A pileup on the road ahead, and scavengers are stripping it! Drive them off before they make off with the loot", 6.0)

## within r metres of any part of the rig (its footprint, in the world): beside it, under its deck, up on it
func near_rig(p: Vector2, r: float) -> bool:
	var st: Dictionary = sim.vehicle_state()
	if st.is_empty():
		return false
	var local: Vector2 = (p - Vector2(st.pos)).rotated(-float(st.angle))
	for q in parts:
		var rr: Rect2 = Parts.rig_rect(q).grow(r)
		if rr.has_point(local):
			return true
	return not frame.tubes.is_empty() and float(FrameRig.nearest_tube(frame, local)[0]) <= r + FrameRig.SIM_HH

## the rig has a steering wheel or steering levers (welded on, or in a grid cell)
func has_steering() -> bool:
	return not Parts.controls_of(parts, welds).is_empty()

## a tube-frame rig (the tube builder): its wheels hang on arms and its engines drive through a drawn driveline
func tube_rig() -> bool:
	return not frame.get("tubes", []).is_empty()

## a tube-frame rig has an engine whose driveline reaches every wheel
func tube_drive_ok() -> bool:
	return not FrameRig.drive_state(frame, welds).engines.is_empty()

func rig_can_drive() -> bool:
	var ds: Dictionary = FrameRig.drive_state(frame, welds) if tube_rig() else {}
	for p in working_parts():
		var d := Parts.def(p.t)
		if d.role == "engine" and not ds.is_empty() and welds.has(p) and not ds.engines.has(welds.find(p)):
			continue   # on a tube frame, an engine with no driveline to every wheel drives nothing
		if d.role == "engine" and production.has_fuel(d.get("fuel", [])):
			return true
		if (d.role == "emotor" or d.role == "leg" or (d.role == "wheel" and d.has("torque"))) and production.site_power.rig.supply > 0.0:
			return true
	return false

func note_items(items: Dictionary, dug := false) -> void:
	if dug and sfx != null:
		if not (mode == "foot" and tool == 1):   # the pick sounds on its own strikes
			sfx.play("dig_grind", 0.5, 0.12)
	if dug:
		road_log.count("ore", Economy.ore_count(items))
	var n: int = research.note_items(items)
	if n > 0:
		research.add(n * Research.DISCOVERY_RP)
		hud.toast("Discovery: +%d research point%s" % [n, "s" if n > 1 else ""])

# ---------------- sensors and the terrain director ----------------
func radar_range() -> float:
	var r := 0.0
	for p in working_parts():
		r = maxf(r, Parts.def(p.t).get("radar", 0.0))
	return r

func gpr_range() -> float:
	for p in working_parts():
		if Parts.def(p.t).has("gpr"):
			return Parts.def(p.t).gpr
	return 0.0

## how tall a wall this rig can get over: base climb, plus winch, thrust-to-weight and big wheels (prototype)
func rig_capability() -> float:
	var step := 1.1
	var st: Dictionary = sim.vehicle_state()
	var mass: float = st.get("mass", 2000.0)
	var thrusters := 0
	var big := 0
	var winch := false
	for p in working_parts():
		match p.t:
			"winch": winch = true
			"thruster": thrusters += 1
			"bigwheel", "treadwheel": big += 1
	if winch:
		step += 3.2
	step += thrusters * 16000.0 / (mass * 9.8) * 2.5 + big * 0.4
	return step

func _near_outpost_x(x: float) -> bool:
	for k in range(maxi(0, int(floor((x - 270.0) / 300.0)) - 1), int(floor((x - 150.0) / 300.0)) + 2):
		if absf(150.0 + k * 300.0 + Wrecks.h1(k, 501) * 120.0 - x) < 110.0:
			return true
	return false

## ridge gates are decided ~500 m ahead and sized from what the rig can climb now, with a salvage cache behind
func _update_director(ref: Vector2, st: Dictionary) -> void:
	# (ridge walls are gone: the world's own terrain is the obstacle course; gate_next_x stays for old saves)
	while false and gate_next_x < ref.x + 520.0:
		if _near_outpost_x(gate_next_x) or absf(gate_next_x - RoadLog.END_X) < 320.0:
			gate_next_x += 115.0
			continue
		var cap := rig_capability()
		var h: float = clampf(cap * (1.05 + Wrecks.h1(gate_next_x, 701) * 0.2), 2.6, 11.0)
		gates.append({"x": gate_next_x, "h": h, "warned": false, "passed": false})
		sim.add_gate(gate_next_x, h)
		wrecks.list.append(wrecks.make_wreck(gate_next_x + 44.0, "cache", 3))
		gate_next_x += 480.0 + Wrecks.h1(gate_next_x, 702) * 360.0
	for g in gates:
		if not g.warned and g.x > ref.x and g.x - ref.x < 140.0:
			g.warned = true
			hud.toast("Ridge ahead: %.1f m wall. Winch up, use thrusters, or dig a ramp" % g.h)
		if not g.passed and ref.x > g.x + 8.0 and ref.y > sim.base_surface_height(ref.x) + g.h * 0.6:
			g.passed = true
			hud.toast("Ridge cleared! Salvage cache ahead")
	# ground-penetrating radar pulses twice a second
	var gr := gpr_range()
	gpr_t -= get_process_delta_time()
	if gr > 0.0 and gpr_t <= 0.0 and not st.is_empty():
		gpr_t = 0.5
		sim.reveal(st.com, gr)

# ---------------- combat hooks ----------------
## index of the rig part covering a world point, or -1
## the vehicle state, read from the sim at most once per frame (bullets ask for it many times a frame)
var _vs_frame := -1
var _vs := {}
func vstate() -> Dictionary:
	if _vs_frame != frame_count:
		_vs_frame = frame_count
		_vs = sim.vehicle_state()
	return _vs

func rig_part_at(w: Vector2) -> int:
	var st: Dictionary = vstate()
	if st.is_empty():
		return -1
	# nothing on the rig reaches further than this from its origin (child bodies and wheels included)
	if w.distance_to(st.pos) > _rig_reach():
		return -1
	for wh in st.wheels:
		if wh.pos.distance_to(w) < wh.r:
			return src_of(wh.part)
	# child bodies (arms, hanging loads) stick out from the rig, so they are checked first
	for b in range(maxi(1, st.get("bodies", []).size()) - 1, -1, -1):
		var xf: Array = body_xf(st, b)
		var local: Vector2 = (w - xf[0]).rotated(-xf[1])
		var i := _part_at(int(round(local.x / PG)), int(round(local.y / PG)))
		if i >= 0 and not Parts.is_wheel(parts[i].t) and (i >= part_body.size() or part_body[i] == b):
			return i
	return -1

## shield parts share one pool that soaks up damage before it reaches the rig's parts; returns what gets through
func _shield_absorb(dmg: float) -> float:
	if shield.hp <= 0.0 or dmg <= 0.0:
		return dmg
	var a: float = minf(shield.hp, dmg)
	shield.hp -= a
	shield.flash = 0.35
	return dmg - a

func damage_part(i: int, dmg: float) -> void:
	if i < 0 or i >= parts.size():
		return
	dmg = _shield_absorb(GameTune.taken(dmg))
	dmg *= 1.0 - Parts.weld_armor_cut(parts[i].t)   # armour plate shrugs off part of every hit (up to 60%)
	if dmg <= 0.0:
		return
	parts[i].hp_left = minf(float(parts[i].get("hp_left", Parts.def(parts[i].t).hp)), Parts.def(parts[i].t).hp) - dmg
	# the rig's main part (its chassis) is wrecked but never gone: a hulk stays to rebuild on
	if i == Parts.root_part(parts) and parts[i].hp_left <= 0.0:
		parts[i].hp_left = 1.0
		if not _chassis_told:
			_chassis_told = true
			hud.toast("The rig's chassis is wrecked, but it holds: what's left can be rebuilt on it", 5.0)
		return
	if parts[i].hp_left <= 0.0:
		_break_parts()

## build mode: bump the part under the mouse forward (dir 1) or back (-1) in the draw order, just past the nearest
## thing it overlaps (another part, a wheel, the driver), one step a press. Any part: grid, weld or wheel. With
## nothing under the mouse it sets the layer the part in hand goes on (Parts.LAYERS)
func shift_layer(dir: int, local := Vector2.INF) -> void:
	bump_part(dir, local)

func bump_part(dir: int, local := Vector2.INF) -> void:
	if mode != "build" or build_target != "rig":
		return
	if local == Vector2.INF:
		var st: Dictionary = sim.vehicle_state()
		local = (mouse_world() - st.pos).rotated(-st.angle)
	var items: Array = _z_items()
	var me := -1
	# what's under the mouse: the frontmost item whose footprint holds the point
	for k in items.size():
		var it: Array = items[k]
		if it[3] != null and Rect2(it[2]).has_point(local) and (me < 0 or float(it[1]) >= float(items[me][1])):
			me = k
	if me < 0:
		weld_layer = clampi(weld_layer + dir, 0, Parts.LAYERS.size() - 1)
		hud.toast("Parts in hand go on the %s layer: %s" % [Parts.LAYERS[weld_layer], Parts.LAYER_DESC[weld_layer]], 2.5)
		return
	var mine: Array = items[me]
	var z: float = float(mine[1])
	var r: Rect2 = mine[2]
	# the nearest overlapping item on that side (an equal z counts: it's drawn in list order, so step past it)
	var near := -1
	for k in items.size():
		if k == me or not Rect2(items[k][2]).intersects(r):
			continue
		var oz: float = float(items[k][1])
		if (dir > 0 and oz >= z) or (dir < 0 and oz <= z):
			if near < 0 or (dir > 0 and oz < float(items[near][1])) or (dir < 0 and oz > float(items[near][1])):
				near = k
	var nm: String = Parts.def(String(mine[3].t)).name
	if near < 0:
		hud.toast("%s is already %s everything it overlaps" % [nm, "in front of" if dir > 0 else "behind"], 2.5)
		return
	var nz: float = float(items[near][1])
	# land halfway between it and the next order beyond it (anything's, overlapping or not), so one press passes one
	var beyond: float = nz + 2.0 * dir
	for it in items:
		var oz: float = float(it[1])
		if (dir > 0 and oz > nz and oz < beyond) or (dir < 0 and oz < nz and oz > beyond):
			beyond = oz
	mine[3]["z"] = snappedf((nz + beyond) * 0.5, 0.0001)
	var other: String = String(items[near][0])
	hud.toast("%s: %s %s" % [nm, "in front of" if dir > 0 else "behind", other], 2.5)
	vehicle_view.queue_redraw()

## every drawn thing on the rig for draw-order bumps: [name, z, footprint (rig-local m), its dict or null (driver)]
func _z_items() -> Array:
	var out := []
	for p in parts:
		var r: Rect2 = Parts.drawn_rect(p)   # its painting, which can hang well past its footprint (a car body)
		if Parts.is_wheel(String(p.t)):
			var c: Vector2 = Parts.center(p)
			var wr: float = float(Parts.def(String(p.t)).get("wheel_r", 0.4))
			r = Rect2(c - Vector2(wr, wr), Vector2(wr, wr) * 2.0)
		out.append([Parts.def(String(p.t)).name, Parts.zof(p, false), r, p])
	for wd in welds:
		if not Parts.live_weld(wd):
			continue
		var c: Vector2 = Parts.mount_center(wd)
		var hs: Vector2 = Parts.weld_size(String(wd.t)) * PG * 0.5
		var d: Dictionary = Parts.def(String(wd.t))
		if d.has("wheel_r"):
			hs = Vector2(float(d.wheel_r), float(d.wheel_r))
		else:
			var a: float = deg_to_rad(float(wd.get("a", 0.0)))
			hs = Vector2(absf(hs.x * cos(a)) + absf(hs.y * sin(a)), absf(hs.x * sin(a)) + absf(hs.y * cos(a)))
		out.append([d.name, Parts.zof(wd, true), Rect2(c - hs, hs * 2.0), wd])
	var dr: Rect2 = vehicle_view.driver_rect()
	if dr.has_area():
		out.append(["the driver", vehicle_view.driver_z(), dr, null])
	return out

## the weld part hit at world point `w`: its index in welds, or -1. Front-layer ones are in the line of fire (they
## shield the part behind them); back-layer ones sit behind the rig's parts and only blasts reach them
func weld_hit(w: Vector2) -> int:
	var st: Dictionary = vstate()
	if st.is_empty() or welds.is_empty():
		return -1
	var k := _weld_at((w - st.pos).rotated(-st.angle) / PG)
	if k >= 0 and Parts.live_weld(welds[k]) and int(welds[k].get("layer", 1)) != 0:
		return k
	return -1

func damage_weld(k: int, dmg: float, shielded := true) -> void:
	if k < 0 or k >= welds.size():
		return
	if shielded:
		dmg = _shield_absorb(GameTune.taken(dmg))
	if dmg <= 0.0:
		return
	var wd: Dictionary = welds[k]
	var d := Parts.def(wd.t)
	dmg *= 1.0 - Parts.weld_armor_cut(wd.t)
	wd["hp_left"] = float(wd.get("hp_left", d.hp)) - dmg
	if Parts.is_controls(String(wd.t)) and float(wd.hp_left) <= 0.0:
		wd.hp_left = 1.0   # the steering is the one thing a rig needs: battered, never shot off
		return
	if float(wd.hp_left) <= 0.0:
		welds.remove_at(k)
		vehicle_view.welds = welds
		hud.toast("Weld part %s shot off the rig" % d.name)
		var st: Dictionary = sim.vehicle_state()
		var keepit: bool = Wrecks.h1(float(k) + sim_time, 4402) < 0.55   # it may lie in the dirt, battered but whole
		wrecks.add(st.get("com", st.get("pos", Vector2.ZERO)).x, "lost", [{"t": wd.t, "stars": 1}] if keepit else [], {} if keepit else {"iron_plate": 1})
		_rebuild()
		_wreck_hint()

func damage_radius(at: Vector2, r: float, dmg: float) -> void:
	dmg = _shield_absorb(GameTune.taken(dmg))
	if dmg <= 0.0:
		return
	var wst: Dictionary = sim.vehicle_state()
	for k in range(welds.size() - 1, -1, -1):
		if not Parts.live_weld(welds[k]) or wst.is_empty():
			continue
		var wp: Vector2 = wst.pos + Parts.mount_center(welds[k]).rotated(wst.angle)
		var wdist: float = wp.distance_to(at)
		if wdist < r:
			damage_weld(k, ceilf(dmg * (1.0 - wdist / r)), false)
	var st: Dictionary = sim.vehicle_state()
	var hits := []
	for i in parts.size():
		var d: float = _part_world(st, i).distance_to(at)
		if d < r:
			hits.append([i, ceilf(GameTune.taken(dmg * (1.0 - d / r)) * (1.0 - Parts.weld_armor_cut(parts[i].t)))])
	var broke := false
	for h in hits:
		if Parts.def(parts[h[0]].t).role == "cockpit":
			continue
		parts[h[0]].hp_left -= h[1]
		broke = broke or parts[h[0]].hp_left <= 0.0
	if broke:
		_break_parts()

## the world far behind the frontier isn't kept (the land behind you fades, and is forgotten): every few seconds, all
## of it more than Frontier.CULL_M behind the farthest point reached is dropped: terrain (dug or not: it comes back
## fresh from the seed), wrecks and stashes, road gates, parts lost on the road, rumours already taken. Nothing of it
## goes into the save. Returns how many things were dropped.
var _cull_t := 0.0
func cull_behind() -> int:
	if frontier == null or sim == null:
		return 0
	# far behind the frontier and far behind the rig (a return trip keeps the land round it)
	var cut: float = minf(frontier.line(), ref_pos.x) - Frontier.CULL_M
	if cut <= 0.0:
		return 0
	var n: int = int(sim.forget_terrain_before(cut))
	var keep := func(e) -> bool: return float(e.x) >= cut
	var w0: int = wrecks.list.size()
	wrecks.shelve(wrecks.list.filter(func(e): return not keep.call(e)))   # set aside, not lost: back when you return
	wrecks.list = wrecks.list.filter(keep)
	var g0: int = gates.size()
	gates = gates.filter(keep)
	var l0: int = lost_parts.size()
	lost_parts = lost_parts.filter(keep)
	wrecks.pileups = wrecks.pileups.filter(keep)
	n += w0 - wrecks.list.size() + g0 - gates.size() + l0 - lost_parts.size()
	if roadside != null:
		for k in roadside.told.keys():
			if Roadside.camp_x(int(k)) < cut:
				roadside.told.erase(k)
				n += 1
	return n

## hiding (on foot, X by cover): crouched behind a wreck, a ruin, a scrap heap or a bush, out of sight. Raiders hold
## fire and search a few seconds, then give up and drive off (Combat); their shots miss you. Moving breaks cover.
## For when the rig is lost and you're overwhelmed: wait them out, then salvage the wreckage to build again
var hiding := false
var hide_t := 0.0
const HIDE_R := 3.0
func cover_near(x: float) -> float:
	var best := NAN
	for w in wrecks.list:
		if absf(float(w.x) - x) <= HIDE_R and (is_nan(best) or absf(float(w.x) - x) < absf(best - x)):
			best = float(w.x)
	if props != null:
		var pc: float = props.cover_near(x, HIDE_R)
		if not is_nan(pc) and (is_nan(best) or absf(pc - x) < absf(best - x)):
			best = pc
	return best

func toggle_hide() -> void:
	if hiding:
		hiding = false
		vehicle_view.player_hidden = false
		hud.toast("Out of cover")
		return
	var ps: Dictionary = sim.player_state()
	if ps.is_empty():
		return
	var c: float = cover_near(float(ps.pos.x))
	if is_nan(c):
		hud.toast("Nothing to hide behind here: get next to a wreck, a ruin, scrap or brush (X)")
		return
	hiding = true
	hide_t = 0.0
	vehicle_view.player_hidden = true
	hud.toast("Hiding: stay still and the raiders will lose you. Move or press X to come out", 4.0)

func player_hit_test(w: Vector2) -> bool:
	if hiding:
		return false   # in cover: their rounds hit the wreck
	var ps: Dictionary = sim.player_state()
	# the driver's 0.36 x 1.44 m box (sim P_HW / P_HH) plus a little margin
	return not ps.is_empty() and absf(ps.pos.x - w.x) < 0.25 and absf(ps.pos.y - w.y) < 0.78

func hit_player(dmg: float) -> void:
	player_hp -= GameTune.taken(dmg)
	if player_hp <= 0.0:
		# they go down where they stand (vehicle_view plays the fall), then are dragged back to the rig
		var dps: Dictionary = sim.player_state()
		if not dps.is_empty():
			vehicle_view.dying = {"pos": dps.pos, "face": vehicle_view._facing, "t": 0.0}
			vehicle_view.player_climb = false
		player_hp = 60.0
		econ.pack = {"dirt": 0, "coal": 0, "iron_ore": 0, "copper_ore": 0, "gold_ore": 0, "crystal": 0, "charges": econ.pack.charges}
		sim.remove_player()
		if drone.state != "docked":
			drone.prev = "drive"
		mode = "drive" if mode == "foot" else mode
		hud.toast("You were knocked out and dragged back to the rig (pack lost)")

# ---------------- workshop, rifle ----------------
func craft(i: int) -> void:
	if i < 0 or i >= Economy.RECIPES.size():
		return
	var r: Dictionary = Economy.RECIPES[i]
	# (a salvage game has no research tree: its workshop recipes are open from the start)
	if not research.salvage and not research.unlocked(r.get("unlock", [])):
		hud.toast("Research %s first" % research.node(r.unlock[0]).get("name", r.unlock[0]))
		return
	if mode == "foot" and sim.player_state().pos.distance_to(sim.vehicle_state().com) > 6.0:
		hud.toast("Crafting uses the rig workshop, so get closer")
		return
	for k in r.cost:
		if econ.cargo.get(k, 0) < r.cost[k]:
			hud.toast("Need %d %s in cargo" % [r.cost[k], Catalog.item_name(k)])
			return
	for k in r.cost:
		econ.cargo[k] -= r.cost[k]
	match r.do:
		"pick2":
			tool_tier = 3.0
			tool_power = 10.0
			tool_name = "Pickaxe Mk II"
		"laser":
			tool_tier = 5.0
			tool_power = 18.0
			tool_name = "Mining laser"
		"charges": econ.pack.charges += 3
		"repair_all":
			for p in parts:
				p.hp_left = Parts.def(p.t).hp
		"drone_laser":
			drone_tier = 5.0
			drone_power = 16.0
	hud.toast("Crafted: " + r.n)

# ---------------- logic panel ----------------
var script_edit: LineEdit = null

## type a controller's IronScript expression in place; Enter keeps it, Escape cancels
func _edit_script(c: Dictionary) -> void:
	if script_edit == null:
		script_edit = LineEdit.new()
		script_edit.custom_minimum_size = Vector2(760, 34)
		script_edit.placeholder_text = "IronScript: an expression over in0..in3, e.g. 1 if in0 > 3 and in1 < 0.5 else 0"
		hud.add_child(script_edit)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	script_edit.position = Vector2(vs.x / 2 - 380, vs.y / 2 - 220)
	script_edit.text = c.get("expr", "in0")
	script_edit.visible = true
	script_edit.grab_focus()
	for conn in script_edit.text_submitted.get_connections():
		script_edit.text_submitted.disconnect(conn.callable)
	script_edit.text_submitted.connect(func(txt: String):
		c["expr"] = txt
		script_edit.visible = false
		script_edit.release_focus())
## the rig's logic parts (sensors are read-only sources and are listed separately)
func logic_parts() -> Array:
	return parts.filter(func(p): return Logic.is_logic(p.t))

# ---------------- production panel ----------------
## every machine at the rig and the camp: [site, part]
## a part found in the world (salvage, loot, trade, a gift): the first of a kind you can't make yet is a discovery
## (the big card), anything else a Found chip
func part_found(t: String, stars := 1) -> void:
	if t == "" or not Catalog.parts.has(t):
		return
	var fresh: bool = not research.found.has(t) and not research.part_unlocked(t)
	research.found[t] = true
	if part_popup != null and not testing:
		var n: int = research.found.size()
		for k in research.known:
			if not research.found.has(k):
				n += 1
		part_popup.show_find(t, stars, fresh, n)

func all_machines() -> Array:
	var out := []
	for p in working_parts():
		if Parts.def(p.t).role == "machine":
			out.append(["rig", p])
	for p in camp.parts:
		if Parts.def(p.t).role == "machine":
			out.append(["camp", p])
	return out

func cycle_recipe(p: Dictionary, step: int) -> void:
	var rs: Array = production.recipes_for(Parts.def(p.t).stats.get("machine_class", ""))
	if step == 0 or rs.is_empty():
		p["recipe"] = ""
		p["prog"] = 0.0
		if rs.is_empty() and step != 0:
			hud.toast("No recipes researched for this machine yet")
		return
	var ids: Array = rs.map(func(r): return r.id)
	var i: int = ids.find(p.get("recipe", ""))
	i = (i + step + ids.size()) % ids.size() if i >= 0 else (0 if step > 0 else ids.size() - 1)
	p["recipe"] = ids[i]
	p["prog"] = 0.0

const RIFLE_SHOULDER := Vector2(0, 0.33)
const RIFLE_LEN := 0.62
var rifle_flash := 0.0
func _fire_rifle() -> void:
	if rifle_cool > 0.0:
		return
	rifle_cool = 0.16
	var pp: Vector2 = sim.player_state().pos + RIFLE_SHOULDER   # shoulder height of the 1.44 m driver
	var d: Vector2 = (mouse_world() - pp).normalized()
	# from the muzzle of the drawn rifle, along it; the round falls on its way (aim a little high at range)
	combat.bullets.append({"pos": pp + d * RIFLE_LEN, "vel": d * 40.0 + Vector2(sim.player_state().vel), "life": 1.2, "own": true, "dmg": 1.0, "big": false, "target": null, "grav": false, "look": "tracer"})
	combat.fx.fire("tracer", pp + d * RIFLE_LEN, d, Vector2(sim.player_state().vel))
	rifle_flash = 0.05

# ---------------- save games ----------------
const RUNTIME_PART_KEYS := ["cool", "flash", "aim", "hit_t", "active", "ext", "len", "spin", "vl"]

## the player's game carries on where they left it: load the last save when the game starts
func _startup_load() -> void:
	if load_game():
		hud.toast("Welcome back: your last save is loaded")

func _open_title() -> void:
	for i in 4:
		await get_tree().process_frame   # let the world and the HUD lay out first
	title_hud(false)
	esc_menu.open_title()

## the HUD, toolbar and panels hide behind the title screen
func title_hud(on: bool) -> void:
	for n in [hud, toolbar, build_panel, dev_panel]:
		if n != null:
			n.visible = on and (n != dev_panel or dev_panel.visible)

## a new game: say what to do and where the help is (after the title screen, if it is up)
func _welcome() -> void:
	while esc_menu.visible:
		await get_tree().process_frame
	hud.toast("RustRig: the Ironroad runs east. Follow the goal under the map.", 9.0)
	hud.toast("A/D drive · E get out · B build · H shows every control", 9.0)

## saves on quit (window close), then quits
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not testing:
		save_game(true)
		get_tree().quit()

## start over: delete the save and reload the scene
## start over: the save goes, and the scene reloads into a fresh world. If the file can't be deleted (Windows keeps a
## file that is still open), it's moved aside instead, and the fresh start doesn't load any save regardless
func new_game() -> void:
	var abs_path := ProjectSettings.globalize_path(save_path)
	DirAccess.remove_absolute(abs_path)
	DirAccess.remove_absolute(abs_path + ".tmp")
	DirAccess.remove_absolute(abs_path + ".bak")
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(abs_path, abs_path + ".old_%d" % int(Time.get_unix_time_from_system()))
	fresh_start = true
	ng_carry = {}
	dev_carry = {}
	skip_title = true
	get_tree().paused = false
	var err := get_tree().reload_current_scene()
	if err != OK:
		fresh_start = false
		hud.toast("Couldn't restart (%s): quit and start the game again for a new world" % error_string(err), 8.0)

## `auto`: an autosave or save-on-quit, which works from any mode and stays quiet
func save_game(auto := false) -> void:
	if auto and _save_blocked:
		return
	if mode != "drive" and not auto:
		hud.toast("Board the rig and leave build mode to save")
		return
	if mode == "build" and auto:
		_key_event(KEY_B)                    # leave build mode so the rig is saved as built
	_autosave_t = 0.0
	var st: Dictionary = sim.vehicle_state()
	var ps := []
	for p in parts:
		var q: Dictionary = p.duplicate()
		for k in RUNTIME_PART_KEYS:
			q.erase(k)
		ps.append(q)
	var outs := []
	for o in combat.outposts:
		outs.append({"k": o.k, "hp": o.hp, "dead": o.dead})
	var bands := []
	for b in combat.bands:
		var q: Dictionary = b.duplicate()
		q.erase("members")
		if q.state == "engaged":
			q.state = "roam"
		bands.append(q)
	var allies := []
	for a in combat.allies:
		allies.append({"kind": a.kind, "pos": a.pos, "hp": a.hp})
	var data := {
		"version": SAVE_VERSION, "seed": world_seed, "parts": ps, "pos": st.pos, "angle": st.angle,
		"cargo": econ.cargo, "weightless": econ.weightless, "cargo_grid": inventory.to_save(), "pack": econ.pack, "fuel": econ.fuel, "stock": econ.stock,
		"tool": [tool_tier, tool_power, tool_name], "drone": [drone_tier, drone_power, drone.batt],
		"wrecks": wrecks.to_save(), "wreck_archive": wrecks.archive, "wreck_next_x": wrecks.next_x, "stash_next_x": wrecks.stash_next_x, "pileup_next_x": wrecks.pileup_next_x, "pileups": wrecks.pileups, "gates": gates, "gate_next_x": gate_next_x,
		"outposts": outs, "bands": bands, "band_next_x": combat.band_next_x, "allies": allies, "revenge_t": combat.revenge_t, "enc_t": combat._enc_t,
		"terrain": sim.export_terrain(), "terrain_gen": TERRAIN_GEN, "player_hp": player_hp,
		"research": research.to_save(), "camp": _camp_for_save(),
		"bridges": bridges.map(func(br): return {"part": br.part, "t": br.t, "a": br.a, "b": br.b}), "lost_parts": lost_parts, "road_log": road_log.to_save(), "road_map": road_map.to_save(), "facing": facing, "warlords": combat.warlords_spawned.keys(), "trade": trade.to_save(), "story": story.to_save(), "cities": city.to_save(), "roadside": roadside.to_save(), "hitch": hitch.to_save(), "ballast": ballast, "suspension": suspension, "drivetrain": drivetrain, "welds": welds, "frame": frame, "last_rig": last_rig, "ng_level": ng_level,
	}
	# write a temp file and swap it in, so a crash mid-save never leaves a broken save behind
	var tmp := save_path + ".tmp"
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		hud.toast("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(data)
	f.close()
	# a compressed file only writes on close and reports no write errors: read it back before it replaces anything
	if _save_problem(_read_save(tmp)) != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		hud.toast("Save failed: the file didn't read back (disk full?). The last save is untouched", 6.0)
		return
	# the save before this one stays as .bak: if the new file ever reads back bad, load_game falls back to it
	var abs_path := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path) and _save_problem(_read_save(save_path)) == "":   # only a good save becomes the .bak
		DirAccess.remove_absolute(abs_path + ".bak")
		DirAccess.rename_absolute(abs_path, abs_path + ".bak")
	elif FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(abs_path)
	var rerr := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path)
	if rerr != OK:
		DirAccess.rename_absolute(abs_path + ".bak", abs_path)
		hud.toast("Save failed: %s (the last save is untouched)" % error_string(rerr), 6.0)
		return
	_save_blocked = false
	if not auto:
		hud.toast("Game saved")

func _camp_for_save() -> Array:
	var out := []
	for p in camp.parts:
		var q: Dictionary = p.duplicate()
		q.erase("sid")
		out.append(q)
	return out

## "" when `data` is a save this version can load, else why not
func _save_problem(data) -> String:
	if typeof(data) != TYPE_DICTIONARY:
		return "the file is damaged"
	var v: int = int(data.get("version", 0))
	if v > SAVE_VERSION:
		return "it is from a newer version of RustRig"
	if v < SAVE_MIN_VERSION:
		return "it is from a much older version"
	for k in SAVE_REQUIRED:
		if not data.has(k):
			return "it is missing its %s" % k
	if typeof(data.parts) != TYPE_ARRAY or data.parts.is_empty():
		return "it has no rig"
	return ""

func _read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var d = f.get_var()
	f.close()
	return d

func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		hud.toast("No save game yet (F5 saves)")
		return false
	var data = _read_save(save_path)
	var why := _save_problem(data)
	if why == "the file is damaged" and _save_problem(_read_save(save_path + ".bak")) == "":
		# the newest save reads back bad: the one before it is fine, so load that (the bad one is kept aside below)
		var bad := ProjectSettings.globalize_path(save_path) + ".unreadable"
		DirAccess.remove_absolute(bad)
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), bad)
		data = _read_save(save_path + ".bak")
		why = ""
		hud.toast("The last save was damaged: loaded the one before it", 8.0)
	if why != "":
		# keep the file aside so nothing is lost, and let the next save start clean
		var bak := ProjectSettings.globalize_path(save_path) + ".unreadable"
		DirAccess.remove_absolute(bak)
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), bak)
		hud.toast("Can't load the save (%s). It was kept as %s" % [why, bak.get_file()], 8.0)
		return false
	# retired parts become their replacements (steam engines -> scrap diesels), anywhere in the save; a save from the
	# steam days had coal in the bunker and no diesel, so it gets a diesel ration to match, enough to keep driving
	var had_steam := "steam_engine" in JSON.stringify(data.get("parts", [])) + JSON.stringify(data.get("camp", []))
	data = Catalog.migrate(data)
	if had_steam and data.get("cargo", null) is Dictionary and int(data.cargo.get("diesel", 0)) == 0:
		data.cargo["diesel"] = clampi(int(data.cargo.get("coal", 0)), 10, 40)
	# parts the catalog no longer has are dropped (and anything that hung off them comes loose)
	var known: Array = data.parts.filter(func(p): return Catalog.parts.has(String(p.get("t", ""))))
	if known.size() != data.parts.size():
		hud.toast("%d part(s) from an older version were removed from the rig" % (data.parts.size() - known.size()), 6.0)
		data.parts = Parts.prune(known)
		if data.parts.is_empty():
			data.parts = Parts.starter()
			for p in data.parts:
				p["hp_left"] = Parts.def(p.t).hp
	if cmd_on:
		_toggle_command()
	# fresh world from the same seed, then replay the director's changes and the player's digging
	sim.remove_player()
	sim.remove_drone()
	sim.init_world(data.seed)
	world_seed = data.seed
	Wrecks.world_seed = world_seed
	sim_accum = 0.0
	sim.set_ore_table(Catalog.earth_ore_table() if MINING else [])
	for cx in chunk_nodes.keys():
		for n in chunk_nodes[cx]:
			n.queue_free()
	chunk_nodes.clear()
	gates = data.gates
	gate_next_x = data.gate_next_x
	for g in gates:
		sim.add_gate(g.x, g.h)
	road_map.from_save(data.get("road_map", {}))
	road_map.apply_grades()   # the highways you took, before the dug chunks go back over them
	combat.drones.clear()
	combat.raiders.clear()
	combat.bullets.clear()
	combat.charges.clear()
	combat.allies.clear()
	combat.outposts.clear()
	combat._outpost_k_done = -1
	for o in data.outposts:
		var op: Dictionary = combat.outpost_for(o.k)
		op.hp = o.hp
		op.dead = o.dead
		op.warned = true
		combat.outposts.append(op)
	combat.bands = data.bands
	for b in combat.bands:
		b["members"] = []
	combat.band_next_x = data.band_next_x
	combat.revenge_t = float(data.get("revenge_t", -1.0))   # a pending revenge squad survives a reload
	if data.has("enc_t"):
		combat._enc_t = float(data.enc_t)
	for a in data.allies:
		var al: Dictionary = combat.make_ally(a.kind, a.pos)
		al.hp = a.hp
	# saves from an older terrain generator keep everything but their dug chunks, which would not match the new land
	if int(data.get("terrain_gen", 1)) == TERRAIN_GEN:
		sim.import_terrain(data.terrain)
	else:
		hud.toast("This save predates the new world generator: your rig and progress carry over onto fresh terrain.", 8.0)
	wrecks.list = data.wrecks
	wrecks.archive = data.get("wreck_archive", {})
	wrecks.next_x = data.wreck_next_x
	wrecks.stash_next_x = float(data.get("stash_next_x", wrecks.next_x))
	wrecks.pileup_next_x = float(data.get("pileup_next_x", maxf(900.0, wrecks.next_x)))
	wrecks.pileups = data.get("pileups", [])
	econ.cargo = data.cargo
	# the dev panel's +500 of every material (hundreds of kinds) drives as if empty, older saves too
	econ.weightless = bool(data.get("weightless", econ.cargo.size() > 120))
	inventory.from_save(data.get("cargo_grid", []))
	econ.pack = data.pack
	econ.fuel = data.fuel
	econ.stock = data.stock
	tool_tier = data.tool[0]
	tool_power = data.tool[1]
	tool_name = data.tool[2]
	drone_tier = data.drone[0]
	drone_power = data.drone[1]
	drone.batt = data.drone[2]
	drone.state = "docked"
	drone.hold = {}
	player_hp = data.player_hp
	research.from_save(data.research)
	camp.parts = []
	for cp in data.camp:
		_add_camp_part(cp)
	parts = data.parts
	for br in bridges:
		sim.remove_static(br.sid)
	bridges = []
	lost_parts = data.get("lost_parts", [])
	last_rig = data.get("last_rig", {})
	ballast = float(data.get("ballast", 0.0))
	welds = data.get("welds", []).filter(func(w): return Catalog.parts.has(String(w.get("t", ""))))
	frame = data.get("frame", FrameRig.empty())
	frame["drive"] = frame.get("drive", [])   # saves from before the driveline
	ensure_steering()   # saves from before steering wheels: one goes where the cab is
	suspension = data.get("suspension", {"stiff": 1.0, "damp": 1.0, "lift": 0.0})
	if susp_widget != null:
		susp_widget.load_values(suspension, false)
	apply_suspension()
	drivetrain = data.get("drivetrain", {"low": false, "awd": true, "auto": true})
	apply_drivetrain()
	ng_level = int(data.get("ng_level", 0))
	trade.from_save(data.get("trade", {}))
	story.from_save(data.get("story", {}))
	city.from_save(data.get("cities", {}))
	roadside.from_save(data.get("roadside", {}))
	hitch.from_save(data.get("hitch", {}))
	combat.warlords_spawned = {}
	for i in data.get("warlords", []):
		combat.warlords_spawned[int(i)] = true
	road_log = RoadLog.new()
	road_log.main = self
	road_log.from_save(data.get("road_log", {}))
	for br in data.get("bridges", []):
		var q: Dictionary = br.duplicate()
		q["sid"] = sim.add_static_plank(q.a, q.b, 0.12)
		bridges.append(q)
	mode = "drive"
	econ.update_stats(working_parts())
	facing = float(data.get("facing", 1.0))
	sim.set_facing(facing)
	sim.build_vehicle(_sim_parts(), data.pos, data.angle)
	hud.toast("Game loaded")
	return true

# ---------------- drill arm and ladders ----------------
func _ladder_at(w: Vector2) -> bool:
	var st: Dictionary = sim.vehicle_state()
	if st.is_empty():
		return false
	var local: Vector2 = (w - st.pos).rotated(-st.angle)
	var i := _part_at(int(round(local.x / PG)), int(round(local.y / PG)))
	return i >= 0 and parts[i].t == "ladder"

## every drill on the rig: on the grid, or welded on anywhere (a welded drill swings its arm out from where it sits,
## behind it, or ahead of it when flipped)
func drill_arms() -> Array:
	return working_parts().filter(func(p): return Parts.def(p.t).role == "drill")

## which way a drill's arm swings out: -1 behind (grid drills, unflipped welds), +1 ahead (a flipped weld)
static func drill_dir(p: Dictionary) -> float:
	return 1.0 if p.has("a") and p.get("flip", false) else -1.0

func _toggle_drill() -> void:
	var arms: Array = drill_arms()
	if arms.is_empty():
		hud.toast("No drill fitted: build one at the very back of the rig (B)")
		return
	var on: bool = not arms.any(func(p): return p.get("active", false))
	for p in arms:
		p["active"] = on
	# drilling sets the parking brake and plants the outriggers; packing the drill away lets the brake off again
	drivetrain["park"] = on
	hud.toast("Drill deploying: parking brake on, outriggers down" if on else "Drill packing away: outriggers up, parking brake off")

func arm_tip(st: Dictionary, p: Dictionary) -> Vector2:
	var e: float = p.get("ext", 0.0)
	return st.pos + (Parts.drill_geom(p).tip as Vector2).rotated(st.angle)

func _update_drills(dt: float, st: Dictionary) -> void:
	if st.is_empty():
		return
	for p in drill_arms():
		var dd: Dictionary = Parts.def(p.t)
		p["ext"] = p.get("ext", 0.0)
		p["len"] = p.get("len", 0.0)
		if p.get("active", false):
			if dd.power_kw < 0.0 and production.site_power.rig.ratio <= 0.0 and production.site_power.rig.demand > 0.0:
				if frame_count % 120 == 0:
					hud.toast("Drill needs power: an engine with fuel")
				continue
			if p.ext < 1.0:
				if absf(st.vel.x) < 0.6 or p.ext > 0.0:
					p.ext = minf(1.0, p.ext + dt * 1.1)
				continue
			var t: Vector2 = arm_tip(st, p)
			var bit := Vector2(t.x, t.y - p.len - float(Parts.drill_geom(p).bit_len))   # the bottom of the hanging auger
			sim.reveal(bit, 1.7)
			var got: Dictionary = sim.dig(bit, 0.6, dt * 14.0 * clampf(dd.drill_rate / 0.4, 0.3, 3.0) * maxf(0.2, production.site_power.rig.ratio) * GameTune.g("mining_speed"), dd.drill_tier)
			got.erase("dirt")
			if not got.is_empty():
				note_items(got, true)
				var left: Dictionary = econ.add_cargo(got)
				for k in got:
					if got[k] - left.get(k, 0) > 0:
						hud.toast("+%d %s (drill)" % [got[k] - left.get(k, 0), Catalog.item_name(k)])
			p["spin"] = p.get("spin", 0.0) + dt * 14.0
			if not sim.is_solid(bit + Vector2(0, -0.2)) and p.len < SHAFT_MAX:
				p.len = minf(SHAFT_MAX, p.len + dt * 2.2)
		else:
			if p.len > 0.0:
				p.len = maxf(0.0, p.len - dt * 9.0)
			else:
				p.ext = maxf(0.0, p.ext - dt * 1.4)

# ---------------- excavator buckets and dozer blades ----------------
## a bucket or blade digs where its working edge moves through the ground: buckets keep what they cut
## (into cargo), dozer blades shove soil aside
func _update_diggers(dt: float, st: Dictionary) -> void:
	if st.is_empty() or dt <= 0.0:
		return
	for i in parts.size():
		var p: Dictionary = parts[i]
		var d := Parts.def(p.t)
		if d.role != "digger":
			continue
		var xf: Array = body_xf(st, part_body[i] if i < part_body.size() else 0)
		var sz: Vector2i = Parts.dims(p)
		var edge_local: Vector2 = Parts.center(p) + (Vector2(sz.x * PG * 0.5 + 0.1, -sz.y * PG * 0.3) if d.dozer else Vector2(0, -sz.y * PG * 0.5))
		var edge: Vector2 = xf[0] + edge_local.rotated(xf[1])
		var prev: Vector2 = p.get("edge_prev", edge)
		p["edge_prev"] = edge
		dig_edge(i, edge, edge.distance_to(prev) / dt, dt)

## one digging step for bucket/blade i at its working edge moving at `speed`; returns what went into cargo
func dig_edge(i: int, edge: Vector2, speed: float, dt: float) -> Dictionary:
	var d := Parts.def(parts[i].t)
	if speed < 0.3 or not sim.is_solid(edge):
		return {}
	var got: Dictionary = sim.dig(edge, d.dig_r, dt * 10.0 * minf(speed, 3.0) * GameTune.g("mining_speed"), d.dig_tier)
	if d.dozer:
		return {}
	got.erase("dirt")
	if not got.is_empty():
		note_items(got, true)
		var left: Dictionary = econ.add_cargo(got)
		if not left.is_empty() and frame_count % 120 == 0:
			hud.toast("Cargo full: the bucket is spilling")
	return got

# ---------------- command mode ----------------
## time slows to 0.3x and the camera pulls back; drag to select combat drones, right-click to order
func _toggle_command() -> void:
	cmd_on = not cmd_on
	Engine.time_scale = 0.3 if cmd_on else 1.0
	camera.zoom = Vector2(0.42, 0.42) if cmd_on else Vector2.ONE
	cmd_drag = null
	craft_open = false
	dump_open = false
	if cmd_on:
		hud.toast("Command mode: drag to select, right-click to order. N drone, X turret, C select all")

func _command_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Z, KEY_ESCAPE: _toggle_command()
			KEY_N: cmd_build_drone()
			KEY_X: cmd_deploy_turret(mouse_world())
			KEY_C:
				for a in combat.allies:
					a.sel = a.kind == "drone"
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				cmd_drag = event.position
			elif cmd_drag != null:
				cmd_select(cmd_drag, event.position, event.shift_pressed)
				cmd_drag = null
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			cmd_order(mouse_world())

func cmd_select(a0: Vector2, a1: Vector2, add: bool) -> void:
	var ds: Array = combat.allies.filter(func(a): return a.kind == "drone")
	var picked := []
	if absf(a1.x - a0.x) < 6.0 and absf(a1.y - a0.y) < 6.0:
		var best = null
		var bd := 24.0
		for a in ds:
			var d: float = world_to_screen(a.pos).distance_to(a0)
			if d < bd:
				bd = d
				best = a
		if best != null:
			picked = [best]
	else:
		var r := Rect2(a0, a1 - a0).abs()
		picked = ds.filter(func(a): return r.has_point(world_to_screen(a.pos)))
	if not add:
		for a in combat.allies:
			a.sel = false
	for a in picked:
		a.sel = true

func cmd_order(w: Vector2) -> void:
	var sel: Array = combat.allies.filter(func(a): return a.sel and a.kind == "drone")
	if sel.is_empty():
		hud.toast("Select combat drones first: drag a box, or C for all")
		return
	var target = null
	for q in combat._targets():
		var e: Dictionary = q.ref
		var rr: float = 1.4 if e.has("type") else (1.8 if e.has("wheels") else 3.4)
		if q.pos.distance_to(w) < rr:
			target = e
			break
	var n: int = sel.size()
	var lbl := "%d drone%s" % [n, "s" if n > 1 else ""]
	if target != null:
		for a in sel:
			a.order = {"type": "attack", "target": target}
		hud.toast(lbl + ": attack")
	elif w.distance_to(sim.vehicle_state().com) < 3.0:
		for a in sel:
			a.order = {"type": "escort"}
		hud.toast(lbl + ": escort the rig")
	else:
		var gy: float = sim.ground_below(w.x, w.y, 60.0)
		for i in n:
			sel[i].order = {"type": "move", "at": Vector2(w.x + (i - (n - 1) / 2.0) * 1.6, maxf(w.y, gy + 2.0))}
		hud.toast(lbl + ": move")

func cmd_build_drone() -> void:
	if combat.allies.filter(func(a): return a.kind == "drone").size() >= 8:
		hud.toast("Combat drone limit reached (8)")
		return
	if not econ.affordable(ALLY_DRONE_COST):
		hud.toast("Combat drone needs 18 iron + 10 copper plate")
		return
	for k in ALLY_DRONE_COST:
		econ.cargo[k] -= ALLY_DRONE_COST[k]
	combat.make_ally("drone", sim.vehicle_state().com + Vector2(0, 2))
	hud.toast("Combat drone built")

func cmd_deploy_turret(w: Vector2) -> void:
	if combat.allies.filter(func(a): return a.kind == "turret").size() >= 6:
		hud.toast("Turret limit reached (6)")
		return
	if w.distance_to(sim.vehicle_state().com) > 28.0:
		hud.toast("Turrets deploy within 28 m of the rig")
		return
	var gy: float = sim.ground_below(w.x, w.y + 1.0, 60.0)
	if gy <= w.y + 1.0 - 60.0:
		hud.toast("No ground there")
		return
	if not econ.affordable(ALLY_TURRET_COST):
		hud.toast("Turret needs 20 iron + 8 copper plate")
		return
	for k in ALLY_TURRET_COST:
		econ.cargo[k] -= ALLY_TURRET_COST[k]
	combat.make_ally("turret", Vector2(w.x, gy + 0.15))
	hud.toast("Turret deployed")

# ---------------- salvage and dumping ----------------
func _salvage_tick(dt: float, holding: bool) -> void:
	if not holding or mode != "foot":
		salvage_t = 0.0
		return
	var w: Dictionary = wrecks.nearest(sim.player_state().pos)
	if w.is_empty():
		salvage_t = 0.0
		return
	salvage_t += dt
	if salvage_t < Wrecks.SALVAGE_TIME:
		return
	salvage_t = 0.0
	var stuck: bool = Wrecks.mats_total(w) > 0 and w.get("_full_at", -1) == Wrecks.mats_total(w)
	if Wrecks.mats_total(w) > 0 and not (stuck and not w.parts.is_empty()):
		note_items(w.mats)
		var left: Dictionary = econ.add_cargo(w.mats)
		var got := []
		for k in w.mats:
			var n: int = w.mats[k] - left.get(k, 0)
			if n > 0:
				got.append("+%d %s" % [n, Catalog.item_name(k)])
		w.mats = left
		if got.is_empty():
			# nothing more fits: say what is left and why, and let the next pull take the wreck's part instead
			w["_full_at"] = Wrecks.mats_total(w)
			var why := []
			for k in left:
				why.append("%d %s" % [int(left[k]), Catalog.item_name(k)])
			var fl: bool = left.keys().any(func(k): return Catalog.is_fluid(k))
			hud.toast("No room for %s%s%s" % [", ".join(why), " (fluids need tank room)" if fl else " (cargo full: dump some with J)", "; keep holding F for the part" if not w.parts.is_empty() else ""], 5.0)
		else:
			hud.toast(("Picked up: " if w.kind == "pile" else "Salvaged: ") + ", ".join(got))
			if w.kind != "pile":
				road_log.count("salvaged")
	else:
		var it: Dictionary = w.parts.pop_back()
		if w.kind == "derelict":
			Derelicts.part_taken(w, it)   # off the abandoned rig's layout too
		econ.stock.append(it)
		road_log.count("salvaged")
		part_found(String(it.t), int(it.get("stars", 1)))
	if not Wrecks.has_loot(w):
		hud.toast("Wreck stripped")
		if w.kind in ["field", "raider", "outpost", "cache", "warlord"]:
			road_map.wreck_chart(w)

## leave exactly n of item k on the ground behind the rig, as a pile (the cargo grid's DUMP)
func dump_n(k: String, n: int) -> void:
	n = mini(n, int(econ.cargo.get(k, 0)))
	if n <= 0:
		return
	econ.cargo[k] = int(econ.cargo.get(k, 0)) - n
	var st: Dictionary = sim.vehicle_state()
	var x: float = st.com.x - 2.0 * signf(st.vel.x if absf(st.vel.x) > 0.3 else 1.0)
	wrecks.add(x, "pile", [], {k: n})
	hud.toast("Dumped %d %s (pile left behind)" % [n, Catalog.item_name(k)])

## on foot (V): tip the stone out of your pack where you stand, a pile you can pick up again; SHIFT+V tips out all the
## ore and stone (the dirt for building and the charges stay)
func dump_pack(everything: bool) -> void:
	var out := {}
	for k in econ.pack.keys():
		if k == "dirt" or k == "charges" or int(econ.pack[k]) <= 0:
			continue
		if everything or Catalog.BASE_ROCK.has(k):
			out[k] = int(econ.pack[k])
			econ.pack[k] = 0
	if out.is_empty():
		hud.toast("Nothing to dump" if everything else "No stone in your pack (SHIFT+V dumps all of it)")
		return
	var ps: Dictionary = sim.player_state()
	wrecks.add(float(ps.pos.x) - 0.6 * signf(vehicle_view._facing if vehicle_view._facing != 0.0 else 1.0), "pile", [], out)
	var n := 0
	for k in out:
		n += int(out[k])
	hud.toast("Dumped %d %s from your pack" % [n, "stone" if not everything else "ore and stone"])
	if sfx != null:
		sfx.play("dig_grind", 0.5, 0.1)

func _dump(k: String, all: bool) -> void:
	var n: int = econ.dump(k, all)
	if n <= 0:
		hud.toast("No %s to dump" % Catalog.item_name(k))
		return
	var st: Dictionary = sim.vehicle_state()
	var x: float = st.com.x - 2.0 * signf(st.vel.x if absf(st.vel.x) > 0.3 else 1.0)
	wrecks.add(x, "pile", [], {k: n})
	hud.toast("Dumped %d %s (pile left behind)" % [n, Catalog.item_name(k)])

# ---------------- mining drone ----------------
func _bay_world(st: Dictionary) -> Vector2:
	for p in working_parts():
		if Parts.def(p.t).role == "dronebay":
			return st.pos + (Parts.mount_center(p) + Vector2(0, 0.45)).rotated(st.angle)
	return Vector2.INF

func _drone_bmax() -> float:
	return 100.0 + 60.0 * econ.stats.get("batteries", 0) + drone_spec().batt

## the carried drone, as the drone parts on the rig make it: the best frame sets its speed, ore hold and how many
## modules it can take (the first ones on the rig); modules add drill tier and rate, laser reach, repair speed, hold,
## battery, a ground scanner and guns; a brain flies it on its own (mine the nearest seen ore, mend the rig, come
## home when full). With no drone parts it is the stock mining drone.
func drone_spec() -> Dictionary:
	var s := {"speed": DRONE_SPEED, "cap": DRONE_CAP, "reach": DRONE_REACH, "tier": drone_tier, "power": drone_power,
		"repair": 1.0, "batt": 0.0, "scan": 0.0, "gun": {}, "brain": "", "frame": "", "slots": 2, "move": 0, "weld": 0.0}
	var best_frame := {}
	for p in working_parts():
		var d := Parts.def(p.t)
		if d.role == "drone_frame" and (best_frame.is_empty() or int(d.stats.get("module_slots", 1)) > int(best_frame.stats.get("module_slots", 1))):
			best_frame = d
		if d.role == "drone_brain" and (s.brain == "" or String(p.t) > s.brain):
			s.brain = String(p.t)
	if not best_frame.is_empty():
		var st: Dictionary = best_frame.stats
		s.frame = best_frame.id
		s.slots = int(st.get("module_slots", 1))
		s.speed = clampf(9.0 - float(st.get("payload_kg", 40.0)) / 120.0, 4.5, 9.0) * (1.25 if st.get("mobility", "") == "fly_vacuum" else 1.0)
		s.cap = DRONE_CAP + int(float(st.get("payload_kg", 0.0)) / 10.0)
		s.batt = float(st.get("endurance_min", 20.0)) * 2.0
		s.move = {"crawl": 1, "walk": 2, "swim": 3}.get(String(st.get("mobility", "fly")), 0)
	var used := 0
	for p in working_parts():
		var d := Parts.def(p.t)
		if d.role != "drone_mod" or used >= s.slots:
			continue
		used += 1
		var st: Dictionary = d.stats
		if st.has("max_hardness"):
			s.tier = maxf(s.tier, float(st.max_hardness))
			s.power = maxf(s.power, drone_power * (1.0 + float(st.get("dig_rate_m3_min", 0.05)) * 20.0))
			s.cap += int(float(st.get("ore_hold_kg", 0.0)) / 5.0)
		if st.has("range_m") and st.has("dig_rate_m3_min"):
			s.reach = maxf(s.reach, float(st.range_m) * 0.6)
		if st.has("repair_hp_s"):
			s.repair = maxf(s.repair, float(st.repair_hp_s) / 5.0)
		if st.has("capacity_kg"):
			s.cap += int(float(st.capacity_kg) / 5.0)
		if st.has("capacity_kwh"):
			s.batt += float(st.capacity_kwh) * 40.0
		if st.get("builds_blueprint", false):
			s.weld = float(st.get("place_rate_cells_s", 0.5))
		if st.has("gpr_depth_m"):
			s.scan = maxf(s.scan, float(st.gpr_depth_m) * 0.25)
		if st.has("dps") or st.has("damage_each"):
			s.gun = {"dmg": float(st.get("dps", 0.0)) * 0.4 * DMG_GUN if st.has("dps") else float(st.damage_each) * 0.012, "cool": 0.4 if st.has("dps") else 1.6, "range": 16.0}
	return s

func _toggle_drone() -> void:
	if mode == "build":
		return
	var st: Dictionary = sim.vehicle_state()
	if drone.state == "docked":
		var bp: Vector2 = _bay_world(st)
		if bp == Vector2.INF:
			hud.toast("Build a drone bay first (B)")
			return
		if drone.batt < 15.0:
			hud.toast("Drone battery charging: %d%%" % int(drone.batt / _drone_bmax() * 100))
			return
		sim.spawn_drone(bp + Vector2(0, 0.4))
		road_log.count("drones")
		drone.prev = mode
		if drone_spec().brain != "" and not autotest:
			drone.state = "auto"
			drone["task"] = {}
			hud.toast("Drone out on its own: mining seen ore near the rig (Q recalls)")
			return
		drone.state = "out"
		mode = "drone"
		var mv: int = drone_spec().move
		hud.toast(["Drone out: WASD fly", "Crawler out: A/D crawl, it clings to rock", "Walker drone out: A/D walk, W hops", "Swimmer out: WASD in water"][mv] + ", LMB mine, RMB repair, Q recall")
	elif drone.state == "auto":
		drone.state = "returning"
		hud.toast("Drone recalled")
	elif drone.state == "out":
		drone.state = "returning"
		mode = drone.prev

func _drone_update(dt: float) -> void:
	drone.beam = null
	drone.rbeam = null
	var st: Dictionary = sim.vehicle_state()
	if drone.state == "docked":
		drone.batt = minf(_drone_bmax(), drone.batt + dt * 4.0)
		return
	var ds: Dictionary = sim.drone_state()
	if ds.is_empty():
		drone.state = "docked"
		return
	var bp: Vector2 = _bay_world(st)
	if bp == Vector2.INF:
		bp = st.com
	var dp: Vector2 = ds.pos
	if drone.state == "returning":
		sim.set_drone_mode(0)   # ground and water drones are winched back aboard
		var to: Vector2 = bp - dp
		sim.set_drone_velocity(to.normalized() * minf(8.0, to.length() * 3.0 + 1.0))
		drone.batt = maxf(0.0, drone.batt - dt * 0.3)
		if to.length() < 0.9:
			_dock_drone()
		return
	var spec := drone_spec()
	sim.set_drone_mode(spec.move)
	if spec.scan > 0.0 and frame_count % 20 == 0:
		sim.reveal(dp, spec.scan)
	if not spec.gun.is_empty():
		drone["gun_cool"] = drone.get("gun_cool", 0.0) - dt
		var ne: Dictionary = combat.nearest_enemy(dp, spec.gun.range)
		if not ne.is_empty() and drone.gun_cool <= 0.0:
			drone.gun_cool = spec.gun.cool
			combat._shoot(dp + Vector2(0, -0.15), (ne.pos - dp).normalized() * 30.0, 0.9, true, spec.gun.dmg)
	if drone.state == "auto":
		_drone_auto(dt, dp, bp, st, spec)
		return
	# flying under player control
	var dir := Vector2(_key(KEY_D) - _key(KEY_A), _key(KEY_W) - _key(KEY_S))
	if autotest:
		dir = test_log.get("drone_dir", Vector2.ZERO)
	var want: Vector2 = dir.normalized() * spec.speed
	if dp.distance_to(bp) > drone_range():
		want = (bp - dp).normalized() * spec.speed
	sim.set_drone_velocity(want)
	drone.batt = maxf(0.0, drone.batt - dt * 0.5)
	if not autotest:
		var w: Vector2 = mouse_world()
		if world_held(MOUSE_BUTTON_LEFT):
			drone_mine(w, dt)
		elif world_held(MOUSE_BUTTON_RIGHT):
			drone_repair(w, dt)
	if drone.batt <= 8.0:
		drone.state = "returning"
		mode = drone.prev
		hud.toast("Drone battery low, returning")

## the drone brain: mend the rig first if it has a repair arm and the rig is hurt, else fly to the nearest seen ore
## near the rig and mine it (boring through whatever is in the way), else hover over the rig; home when the hold is
## full or the battery low
func _drone_auto(dt: float, dp: Vector2, bp: Vector2, st: Dictionary, spec: Dictionary) -> void:
	drone.batt = maxf(0.0, drone.batt - dt * 0.4)
	if drone.batt <= 20.0 or Economy.ore_count(drone.hold) >= spec.cap:
		drone.state = "returning"
		hud.toast("Drone heading home: " + ("battery low" if drone.batt <= 20.0 else "hold full"))
		return
	var task: Dictionary = drone.get("task", {})
	drone["task_t"] = drone.get("task_t", 0.0) - dt
	if drone.task_t <= 0.0:
		drone.task_t = 0.5
		task = {}
		if spec.repair > 1.0 and econ.cargo.get("scrap_plate", 0) > 0:
			for i in parts.size():
				var q: Dictionary = parts[i]
				if Parts.def(q.t).role != "cockpit" and q.get("hp_left", 0.0) < Parts.def(q.t).hp * 0.8:
					task = {"kind": "repair", "at": _part_world(st, i)}
					break
		if task.is_empty():
			var ore: Vector2 = sim.find_ore(st.com, minf(drone_range(), 16.0))
			if not is_nan(ore.x):
				task = {"kind": "mine", "at": ore}
		drone.task = task
	var goal: Vector2 = st.com + Vector2(0, 4.0)
	if not task.is_empty():
		goal = task.at + Vector2(0, 0.6)
	var to: Vector2 = goal - dp
	sim.set_drone_velocity(to.normalized() * minf(spec.speed, to.length() * 2.5))
	if task.is_empty():
		return
	var d: float = dp.distance_to(task.at)
	if task.kind == "repair":
		if d < spec.reach:
			drone_repair(task.at, dt)
	elif d < spec.reach:
		drone_mine(task.at, dt)
	elif ds_speed(dp) < 0.6:
		drone_mine(dp + (task.at - dp).normalized() * spec.reach * 0.8, dt)   # blocked: bore toward it

var _ds_last := Vector2.ZERO
func ds_speed(dp: Vector2) -> float:
	var v := dp.distance_to(_ds_last) * 60.0
	_ds_last = dp
	return v

func drone_mine(w: Vector2, dt: float) -> void:
	var dp: Vector2 = sim.drone_state().pos
	var spec := drone_spec()
	if dp.distance_to(w) > spec.reach or drone.batt <= 0.0:
		return
	drone.beam = w
	sfx.play("laser", 0.3, 0.3)
	drone.batt -= dt * 2.0
	var got: Dictionary = sim.dig(w, 0.4, dt * spec.power * GameTune.g("mining_speed"), spec.tier)
	for k in got:
		if k == "dirt":
			continue
		var room: int = spec.cap - Economy.ore_count(drone.hold)
		var n: int = mini(got[k], room)
		if n > 0:
			note_items({k: n}, true)
			drone.hold[k] = drone.hold.get(k, 0) + n
			hud.toast("+%d %s (drone)" % [n, Catalog.item_name(k)])
		if n < got[k]:
			hud.toast("Drone hold full, recall it (Q)")

## repair beam: aims at the damaged part nearest the cursor, so other parts in the way do not block it
func drone_repair(w: Vector2, dt: float) -> void:
	var dp: Vector2 = sim.drone_state().pos
	if dp.distance_to(w) > drone_spec().reach + 0.2 or drone.batt <= 0.0:
		return
	var st: Dictionary = sim.vehicle_state()
	var best := -1
	var bd := 0.85
	for i in parts.size():
		var q: Dictionary = parts[i]
		if Parts.def(q.t).role == "cockpit" or q.get("hp_left", 0.0) >= Parts.def(q.t).hp:
			continue
		var d: float = _part_world(st, i).distance_to(w)
		if d < bd:
			bd = d
			best = i
	drone.rbeam = w if best < 0 else _part_world(st, best)
	if best < 0:
		return
	if econ.cargo.get("scrap_plate", 0) <= 0:
		if frame_count % 90 == 0:
			hud.toast("Repairs need scrap plate in cargo")
		return
	var q: Dictionary = parts[best]
	var heal: float = minf(dt * REPAIR_RATE * drone_spec().repair, Parts.def(q.t).hp - q.hp_left)
	q.hp_left += heal
	drone.repair_acc += heal
	while drone.repair_acc >= REPAIR_HP_PER_IRON and econ.cargo.get("scrap_plate", 0) > 0:
		drone.repair_acc -= REPAIR_HP_PER_IRON
		econ.cargo.scrap_plate -= 1
	drone.batt -= dt * 1.5
	if q.hp_left >= Parts.def(q.t).hp:
		hud.toast(Parts.def(q.t).name + " repaired")

func _part_world(st: Dictionary, i: int) -> Vector2:
	var q: Dictionary = parts[i]
	if Parts.is_wheel(q.t):
		for wh in st.wheels:
			if src_of(wh.part) == i:
				return wh.pos
	var xf: Array = body_xf(st, part_body[i] if i < part_body.size() else 0)
	return xf[0] + Parts.center(q).rotated(xf[1])

func _dock_drone() -> void:
	sim.remove_drone()
	drone.state = "docked"
	var left: Dictionary = econ.add_cargo(drone.hold)
	var moved: int = Economy.ore_count(drone.hold) - Economy.ore_count(left)
	drone.hold = left
	if moved > 0:
		hud.toast("Drone unloaded %d ore into cargo" % moved)
	if mode == "drone":
		mode = drone.prev

# ---------------- actuators ----------------
func _fire_winch() -> void:
	var st: Dictionary = sim.vehicle_state()
	var ws: Array = st.get("winches", [])
	if ws.is_empty():
		hud.toast("No winch fitted")
		return
	winch_sel = mini(winch_sel, ws.size() - 1)
	var w: Dictionary = ws[winch_sel]
	if w.attached:
		sim.winch_release(w.part)
		hud.toast("Winch released")
		return
	# trace the cable from the winch toward the cursor; hook the first roadside tree or boulder or solid ground it
	# meets (a tractor beam reaches
	# further but only locks onto loads, through the ground)
	var src: int = src_of(w.part)
	var wd: Dictionary = Parts.def(parts[src].t) if src >= 0 else {}
	var beam: bool = wd.get("role", "") == "tractor"
	var reach: float = maxf(WINCH_RANGE, wd.get("reach", 0.0)) if beam else WINCH_RANGE
	if beam and production.site_power.rig.supply <= 0.0:
		hud.toast("The tractor beam needs power")
		return
	var o: Vector2 = w.origin
	var dir: Vector2 = (mouse_world() - o).normalized()
	var d := 0.6
	while d < reach:
		var p: Vector2 = o + dir * d
		var ld: Dictionary = wrecks.load_at(p, 0.6 if beam else 0.0)
		if not ld.is_empty():
			sim.winch_attach_loose(w.part, ld.lid, p)
			sfx.play("winch", 0.8)
			hud.toast("%s a %d kg load at %.1f m" % ["Tractor beam locked onto" if beam else "Winch hooked", int(Wrecks.mass_of(ld)), d])
			return
		var what: String = foreground.anchor_at(p) if not beam and foreground != null else ""
		if what != "":
			# a roadside tree or boulder: the hook goes round it, a fixed point like the ground
			sim.winch_attach(w.part, p)
			sfx.play("winch", 0.8)
			hud.toast("Winch hooked a %s at %.1f m" % [what, d])
			return
		if sim.is_solid(p) and not beam:
			sim.winch_attach(w.part, p)
			sfx.play("winch", 0.8)
			hud.toast("Winch hooked %.1f m" % d)
			return
		d += 0.1
	hud.toast("Nothing to %s within %d m" % ["lock onto" if beam else "hook", int(reach)])

# ---------------- deployable bridges ----------------
## X lays the rig's bridge across the gap ahead (a solid deck from the front of the rig to the far ground) and folds
## it up again when the rig is back at it. Laid bridges stay in the world, and in save games, until collected.
var bridges: Array = []   # [{"part": part index, "t": id, "a": Vector2, "b": Vector2, "sid": static id}]

## first solid ground under x, searching down from from_y up to depth metres; NAN if none
func _ground_at(x: float, from_y: float, depth: float) -> float:
	var g: float = sim.ground_below(x, from_y, depth)
	return NAN if g <= from_y - depth + 0.01 else g

func toggle_bridge() -> String:
	var st: Dictionary = sim.vehicle_state()
	var idx := []
	for i in parts.size():
		if Parts.def(parts[i].t).role == "bridge":
			idx.append(i)
	if idx.is_empty():
		hud.toast("No deployable bridge fitted")
		return "none"
	# fold up a laid one the rig is at
	for br in bridges:
		var on: bool = st.com.x > minf(br.a.x, br.b.x) - 12.0 and st.com.x < maxf(br.a.x, br.b.x) + 12.0
		if on:
			sim.remove_static(br.sid)
			bridges.erase(br)
			for i in idx:
				if parts[i].get("laid", false) and parts[i].t == br.t:
					parts[i].erase("laid")
					break
			hud.toast("Bridge folded back onto the rig")
			return "collected"
	var free := idx.filter(func(i): return not parts[i].get("laid", false))
	if free.is_empty():
		var far: float = absf(bridges[0].a.x - st.com.x) if not bridges.is_empty() else 0.0
		hud.toast("The bridge is laid %d m away: go back to it to fold it up" % int(far))
		return "laid elsewhere"
	var i: int = free[0]
	var d := Parts.def(parts[i].t)
	var span: float = d.span
	var dir := -1.0 if st.vel.x < -0.5 else 1.0
	# the leading edge of the rig, and its lowest point
	var edge: float = -INF if dir > 0 else INF
	var low := INF
	for p in parts:
		var r: Rect2 = Parts.rig_rect(p)
		for c in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			var wpt: Vector2 = st.pos + c.rotated(st.angle)
			edge = maxf(edge, wpt.x) if dir > 0 else minf(edge, wpt.x)
			low = minf(low, wpt.y)
	var x0: float = edge - dir * 0.6
	var g0: float = _ground_at(x0, low + 1.5, 8.0)
	if is_nan(g0):
		g0 = low
	var x1: float = x0 + dir * span
	var g1: float = _ground_at(x1, maxf(g0, low) + 4.0, 14.0)
	if is_nan(g1):
		hud.toast("No far bank within %d m for the bridge" % int(span))
		return "no bank"
	if absf(g1 - g0) > span * 0.45:
		hud.toast("Too steep to bridge (%.1f m over %d m)" % [g1 - g0, int(span)])
		return "too steep"
	var a := Vector2(x0, g0 + 0.12)
	var b := Vector2(x1, g1 + 0.12)
	var sid: int = sim.add_static_plank(a, b, 0.12)
	parts[i]["laid"] = true
	bridges.append({"part": i, "t": parts[i].t, "a": a, "b": b, "sid": sid})
	hud.toast("Bridge laid: %d m deck (X again at it to fold it up)" % int(span))
	return "laid"

# ---------------- mines and smoke ----------------
## a mine layer drops a land mine behind the rig; it arms after its delay and goes off under a raider
func lay_mine() -> String:
	var st: Dictionary = sim.vehicle_state()
	for i in parts.size():
		var d := Parts.def(parts[i].t)
		if d.role != "mine_layer":
			continue
		if econ.cargo.get(d.ammo, 0) <= 0:
			hud.toast("Mine layer is empty: needs %s" % Catalog.item_name(d.ammo))
			return "empty"
		econ.cargo[d.ammo] -= 1
		var at: Vector2 = _part_world(st, i)
		var gy: float = sim.ground_below(at.x - 1.0, at.y, 10.0)
		combat.mines.append({"pos": Vector2(at.x - 1.0, gy + 0.1), "arm": d.arm_s, "dmg": d.mine_dmg})
		hud.toast("Mine laid (arms in %d s)" % int(d.arm_s))
		return "laid"
	hud.toast("No mine layer fitted")
	return "none"

## a smoke launcher wraps the rig in a cloud that enemies cannot aim through
func pop_smoke() -> String:
	var st: Dictionary = sim.vehicle_state()
	for i in parts.size():
		var d := Parts.def(parts[i].t)
		if d.role != "smoke":
			continue
		if econ.cargo.get(d.ammo, 0) <= 0:
			hud.toast("Smoke launcher is empty: needs %s" % Catalog.item_name(d.ammo))
			return "empty"
		econ.cargo[d.ammo] -= 1
		combat.smokes.append([st.com + Vector2(0, 1.0), 4.5, d.cloud_s])
		hud.toast("Smoke!")
		return "smoke"
	hud.toast("No smoke launcher fitted")
	return "none"

# ---------------- latching loads ----------------
## hooks, claws and magnets latch onto the nearest load in reach (within their rated load), or let go
func toggle_latch() -> String:
	var docked := dock_section()
	if docked != "":
		return docked
	var st: Dictionary = sim.vehicle_state()
	var grabs := []
	for i in parts.size():
		if Parts.def(parts[i].t).role == "grab":
			grabs.append(i)
	if grabs.is_empty():
		hud.toast("No hook, claw or magnet fitted")
		return "none"
	var any_held: bool = grabs.any(func(i): return parts[i].get("latched", false))
	if any_held:
		for i in grabs:
			sim.unlatch(sim_src.find(i))
			parts[i]["latched"] = false
		hud.toast("Load released")
		return "released"
	for i in grabs:
		var d: Dictionary = Parts.def(parts[i].t)
		var at: Vector2 = _part_world(st, i)
		var w: Dictionary = wrecks.load_at(at, d.grab_range + 0.3)
		if w.is_empty():
			continue
		if d.ferrous and not Wrecks.ferrous(w):
			hud.toast("The magnet only holds metal")
			return "not metal"
		if Wrecks.mass_of(w) > d.grab_kg:
			hud.toast("Too heavy: %d kg load, %s holds %d kg" % [int(Wrecks.mass_of(w)), d.name, int(d.grab_kg)])
			return "too heavy"
		if sim.latch(sim_src.find(i), w.lid):
			parts[i]["latched"] = true
			hud.toast("Latched a %d kg load" % int(Wrecks.mass_of(w)))
			return "latched"
	hud.toast("Nothing in reach to latch")
	return "nothing"

# ---------------- damage ----------------
func _apply_impacts() -> void:
	var events: Array = sim.take_impacts()
	if events.is_empty():
		return
	var broken := false
	for ev in events:
		if ev.kind == "winch_lost":
			hud.toast("Winch anchor gave way")
			continue
		if ev.kind == "ice_crack":
			if sim_time - float(get_meta("ice_toast", -99.0)) > 4.0:
				set_meta("ice_toast", sim_time)
				hud.toast("The ice CRACKS under the weight! Keep moving or get off the lake", 5.0)
			continue
		var i: int = src_of(ev.part)
		if i < 0 or i >= parts.size():
			continue
		var p: Dictionary = parts[i]
		var is_wheel: bool = Parts.def(p.t).has("wheel_r")
		var dmg := 0.0
		if ev.kind == "suspension":
			dmg = (ev.speed - 2.6) * 2.0 + ev.over * 14.0
		else:
			if sim_time - p.get("hit_t", -9.0) < HIT_COOLDOWN:
				continue
			var lim: float = WHEEL_HIT_MIN if is_wheel else BODY_HIT_MIN
			dmg = (ev.speed - lim) * (WHEEL_HIT_K if is_wheel else BODY_HIT_K)
		if dmg <= 0.0 or Parts.def(p.t).role == "cockpit":
			continue
		dmg = GameTune.taken(dmg * GameTune.g("crash_dmg"))
		if dmg <= 0.0:
			continue
		p["hit_t"] = sim_time
		if sfx != null:
			sfx.play("clang" if not is_wheel and dmg > 3.0 else "thud", clampf(dmg / 6.0, 0.25, 1.0), 0.08)
		p["hp_left"] = p.get("hp_left", Parts.def(p.t).hp) - dmg
		if p.hp_left <= 0.0:
			broken = true
	if broken:
		_break_parts()

## remove destroyed parts; whatever no longer joins the rig's main part falls off as salvage you can come back for.
## A part shot off often survives battered (1 star) in the wreck pile, so a wrecked rig can be rebuilt from its own
## wreckage. If the driver's seat goes, he is thrown clear; a rig left with no wheels or no steering is wrecked.
var _wreck_told := false
var _chassis_told := false
func _break_parts() -> void:
	var st: Dictionary = sim.vehicle_state()
	carry_cab = -1   # parts are about to be dropped and reindexed: a part in hand would point at the wrong one
	# the rig's main part (its chassis) is wrecked but never gone, whatever hit it (blasts and crashes too): an empty
	# rig has no centre of mass (NaN) and nothing to rebuild on
	var root: int = Parts.root_part(parts)
	if root >= 0 and root < parts.size() and float(parts[root].get("hp_left", 1.0)) <= 0.0:
		parts[root].hp_left = 1.0
	var keep := []
	var scrap := 0
	var salvaged := []
	var seat_lost := false
	var where: Vector2 = st.com
	var dseat: int = vehicle_view.driver_seat if vehicle_view != null else -1
	for i in parts.size():
		var p: Dictionary = parts[i]
		if p.get("hp_left", 1.0) > 0.0:
			keep.append(p)
		else:
			_remember_lost(p)
			hud.toast(Parts.def(p.t).name + " destroyed")
			where = _part_world(st, i)
			if i == dseat:
				seat_lost = true
			if Wrecks.h1(float(i) + sim_time, 4401) < 0.55:
				salvaged.append({"t": p.t, "stars": 1})   # battered, but it can be fitted again
			else:
				scrap += 1
	var attached: Array = Parts.prune(keep)
	var loose: Array = salvaged.duplicate()
	for p in keep:
		if not attached.has(p):
			_remember_lost(p)
			var def: Dictionary = Parts.def(p.t)
			loose.append(stock_ent(p.t, p.hp_left, def.hp))
	if loose.size() > 0:
		hud.toast("%d part(s) torn loose: salvage them on foot (F)" % loose.size())
	if loose.size() > 0 or scrap > 0:
		wrecks.add(where.x, "lost", loose, {"iron_plate": scrap} if scrap > 0 else {})
	parts = attached if not attached.is_empty() or keep.is_empty() else keep   # never prune a rig down to nothing
	test_log["parts_lost"] = test_log.get("parts_lost", 0) + 1
	_rebuild()
	if seat_lost and mode == "drive":
		_toggle_foot()
		hud.toast("Your seat is shot out from under you: you're thrown clear!", 5.0)
	_wreck_hint()

## the rig can't go on (no wheels, or no steering): say what to do about it, once per wreck
func _wreck_hint() -> void:
	# the steering went with the part it was on: the driver lashes it back onto whatever is left
	if not has_steering() and ensure_steering():
		hud.toast("The steering tore loose: you lash it back onto what's left of the rig", 5.0)
	var wheels: bool = parts.any(func(q): return Parts.is_wheel(q.t) or Parts.def(q.t).role in ["track", "leg"])
	if wheels and has_steering():
		_wreck_told = false
		return
	if _wreck_told:
		return
	_wreck_told = true
	var near: bool = combat.raiders.any(func(r): return absf(r.pos.x - ref_pos.x) < 80.0)
	hud.toast(("The rig is wrecked (%s). " % ("no wheels left" if not wheels else "the steering is shot off")) +
		("Get out and hide by the wreckage (E, then X) until the raiders leave, then " if near else "") +
		"salvage the wreck on foot (F) and rebuild (B) from what you find. Backspace sets the rig back on its wheels", 8.0)

# ---------------- terrain ----------------
func _update_terrain_view() -> void:
	var half_w: float = get_viewport().get_visible_rect().size.x / PPM / camera.zoom.x * 0.5 + 10.0
	var cam_m: float = camera.position.x / PPM
	var c0 := int(floor((cam_m - half_w) / CHUNK_W))
	var c1 := int(floor((cam_m + half_w) / CHUNK_W))
	var dirty := {}
	for c in sim.take_dirty_chunks():
		dirty[c] = true
	var new_builds := 0
	var limit: int = 99 if chunk_nodes.is_empty() else 2
	for cx in range(c0, c1 + 1):
		if dirty.has(cx) and chunk_nodes.has(cx):
			_build_chunk(cx)
		elif not chunk_nodes.has(cx) and new_builds < limit:
			_build_chunk(cx)
			new_builds += 1
	for cx in chunk_nodes.keys():
		if cx < c0 - 2 or cx > c1 + 2:
			for n in chunk_nodes[cx]:
				n.queue_free()
			chunk_nodes.erase(cx)

## sub-cell terrain detail (shaders/terrain_detail.gdshader): one shared material for the chunk sprites (which also
## warp their cell lookup) and one for the boundary-cell meshes
var _terrain_mats := {}
func _terrain_material(sprite: bool) -> ShaderMaterial:
	if not _terrain_mats.has(sprite):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/terrain_detail.gdshader")
		m.set_shader_parameter("ppm", PPM)
		m.set_shader_parameter("warp_cells", sprite)
		_terrain_mats[sprite] = m
	_terrain_mats[sprite].set_shader_parameter("strength", 1.0 if settings.get_value("detail") else 0.0)
	return _terrain_mats[sprite]

## the shared dust-and-rust palette for everything metal (rigs, wrecks, raiders, build thumbnails)
var _grade_mat: ShaderMaterial
## build mode zoom: frame the rig (and a little room around it to build on) in the view above the parts panel,
## never further out than the zoom you drive at; + / - zoom in and out from there
func _build_zoom() -> float:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var avail_h: float = vs.y
	if build_panel != null and build_panel.visible and build_panel.position.y > vs.y * 0.3:
		avail_h = build_panel.position.y
	var box: Rect2 = LooseParts.bounds(self).grow(1.5)
	var w: float = maxf(box.size.x, 4.0) * PPM
	var h: float = maxf(box.size.y, 3.0) * PPM
	var fit: float = minf(vs.x * 0.85 / w, avail_h * 0.85 / h)
	return clampf(maxf(fit, zoom) * build_zoom_mul, 0.3, BUILD_ZOOM_MAX)

func grade_material() -> ShaderMaterial:
	if _grade_mat == null:
		_grade_mat = ShaderMaterial.new()
		_grade_mat.shader = preload("res://shaders/wasteland_grade.gdshader")
	return _grade_mat

## re-apply the detail setting to the shared terrain materials (Esc menu → Settings)
func apply_detail_setting() -> void:
	for k in _terrain_mats:
		_terrain_material(k)
	if ground_dressing != null:
		ground_dressing.enabled = settings.get_value("detail")
	if vehicle_view != null:
		vehicle_view.detail = settings.get_value("detail")
	if sky != null:
		sky.detail = settings.get_value("detail")

## ground colour per backdrop theme (multiplied over the soil cells): wet themes darken it to mud
## (the ground itself now carries mud, sand and snow, so this is only a light wash)
const GROUND_TINT := {"marsh": Color(0.86, 0.9, 0.8), "swamp": Color(0.8, 0.85, 0.76)}

func _build_chunk(cx: int) -> void:
	var d: Dictionary = sim.chunk_mesh(cx)
	if ground_dressing != null and chunk_nodes.has(cx):
		ground_dressing.invalidate(cx)   # a rebuild means the ground changed there (digging); first builds don't
	var img_node: Sprite2D
	var fill: MeshInstance2D
	var lines: MeshInstance2D
	if chunk_nodes.has(cx):
		img_node = chunk_nodes[cx][0]
		fill = chunk_nodes[cx][1]
		lines = chunk_nodes[cx][2]
	else:
		# whole cells come as one small image per chunk; only the smooth boundary cells are triangles
		img_node = Sprite2D.new()
		img_node.centered = false
		img_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		img_node.material = _terrain_material(true)
		fill = MeshInstance2D.new()
		fill.material = _terrain_material(false)
		lines = MeshInstance2D.new()
		terrain_root.add_child(img_node)
		terrain_root.add_child(fill)
		terrain_root.add_child(lines)
		chunk_nodes[cx] = [img_node, fill, lines]
	# the ground matches the backdrop above it: under a marsh or swamp it is dark wet mud
	var cmid: float = cx * 8.0 + 4.0
	var tint := Color(0, 0, 0, 0)
	for k in 5:   # averaged over 32 m of ground, so a change of backdrop fades over a few chunks instead of a hard seam
		var sx: float = cmid + (k - 2) * 8.0
		tint += GROUND_TINT.get(SkyView.theme_for(sim.biome_at(sx), sx), Color.WHITE) / 5.0
	img_node.modulate = tint
	fill.modulate = tint
	var im := Image.create_from_data(d.image_w, d.image_h, false, Image.FORMAT_RGBA8, d.image)
	img_node.texture = ImageTexture.create_from_image(im)
	img_node.position = Vector2(d.image_x, d.image_top)
	img_node.scale = Vector2(0.25, -0.25)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = d.verts
	arr[Mesh.ARRAY_COLOR] = d.colors
	var m := ArrayMesh.new()
	if d.verts.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	fill.mesh = m
	var la := []
	la.resize(Mesh.ARRAY_MAX)
	la[Mesh.ARRAY_VERTEX] = d.lines
	var lm := ArrayMesh.new()
	if d.lines.size() > 0:
		lm.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, la)
	lines.mesh = lm
	lines.modulate = Color("1a110b")

var mouse_override = null   # set by the input playthrough test

func mouse_world() -> Vector2:
	if mouse_override != null:
		return mouse_override
	var p: Vector2 = world_root.get_global_mouse_position()
	return world_root.to_local(p)

# ---------------- build mode ----------------
## parts on offer in the current build category: researched ones, plus any salvaged part in stock
## the build bar's parts: scanning the whole catalog took ~8 ms and ran several times a frame in build mode, so the
## list is cached on what it depends on (tab, target, group, what is known, what is in stock)
var _bl_cache := {}
func _bl_key() -> int:
	var rk: Array = [Engine.get_process_frames() / 30, econ.cargo.hash()] if build_ready else []
	return [build_cat, build_all, build_query, build_ready, rk, build_target, painted_group, research.done.hash(), research.known.hash(), research.salvage, econ.stock.hash()].hash()

## part `t` is in build category `cat` (the old tab rules: Weld = weldable non-decor, Decor = seats and clutter,
## Painted = art parts, else its own family; weld-only parts only in Weld, Decor or Painted)
func build_in_cat(t: String, d: Dictionary, cat: String) -> bool:
	if cat == "steering":
		return Parts.is_controls(t)   # every wheel and lever set, the one part a rig must have
	if cat == "weld":
		return Parts.weldable(t) and not Parts.is_decor(t)
	if cat == "decor":
		return Parts.is_decor(t)
	if cat == "painted":
		return d.stats.has("art") and not Parts.weld_only(t) and (painted_group == "" or Parts.painted_group(t) == painted_group)
	return Parts.category(t) == cat and not Parts.weld_only(t)

## the first category a part is listed under (the All view sorts by it)
func build_home(t: String) -> int:
	var d := Parts.def(t)
	for i in Parts.CATEGORIES.size():
		if build_in_cat(t, d, Parts.CATEGORIES[i]):
			return i
	return Parts.CATEGORIES.size()

## show the category a picked-up part is in: the All view stays as it is (its search cleared, so the part is listed)
func _build_view_for(cat: int) -> void:
	if build_all:
		build_query = ""
	else:
		build_cat = cat

func _build_in_view(t: String, d: Dictionary) -> bool:
	if d.role == "" or not Parts.art_signed(t):   # unticked in the Asset Studio: not offered
		return false
	if build_query != "":
		var q := build_query.to_lower()
		if not (String(d.name).to_lower().contains(q) or Parts.category(t).contains(q) or String(d.get("sub", "")).to_lower().contains(q)):
			return false
	if not build_all:
		return build_in_cat(t, d, Parts.CATEGORIES[build_cat])
	for c in Parts.CATEGORIES:
		if c != "painted" and build_in_cat(t, d, c):
			return true
	return d.stats.has("art") and not Parts.weld_only(t)

func build_list() -> Array:
	var k := _bl_key()
	if _bl_cache.get("list_k", 0) != k:
		_bl_cache["list_k"] = k
		_bl_cache["list"] = _build_list_scan()
	return _bl_cache["list"]

func build_locked() -> Array:
	var k := _bl_key()
	if _bl_cache.get("locked_k", 0) != k:
		_bl_cache["locked_k"] = k
		_bl_cache["locked"] = _build_locked_scan()
	return _bl_cache["locked"]

func _build_list_scan() -> Array:
	Catalog.ensure()
	var out := []
	for t in Catalog.parts:
		var d := Parts.def(t)
		if not _build_in_view(t, d):
			continue
		if build_target == "ground" and d.role in ["wheel", "cockpit"]:
			continue
		if build_target == "rig" and d.role == "pump":
			continue
		if research.part_unlocked(t) or econ.stock_index(t) >= 0:
			out.append(t)
	if build_ready:
		out = out.filter(func(t): return build_blocked(t) == "")
	if build_all:
		var ak := func(t: String) -> Array:
			var d := Parts.def(t)
			return [build_home(t), 0 if d.sub == "chassis" else 1, d.tier, d.sub, d.w * d.h, t]
		out.sort_custom(func(a, b): return ak.call(a) < ak.call(b))
		return out
	# the Painted tab runs group by group (bodies, wheels, structure ...), library parts before a rig's own pieces
	var cat: String = Parts.CATEGORIES[build_cat]
	if cat == "painted":
		var pk := func(t: String) -> Array:
			var d := Parts.def(t)
			return [Parts.PAINTED_GROUPS.find(Parts.painted_group(t)), 0 if t.begins_with("pp_") else 1, d.sub, d.w * d.h, t]
		out.sort_custom(func(a, b): return pk.call(a) < pk.call(b))
		return out
	# the Decor tab: seats first, then the clutter in sheet order; the Weld tab: steering first
	if cat == "decor" or cat == "weld" or cat == "steering":
		var dk := func(t: String) -> Array:
			var st: Dictionary = Parts.def(t).get("stats", {})
			var n := t.get_slice("_", t.get_slice_count("_") - 1)
			return [0 if st.get("seat", false) or Parts.is_controls(t) else (1 if st.get("body_panel", false) else 2), t.trim_suffix(n), n.to_int(), t]
		out.sort_custom(func(a, b): return dk.call(a) < dk.call(b))
		return out
	# chassis frames lead the Structure tab: they are where a bigger rig starts
	var key := func(t: String) -> Array:
		var d := Parts.def(t)
		return [0 if d.sub == "chassis" else 1, d.tier, d.sub, d.w * d.h]
	out.sort_custom(func(a, b): return key.call(a) < key.call(b))
	return out

## parts in the current build category that the next research would unlock (every missing node can be started
## now): the build panel shows them greyed with the node to research, so an empty tab still says what to do
func _build_locked_scan() -> Array:
	if research.salvage or build_ready:
		return []   # unknown parts stay unknown until you find one
	var next := {}
	for n in research.available():
		next[n.id] = true
	var out := []
	for t in Catalog.parts:
		var d := Parts.def(t)
		if not _build_in_view(t, d):
			continue
		if build_target == "ground" and d.role in ["wheel", "cockpit"]:
			continue
		if build_target == "rig" and d.role == "pump":
			continue
		if research.part_unlocked(t) or econ.stock_index(t) >= 0:
			continue
		var missing: Array = d.get("unlock", []).filter(func(u): return not research.done.has(u))
		if missing.is_empty() or not missing.all(func(u): return next.has(u)):
			continue
		out.append(t)
	out.sort_custom(func(a, b): return [Parts.def(a).tier, Parts.def(a).sub, Parts.def(a).w * Parts.def(a).h] < [Parts.def(b).tier, Parts.def(b).sub, Parts.def(b).w * Parts.def(b).h])
	return out

## why part `t` can't be built right now ("" = it can: in stock, or affordable with the right machine in reach)
func build_blocked(t: String) -> String:
	if econ.stock_index(t) >= 0:
		return ""
	if not research.part_unlocked(t):
		return "research %s first (U)" % " and ".join(missing_research(t))
	return production.can_make(t)

## the research nodes part `t` still needs, by name
func missing_research(t: String) -> Array:
	if research.salvage:
		return ["find one and reverse-engineer it"]
	var out := []
	for u in Parts.def(t).get("unlock", []):
		if not research.done.has(u):
			out.append(research.node(u).get("name", u))
	return out

func build_part() -> String:
	if carry_cab >= 0 and carry_cab < parts.size():
		return parts[carry_cab].t
	var l := build_list()
	if l.is_empty() or build_sel < 0:
		return ""   # an empty hand: clicks pick up the rig's parts to move them
	build_sel = clampi(build_sel, 0, l.size() - 1)
	return l[build_sel]

## the placement ghost: the auto-fit tries up to 20 placements (~6 ms), so the result is cached until the cursor's
## cell, the part, its rotation or the rig (parts, stock, cargo) changes
var _ghost_cache := {}
func _ghost_info(st: Dictionary) -> Dictionary:
	var t: String = build_part()
	if t == "":
		return {}
	if free_place():
		return _weld_ghost(st, t)
	var w: Vector2 = mouse_world()
	var cell: Vector2i
	if build_target == "ground":
		cell = Vector2i(int(floor(w.x / PG * 2.0)), int(floor(w.y / PG * 2.0)))
	else:
		var lc: Vector2 = (w - st.get("pos", Vector2.ZERO)).rotated(-st.get("angle", 0.0)) / PG
		cell = Vector2i(int(round(lc.x * 2.0)), int(round(lc.y * 2.0)))   # half cells: sizes centre on either
	if carry_cab >= 0:
		cell = Vector2i(int(round(w.x * 100.0)), int(round(w.y * 100.0)))   # carried freely: it follows the cursor exactly
	var key: int = [t, build_rot, build_target, cell, carry_cab, parts.hash(), econ.stock.hash(), econ.cargo.hash(), welds.size(), camp.parts.size(), build_flip].hash()
	if _ghost_cache.get("k", 0) != key:
		_ghost_cache = {"k": key, "g": _ghost_calc(st, t)}
	return _ghost_cache["g"]

func _ghost_calc(st: Dictionary, t: String) -> Dictionary:
	var d := Parts.def(t)
	var probe := {"t": t, "x": 0, "y": 0, "rot": build_rot}
	var sz: Vector2i = Parts.dims(probe)
	var w: Vector2 = mouse_world()
	var why := ""
	var frac := Vector2.ZERO   # a carried main body: how far off its cell it sits (cells)
	var swap := []   # cab swap: the old crew cab(s) this cab replaces
	if build_target == "ground":
		var gx: int = int(floor(w.x / PG - (sz.x - 1) * 0.5))
		var gy: int = int(floor(w.y / PG - (sz.y - 1) * 0.5))
		probe.x = gx
		probe.y = gy
		why = _ground_fit(probe)
	else:
		var local: Vector2 = (w - st.get("pos", Vector2.ZERO)).rotated(-st.get("angle", 0.0))
		var corner := Vector2(local.x / PG - (sz.x - 1) * 0.5, local.y / PG - (sz.y - 1) * 0.5)
		probe.x = int(round(corner.x))
		probe.y = int(round(corner.y))
		# the rig's main body carried: no snapping. It goes where the cursor is, to a fraction of a cell (the cell it
		# rounds to is what's checked for joining up; _place_part moves the rest of the rig by the fraction)
		if carry_cab >= 0 and _free_shift_ok(carry_cab):
			frac = corner - Vector2(probe.x, probe.y)
		var base: Array = parts.duplicate()
		if carry_cab >= 0 and carry_cab < base.size():
			base.remove_at(carry_cab)   # moving the cab: its old cells are free, and it must still hold the rig together
		# auto-fit: the chosen rotation first, then the others, then a one-cell nudge, so a part snaps to the
		# nearest place it can actually go instead of refusing
		# a new crew cab set down over the old one swaps them (checked before the auto-fit nudges it out of the way):
		# the old cab, and any other part the new cab covers, goes back into the parts inventory
		var fit := {}
		if d.role == "cockpit" and carry_cab < 0:
			var cells: Array = Parts.cells(probe)
			var base2 := []
			for k in parts.size():
				var q: Dictionary = parts[k]
				if Parts.cells(q).any(func(c): return cells.has(c)):
					swap.append(k)
				else:
					base2.append(q)
			# it bumps what it covers (the old cab, a gun, a crate) into the inventory, never a wheel
			if swap.any(func(k): return Parts.is_wheel(parts[k].t)):
				swap = []
			if not swap.is_empty():
				var test2: Array = base2.duplicate()
				test2.append(probe)
				if Parts.connected_ok(test2):
					fit = probe.duplicate()
				else:
					swap = []
		if fit.is_empty() and carry_cab >= 0 and _free_shift_ok(carry_cab):
			# the main body, carried: it goes exactly where it's put, turned as you turned it (the rest of the rig
			# becomes free parts that stay where they are: _shift_rest). The auto-fit used to turn it back
			fit = probe.duplicate()
		if fit.is_empty():
			fit = _auto_fit(base, probe, Parts.is_wheel(t))
		if fit.is_empty() and mode == "build" and LooseParts.free_spot(base, probe) and LooseParts.in_reach(self, Parts.center(probe)):
			fit = probe.duplicate()   # nothing to join here: it hangs loose (it falls when you drive unless joined up)
		if fit.is_empty():
			var test: Array = base.duplicate()
			test.append(probe)
			var bf: String = Parts.blocked_face(test)
			if bf != "":
				why = bf + " needs the cell in front of its drill tip clear"
			elif Parts.is_wheel(t):
				why = "wheels and tracks hang under a part: put it below the rig's deck"
			else:
				why = "nothing to join here, or it overlaps a part: move it next to the rig"
		else:
			probe = fit
			sz = Parts.dims(probe)
			if d.role == "drill" and parts.any(func(p): return not Parts.is_wheel(p.t) and p.x < probe.x):
				why = "drills swing out behind the rig, so they must be the rearmost part"
	if why == "" and econ.stock_index(t) < 0 and carry_cab < 0:
		why = production.can_make(t)
	return {"t": t, "x": probe.x, "y": probe.y, "rot": int(probe.rot), "ok": why == "", "why": why, "w": sz.x, "h": sz.y, "target": build_target, "swap": swap, "fx": frac.x, "fy": frac.y, "flip": build_flip}

## the carried grid part `i` can go down off the grid: every other grid part can become a free part (tracks, joints,
## pistons, legs and drills need the grid for their physics, and a second crew cab keeps its own grid seat)
func _free_shift_ok(i: int) -> bool:
	if i < 0 or i >= parts.size() or Parts.grid_only(String(parts[i].t)):
		return false
	for k in parts.size():
		if k == i:
			continue
		var t := String(parts[k].t)
		if Parts.grid_only(t) or (Parts.def(t).get("role", "") == "cockpit" and not Parts.is_wheel(t)):
			return false
	return true

## the main body `keep` set down `f` cells off its grid cell: every other part moves back by `f` in the rig's frame
## (the caller moves the frame forward by it), so they stay put where they are. Other grid parts become free parts
## at exactly where they are drawn, keeping all they carry (health, draw order, drive, a machine's state)
func _shift_rest(keep: int, f: Vector2) -> void:
	for wd in welds:
		wd.x = snappedf(float(wd.x) - f.x, 0.001)
		wd.y = snappedf(float(wd.y) - f.y, 0.001)
	var body: Dictionary = parts[keep]
	for k in parts.size():
		if k == keep:
			continue
		var p: Dictionary = parts[k]
		var d := Parts.def(String(p.t))
		var st: Dictionary = d.get("stats", {})
		var art: bool = st.has("art") and st.has("art_rect") and not st.has("gun_rig") and not Parts.is_wheel(String(p.t))
		var c: Vector2 = (Parts.drawn_rect(p).get_center() if art else Parts.center(p)) / PG
		var wd: Dictionary = p.duplicate(true)
		wd.erase("rot")
		wd["x"] = snappedf(c.x - f.x, 0.001)
		wd["y"] = snappedf(c.y - f.y, 0.001)
		# a painting turns with its grid part the other way round from the procedural drawings (VehicleView)
		wd["a"] = fposmod(-float(int(p.get("rot", 0)) * 90), 360.0) if art else float(int(p.get("rot", 0)) * 90)
		wd["flip"] = bool(p.get("flip", false))
		wd["layer"] = int(p.get("layer", 1))
		wd["z"] = Parts.zof(p, false)   # drawn in the same place in the order as before
		wd["hp_left"] = float(p.get("hp_left", d.hp))
		welds.append(wd)
	parts = [body]
	_occ_n = -1
	vehicle_view.welds = welds

## true when the part being placed goes on freely (no grid): every part but the few whose physics needs the grid
## (tracks, joints, pistons, legs, drills: Parts.grid_only)
func free_place() -> bool:
	if carry_cab >= 0:
		return false
	var t := build_part()
	if build_all:
		return (dev_no_snap and not Parts.grid_only(t)) or Parts.is_decor(t) or Parts.weld_only(t) or (not snap_on and not Parts.grid_only(t))
	return (dev_no_snap and not Parts.grid_only(t)) or Parts.CATEGORIES[build_cat] in ["weld", "decor", "steering"] or (not snap_on and not Parts.grid_only(build_part()))

## which free (weld) parts hold onto the rig: those touching a grid part (or a wheel where wheels go), then any
## touching one of those, and so on, so free parts can be built out from each other. {weld index: true}
func _welds_attached() -> Dictionary:
	var occ := Parts.occupancy(parts)
	var held := {}
	var todo := []
	for k in welds.size():
		var c := Vector2i(int(round(float(welds[k].x))), int(round(float(welds[k].y))))
		var near: bool = Parts.is_wheel(String(welds[k].t)) and Parts.free_wheel_why(parts, String(welds[k].t), Parts.mount_center(welds[k])) == ""
		if not near and _on_frame(welds[k]):
			near = true   # mounted on a tube of the frame
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if occ.has(Vector2i(c.x + dx, c.y + dy)):
					near = true
		if near:
			held[k] = true
			todo.append(k)
	while not todo.is_empty():
		var a: int = todo.pop_back()
		var pa := Vector2(float(welds[a].x), float(welds[a].y))
		for k in welds.size():
			if held.has(k):
				continue
			if pa.distance_to(Vector2(float(welds[k].x), float(welds[k].y))) <= Parts.weld_touch(String(welds[a].t), String(welds[k].t)):
				held[k] = true
				todo.append(k)
	return held

## a free part touches a tube of the frame: a wheel's tyre against one, anything else within its size of one
func _on_frame(wd: Dictionary) -> bool:
	if frame.tubes.is_empty():
		return false
	var t := String(wd.t)
	var at: Vector2 = Parts.mount_center(wd)
	if Parts.is_wheel(t):
		return FrameRig.has_arm(wd)   # a wheel holds on by its suspension arm, nothing else
	var ws: Vector2 = Parts.weld_size(t) * PG
	var reach: float = maxf(ws.x, ws.y) * 0.5 + 0.12
	return float(FrameRig.nearest_tube(frame, at)[0]) <= reach

## pay for tubes (cargo), or get them back: sign +1 takes, -1 refunds. Free in dev free-build
func pay_tubes(cost: Dictionary, sign := 1) -> void:
	if dev_free_build:
		return
	for k in cost:
		econ.cargo[k] = int(econ.cargo.get(k, 0)) - sign * int(cost[k])

## the frame's tubes back into cargo as material, and no frame
func refund_frame() -> void:
	if not FrameRig.has_frame(frame):
		return
	pay_tubes(FrameRig.frame_cost(frame), -1)
	frame = FrameRig.empty()

## open or close the tube builder (build mode only)
func set_frame_builder(on: bool) -> void:
	frame_builder_on = on and mode == "build"
	build_sel = -1
	if frame_builder != null:
		frame_builder.opened(frame_builder_on)

## a free part at `local` (rig cells) touches a free part already holding onto the rig
func _touches_weld(local: Vector2, t: String) -> bool:
	var held := _welds_attached()
	for k in held:
		if local.distance_to(Vector2(float(welds[k].x), float(welds[k].y))) <= Parts.weld_touch(t, String(welds[k].t)):
			return true
	return false

## a painted part (a car or truck body) can be much taller than its footprint: its art rect (cells from the
## footprint's corner, may overhang) counts as rig to weld onto, so the cab roof takes a part like the deck does
func _on_painted_body(local: Vector2) -> bool:
	for p in parts:
		var d := Parts.def(String(p.t))
		if not d.stats.has("art_rect") or int(p.get("rot", 0)) != 0:
			continue
		var ar: Array = d.stats.art_rect
		var r := Rect2(float(p.x) + float(ar[0]), float(p.y) + float(ar[1]), float(ar[2]), float(ar[3])).grow(0.5)
		if r.has_point(local):
			return true
	return false

## the part under rig-local cell coords `local`: its grid cells, or else its painting where that stands taller than
## its footprint (a car body's cab, roof and bonnet are all grabbable). -1: none
func _part_under(local: Vector2) -> int:
	var i: int = _part_at(int(round(local.x)), int(round(local.y)))
	if i >= 0:
		return i
	for k in range(parts.size() - 1, -1, -1):
		var d := Parts.def(String(parts[k].t))
		if not d.stats.has("art_rect") or int(parts[k].get("rot", 0)) != 0:
			continue
		var ar: Array = d.stats.art_rect
		if Rect2(float(parts[k].x) + float(ar[0]), float(parts[k].y) + float(ar[1]), float(ar[2]), float(ar[3])).grow(0.5).has_point(local):
			return k
	return -1

## where a weld panel goes: centred on the cursor, off the grid, at weld_angle. It must sit over the rig: its centre
## within a cell of a part, so it is welded to something
func _weld_ghost(st: Dictionary, t: String) -> Dictionary:
	var d := Parts.def(t)
	var local: Vector2 = (mouse_world() - st.get("pos", Vector2.ZERO)).rotated(-st.get("angle", 0.0)) / PG
	var why := ""
	if dev_no_snap:
		pass   # dev: anywhere on or off the rig, no attach rules
	elif build_target != "rig":
		why = "weld parts go on the rig: switch to Rig (G)"
	else:
		var occ := Parts.occupancy(parts)
		var c := Vector2i(int(round(local.x)), int(round(local.y)))
		var near := Parts.is_wheel(t)   # a free wheel has its own rule (below)
		if Parts.is_wheel(t):
			why = Parts.free_wheel_why(parts, t, local * PG)
			if why != "" and Parts.def(t).role == "wheel" and _touches_weld(local, t):
				why = ""   # hung off a free part (a crate, a plate) rather than a grid one
			if why != "" and mode == "build" and LooseParts.in_reach(self, local * PG):
				why = ""   # touching nothing: it hangs loose like any other part, and falls when you drive unless joined on
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if occ.has(Vector2i(c.x + dx, c.y + dy)):
					near = true
		if not near and not Parts.is_wheel(t) and _touches_weld(local, t):
			near = true   # built out from another free part
		if not near and not Parts.is_wheel(t) and _on_painted_body(local):
			near = true   # on a part's painting where it stands taller than its footprint (a truck body's cab)
		if not near and not LooseParts.in_reach(self, local * PG):
			why = "too far from the rig: a loose part hangs within reach of it"
	if why == "" and econ.stock_index(t) < 0:
		why = production.can_make(t)
	return {"weld": true, "t": t, "cx": local.x, "cy": local.y, "a": weld_angle, "flip": weld_flip, "layer": weld_layer, "ok": why == "", "why": why,
		"w": d.w, "h": d.h, "target": "rig", "x": int(round(local.x)), "y": int(round(local.y)), "rot": 0}

## build mode, O over a welded panel with windows: roll its window down, up (clear glass) or tint it
func cycle_window() -> void:
	var st: Dictionary = sim.vehicle_state()
	var local: Vector2 = (mouse_world() - st.get("pos", Vector2.ZERO)).rotated(-st.get("angle", 0.0)) / PG
	var k: int = _weld_at(local)
	if k < 0 or not Parts.def(String(welds[k].t)).get("stats", {}).has("window"):
		hud.toast("O: point at a door or body panel with windows to roll them up, down or tint them")
		return
	var w: int = (int(welds[k].get("win", 0)) + 1) % 3
	welds[k]["win"] = w
	vehicle_view.welds = welds
	hud.toast("%s: window %s" % [Parts.def(String(welds[k].t)).name, ["rolled up (clear glass)", "tinted", "rolled down"][w]])

## index of the welded panel under the cursor (rig-local cells), -1 if none: the last-placed one wins
func _weld_at(local: Vector2) -> int:
	for k in range(welds.size() - 1, -1, -1):
		var wd: Dictionary = welds[k]
		var d := Parts.def(wd.t)
		var q: Vector2 = (local - Vector2(wd.x, wd.y)).rotated(-deg_to_rad(float(wd.a)))
		var ws: Vector2 = Parts.weld_size(String(wd.t))
		if absf(q.x) <= maxf(ws.x, 0.6) * 0.5 and absf(q.y) <= maxf(ws.y, 0.6) * 0.5:
			return k
	return -1

## weld parts left touching nothing (the part under them removed, lifted or shot off) come off: back to the parts
## stock in build mode, onto the ground as salvage otherwise (they used to hang in the air, guns still firing)
func _drop_floating_welds() -> void:
	if welds.is_empty() or parts.is_empty():
		return
	var held := _welds_attached()
	var fell := []
	for k in range(welds.size() - 1, -1, -1):
		if held.has(k):
			continue
		if Parts.is_controls(String(welds[k].t)) and mode != "build":
			welds.remove_at(k)   # torn loose in a wreck: the driver keeps hold of it (re-rigged on what's left, _wreck_hint)
			continue
		if mode == "build":
			continue   # building: a part may hang loose in the air until you drive (LooseParts.shed)
		else:
			var d := Parts.def(welds[k].t)
			fell.append(stock_ent(welds[k].t, float(welds[k].get("hp_left", d.hp)), d.hp))
			welds.remove_at(k)
	if not fell.is_empty():
		var st: Dictionary = sim.vehicle_state()
		wrecks.add(float(st.get("com", st.get("pos", Vector2.ZERO)).x), "lost", fell, {})
	if vehicle_view != null:
		vehicle_view.welds = welds

func _weld_to_stock(k: int) -> void:
	var wd: Dictionary = welds[k]
	pay_tubes(FrameRig.wheel_susp_cost(wd), -1)   # a wheel's arm and coilover come off with it
	var d := Parts.def(wd.t)
	econ.stock.append(stock_ent(wd.t, float(wd.get("hp_left", d.hp)), d.hp))
	welds.remove_at(k)

## the first placement near `probe` that keeps the rig valid: its own rotation, the other rotations, then each
## rotation nudged one cell; {} if none
func _auto_fit(base: Array, probe: Dictionary, wheel: bool) -> Dictionary:
	var rots: Array = [int(probe.rot)]
	if not wheel:
		for r in 4:
			if r != probe.rot:
				rots.append(r)
	var offs := [Vector2i.ZERO, Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
	for o in offs:
		for r in rots:
			var q: Dictionary = probe.duplicate()
			q.rot = r
			if r != probe.rot:
				# keep the part centred on the cursor when a quarter turn swaps its width and height
				var s0 := Parts.dims(probe)
				var s1 := Parts.dims(q)
				q.x = probe.x + int(round((s0.x - s1.x) * 0.5))
				q.y = probe.y + int(round((s0.y - s1.y) * 0.5))
			q.x += o.x
			q.y += o.y
			var test: Array = base.duplicate()
			test.append(q)
			if Parts.connected_ok(test):
				return q
	return {}

## a storage part leaving the rig takes its load with it: whatever bulk cargo no longer fits once its capacity is gone
## (the rig's base hold fills first) is packed into the inventory entry `ent` as "contents", unpacked when it's placed
## again. `rest` is the rig's parts without it.
func _pack_into(ent: Dictionary, rest: Array) -> void:
	var role: String = Parts.def(ent.t).role
	if role != "storage" and role != "fuel_tank":
		return
	econ.update_stats(rest)
	var over: int = Economy.ore_count(econ.cargo) - int(econ.stats.get("cap", 20))
	if over <= 0:
		return
	var keys: Array = econ.cargo.keys().filter(func(k): return k != "dirt" and Catalog.is_bulk(k) and int(econ.cargo[k]) > 0)
	keys.sort_custom(func(a, b): return int(econ.cargo[a]) > int(econ.cargo[b]))
	var box := {}
	for k in keys:
		if over <= 0:
			break
		var take: int = mini(over, int(econ.cargo[k]))
		box[k] = take
		econ.cargo[k] = int(econ.cargo[k]) - take
		over -= take
	ent["contents"] = box

## build mode: take every part except the crew cab off the rig and put it in the parts inventory (at its current
## condition), then pick up the cab so it can be set down anywhere on the grid to start the rig again
func strip_rig() -> void:
	if mode != "build":
		return
	remember_rig()   # so Rebuild can put it all back
	var cab := -1
	for k in parts.size():
		if Parts.def(parts[k].t).role == "cockpit":
			cab = k
			break
	if cab < 0:
		cab = Parts.root_part(parts)   # no cab: keep the rig's main part
	if cab < 0:
		hud.toast("Nothing on the rig to keep")
		return
	var n := 0
	var rest: Array = parts.duplicate()
	for k in parts.size():
		if k == cab:
			continue
		var p: Dictionary = parts[k]
		var def := Parts.def(p.t)
		rest.erase(p)
		var ent := stock_ent(p.t, float(p.get("hp_left", def.hp)), def.hp)
		_pack_into(ent, rest)
		econ.stock.append(ent)
		n += 1
	parts = [parts[cab]]
	while not welds.is_empty():
		_weld_to_stock(welds.size() - 1)
		n += 1
	n += frame.tubes.size()
	refund_frame()   # the tubes go back into cargo as tube stock
	_rebuild()
	start_cab_move(0)
	hud.toast("Rig stripped: %d parts back in the inventory. Click to set the cab down anywhere on the grid" % n)

## a preset rig (PresetPicker): what it still needs that neither the parts inventory, the current rig (which goes
## into the inventory when the preset loads) nor cargo can cover, by part name; [] = it can be built now
func preset_needs(rows: Array) -> Array:
	if dev_free_build:
		return []
	var have := {}
	for e in econ.stock:
		have[e.t] = int(have.get(e.t, 0)) + 1
	for p in parts:
		have[p.t] = int(have.get(p.t, 0)) + 1
	var cost := {}
	var need := []
	for r in rows:
		if int(have.get(r.t, 0)) > 0:
			have[r.t] -= 1
			continue
		var d := Parts.def(r.t)
		if not research.part_unlocked(r.t):
			if not need.has(d.name + " (research)"):
				need.append(d.name + " (research)")
			continue
		for k in d.cost:
			cost[k] = int(cost.get(k, 0)) + int(d.cost[k])
	for k in cost:
		var short: int = int(cost[k]) - int(econ.cargo.get(k, 0))
		if short > 0:
			need.append("%d %s" % [short, Catalog.item_name(k)])
	return need

## a picture of the rig cut out of the screen (its cells and wheels, a little margin), at most 300 px wide: the
## thumbnail for a saved build. null if the rig is off screen
func rig_snapshot() -> Image:
	var st: Dictionary = sim.vehicle_state()
	if st.is_empty():
		return null
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var xf: Transform2D = world_root.get_global_transform_with_canvas()
	for p in parts:
		var s := Parts.dims(p)
		for c in [Vector2(p.x, p.y), Vector2(p.x + s.x, p.y + s.y)]:
			var w: Vector2 = st.pos + ((c - Vector2(0.5, 0.5)) * PG).rotated(st.angle)
			var sp: Vector2 = xf * w
			lo = lo.min(sp)
			hi = hi.max(sp)
	var img: Image = get_viewport().get_texture().get_image()
	var pad := 16.0
	var r := Rect2i(Vector2i(maxi(0, int(lo.x - pad)), maxi(0, int(lo.y - pad))), Vector2i.ZERO)
	r.end = Vector2i(mini(img.get_width(), int(hi.x + pad)), mini(img.get_height(), int(hi.y + pad * 3.0)))
	if r.size.x < 8 or r.size.y < 8:
		return null
	var cut := img.get_region(r)
	if cut.get_width() > 300:
		cut.resize(300, int(cut.get_height() * 300.0 / cut.get_width()))
	return cut

## build mode: swap the rig for a preset (PresetPicker). The old rig, cab and all, goes into the parts inventory; the
## preset takes parts from the inventory first and pays cargo for the rest. Returns "" or why it can't
func load_preset(rows: Array, name := "preset", weld_rows: Array = []) -> String:
	if mode != "build":
		return "build mode only"
	var need := preset_needs(rows + weld_rows.map(func(w): return {"t": w.t, "x": 0, "y": 0, "rot": 0}))
	if not need.is_empty():
		hud.toast("Can't build %s yet: needs %s" % [name, ", ".join(need)])
		return "needs"
	carry_cab = -1
	for p in parts:
		var od := Parts.def(p.t)
		var ent := stock_ent(p.t, float(p.get("hp_left", od.hp)), od.hp)
		econ.stock.append(ent)
	var out := []
	for r in rows:
		var d := Parts.def(r.t)
		var hp: float = d.hp
		var si: int = econ.stock_index(r.t)
		if si >= 0:
			hp = stock_hp(econ.stock[si], d.hp)
			_take_stock(si)
		elif not dev_free_build:
			for k in d.cost:
				econ.cargo[k] = int(econ.cargo.get(k, 0)) - int(d.cost[k])
		out.append({"t": r.t, "x": r.x, "y": r.y, "rot": r.rot, "hp_left": hp})
		if r.has("drive"):
			out[-1]["drive"] = bool(r.drive)
	parts = out
	while not welds.is_empty():
		_weld_to_stock(welds.size() - 1)
	refund_frame()
	for w in weld_rows:
		var wd := Parts.def(String(w.t))
		var whp: float = wd.hp
		var wsi: int = econ.stock_index(String(w.t))
		if wsi >= 0:
			whp = stock_hp(econ.stock[wsi], wd.hp)
			_take_stock(wsi)
		elif not dev_free_build:
			for k in wd.cost:
				econ.cargo[k] = int(econ.cargo.get(k, 0)) - int(wd.cost[k])
		welds.append({"t": String(w.t), "x": float(w.x), "y": float(w.y), "a": float(w.get("a", 0.0)), "flip": bool(w.get("flip", false)), "layer": int(w.get("layer", 1)), "win": int(w.get("win", 0)), "hp_left": whp, "drive": bool(w.get("drive", true))})
		for k in ["arm", "shock", "coil"]:   # a wheel's suspension (the tube builder)
			if w.has(k):
				welds[-1][k] = w[k]
		if w.get("z", null) != null:
			welds[-1]["z"] = float(w.z)
	vehicle_view.welds = welds
	ensure_steering()
	road_log.count("built")
	_rebuild()
	hud.toast("Built the %s preset: your old rig is in the parts inventory" % name)
	return ""

var _carry_press := Vector2.ZERO   # where the click that picked a part up was (a drag past it drops on release)

## build mode, a click on the rig: pick up the part under the cursor to move it. A grid part is carried (it must still
## hold the rig together where it goes); a free (weld) part comes off into the parts inventory and is picked to place
## again. False if there's no part there (so the click builds instead).
func _lift_part_at_cursor() -> bool:
	if build_target != "rig" or preset_picker.mouse_over() or build_panel.mouse_over():
		return false
	var st: Dictionary = sim.vehicle_state()
	if st.is_empty():
		return false
	var local: Vector2 = (mouse_world() - st.pos).rotated(-st.angle)
	var wk := _weld_at(local / PG)
	if wk >= 0:
		var wd: Dictionary = welds[wk]
		welds.remove_at(wk)
		econ.stock.append(stock_ent(wd.t, float(wd.get("hp_left", Parts.def(wd.t).hp)), Parts.def(wd.t).hp))
		vehicle_view.welds = welds
		weld_angle = float(wd.get("a", 0.0))
		weld_flip = bool(wd.get("flip", false))
		weld_layer = int(wd.get("layer", 1))
		_build_view_for(Parts.CATEGORIES.find("decor" if Parts.is_decor(String(wd.t)) else ("steering" if Parts.is_controls(String(wd.t)) else "weld")))
		var wl := build_list()
		if wl.has(wd.t):
			build_sel = wl.find(wd.t)
		_rebuild()
		hud.toast("Picked up %s: click where it goes (R turns it)" % Parts.def(wd.t).name)
		return true
	var i: int = _part_under(local / PG)
	if i < 0:
		return false
	if (dev_no_snap and not Parts.grid_only(String(parts[i].t))) or (not snap_on and not Parts.grid_only(String(parts[i].t)) and i != Parts.root_part(parts)):
		# no snapping: a grid part comes off into your hand as a free part, to set down anywhere at any angle (the
		# rig's main part stays: everything hangs off it)
		var rest: Array = parts.duplicate()
		rest.remove_at(i)   # what it held up hangs loose until it's joined on again (LooseParts)
		var gp: Dictionary = parts[i]
		econ.stock.append(stock_ent(gp.t, float(gp.get("hp_left", Parts.def(gp.t).hp)), Parts.def(gp.t).hp))
		parts = rest
		var d := Parts.def(gp.t)
		_build_view_for(Parts.CATEGORIES.find("painted") if d.stats.has("art") else Parts.CATEGORIES.find(Parts.category(gp.t)))
		if d.stats.has("art"):
			painted_group = Parts.painted_group(gp.t)
		var gl := build_list()
		build_sel = gl.find(gp.t)
		weld_angle = float(int(gp.get("rot", 0)) * 90)
		weld_layer = int(gp.get("layer", 1))   # it keeps its draw layer
		_rebuild()
		hud.toast("Picked up %s: set it down anywhere (R turns it, Ctrl+R by a degree, right click puts it away)" % d.name)
		return true
	carry_cab = i
	build_rot = int(parts[i].get("rot", 0))
	build_flip = bool(parts[i].get("flip", false))
	if _free_shift_ok(i):
		hud.toast("Moving %s: drag and let go, or click where it goes (R rotates, right click or Esc puts it back)" % Parts.def(parts[i].t).name)
	else:
		hud.toast("Moving %s: it keeps to the grid while the rig has tracks, legs, joints, pistons or drills (they need it). Right click or Esc puts it back" % Parts.def(parts[i].t).name, 5.0)
	return true

## build mode: pick up the crew cab (part `i`, or the first cockpit) to place it somewhere else on the rig
func start_cab_move(i := -1) -> void:
	if mode != "build":
		return
	if i < 0:
		for k in parts.size():
			if Parts.def(parts[k].t).role == "cockpit":
				i = k
				break
	if i < 0:
		return
	carry_cab = i
	build_target = "rig"
	build_rot = int(parts[i].get("rot", 0))
	hud.toast("Moving the crew cab: click where it goes (R rotates, right click or Esc cancels)")

# ---------------- shields, EMP, anchors, comms ----------------
## per frame: the shield pool's size and recharge from the shield parts (recharging only with power), the EMP's
## automatic pulse at raiders in range, and the anchors' deployed look
func _defence_tick(dt: float) -> void:
	var mx := 0.0
	var regen := 0.0
	var rad := 0.0
	var emp := {}
	for p in working_parts():
		var d := Parts.def(p.t)
		if d.role == "shield":
			mx += float(d.stats.get("shield_hp", 0.0)) * 0.05          # scaled to the game's damage numbers
			regen += float(d.stats.get("regen_hp_s", 0.0)) * 0.05
			rad = maxf(rad, float(d.stats.get("radius_m", 4.0)))
		elif d.role == "emp":
			emp = d.stats
		elif d.role == "anchor":
			p["on"] = anchored
	var ratio: float = float(production.site_power.get("rig", {}).get("ratio", 1.0)) if production.site_power.has("rig") else 1.0
	shield.max = mx
	shield.radius = rad
	shield.hp = clampf(float(shield.hp) + regen * ratio * dt, 0.0, mx)
	shield.flash = maxf(0.0, float(shield.flash) - dt)
	vehicle_view.shield = shield
	emp_cool = maxf(0.0, emp_cool - dt)
	if not emp.is_empty() and emp_cool <= 0.0 and mode != "build":
		var com: Vector2 = sim.vehicle_state().get("com", Vector2.ZERO)
		var reach: float = float(emp.get("radius_m", 40.0)) * 0.5
		var hit := 0
		for rd in combat.raiders:
			if (rd.pos as Vector2).distance_to(com) < reach:
				rd["stun"] = float(emp.get("disables_s", 8.0))
				hit += 1
		if hit > 0:
			emp_cool = 15.0
			vehicle_view.emp_t = 0.0
			vehicle_view.emp_r = reach
			hud.toast("EMP pulse: %d raider%s knocked out" % [hit, "" if hit == 1 else "s"])

## Delete: fire every decoupler on the rig. The decouplers let go (mechanical ones go back in the inventory, explosive
## ones are spent with a bang) and everything no longer joined to the cab drops away as a wreck you can salvage
func fire_decouplers() -> void:
	if mode != "drive":
		return
	var st: Dictionary = sim.vehicle_state()
	var keep := []
	var fired := 0
	var couplings := []
	var where: Vector2 = st.com
	for i in parts.size():
		var p: Dictionary = parts[i]
		var d := Parts.def(p.t)
		if d.get("sub", "") == "decoupler" or String(p.t).begins_with("decoupler"):
			fired += 1
			where = _part_world(st, i)
			if String(p.t).contains("explosive"):
				vehicle_view._fx_burst(where, Vector2(0, 2), 1.2)
			else:
				couplings.append(p)   # the coupling plate stays with the parked section, so it can dock back
		else:
			keep.append(p)
	if fired == 0:
		hud.toast("No decouplers on the rig")
		return
	var attached: Array = Parts.prune(keep)
	var dropped := []
	var section := []
	for p in keep:
		if not attached.has(p):
			var def: Dictionary = Parts.def(p.t)
			dropped.append(stock_ent(p.t, p.hp_left, def.hp))
			var q: Dictionary = p.duplicate()
			for k in RUNTIME_PART_KEYS:
				q.erase(k)
			section.append(q)
	for p in couplings:
		var q: Dictionary = p.duplicate()
		for k in RUNTIME_PART_KEYS:
			q.erase(k)
		if dropped.is_empty():
			econ.stock.append(stock_ent(p.t, p.hp_left, Parts.def(p.t).hp))
		else:
			section.push_front(q)
			dropped.append(stock_ent(p.t, p.hp_left, Parts.def(p.t).hp))
	if dropped.size() > 0:
		# the dropped section stays parked where it fell, remembering its layout, so a docking clamp can take it back
		var w: Dictionary = wrecks.add(where.x, "section", dropped, {})
		w["section"] = w.get("section", []) + section
	parts = attached
	_rebuild()
	var clamp := working_parts().any(func(p): return Parts.def(p.t).get("sub", "") == "docking_clamp")
	hud.toast("Decoupled: %d part(s) parked%s" % [dropped.size(), (" (dock them back with a docking clamp: L)" if clamp else " (salvage them on foot with F)") if dropped.size() > 0 else ""])

## L near a parked section (one dropped by decouplers): a docking clamp on the rig takes it back, every part in its
## old place, as far as the rig's layout still allows; "" when there is nothing to dock
func dock_section() -> String:
	var clamps := []
	for i in parts.size():
		if Parts.def(parts[i].t).get("sub", "") == "docking_clamp":
			clamps.append(i)
	if clamps.is_empty():
		return ""
	var st: Dictionary = sim.vehicle_state()
	for w in wrecks.list:
		if not w.has("section"):
			continue
		var wp := Vector2(w.x, wrecks.wreck_y(w))
		var near := false
		for i in clamps:
			var cw: Vector2 = _part_world(st, i)
			if absf(cw.x - wp.x) < Parts.def(parts[i].t).grab_range + 4.0 and absf(cw.y - wp.y) < 6.0:
				near = true
		if not near:
			continue
		var back := 0
		var left := []
		var occ := Parts.occupancy(parts)
		for q in w.section:
			if Parts.cells(q).any(func(c): return occ.has(c)) or not Parts.connected_ok(parts + [q]):
				left.append(q)
				continue
			parts.append(q.duplicate())
			occ = Parts.occupancy(parts)
			back += 1
		# a second pass picks up parts that needed a neighbour from the section first
		for q in left.duplicate():
			if not Parts.cells(q).any(func(c): return occ.has(c)) and Parts.connected_ok(parts + [q]):
				parts.append(q.duplicate())
				occ = Parts.occupancy(parts)
				left.erase(q)
				back += 1
		if back == 0:
			hud.toast("Can't dock: the rig's layout has changed where the section joined")
			return "blocked"
		w.section = left
		w.parts = left.map(func(q): return stock_ent(q.t, q.get("hp_left", 1.0), Parts.def(q.t).hp))
		if left.is_empty():
			wrecks.list.erase(w)
		_rebuild()
		hud.toast("Docked: %d part(s) rejoined the rig" % back + (", %d didn't fit" % left.size() if left.size() > 0 else ""))
		return "docked"
	return ""

## End: drop or raise the rig's anchors and outriggers, locking it to the ground (for drilling, winching or lifting)
func toggle_anchors() -> void:
	if not working_parts().any(func(p): return Parts.def(p.t).role == "anchor"):
		hud.toast("No anchors or outriggers on the rig")
		return
	if mode != "drive":
		return
	anchored = not anchored
	sim.set_jacked(anchored)
	hud.toast("Anchored: the rig is locked in place (End to raise)" if anchored else "Anchors up")

## how far the drone can fly from the rig: radio antennas and drone relays extend it
func drone_range() -> float:
	var extra := 0.0
	for p in working_parts():
		var d := Parts.def(p.t)
		if d.role == "comms":
			extra += float(d.stats.get("extends_range_m", d.stats.get("range_m", 0.0))) * 0.05
	return DRONE_RANGE + extra

# ---------------- dev tools (F12) ----------------
## put the rig down at world x `x` (on the surface), leaving build mode or getting back in first
var course   # the physics test course (dev, scripts/test_course.gd)
var susp_widget   # the in-drive suspension panel (scripts/suspension_widget.gd)
## the player's suspension setting for the rig (stiffness and damping multipliers, ride lift m); saved with the game
var suspension := {"stiff": 1.0, "damp": 1.0, "lift": 0.0}

## the transfer case on the gauge cluster: low range and 4WD (else 2WD, rear axles driven); saved with the game
var drivetrain := {"low": false, "awd": true, "auto": true}
var gear_panel: GearPanel
var weapon_panel: WeaponPanel
var dash_gauges: DashGauges   # the dash's gauge pod, bottom left
var dash_controls: DashControls   # the dash's control panel, bottom right
var road_map: RoadMap   # the road log (Tab) and the map's memory
var fork_card: ForkCard   # the junction card
var forks_in_test := false   # tests: junctions ask and lock as in play
var facing := 1.0   # +1 the rig faces east as built, -1 turned round to face west (TurnAround)
var _build_from_foot := false   # build mode was opened on foot (B), so leaving it goes back on foot

## driving into a new land (biome) on the frontier: its name and a line about it, as a banner. Biomes run about five
## minutes of driving, so each one is an arrival. Only going forward (past the frontier), and only once it's settled
## (the land 60 m on is the same), so a border doesn't flicker it.
const LANDS := {
	"grassland": ["THE GRASSLANDS", "Firm ground and long sightlines: high-range country."],
	"forest": ["THE FORESTS", "Timber to cut, and things that hide among the trees."],
	"jungle": ["THE JUNGLE", "Mud, rain and rubber trees. Low range and patience."],
	"desert": ["THE DUNE SEA", "Soft sand as far as you can see: low range, and mind the fuel."],
	"salt_flats": ["THE SALT FLATS", "Hard, flat and blinding. Brine lies under the crust."],
	"tundra": ["THE TUNDRA", "Snow, permafrost and frozen lakes. Spiked tyres bite here."],
	"mountains": ["THE HIGH COUNTRY", "Steep climbs and long drops: gear down before the grade."],
	"volcanic": ["THE ASHLANDS", "Tar pits and hot rock. Tread carefully."],
	"wreck_fields": ["THE WRECK FIELDS", "Dead rigs to the horizon: salvage, and scavengers after it."],
	"highway": ["THE OLD HIGHWAY", "Broken overpasses and cars the weeds are swallowing. Firm going, and plenty left to pick over."],
	"town": ["A DEAD TOWN", "Empty porches, a church with no bell. Somebody still trades out of the general store."],
	"ruins": ["THE RUINED CITY", "Towers with no floors, streets of rubble, trees on the rooftops. The richest salvage, and the worst company."],
}
var _land_now := ""
var _land_t := 0.0
func _land_banner(dt: float) -> void:
	_land_t -= dt
	if _land_t > 0.0 or mode == "build":
		return
	_land_t = 0.5
	var st: Dictionary = vstate()
	if st.is_empty():
		return
	var x: float = float(st.pos.x)
	var b: String = sim.biome_at(x)
	if _land_now == "":
		_land_now = b   # where the road starts: no banner
		return
	if b == _land_now or sim.biome_at(x + 60.0) != b or x < float(road_log.counts.get("max_x", 0.0)) - 40.0:
		return
	_land_now = b
	if LANDS.has(b) and not testing:
		hud.banner = [LANDS[b][0], LANDS[b][1], 5.0]

## high range in soft ground lugs the engine down to a crawl: say so (now and then) and how to get out of it
var _bog_t := 0.0
func _bog_hint(dt: float, throttle: float) -> void:
	if mode != "drive" or absf(throttle) < 0.5 or bool(drivetrain.get("low", false)):
		_bog_t = 0.0
		return
	var st: Dictionary = vstate()
	var soft := ""
	for w in st.get("wheels", []):
		if String(w.get("ground", "")) in ["Sand", "Mud", "Snow", "Tar"]:
			soft = String(w.ground)
	if soft == "" or absf(float(st.get("vel", Vector2.ZERO).x)) > 1.6:
		_bog_t = maxf(0.0, _bog_t - dt)
		return
	_bog_t += dt
	if _bog_t > 2.0:
		_bog_t = -25.0   # then quiet for a while
		hud.toast("Bogging down in %s: press R for LOW range" % soft.to_lower(), 5.0)

## the rig's drivetrain profile (DrivetrainProfile.build: engine, gearbox, transfer case), redone with the parts
var dt_profile := {}

## LOW range in or out (R, the gearbox's HI/LO, the suspension panel): every rig has one (a transfer case makes it
## stronger); needs the rig (nearly) stopped. Returns false, with a toast saying why, when it can't
func try_set_low(v: bool) -> bool:
	if v == bool(drivetrain.get("low", false)):
		return true
	if v and not bool(dt_profile.get("transfer", false)):
		hud.toast("No LOW range: fit a Transfer Case (Power tab), or a gearbox with one built in", 3.5)
		return false
	var spd: float = absf(float(vstate().get("vel", Vector2.ZERO).x)) if mode == "drive" else 0.0
	if spd > 1.2:
		hud.toast("Stop first: the transfer case only shifts between HIGH and LOW at a standstill (%d km/h now)" % int(spd * 3.6), 3.0)
		return false
	drivetrain["low"] = v
	apply_drivetrain()
	hud.toast(("LOW range: %.1fx the pull at %d%% of the speed, for mud, snow and climbs" % [float(dt_profile.get("low_tq", 2.2)), int(round(float(dt_profile.get("low_spd", 0.5)) * 100.0))]) + ("" if bool(dt_profile.get("transfer_case", false)) else " (a Transfer Case makes it stronger)") if v else "HIGH range: full speed on firm ground, bogs down in soft")
	return true

func apply_drivetrain() -> void:
	dt_profile = DrivetrainProfile.build(parts + welds)
	if not bool(dt_profile.transfer):
		drivetrain["low"] = false          # no transfer case: HIGH range only
	if String(dt_profile.transmission.get("type", "automatic")) == "manual":
		drivetrain["auto"] = false         # a manual gearbox has no automatic
	if sim != null:
		sim.set_transmission(dt_profile.sim)
		sim.set_drivetrain(bool(drivetrain.get("low", false)), bool(drivetrain.get("awd", true)))
		sim.set_gearbox(bool(drivetrain.get("auto", true)), 0)
	if vehicle_view != null:
		vehicle_view.awd = bool(drivetrain.get("awd", true))

func apply_suspension() -> void:
	if sim != null:
		sim.set_rig_suspension(float(suspension.get("stiff", 1.0)), float(suspension.get("damp", 1.0)), float(suspension.get("lift", 0.0)))

## lay the test course just ahead of the rig and put the rig on its start pad, so any build can be driven over the
## same bumps and ridges and its ride compared (COURSE lines and toasts per section)
func dev_test_course() -> void:
	if course == null:
		return
	course.build(sim.vehicle_state().pos.x + 30.0)
	combat.dev_clear()
	if mode == "build":
		_key_event(KEY_B)
	if mode == "foot" or mode == "drone":
		sim.remove_player()
		sim.remove_drone()
		mode = "drive"
	sim.build_vehicle(_sim_parts(), Vector2(course.start_x(), course.origin.y + spawn_clearance()), 0.0)
	_safe_hist.clear()
	hud.toast("Test course: drive east over the bumps and ridges. F12 > Clear course removes it.")

func dev_clear_course() -> void:
	if course != null:
		course.clear()

func dev_teleport(x: float) -> void:
	if mode == "build":
		_key_event(KEY_B)
	if mode == "foot" or mode == "drone":
		sim.remove_player()
		sim.remove_drone()
		mode = "drive"
	sim.build_vehicle(_sim_parts(), Vector2(x, sim.surface_height(x) + spawn_clearance()), 0.0)
	_safe_hist.clear()
	hud.toast("Teleported to %.0f m (%s)" % [x, sim.biome_at(x).replace("_", " ")])

## the nearest lake to the rig: [shore x before it, centre x], or [] if none within 60 km
func dev_find_lake() -> Array:
	var x0: float = sim.vehicle_state().pos.x
	var best: Array = []
	# a real lake, deep enough to float in: the early ones (before 3.5 km) are shallow fords
	for l in sim.lakes_between(x0 - 60000.0, x0 + 60000.0):
		var c: float = (l.x0 + l.x1) * 0.5
		if absf(c) < 3500.0:
			continue
		if best.is_empty() or absf(c - x0) < absf(best[1] - x0):
			best = [l.x0 - 10.0, c]
	return best

## the nearest x ahead of the rig (then behind it) where `biome` is the main biome, or NAN
func dev_find_biome(biome: String) -> float:
	var x0: float = sim.vehicle_state().pos.x
	for k in range(1, 4000):
		for x in [x0 + k * 25.0, x0 - k * 25.0]:
			if sim.biome_at(x) == biome and sim.biome_at(x + 60.0) == biome:
				return x + 30.0
	return NAN

## go to another world: reload the scene on seed `seed`, carrying the rig, research and cargo across
func dev_world(seed: int) -> void:
	var ps := []
	for p in parts:
		var q: Dictionary = p.duplicate()
		for k in RUNTIME_PART_KEYS:
			q.erase(k)
		ps.append(q)
	dev_carry = {"parts": ps, "done": research.done.duplicate(), "cargo": econ.cargo.duplicate(), "stock": econ.stock.duplicate(true),
		"free": dev_free_build, "tuning": sim.get_tuning()}
	dev_seed = seed
	get_tree().paused = false
	get_tree().reload_current_scene()

## New Game+: a new world (another seed) and a fresh road log, keeping everything researched and the rig as built;
## raiders, drones, outposts and warlords are tougher by half per level
func new_game_plus() -> void:
	facing = 1.0
	sim.set_facing(1.0)
	var ps := []
	for p in parts:
		var q: Dictionary = p.duplicate()
		for k in RUNTIME_PART_KEYS + ["laid", "latched"]:
			q.erase(k)
		q["hp_left"] = Parts.def(q.t).hp
		ps.append(q)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path) + ".bak")   # the old run's backup isn't this world's
	ng_carry = {"research": research.to_save(), "parts": ps, "ng": ng_level + 1, "seed": world_seed + 7919}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	skip_title = true
	get_tree().paused = false
	get_tree().reload_current_scene()

func _ng_restore() -> void:
	# everything learned carries: the tree, parts reverse-engineered from wrecks, discoveries and the samples paid
	if ng_carry.has("research"):
		research.from_save(ng_carry.research)
	else:
		research.done = ng_carry.done
	parts = ng_carry.parts
	ng_carry = {}
	econ.update_stats(working_parts())
	sim.build_vehicle(_sim_parts(), Vector2(0, sim.surface_height(0) + spawn_clearance()), 0.0)
	hud.toast("NEW GAME+ %d: a new road, the same rig and know-how. Everything out there hits harder." % ng_level, 9.0)

func _dev_restore() -> void:
	parts = dev_carry.parts
	research.done = dev_carry.done
	econ.cargo = dev_carry.cargo
	econ.stock = dev_carry.stock
	dev_free_build = dev_carry.free
	sim.set_tuning(dev_carry.tuning)
	dev_carry = {}
	var x := 0.0
	sim.build_vehicle(_sim_parts(), Vector2(x, sim.surface_height(x) + spawn_clearance()), 0.0)
	econ.update_stats(working_parts())
	hud.toast("World %d" % world_seed)

# ---------------- night and lamps ----------------
func _update_night(dt: float, vst: Dictionary) -> void:
	day_t += dt
	match String(settings.get_value("time_of_day")):
		"dusk":
			darkness = 0.0
		"night":
			darkness = 1.0
		_:
			darkness = 0.5 - 0.5 * cos(day_t / NIGHT_CYCLE_S * TAU)   # starts at dusk, darkest half way round
	canvas_mod.color = Color.WHITE.lerp(Color(0.42, 0.46, 0.62), darkness * 0.9)   # moonlit, not black: the rig stays readable
	# build mode: work lights on. The scene eases up to a little brighter than full day, night or not, and the rust
	# grade on the rig is eased back, so every part reads clearly while you build
	_build_light = move_toward(_build_light, 1.0 if mode == "build" else 0.0, get_process_delta_time() * 3.0)   # real time: build mode freezes the clock
	if _build_light > 0.0:
		canvas_mod.color = canvas_mod.color.lerp(Color(1.18, 1.16, 1.12), _build_light)
		grade_material().set_shader_parameter("strength", 1.0 - 0.6 * _build_light)
	elif _grade_mat != null:
		_grade_mat.set_shader_parameter("strength", 1.0)
	if events != null and events.flash > 0.0:
		canvas_mod.color = canvas_mod.color.lerp(Color(1.0, 1.0, 1.08), events.flash * 0.85)   # lightning lights up the world
	sky.night = darkness * (1.0 - _build_light)
	var was := lights_lit
	lights_lit = bool(_lights_user) if _lights_user != null else darkness > 0.4
	if lights_lit and not was and _lights_user == null and (parts + welds).any(func(p): return Parts.def(p.t).role == "light"):
		hud.toast("Night is falling: lights on (I switches them)")
	if rig_lights == null:
		rig_lights = RigLights.new()
		world_root.add_child(rig_lights)
	rig_lights.update_lamps(vst, parts, part_body, lights_lit and mode != "build", darkness, welds)
	vehicle_view.lamps_on = lights_lit

# ---------------- recovery ----------------
# While driving, every half second the rig's position is noted if it is moving freely (over 1.2 m/s, roughly upright,
# on the ground); the 12 s up to the latest such spot are kept, for as long as the rig stays stuck. Recover (Backspace) puts the rig back upright on the surface at the last
# spot from 2 s before it last moved freely (just short of whatever trapped it); Tow to camp (Home) sets it down
# beside the camp.
## physics glitch guard: if the rig's or the player's body ever comes back with a non-finite position (a physics
## blow-up: NaN), put them back where they last were and write what was going on to user://physics_glitch.txt, so the
## game carries on and the cause can be found
var _good := {}
func _fin2(v) -> bool:
	return v is Vector2 and is_finite(v.x) and is_finite(v.y)

func _nan_guard(st: Dictionary, ps: Dictionary) -> bool:
	# the sim fixes a blow-up inside its own step (puts the rig back on its last good step); note what went bad
	var sg: String = sim.take_glitch()
	if sg != "":
		var gf := FileAccess.open("user://physics_glitch.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://physics_glitch.txt") else FileAccess.WRITE)
		if gf != null:
			gf.seek_end()
			gf.store_line("=== %s · sim caught a blow-up in %s at x=%.1f · mode %s · clods %d · raiders %d · parts %s · welds %s" % [Time.get_datetime_string_from_system(), sg, float(st.get("pos", Vector2.ZERO).x) if _fin2(st.get("pos", Vector2.ZERO)) else -1.0, mode, st.get("clods", []).size(), combat.raiders.size(), str(parts.map(func(p): return p.t)), str(welds.map(func(w): return w.t))])
			gf.close()
		hud.toast("Physics glitch (%s): put back as it was a moment ago" % sg, 5.0)
	var rig_ok: bool = st.is_empty() or (_fin2(st.get("pos")) and is_finite(float(st.get("angle", 0.0))) and _fin2(st.get("vel", Vector2.ZERO)))
	var pl_ok: bool = ps.is_empty() or (_fin2(ps.get("pos")) and _fin2(ps.get("vel", Vector2.ZERO)))
	if rig_ok and pl_ok:
		if not st.is_empty():
			_good["rig"] = [st.pos, st.angle]
		if not ps.is_empty():
			_good["player"] = ps.pos
		return false
	var f := FileAccess.open("user://physics_glitch.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://physics_glitch.txt") else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line("=== %s · version %s · mode %s · rig ok %s · player ok %s" % [Time.get_datetime_string_from_system(), ProjectSettings.get_setting("application/config/version", "?"), mode, rig_ok, pl_ok])
		f.store_line("last good: %s" % str(_good))
		f.store_line("rig: pos %s angle %s vel %s mass %s" % [st.get("pos"), st.get("angle"), st.get("vel"), st.get("mass")])
		f.store_line("bodies: %s" % str(st.get("bodies", []).map(func(b): return b.get("pos"))))
		f.store_line("wheels: %s" % str(st.get("wheels", []).map(func(w): return [w.get("pos"), w.get("ground"), w.get("rut"), w.get("clip")])))
		f.store_line("winches: %s · clods %d" % [str(st.get("winches", [])), st.get("clods", []).size()])
		f.store_line("player: %s" % str(ps))
		f.store_line("parts: %s" % str(parts.map(func(p): return [p.t, p.x, p.y, p.get("rot", 0)])))
		f.store_line("welds: %s" % str(welds.map(func(w): return [w.t, w.x, w.y, w.get("a", 0.0), w.get("layer", 1)])))
		f.close()
	var rg: Array = _good.get("rig", [Vector2(0.0, sim.surface_height(0.0) + 3.0), 0.0])
	if not rig_ok:
		var x: float = rg[0].x
		sim.build_vehicle(_sim_parts(), Vector2(x, maxf(rg[0].y, sim.surface_height(x) + spawn_clearance())), 0.0)
		_safe_hist.clear()
	if not ps.is_empty() and (not pl_ok or not rig_ok):
		sim.remove_player()
		var pp: Vector2 = _good.get("player", rg[0] + Vector2(2.5, 0.0))
		sim.spawn_player(Vector2(pp.x, maxf(pp.y, sim.surface_height(pp.x) + 1.0)), false)
	hud.toast("Physics glitch: put the rig back where it was a moment ago (details in physics_glitch.txt)", 6.0)
	return true

var _safe_hist: Array = []   # [sim time, position]
var _safe_t := 0.0

var _rolled_t := 0.0
func _track_safe(st: Dictionary, dt: float) -> void:
	if mode != "drive" or st.is_empty():
		return
	# on its side or roof and not moving: tell the player how to get back up
	var rolled: bool = absf(wrapf(float(st.get("angle", 0.0)), -PI, PI)) > 1.2 and Vector2(st.get("vel", Vector2.ZERO)).length() < 1.0
	_rolled_t = _rolled_t + dt if rolled else 0.0
	if _rolled_t > 3.0:
		_rolled_t = -30.0   # once, then again after a while if it's still stuck
		hud.toast("Rolled over: press Backspace to set the rig back on its wheels (or drive on roof wheels, if it has them)", 6.0)
	_safe_t += dt
	if _safe_t < 0.5:
		return
	_safe_t = 0.0
	var v: Vector2 = st.get("vel", Vector2.ZERO)
	if v.length() > 1.2 and absf(wrapf(st.get("angle", 0.0), -PI, PI)) < 0.7 and not st.get("airborne", false) and not st.get("afloat", false):
		_safe_hist.append([sim_time, st.pos])
		# keep the 12 s before the newest free spot; trimming only here means the history waits, intact, however
		# long the rig then sits stuck
		while _safe_hist[0][0] < sim_time - 12.0:
			_safe_hist.pop_front()

# ---------------- welder drone ----------------
## parts the rig has lost are kept as a blueprint; a docked drone with a welder module rebuilds them in place, one at
## a time at its cells-per-second rate, from parts stock or from the materials in cargo
var lost_parts: Array = []   # [{"t", "x", "y", "rot"}], oldest first

## the rig as last built (each time you leave build mode, and before Strip rig): its grid parts and welded parts, by
## type and place. The build window's Rebuild button puts back what's missing from it
var last_rig := {}

func remember_rig() -> void:
	if parts.size() < 2:
		return   # a stripped or wrecked rig: keep the fuller layout
	last_rig = {"parts": parts.map(func(p): return {"t": p.t, "x": p.x, "y": p.y, "rot": p.get("rot", 0), "flip": p.get("flip", false), "drive": p.get("drive", true), "layer": p.get("layer", 1), "z": p.get("z", null)}),
		"welds": welds.map(func(w): return {"t": w.t, "x": w.x, "y": w.y, "a": w.get("a", 0.0), "flip": w.get("flip", false), "layer": w.get("layer", 1), "win": w.get("win", 0), "drive": w.get("drive", true), "z": w.get("z", null)})}

## take one of part t for a rebuild: from the parts stock (best stars first), else made from cargo materials (free
## build: free). Returns its hp, or -1 when there's none and not enough to make one
func _take_for_rebuild(t: String) -> float:
	var d := Parts.def(t)
	var si: int = econ.stock_index(t)
	if si >= 0:
		var hp: float = stock_hp(econ.stock[si], float(d.hp))
		_take_stock(si)
		return hp
	if dev_free_build:
		return float(d.hp)
	var cost: Dictionary = d.get("cost", {})
	if cost.is_empty() or cost.keys().any(func(k): return int(econ.cargo.get(k, 0)) < int(cost[k])):
		return -1.0
	for k in cost:
		econ.cargo[k] -= cost[k]
	return float(d.hp)

## Rebuild: put back every part and weld of the last built rig that isn't on the rig now, where it was, from stock or
## cargo. Grid parts go on in passes (a part needs a neighbour to hold it); what can't be had is listed
func rebuild_last() -> void:
	if last_rig.is_empty():
		hud.toast("Nothing to rebuild yet: the rig is remembered each time you leave build mode")
		return
	var put := 0
	var short := {}
	var want: Array = last_rig.get("parts", []).duplicate()
	for pass_i in 8:
		var left := []
		var occ := Parts.occupancy(parts)
		for np in want:
			if parts.any(func(p): return p.t == np.t and int(p.x) == int(np.x) and int(p.y) == int(np.y)):
				continue   # still there
			var cells: Array = Parts.cells(np)
			if cells.any(func(c): return occ.has(c)) or not Parts.connected_ok(parts + [np]):
				left.append(np)   # in the way, or nothing to hold it yet: maybe next pass
				continue
			var hp := _take_for_rebuild(String(np.t))
			if hp < 0.0:
				short[Parts.def(np.t).name] = int(short.get(Parts.def(np.t).name, 0)) + 1
				continue
			var q: Dictionary = np.duplicate()
			q["hp_left"] = hp
			parts.append(q)
			occ = Parts.occupancy(parts)
			put += 1
		if left.size() == want.size():
			break
		want = left
	for wd in last_rig.get("welds", []):
		if welds.any(func(w): return w.t == wd.t and Vector2(w.x, w.y).distance_to(Vector2(wd.x, wd.y)) < 0.3):
			continue
		var hp := _take_for_rebuild(String(wd.t))
		if hp < 0.0:
			short[Parts.def(wd.t).name] = int(short.get(Parts.def(wd.t).name, 0)) + 1
			continue
		var q: Dictionary = wd.duplicate()
		q["hp_left"] = hp
		welds.append(q)
		put += 1
	vehicle_view.welds = welds
	_rebuild()
	econ.update_stats(working_parts())
	var msg := "Rebuilt %d part%s" % [put, "" if put == 1 else "s"]
	if not short.is_empty():
		msg += " · short of: " + ", ".join(short.keys().map(func(k): return ("%s x%d" % [k, short[k]]) if short[k] > 1 else k))
	if put == 0 and short.is_empty():
		msg = "The rig is already as you last built it"
	hud.toast(msg, 6.0)
var _weld_acc := 0.0

func _remember_lost(p: Dictionary) -> void:
	if Parts.def(p.t).role == "cockpit":
		return
	lost_parts.append({"t": p.t, "x": p.x, "y": p.y, "rot": p.get("rot", 0)})
	if lost_parts.size() > 40:
		lost_parts.pop_front()

func _welder_tick(dt: float) -> String:
	if lost_parts.is_empty() or mode == "build" or drone.state != "docked":
		return ""
	var rate: float = drone_spec().weld
	if rate <= 0.0:
		return ""
	var occ := Parts.occupancy(parts)
	var np: Dictionary = lost_parts[0]
	var d := Parts.def(np.t)
	var cells: Array = Parts.cells(np)
	if cells.any(func(c): return occ.has(c)) or not Parts.connected_ok(parts + [np]):
		lost_parts.pop_front()   # built over, or nothing left to hold it: drop it from the blueprint
		return "skipped"
	var si: int = econ.stock_index(np.t)
	if si < 0 and not dev_free_build and d.cost.keys().any(func(k): return int(econ.cargo.get(k, 0)) < int(d.cost[k])):
		lost_parts.push_back(lost_parts.pop_front())   # can't afford this one yet: try the next
		return "short"
	_weld_acc += dt * rate
	if _weld_acc < float(cells.size()):
		return "welding"
	_weld_acc = 0.0
	var hp: float = d.hp
	if si >= 0:
		hp = stock_hp(econ.stock[si], d.hp)
		_take_stock(si)
	elif not dev_free_build:
		for k in d.cost:
			econ.cargo[k] -= d.cost[k]
	lost_parts.pop_front()
	var q: Dictionary = np.duplicate()
	q["hp_left"] = hp
	parts.append(q)
	_rebuild()
	hud.toast("Welder drone rebuilt the " + d.name)
	return "rebuilt"

## Page Down floods the ballast tanks (the rig sinks, and dives), Page Up blows them (it rises); a logic part
## driving "ballast" sets the level directly, so a controller can hold a depth
func _ballast_tick(dt: float) -> void:
	var before := ballast
	if logic.drives("ballast"):
		ballast = clampf(logic.out("ballast"), 0.0, 1.0)
	elif mode == "drive" and not cmd_on:
		ballast = clampf(ballast + (_key(KEY_PAGEDOWN) - _key(KEY_PAGEUP)) * dt * 0.35, 0.0, 1.0)
	if ballast != before:
		if not working_parts().any(func(p): return Parts.def(p.t).get("ballast", false)):
			ballast = 0.0
			if frame_count % 90 == 0:
				hud.toast("No ballast tanks fitted (alloy or composite buoyancy tanks)")
		elif int(before * 10.0) != int(ballast * 10.0):
			hud.toast("Ballast %d%% flooded" % int(round(ballast * 100.0)))
	sim.set_ballast(ballast)

## engine, tyres, wind and water beds follow the rig (or the driver on foot)
func _sound_tick(st: Dictionary, throttle: float, dt: float) -> void:
	if sfx == null or not sfx.enabled or st.is_empty():
		return
	var touching := 0.0
	for w in st.get("wheels", []):
		if w.get("contact", false):
			touching = 1.0
	var sp: float = st.get("vel", Vector2.ZERO).length()
	var running: bool = mode != "build" and _has_engine() and rig_can_drive()
	var alt: float = float(st.pos.y) - sim.surface_height(st.pos.x)
	var near_water := 1.0 if sim.water_level(camera.position.x / PPM) > -1e8 else 0.0
	sfx.gear_rpm = maxf(0.28, float(sim.gearbox_state().get("rpm", 0.28))) if mode == "drive" and running else -1.0   # the engine sound follows the real revs
	sfx.update(dt, running, absf(throttle) if mode == "drive" else 0.0, sp if mode == "drive" else 0.0, touching if mode == "drive" else 0.0, near_water, alt + events.storm * 40.0)

func cam_m() -> Vector2:
	return Vector2(camera.position.x / PPM, -camera.position.y / PPM)

## after 6 s of throttle without getting anywhere, say once (then every 40 s while it lasts) how to get unstuck
var _stuck_t := 0.0
var _stuck_x := 0.0
var _stuck_told := -99.0
func _stuck_hint(st: Dictionary, dt: float) -> void:
	if st.is_empty() or mode != "drive" or testing:
		return
	if absf(float(st.pos.x) - _stuck_x) > 1.5 or (_key(KEY_D) - _key(KEY_A)) == 0.0:
		_stuck_x = st.pos.x
		_stuck_t = 0.0
		return
	_stuck_t += dt
	if _stuck_t > 6.0 and sim_time - _stuck_told > 40.0:
		_stuck_told = sim_time
		var tips := "Stuck? Back up for a run at it, or get out (E) and dig a ramp (left mouse). BACKSPACE recovers the rig"
		if working_parts().any(func(p): return Parts.def(p.t).get("winch", false)):
			tips = "Stuck? Winch up the obstacle (T aims at the cursor), back up for a run, or dig a ramp on foot (E)"
		hud.toast(tips, 7.0)

## a toast as the rig floats off (and a warning when it goes under), saying what drives it on the water
func _water_hints(st: Dictionary) -> void:
	if st.is_empty() or mode == "build":
		return
	var afloat: bool = st.get("afloat", false)
	if afloat and not _was_afloat:
		road_log.count("floated")
		sfx.play("splash", 0.9)
		var drive := working_parts().any(func(p): return Parts.def(p.t).get("water_thrust", 0.0) > 0.0)
		hud.toast("Afloat! Screws and paddle wheels drive the rig on water" if drive else "Afloat! Road wheels only paddle slowly: fit a screw propeller or paddle wheel")
	_was_afloat = afloat
	var under: bool = float(st.get("water_level", -1e9)) > float(st.pos.y) + 0.6 and not afloat
	if under and not _sink_warned:
		hud.toast("The rig is under water: buoyancy tanks keep it on the surface")
	_sink_warned = under if under else (_sink_warned and float(st.get("water_level", -1e9)) > float(st.pos.y) - 1.0)

func recover_rig(to_camp: bool) -> void:
	if mode != "drive":
		hud.toast("Board the rig and leave build mode first")
		return
	var st: Dictionary = sim.vehicle_state()
	var x: float = st.pos.x - 4.0
	var where := "a few metres back"
	if to_camp:
		if camp.parts.is_empty():
			hud.toast("No camp yet: build something on the ground first (B, then Ground)")
			return
		var right := -INF
		for p in camp.parts:
			right = maxf(right, (p.x + Parts.dims(p).x) * PG)
		x = right + 3.0   # just past the camp's last building, clear of its structures
		where = "to camp"
	else:
		# 2 s before the rig last moved freely: just short of whatever stopped it, however long it has been stuck
		if not _safe_hist.is_empty():
			var last_free: float = _safe_hist[_safe_hist.size() - 1][0]
			x = _safe_hist[0][1].x
			for k in range(_safe_hist.size() - 1, -1, -1):
				if _safe_hist[k][0] <= last_free - 2.0:
					x = _safe_hist[k][1].x
					break
			where = "to where it last drove freely"
	sim.build_vehicle(_sim_parts(), Vector2(x, sim.surface_height(x) + spawn_clearance()), 0.0)
	_safe_hist.clear()
	hud.toast("Rig recovered " + where)

var _occ_parts: Array = []
var _occ_n := -1
var _occ := {}
var _reach := 0.0
func _part_at(gx: int, gy: int) -> int:
	_occ_check()
	return int(_occ.get(Vector2i(gx, gy), -1))

func _occ_check() -> void:
	if not is_same(parts, _occ_parts) or parts.size() != _occ_n:
		_occ_parts = parts
		_occ_n = parts.size()
		_occ = Parts.occupancy(parts)
		_reach = 0.0
		for c in _occ:
			_reach = maxf(_reach, Vector2(c.x * PG, c.y * PG).length())
		_reach += 2.0 + 6.0 * float(Parts.assign_bodies(parts).jchild.size())   # arms and trailers swing out further

func _rig_reach() -> float:
	_occ_check()
	return _reach

var soft_pile: SoftPile
## the ground heaped round each tyre's foot, for soft_pile.gd: the sim sinks a tyre into mud, snow, sand and wet soil
## (by ground type and wetness; its collision circle shrinks, the drawn tyre doesn't), so the pile covers the sunk part
## and rises a little above the contact. The dev tyre sink adds its own depth on top.
const SOFT_LIP := {"Tar": Color("1e1a18"), "Mud": Color("4f3d2b"), "Snow": Color("dae6f4"), "Sand": Color("d6b474"), "Topsoil": Color("8a5e38"), "Dirt": Color("7a5232"), "Clay": Color("9a5a3a"), "Gravel": Color("807868")}
func _soft_ground_lips(vst: Dictionary) -> Dictionary:
	var out := {}
	for w in vst.get("wheels", []):
		var clip: float = float(w.get("clip", 0.0))
		var g: String = String(w.get("ground", ""))
		if clip + dev_tire_sink < 0.012 or not SOFT_LIP.has(g):
			continue
		out[int(w.part)] = [clip + dev_tire_sink, SOFT_LIP[g]]
	return out

func _sim_parts() -> Array:
	var l: Array = Parts.to_sim(parts)
	l.append_array(FrameRig.to_sim(frame))   # the tube frame: a welded bar per tube
	# a tube-frame rig's engines drive only through the driveline drawn from them to every wheel (FrameRig.drive_state)
	var tube_rig := tube_rig()
	var ds: Dictionary = FrameRig.drive_state(frame, welds) if tube_rig else {}
	sim_wheel_t = {}
	sim_wheel_w = {}
	if dev_tire_sink > 0.0:
		for e in l:
			if float(e.wheel_r) > 0.0:
				e.wheel_r = maxf(0.08, float(e.wheel_r) - dev_tire_sink)
	for wd in welds:
		if not Parts.live_weld(wd):
			continue
		var at: Vector2 = Parts.mount_center(wd)
		# a wheel set down freely is a real wheel all the same: it hangs on its suspension at exactly that spot, takes
		# the drive and the gearbox like any wheel (it has no grid part behind it: src -1)
		if Parts.is_wheel(String(wd.t)):
			for we in Parts.to_sim([{"t": wd.t, "x": 0, "y": 0, "rot": 0}]):
				if float(we.get("wheel_r", 0.0)) <= 0.0:
					continue
				we["cx"] = at.x
				we["cy"] = at.y
				we["src"] = -1
				sim_wheel_t[l.size()] = String(wd.t)
				sim_wheel_w[l.size()] = wd
				we["body"] = 0
				we["nodrive"] = not bool(wd.get("drive", true))   # not connected to the driveline: rolls free
				if tube_rig:
					we["nodrive"] = not ds.wheels.has(welds.find(wd))
				if FrameRig.has_arm(wd):
					we.merge(FrameRig.arm_sim(wd), true)   # on a swinging arm with a coilover (the tube builder)
				if dev_tire_sink > 0.0:
					we.wheel_r = maxf(0.08, float(we.wheel_r) - dev_tire_sink)
				l.append(we)
			continue
		# a working part welded on (turned off the grid, say) works all the same: an engine drives, a winch fires, a
		# thruster pushes, a wing lifts, a float floats. Its own sim part at that spot (no grid part behind it: src -1).
		# Plate, steering and decor only add their weight to the part they sit on (below); guns aim on their own (combat)
		var wdef := Parts.def(String(wd.t))
		var simfn: bool = wdef.get("winch", false) or float(wdef.get("torque", 0.0)) > 0.0 or float(wdef.get("power", 0.0)) > 0.0 			or float(wdef.get("thrust", 0.0)) > 0.0 or float(wdef.get("lift", 0.0)) > 0.0 or float(wdef.get("wing_area", 0.0)) > 0.0 			or wdef.get("sensor", false) or float(wdef.get("gyro_torque", 0.0)) > 0.0 or wdef.get("hover", false) 			or ["disp", "water_thrust", "ballast", "rudder"].any(func(k): return wdef.has(k))
		if simfn and not wdef.get("piston", false) and not Parts.weld_only(String(wd.t)) and not (wdef.role in ["track", "leg", "hinge", "rotator"]):
			for we in Parts.to_sim([{"t": wd.t, "x": 0, "y": 0, "rot": 0}]):
				we["cx"] = at.x
				we["cy"] = at.y
				we["src"] = -1
				we["body"] = 0
				we["channel"] = 0
				we["ang"] = deg_to_rad(float(wd.get("a", 0.0)))   # its collision box turns with it
				if tube_rig and FrameRig.is_engine(String(wd.t)) and not ds.engines.has(welds.find(wd)):
					we["torque"] = 0.0   # no driveline to every wheel: it runs, but drives nothing
					we["power"] = 0.0
				l.append(we)
			continue
		# a structural part set down freely is solid: its own collision box at that spot and angle (body panels, decor,
		# steering, guns and lamps only add their weight to the part under them, below)
		if wdef.role in ["struct", "storage", "fuel_tank", "fluid_tank", "battery", "machine", "lab", "generator", "reactor", "cockpit", "shield", "repair", "radar", "gpr", "anchor", "grab", "feeder", "pump", "smoke", "emp", "mine_layer", "solar"] 				and not Parts.weld_only(String(wd.t)) and not Parts.is_decor(String(wd.t)) and not Parts.is_controls(String(wd.t)) and not simfn:
			var wsz: Vector2 = Parts.weld_size(String(wd.t))
			for we in Parts.to_sim([{"t": wd.t, "x": 0, "y": 0, "rot": 0}]):
				we["cx"] = at.x
				we["cy"] = at.y
				we["hw"] = wsz.x * PG * 0.5
				we["hh"] = wsz.y * PG * 0.5
				we["src"] = -1
				we["body"] = 0
				we["channel"] = 0
				we["ang"] = deg_to_rad(float(wd.get("a", 0.0)))
				l.append(we)
			continue
		var best := -1
		var bd := INF
		for k in l.size():
			var e: Dictionary = l[k]
			if e.wheel_r > 0.0 or e.body != 0 or e.sensor:
				continue
			var dd: float = Vector2(e.cx, e.cy).distance_to(at)
			if dd < bd:
				bd = dd
				best = k
		if best >= 0:
			l[best].mass = float(l[best].mass) + float(Parts.def(wd.t).mass)
	sim_src = l.map(func(e): return e.src)
	part_body = Parts.assign_bodies(parts).body
	return l

## world transform of a rig body (body 0 is the chassis)
func body_xf(st: Dictionary, b: int) -> Array:
	var bs: Array = st.get("bodies", [])
	if b > 0 and b < bs.size():
		return [bs[b].pos, bs[b].angle]
	return [st.pos, st.angle]

func src_of(sim_index: int) -> int:
	return sim_src[sim_index] if sim_index >= 0 and sim_index < sim_src.size() else -1

# ---------------- smooth drawing between fixed physics steps ----------------
# The sim steps in fixed 1/120 s slices and banks the remainder (IronSim::step), so a frame advances physics by 0, 1, 2
# or more steps depending on how the frame time falls; drawn raw, the rig and camera judder. sim_accum mirrors that
# remainder with the same arithmetic (clamp to 0.1 s, subtract whole steps; reset with init_world), and drawing moves
# each body on along its velocity by it, so it shows where the body is at this frame. Rendering only: the game logic
# keeps reading the real sim state.
const SIM_DT := 1.0 / 120.0
var sim_accum := 0.0

func _track_sim_accum(dt: float) -> void:
	sim_accum += minf(dt, 0.1)
	while sim_accum >= SIM_DT:
		sim_accum -= SIM_DT

## a copy of a point-body state (player, drone) moved on by the banked time
func _ahead_point(s: Dictionary) -> Dictionary:
	if s.is_empty() or not s.has("vel"):
		return s
	var o := s.duplicate()
	o.pos = s.pos + s.vel * sim_accum
	return o

## a copy of the vehicle state with every rig-attached point moved on by the chassis velocity x the banked time
## (ground-fixed points such as winch anchors stay put)
func _ahead_vehicle(s: Dictionary) -> Dictionary:
	if s.is_empty() or not s.has("vel"):
		return s
	var off: Vector2 = s.vel * sim_accum
	if off == Vector2.ZERO:
		return s
	var o := s.duplicate(true)
	o.pos += off
	o.com += off
	for w in o.get("wheels", []):
		w.pos += off
		w.mount += off
	for b in o.get("bodies", []):
		b.pos += off
	for pz in o.get("pistons", []):
		pz.base += off
		pz.pad += off
	for w in o.get("winches", []):
		w.origin += off
	for j in o.get("joints", []):
		if j.has("a"):
			j.a += off
			j.b += off
	return o

## build mode: turn the part in hand: a grid part by a quarter turn either way (lights only face front or back), a
## free one by 15 degrees (5 with `fine`)
var build_flip := false
func rotate_in_hand(dir: int, fine: bool) -> void:
	if mode != "build":
		return
	if free_place():
		weld_angle = fposmod(weld_angle + (5.0 if fine else 15.0) * float(dir), 360.0)
		return
	if Parts.def(build_part()).get("role", "") == "light":
		build_rot = 0 if build_rot == 2 else 2      # lights face front or back only
	else:
		build_rot = (build_rot + dir + 4) % 4

## build mode: move the build site. The next click on open ground near you (or near the rig) sets the rig down
## there, jacked up to be built on: on the rim of a hole instead of in it, on level ground, out of the water
var site_pick := false
func start_site_move() -> void:
	if mode != "build":
		return
	site_pick = not site_pick
	if site_pick:
		hud.toast("Move the build site: click open ground near you (within %d m) to set the rig down there; M or right click cancels" % int(SITE_REACH), 5.0)

func _move_site(at: Vector2) -> bool:
	var st: Dictionary = sim.vehicle_state()
	var ps: Dictionary = sim.player_state()
	var who: Vector2 = Vector2(ps.pos) if _build_from_foot and not ps.is_empty() else Vector2(st.pos)
	if absf(at.x - who.x) > SITE_REACH:
		hud.toast("Too far: the build site has to be within %d m of %s" % [int(SITE_REACH), "you" if _build_from_foot else "the rig"])
		return false
	var g: float = _floor_under(at.x, at.y)
	if sim.water_level(at.x) > g + 0.2:
		hud.toast("Not in the water: pick dry ground for the build site")
		return false
	var y: float = g + spawn_clearance() + BUILD_LIFT
	for dx in [-1.5, 0.0, 1.5]:
		if sim.is_solid(Vector2(at.x + dx, y + 0.6)):
			hud.toast("No room there: the rig needs open ground with headroom")
			return false
	sim.build_vehicle(_sim_parts(), Vector2(at.x, y), 0.0)
	site_pick = false
	hud.toast("Build site moved")
	return true

## the ground under the rig where it stands (the floor of a pit or a cave, not the land's top surface above it):
## searched down from just above the rig; the top surface if nothing is found
func _floor_under(x: float, rig_y: float) -> float:
	var g: float = _ground_at(x, rig_y + 0.3, 40.0)
	return sim.surface_height(x) if is_nan(g) else g

## a part going into stock: stars (1-3) are what the panels show; "hp" keeps its exact health, so taking a part off
## and fitting it again doesn't repair it (stars alone rounded up: anything over 67% came back whole)
static func stock_ent(t: String, hp_left: float, max_hp: float) -> Dictionary:
	var f: float = clampf(hp_left / maxf(0.001, max_hp), 0.01, 1.0)
	return {"t": t, "stars": clampi(int(ceil(f * 3.0)), 1, 3), "hp": f}

## the health a stock entry is fitted with
## take a stock entry out to fit it: a crate packed by Strip rig gives back what it holds (straight into cargo, over
## capacity if need be: nothing is lost), wherever it is fitted from (rebuild, presets, the welder)
func _take_stock(si: int) -> void:
	var box: Dictionary = econ.stock[si].get("contents", {})
	for k in box:
		econ.cargo[k] = int(econ.cargo.get(k, 0)) + int(box[k])
	econ.stock.remove_at(si)

static func stock_hp(ent: Dictionary, max_hp: float) -> float:
	return max_hp * (float(ent.hp) if ent.has("hp") else float(ent.get("stars", 3)) / 3.0)

func _rebuild() -> void:
	_occ_n = -1   # parts may have moved in place (a carried part set down, a swap): the cell map must be redone
	_drop_floating_welds()
	var st: Dictionary = sim.vehicle_state()
	econ.update_stats(working_parts())
	apply_drivetrain()   # a gearbox, transfer case, engine or tyre fitted or taken off changes the drivetrain
	for p in parts:
		p.erase("latched")
	if mode == "build":
		# keep the rig floating clear of the ground as it grows (a new track or wheel mustn't start buried)
		var bx: float = st.pos.x
		var y: float = maxf(st.pos.y, _floor_under(bx, float(st.pos.y)) + spawn_clearance() + BUILD_LIFT)
		sim.build_vehicle(_sim_parts(), Vector2(bx, y), 0.0)
		return
	sim.build_vehicle(_sim_parts(), st.pos, st.angle)

func _place_part() -> void:
	var g: Dictionary = _ghost_info(sim.vehicle_state())
	if g.is_empty():
		return
	if not g.ok:
		hud.toast(("Can't move it there: " if carry_cab >= 0 else "Can't build: ") + g.why)
		return
	if g.get("weld", false):
		var wdef: Dictionary = Parts.def(g.t)
		var whp: float = wdef.hp
		var wsi: int = econ.stock_index(g.t)
		if wsi >= 0:
			whp = stock_hp(econ.stock[wsi], wdef.hp)
			_take_stock(wsi)
		elif not dev_free_build:
			for k in wdef.cost:
				econ.cargo[k] -= wdef.cost[k]
		welds.append({"t": g.t, "x": snappedf(g.cx, 0.01), "y": snappedf(g.cy, 0.01), "a": g.a, "flip": g.flip, "layer": g.layer, "hp_left": whp})
		if Parts.def(g.t).role == "wheel":
			welds[-1]["drive"] = false   # it rolls free until connected to the driveline (click the driveline's grip)
		vehicle_view.welds = welds
		if Parts.live_weld(welds[-1]):
			_rebuild()
		road_log.count("built")   # weld parts count toward "add parts to your rig" like grid parts
		hud.toast("Weld part: %s, %s layer (R / Shift+R turn 15 degrees, Shift+wheel 5, F flips, L / [ ] layer, right click takes it off)" % [wdef.name, Parts.LAYERS[int(g.layer)]])
		_hand_after_place(g.t, wsi >= 0)
		return
	if carry_cab >= 0:
		parts[carry_cab].x = g.x
		parts[carry_cab].y = g.y
		parts[carry_cab].rot = g.rot
		var moved: String = Parts.def(parts[carry_cab].t).name
		var f := Vector2(float(g.get("fx", 0.0)), float(g.get("fy", 0.0)))
		if _free_shift_ok(carry_cab):
			_shift_rest(carry_cab, f)   # the rest stays put as free parts, joined up or not
		carry_cab = -1
		_rebuild()
		if f.length() > 0.005:
			# the body sits `f` cells off the grid: the rig's frame moves by that much and everything else moved back by
			# it (_shift_rest), so only the body moves on screen
			var st0: Dictionary = sim.vehicle_state()
			var np: Vector2 = Vector2(st0.pos) + f * PG
			np.y = maxf(np.y, _floor_under(np.x, np.y) + spawn_clearance() + BUILD_LIFT)
			sim.build_vehicle(_sim_parts(), np, 0.0)
			if _build_cam_off != null:
				_build_cam_off -= np - Vector2(st0.pos)
		hud.toast("Moved " + moved)
		return
	var d: Dictionary = Parts.def(g.t)
	var hp: float = d.hp
	var si: int = econ.stock_index(g.t)
	var packed := {}
	if si >= 0:
		# salvaged parts go on first; their condition sets the starting HP
		hp = stock_hp(econ.stock[si], d.hp)
		packed = econ.stock[si].get("contents", {})
		econ.stock.remove_at(si)
	else:
		for k in d.cost:
			if not dev_free_build:
				econ.cargo[k] -= d.cost[k]
	var np := {"t": g.t, "x": g.x, "y": g.y, "rot": g.rot, "hp_left": hp}
	if d.role == "wheel":
		np["drive"] = false   # it rolls free until connected to the driveline (click the driveline's grip)
	if build_flip and Parts.def(g.t).role != "weapon":
		np["flip"] = true
	var swapped := []
	if g.target == "rig" and not g.get("swap", []).is_empty():
		var idx: Array = g.swap.duplicate()
		idx.sort()
		idx.reverse()
		for k in idx:
			var old_p: Dictionary = parts[k]
			var od := Parts.def(old_p.t)
			var ent := stock_ent(old_p.t, float(old_p.get("hp_left", od.hp)), od.hp)
			var rest: Array = parts.duplicate()
			rest.remove_at(k)
			_pack_into(ent, rest)
			econ.stock.append(ent)
			swapped.append(od.name)
			parts.remove_at(k)
	if g.target == "ground":
		_add_camp_part(np)
	else:
		parts.append(np)
		road_log.count("built")
		_rebuild()
	if not packed.is_empty():
		econ.update_stats(working_parts())
		var left: Dictionary = econ.add_cargo(packed)       # a stored container unpacks its contents back into cargo
		for k in left:                                       # never lose any: what doesn't fit rides along over capacity
			econ.cargo[k] = int(econ.cargo.get(k, 0)) + int(left[k])
	_hand_after_place(g.t, si >= 0)
	if not swapped.is_empty():
		hud.toast("Built the %s: %s went back to your parts inventory" % [d.name, ", ".join(swapped)])
		return
	hud.toast("Built " + d.name + (" (salvaged)" if si >= 0 else "") + (" at camp" if g.target == "ground" else "") + (", contents unpacked" if not packed.is_empty() else ""))

## after a part is placed the hand empties: the next click never sets down something you didn't pick. Holding Shift
## keeps the same part in hand to place another, while there's another to place: a salvaged part only while salvaged
## stock of it is left, a built one while you can still pay for it. Never a different part
func _hand_after_place(t: String, from_stock: bool) -> void:
	var keep := Input.is_key_pressed(KEY_SHIFT) or _keep_hand_test
	if keep:
		keep = econ.stock_index(t) >= 0 if from_stock else (dev_free_build or production.can_make(t) == "")
	var i: int = build_list().find(t) if keep else -1
	build_sel = i
	if i < 0:
		_ghost_cache = {}

var _keep_hand_test := false   # tests: stand in for holding Shift

## build mode, middle click: the eyedropper. The part under the cursor (a weld part first, then a grid part, on the rig
## or at camp) becomes the part to build, in its tab, with its rotation; a weld part also lends its angle, flip and layer
func _pick_sample() -> void:
	if carry_cab >= 0:
		return
	var t := ""
	var rot := 0
	if build_target == "ground":
		var w: Vector2 = mouse_world()
		var ci: int = Parts.part_at(camp.parts, Vector2i(int(floor(w.x / PG)), int(floor(w.y / PG))))
		if ci >= 0:
			t = camp.parts[ci].t
			rot = int(camp.parts[ci].get("rot", 0))
	else:
		var st: Dictionary = sim.vehicle_state()
		var local: Vector2 = (mouse_world() - st.pos).rotated(-st.angle)
		var wk := _weld_at(local / PG)
		if wk >= 0:
			var wd: Dictionary = welds[wk]
			_build_view_for(Parts.CATEGORIES.find("decor" if Parts.is_decor(String(wd.t)) else ("steering" if Parts.is_controls(String(wd.t)) else "weld")))
			var wl := build_list()
			if wl.has(wd.t):
				build_sel = wl.find(wd.t)
				weld_angle = float(wd.get("a", 0.0))
				weld_flip = bool(wd.get("flip", false))
				weld_layer = int(wd.get("layer", 1))
				hud.toast("Picked the weld part %s (%d degrees%s, %s layer)" % [Parts.def(wd.t).name, int(weld_angle), ", flipped" if weld_flip else "", Parts.LAYERS[weld_layer]])
			return
		var i: int = _part_at(int(round(local.x / PG)), int(round(local.y / PG)))
		if i >= 0:
			t = parts[i].t
			rot = int(parts[i].get("rot", 0))
	if t == "":
		return
	var d := Parts.def(t)
	# a painted part is found in the Painted tab; any other part in its own tab
	_build_view_for(Parts.CATEGORIES.find("painted") if d.stats.has("art") else Parts.CATEGORIES.find(Parts.category(t)))
	if d.stats.has("art"):
		painted_group = Parts.painted_group(t)
	var l := build_list()
	if not l.has(t):
		hud.toast("Can't pick %s: not researched and none in the parts inventory" % d.name)
		return
	build_sel = l.find(t)
	build_rot = rot
	hud.toast("Picked %s" % d.name)

## removing a part puts it back in the parts stock as it is (no material refund)
func _remove_part() -> void:
	if carry_cab >= 0:
		carry_cab = -1
		hud.toast("Move cancelled: the part stays where it was")
		return
	if build_target == "ground":
		var w: Vector2 = mouse_world()
		var c := Vector2i(int(floor(w.x / PG)), int(floor(w.y / PG)))
		var i: int = Parts.part_at(camp.parts, c)
		if i < 0:
			return
		var cp: Dictionary = camp.parts[i]
		sim.remove_static(cp.get("sid", -1))
		camp.parts.remove_at(i)
		econ.stock.append(stock_ent(cp.t, cp.hp_left, Parts.def(cp.t).hp))
		_update_camp_origin()
		return
	var st: Dictionary = sim.vehicle_state()
	var local: Vector2 = (mouse_world() - st.pos).rotated(-st.angle)
	var wk := _weld_at(local / PG)
	if wk >= 0:
		var wname: String = Parts.def(welds[wk].t).name
		var wlive: bool = Parts.live_weld(welds[wk])
		_weld_to_stock(wk)
		vehicle_view.welds = welds
		if wlive:
			_rebuild()
		hud.toast("Took off the weld part %s: it is in your parts inventory" % wname)
		return
	var i: int = _part_under(local / PG)
	# a cab or seat comes off like any part now (steering wheels and levers drive the rig, not the cab)
	if i < 0:
		return
	var rest: Array = parts.duplicate()
	rest.remove_at(i)   # what it held up hangs loose until it's joined on again, or falls when you drive (LooseParts)
	if rest.is_empty():
		hud.toast("That's the last part of the rig: it stays")
		return
	var d: Dictionary = Parts.def(parts[i].t)
	var ent := stock_ent(parts[i].t, parts[i].hp_left, d.hp)
	_pack_into(ent, rest)
	econ.stock.append(ent)
	parts = rest
	_rebuild()

# ---------------- ground camp ----------------
func camp_center(p: Dictionary) -> Vector2:
	var sz: Vector2i = Parts.dims(p)
	return Vector2((p.x + sz.x * 0.5) * PG, (p.y + sz.y * 0.5) * PG)

## a ground part needs its footprint clear of rock and other camp parts, and rock or a camp part under it
func _ground_fit(p: Dictionary) -> String:
	var supported := false
	for c in Parts.cells(p):
		var w := Vector2((c.x + 0.5) * PG, (c.y + 0.5) * PG)
		if sim.is_solid(w) or Parts.part_at(camp.parts, c) >= 0:
			return "the ground there is not clear"
		if c.y == p.y and (sim.is_solid(w + Vector2(0, -PG)) or Parts.part_at(camp.parts, c + Vector2i(0, -1)) >= 0):
			supported = true
	if not supported:
		return "needs ground or a camp part under it"
	var st: Dictionary = sim.vehicle_state()
	if camp_center(p).distance_to(st.get("com", Vector2.ZERO)) > 12.0:
		return "build within 12 m of the rig"
	return ""

func _add_camp_part(p: Dictionary) -> void:
	var sz: Vector2i = Parts.dims(p)
	var d := Parts.def(p.t)
	var belt: float = d.get("belt", 0.0) * (-1.0 if int(p.get("rot", 0)) == 2 else 1.0)
	p["sid"] = sim.add_static_box(camp_center(p), Vector2(sz.x, sz.y) * PG * 0.5, not d.get("sensor", false), belt)
	camp.parts.append(p)
	_update_camp_origin()

func _update_camp_origin() -> void:
	if camp.parts.is_empty():
		camp.origin = Vector2.INF
		return
	var c := Vector2.ZERO
	for p in camp.parts:
		c += camp_center(p)
	camp.origin = c / camp.parts.size()

# ---------------- automated smoke test (godot --headless -- --autotest) ----------------
func _autotest_controls() -> float:
	var st: Dictionary = sim.vehicle_state()
	var f := frame_count
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-at=") and f == int(a.substr(10)):
			if "--gpr" in OS.get_cmdline_user_args():
				sim.reveal(st.com + Vector2(0, -8), 14.0)
			if "--build-ui" in OS.get_cmdline_user_args():
				mode = "build"
				sim.set_jacked(true)
				build_cat = 1
			if "--research-ui" in OS.get_cmdline_user_args():
				research_open = true
			if "--logic-ui" in OS.get_cmdline_user_args():
				logic_open = true
			_finish_autotest.call_deferred()
	if f == 1:
		test_log["start_x"] = st.pos.x
		test_log["start_mass"] = int(st.mass)
		test_log["coal0"] = econ.cargo.coal
		test_log["can_drive"] = rig_can_drive()
		test_log["wheel_load"] = int(econ.stats.wheel_load)
	if f == 600:
		test_log["x_after_drive"] = snappedf(st.pos.x, 0.01)
		test_log["coal_burned"] = test_log.coal0 - econ.cargo.coal
		test_log["dig_at"] = st.pos + Vector2(2, -2)
		test_log["dig"] = sim.dig(test_log["dig_at"], 1.2, 99.0, 9.0)
	if f == 620:
		test_log["solid_after_dig"] = sim.is_solid(test_log["dig_at"])
		test_log["dig_at"] = str(test_log["dig_at"])
		_toggle_foot()
		test_log["foot_y0"] = sim.player_state().pos.y
	if f > 620 and f < 760 and mode == "foot":
		sim.set_player_input(1.0, f > 660, f > 660)
		test_log["foot_peak"] = snappedf(maxf(test_log.get("foot_peak", -99.0), sim.player_state().pos.y - test_log.foot_y0), 0.01)
	if f == 760:
		sim.remove_player()
		mode = "drive"
		sim.build_vehicle(_sim_parts(), st.pos + Vector2(0, 9), 0.0)
		test_log["parts_before_drop"] = parts.size()
	if f == 1000:
		var hp_lost := 0.0
		for p in parts:
			hp_lost += Parts.def(p.t).hp - p.get("hp_left", Parts.def(p.t).hp)
		test_log["parts_after_drop"] = parts.size()
		test_log["hp_lost"] = snappedf(hp_lost, 0.1)
		parts = Parts.starter()
		for p in parts:
			p["hp_left"] = Parts.def(p.t).hp
		sim.recover_upright()
		_rebuild()
		test_log["no_combat"] = true
		# ground camp: a workbench by hand, then scrap plate from scrap metal
		econ.cargo.scrap_metal = 60
		econ.cargo.scrap_plate = 30
		build_target = "ground"
		test_log["workbench"] = _test_place_ground("workbench_mk1", st.com.x - 5.0)
		var ms := all_machines()
		if ms.size() > 0:
			ms[0][1]["recipe"] = "salvage_scrap_plate"
		test_log["plate0"] = econ.cargo.scrap_plate
	if f == 1500:
		test_log["plates_made"] = econ.cargo.scrap_plate - test_log.plate0
		# a lab and a scrap diesel to power it
		econ.cargo.iron_gear = 10
		econ.cargo.iron_rod = 10
		econ.cargo.bolts = 20
		test_log["lab"] = _test_place_ground("research_lab_mk1", st.com.x - 9.0)
		test_log["camp_engine"] = _test_place_ground("diesel_engine_s_scrap", st.com.x - 12.0)
		test_log["research_pick"] = research.select("basic_crushing", econ)
		test_log["rp0"] = research.rp
	if f == 1900:
		test_log["camp_power"] = "%d/%d" % [production.site_power.camp.supply, production.site_power.camp.demand]
		test_log["rp_gained"] = snappedf(research.rp - test_log.rp0, 0.001)
		research.add(100.0)
		test_log["crushing_done"] = research.done.has("basic_crushing")
		test_log["crush_recipes"] = production.recipes_for("crusher").size()
		# research unlocks rig parts: a winch and a drill
		for n in ["ropes_chains", "hand_drills", "mech_pistons"]:
			research.done[n] = true
		build_target = "rig"
		build_cat = Parts.CATEGORIES.find("tool")
		test_log["tool_parts"] = build_list().size()
		econ.cargo.fiber_rope = 4
		test_log["rig_valid_winch"] = _test_attach("winch_s_scrap")
		_rebuild()
	if f == 1960:
		var target := Vector2(st.pos.x + 10, sim.surface_height(st.pos.x + 10) - 0.3)
		if st.winches.size() > 0:
			sim.winch_attach(st.winches[0].part, target)
		test_log["winch_x0"] = st.pos.x
	if f == 2200:
		test_log["winch_dx"] = snappedf(st.pos.x - test_log.winch_x0, 0.01)
		if st.winches.size() > 0:
			sim.winch_release(st.winches[0].part)
		# drill at the very back
		test_log["rig_valid_drill"] = _test_attach("drill_s_scrap", true)
		_rebuild()
		_toggle_drill()
	if f == 2600:
		var arm: Array = parts.filter(func(p): return Parts.def(p.t).role == "drill")
		test_log["drill_len"] = snappedf(arm[0].get("len", 0.0), 0.01) if arm.size() > 0 else -1.0
		test_log["drill_power"] = "%d/%d" % [production.site_power.rig.supply, production.site_power.rig.demand]
		_toggle_drill()
		# combat: the starter machine gun against a scout; it uses ammo
		test_log["no_combat"] = false
		combat.rng.seed = 7
		test_log["ammo0"] = econ.cargo.ammo_mg
		combat.drones.append(combat.make_drone("scout", st.com + Vector2(5, 6)))
		test_log["player_level"] = combat.player_level()
	if f == 3100:
		test_log["scout_hp_lost"] = 8.0 if combat.drones.is_empty() else 8.0 - combat.drones[0].hp
		test_log["ammo_used"] = test_log.ammo0 - econ.cargo.ammo_mg
		combat.drones.clear()
		var r: Dictionary = combat.spawn_raider(st.com.x + 16.0, null)
		test_log["raider_d0"] = snappedf(r.pos.x - st.com.x, 0.1)
		econ.cargo.ammo_mg = 10
	if f == 3700:
		test_log["raider_hp_lost"] = 16.0 if combat.raiders.is_empty() else 16.0 - combat.raiders[0].hp
		for r in combat.raiders.duplicate():
			combat.kill_raider(r, false)
		test_log["no_combat"] = true
		# world features
		test_log["gates"] = gates.size()   # ridge walls are retired: there should be none
		var deep0: float = sim.debug_deepest_reveal(int(floor(st.com.x / CHUNK_W)))
		research.done["ore_scanning"] = true
		test_log["gpr_mounted"] = _test_attach("gpr_s")
		_rebuild()
		gpr_t = 0.0
		test_log["deep_before_gpr"] = snappedf(deep0, 0.1)
	if f == 3710:
		test_log["deep_after_gpr"] = snappedf(sim.debug_deepest_reveal(int(floor(st.com.x / CHUNK_W))), 0.1)
		test_log["radar_range"] = radar_range()
		test_log["no_combat"] = false
		# allies and a charge
		econ.cargo.iron_plate = 60
		econ.cargo.copper_wire = 40
		cmd_build_drone()
		test_log["allies"] = combat.allies.size()
		var at: Vector2 = Vector2(st.com.x + 6.0, sim.surface_height(st.com.x + 6.0))
		combat.charges.append({"pos": at + Vector2(0, 0.2), "vel": Vector2.ZERO, "t": 0.01})
		test_log["charge_at"] = at
	if f == 3720:
		test_log["crater"] = not sim.is_solid(test_log.charge_at + Vector2(0, -0.8))
		test_log["charge_at"] = str(test_log.charge_at)
		combat.allies.clear()
		# save / load round trip with the camp and research
		var hole: Vector2 = Vector2(st.com.x + 5.0, sim.surface_height(st.com.x + 5.0) - 1.0)
		sim.dig(hole, 0.8, 99.0, 9.0)
		econ.cargo.gold_ore = 7
		test_log["parts_saved"] = parts.size()
		test_log["camp_saved"] = camp.parts.size()
		test_log["research_saved"] = research.done.size()
		save_game()
		sim.place_dirt(hole, 1.0)
		econ.cargo.gold_ore = 0
		parts = parts.slice(0, 3)
		research = Research.new()
		test_log["loaded"] = load_game()
		test_log["hole_after_load"] = not sim.is_solid(hole)
		test_log["gold_after_load"] = econ.cargo.gold_ore
		test_log["parts_after_load"] = parts.size()
		test_log["camp_after_load"] = camp.parts.size()
		test_log["research_after_load"] = research.done.size()
	if f == 3780:
		test_log["rig_ok_after_load"] = st.pos.y > sim.surface_height(st.pos.x) - 1.0
		# tracks: swap the salvage wheels for two steel tracks and drive
		for n in ["tracks_1", "pipes_fluids", "assembly_1", "steel_construction", "steelmaking"]:
			research.done[n] = true
		parts = parts.filter(func(p): return not Parts.is_wheel(p.t))
		parts.append({"t": "track_4x2_steel", "x": -4, "y": -2, "rot": 0, "hp_left": Parts.def("track_4x2_steel").hp})
		parts.append({"t": "track_4x2_steel", "x": 0, "y": -2, "rot": 0, "hp_left": Parts.def("track_4x2_steel").hp})
		test_log["track_rig_valid"] = Parts.connected_ok(parts)
		sim.recover_upright()
		_rebuild()
		sim.recover_upright()
		test_log["track_wheels"] = sim.vehicle_state().wheels.size()
		test_log["track_x0"] = st.pos.x
		test_log["drive_tracks"] = true
		# a water pump and a tank at the camp
		econ.cargo.steel_pipe = 20
		econ.cargo.steel_plate = 40
		econ.cargo.electric_motor = 4
		econ.cargo.iron_gear = 20
		econ.cargo.copper_wire = 40
		test_log["assembler"] = _test_place_ground("assembler_mk1", camp.origin.x + 3.0)
		test_log["tank"] = _test_place_ground("fluid_tank_s_steel", camp.origin.x + 4.0)
		test_log["pump"] = _test_place_ground("water_pump", camp.origin.x + 7.0)
		# the repair welder patches a damaged part, using steel plate
		test_log["welder_valid"] = _test_attach("repair_welder_steel")
		_rebuild()
		parts[0].hp_left = Parts.def(parts[0].t).hp * 0.3
		test_log["steel0"] = econ.cargo.steel_plate
	if f == 4200:
		test_log["track_dx"] = snappedf(st.pos.x - test_log.track_x0, 0.01)
		test_log["drive_tracks"] = false
		test_log["water"] = econ.cargo.get("water", 0)
		test_log["fluid_cap"] = econ.fluid_cap
		test_log["patched_frac"] = snappedf(parts[0].hp_left / Parts.def(parts[0].t).hp, 0.01)
		test_log["steel_used"] = test_log.steel0 - econ.cargo.steel_plate
		# joints: a hinge on the deck with a block on top, and a block hung on a rope under the deck
		for n in ["simple_mechanics", "ropes_chains"]:
			research.done[n] = true
		test_log["hinge_mounted"] = _test_attach("hinge_s_scrap")
		var h: Dictionary = parts[parts.size() - 1]
		var arm := {"t": "block_1x1_scrap", "x": h.x, "y": h.y + 1, "rot": 0, "hp_left": 8.0}
		var t2: Array = parts.duplicate()
		t2.append(arm)
		test_log["arm_valid"] = Parts.connected_ok(t2)
		if test_log.arm_valid:
			parts.append(arm)
			test_log["arm_index"] = parts.size() - 1
		test_log["rope_valid"] = false
		for ry in range(-1, 8):
			for rx in range(-8, 9):
				for rr in 4:
					for off in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
						if test_log.rope_valid:
							continue
						var rope := {"t": "rope_fiber_5m", "x": rx, "y": ry, "rot": rr, "hp_left": 2.0}
						var weight := {"t": "block_1x1_scrap", "x": rx + off.x, "y": ry + off.y, "rot": 0, "hp_left": 8.0}
						var t3: Array = parts.duplicate()
						t3.append_array([rope, weight])
						var ab3: Dictionary = Parts.assign_bodies(t3)
						if Parts.connected_ok(t3) and ab3.jchild.size() == 2 and ab3.jchild.has(parts.find(h)) and ab3.body[t3.size() - 1] != ab3.body[test_log.get("arm_index", 0)]:
							parts.append_array([rope, weight])
							test_log["rope_valid"] = true
		sim.recover_upright()
		_rebuild()
		var ab: Dictionary = Parts.assign_bodies(parts)
		test_log["bodies"] = sim.vehicle_state().get("bodies", []).size()
		test_log["joints"] = sim.vehicle_state().get("joints", []).size()
		test_log["hinge_channel"] = ab.channel.get(parts.find(h), 0)
		sim.set_piston(test_log.hinge_channel, true)
	if f == 4500:
		var bs: Array = st.get("bodies", [])
		var ab: Dictionary = Parts.assign_bodies(parts)
		var hi: int = -1
		for i in parts.size():
			if parts[i].t == "hinge_s_scrap":
				hi = i
		var arm_body: int = ab.jchild.get(hi, 0)
		test_log["arm_angle"] = snappedf(wrapf(bs[arm_body].angle - st.angle, -PI, PI), 0.01) if arm_body < bs.size() else 0.0
		for j in st.get("joints", []):
			if j.kind == 3:
				test_log["rope_span"] = snappedf(j.a.distance_to(j.b), 0.01)
		var ai: int = -1
		for i in parts.size():
			if ai < 0 and i < ab.body.size() and ab.body[i] == arm_body and arm_body > 0 and not Parts.is_wheel(parts[i].t):
				ai = i
		test_log["dbg_joints"] = str(st.get("joints", []).map(func(j): return [j.part, j.kind, j.on, j.channel, j.get("angle", 0)]))
		test_log["bullet_on_arm"] = ai >= 0 and rig_part_at(_part_world(st, ai)) == ai
		sim.set_piston(test_log.hinge_channel, false)
		# take the rope and its weight off (the weight has dropped into the drill shaft and anchors the rig)
		var ri: int = -1
		for i in parts.size():
			if parts[i].t == "rope_fiber_5m":
				ri = i
		if ri >= 0:
			parts.remove_at(ri)
			parts = Parts.prune(parts)
		_rebuild()
		# loads: a claw latches a scrap pile and the rig drives off with it
		for n in Parts.def("claw_s_steel").unlock:
			research.done[n] = true
		test_log["claw_mounted"] = _test_attach("claw_s_steel", false, true)
		var ci: int = parts.size() - 1
		var cp: Vector2 = _part_world(sim.vehicle_state(), ci)
		var pile: Dictionary = wrecks.add(cp.x + 0.85, "pile", [], {"scrap_metal": 5})
		pile.y = cp.y - 0.35
		pile["test_tag"] = "claw_pile"
		test_log["claw_index"] = ci
	if f == 4502:
		test_log["latch"] = toggle_latch()
		var ld: Dictionary = wrecks.list.filter(func(w): return w.get("test_tag", "") == "claw_pile")[0]
		test_log["load_x0"] = ld.x
		test_log["claw_gap0"] = Vector2(ld.x, ld.y).distance_to(_part_world(st, test_log.claw_index))
		test_log["rig_x0"] = st.pos.x
		test_log["drive_tracks"] = true
	if f > 4502 and f < 4800:
		test_log["rig_path"] = test_log.get("rig_path", 0.0) + st.vel.length() * get_process_delta_time()
	if f == 4800:
		test_log["drive_tracks"] = false
		var held: Array = wrecks.list.filter(func(w): return w.get("test_tag", "") == "claw_pile")
		test_log["load_held"] = held[0].get("held", false)
		test_log["rig_path_with_load"] = snappedf(test_log.get("rig_path", 0.0), 0.01)
		test_log["load_dx"] = snappedf((held[0].x if held.size() > 0 else test_log.load_x0) - test_log.load_x0, 0.01)
		test_log["claw_gap_drift"] = snappedf(absf(Vector2(held[0].x, held[0].y).distance_to(_part_world(st, test_log.claw_index)) - test_log.claw_gap0), 0.01)
		test_log.erase("claw_gap0")
		test_log["release"] = toggle_latch()
		# winch: hook a second pile 9 m ahead and reel it in
		var far: Dictionary = wrecks.add(st.com.x + 9.0, "pile", [], {"scrap_metal": 3})
		test_log["far_x0"] = far.x
	if f == 4803:
		var far: Array = wrecks.list.filter(func(w): return w.kind == "pile" and w.get("lid") != null and absf(w.x - test_log.far_x0) < 1.0)
		if far.size() > 0 and st.winches.size() > 0:
			mouse_override = Vector2(far[0].x, far[0].y + 0.35)
			_fire_winch()
			mouse_override = null
			test_log["winch_hooked"] = st.winches.size() > 0 and sim.vehicle_state().winches[0].attached
			test_log["far_d0"] = snappedf(absf(far[0].x - st.com.x), 0.01)
	if f == 5150:
		var far: Array = wrecks.list.filter(func(w): return w.kind == "pile" and w.get("lid") != null and absf(w.x - test_log.far_x0) < 9.0)
		test_log["far_d1"] = snappedf(absf(far[0].x - st.com.x), 0.01) if far.size() > 0 else -1.0
		# an excavator bucket: mount it, then drag its edge through rock with the digging rule itself
		for n in Parts.def("bucket_s_steel").unlock:
			research.done[n] = true
		test_log["bucket_mounted"] = _test_attach("bucket_s_steel")
		test_log["bucket_index"] = parts.size() - 1 if test_log.bucket_mounted else -1
		test_log["bulk_cap"] = econ.stats.get("cap", 0)
		for k in ["stone", "dirt", "iron_ore", "copper_ore", "coal", "gold_ore", "rock_salt", "quartz", "nickel_ore", "titanium_ore"]:
			econ.cargo[k] = 0
		test_log["bulk0"] = Economy.ore_count(econ.cargo)
		test_log["dig_x"] = st.com.x - 4.0
	# find the bucket again each frame: if a part has been torn off since it was mounted, the stored index is stale
	var bucket_i := -1
	if test_log.get("bucket_index", -1) >= 0:
		for k in parts.size():
			var bd := Parts.def(parts[k].t)
			if bd.role == "digger" and not bd.get("dozer", false):
				bucket_i = k
	if f > 5150 and f < 5400 and bucket_i >= 0:
		var x: float = test_log.dig_x + (f - 5151) * 0.03
		var y: float = sim.surface_height(x) - 0.3
		while not sim.is_solid(Vector2(x, y)) and y > sim.surface_height(x) - 6.0:
			y -= 0.1
		var got: Dictionary = dig_edge(bucket_i, Vector2(x, y - 0.2), 2.0, 0.03)
		test_log["bucket_cells"] = test_log.get("bucket_cells", 0) + got.values().reduce(func(a, b): return a + b, 0)
	if f == 5400:
		test_log["bucket_bulk_gain"] = Economy.ore_count(econ.cargo) - test_log.bulk0
		# logic: a speed sensor and a comparator brake the rig above 2 m/s; a NOT gate on key 1 drives channel 1
		for t in ["speed_sensor", "comparator", "gate_not", "display_s"]:
			for n in Parts.def(t).unlock:
				research.done[n] = true
		test_log["logic_mounted"] = [_test_attach("speed_sensor"), _test_attach("comparator"), _test_attach("gate_not"), _test_attach("display_s")]
		var sp: Dictionary = _first("speed_sensor")
		var cmp: Dictionary = _first("comparator")
		var ng: Dictionary = _first("gate_not")
		var disp: Dictionary = _first("display_s")
		var c1: Dictionary = logic.cfg(cmp)
		c1.a = logic.key_of(parts.find(sp)) + ".speed"
		c1.b = "const"
		c1.k = -1.0     # speed > -1 is always true: the comparator should hold the brake on
		c1.op = 4
		c1.out = "brake"
		var c2: Dictionary = logic.cfg(ng)
		c2.a = "key1"
		c2.out = "ch1"
		logic.cfg(disp).a = c1.a
		test_log["drive_tracks"] = true
		test_log["logic_sources"] = logic.sources().size()
	if f > 5400 and f < 5700:
		test_log["max_speed_logic"] = maxf(test_log.get("max_speed_logic", 0.0), st.vel.length())
		var cmp2: Dictionary = _first("comparator")
		if f == 5550:
			test_log["cmp_q_low_threshold"] = cmp2.get("logic_q", -1.0)
			logic.cfg(cmp2).k = 50.0   # now speed > 50 is false: brake released
		if f == 5690:
			test_log["cmp_q_high_threshold"] = cmp2.get("logic_q", -1.0)
	if f == 5700:
		test_log["drive_tracks"] = false
		test_log["max_speed_logic"] = snappedf(test_log.max_speed_logic, 0.01)
		test_log["not_gate_q"] = _first("gate_not").get("logic_q", -1.0)
		test_log["ch1_driven"] = logic.drives("ch1")
		test_log["display_shows"] = snappedf(_first("display_s").get("logic_q", -1.0), 0.01)
		test_log["speed_now"] = snappedf(st.vel.length(), 0.01)
		# wings: a seat between two 8 m wings, launched level at 30 m/s, 40 m up, should glide, not drop
		for n in Parts.def("wing_straight_8_steel").unlock:
			research.done[n] = true
		parts = [{"t": "crew_open_seat", "x": 0, "y": 0, "rot": 0, "hp_left": 999.0},
			{"t": "wing_straight_8_steel", "x": 1, "y": 0, "rot": 0, "hp_left": 20.0},
			{"t": "wing_straight_8_steel", "x": -8, "y": 0, "rot": 0, "hp_left": 20.0}]
		test_log["glider_valid"] = Parts.connected_ok(parts)
		econ.update_stats(working_parts())
		sim.build_vehicle(_sim_parts(), Vector2(st.pos.x, sim.surface_height(st.pos.x) + 40.0), 0.0)
		sim.set_vehicle_velocity(Vector2(30, 0))
		test_log["glide_y0"] = sim.surface_height(st.pos.x) + 40.0
		test_log["glide_t"] = 0.0
	if f > 5700 and f < 5840:
		test_log["glide_t"] += get_process_delta_time()
		test_log["glide_lift"] = snappedf(maxf(test_log.get("glide_lift", 0.0), st.get("lift", 0.0)), 1.0)
	if f == 5840:
		var t: float = test_log.glide_t
		test_log["glide_drop"] = snappedf(test_log.glide_y0 - st.pos.y, 0.01)
		test_log["freefall_drop"] = snappedf(0.5 * 9.8 * t * t, 0.01)
		test_log["glide_t"] = snappedf(t, 0.01)
		test_log.erase("glide_y0")
		# back to the starter rig for the last checks
		parts = Parts.starter()
		for p in parts:
			p["hp_left"] = Parts.def(p.t).hp
		econ.update_stats(working_parts())
		sim.build_vehicle(_sim_parts(), Vector2(st.pos.x, sim.surface_height(st.pos.x) + spawn_clearance()), 0.0)
		sim.set_vehicle_velocity(Vector2.ZERO)
		for pt in ["controller_mk1", "conveyor_straight_scrap", "mine_layer", "smoke_launcher"]:
			for n in Parts.def(pt).unlock:
				research.done[n] = true
		test_log["controller_mounted"] = _test_attach("controller_mk1")
		var ctl: Dictionary = parts.filter(func(p): return p.t == "controller_mk1")[0] if test_log.controller_mounted else {}
		if not ctl.is_empty():
			var cc: Dictionary = logic.cfg(ctl)
			cc.a = "key1"
			cc.expr = "1 if in0 > 0.5 else 0"
		piston_out[0] = false
	if f == 5850 and test_log.get("controller_mounted", false):
		var ctl: Dictionary = _first("controller_mk1")
		test_log["script_q_key_off"] = ctl.get("logic_q", -1.0)
		piston_out[0] = true
	if f == 5860 and test_log.get("controller_mounted", false):
		var ctl: Dictionary = _first("controller_mk1")
		test_log["script_q_key_on"] = ctl.get("logic_q", -1.0)
		piston_out[0] = false
		logic.cfg(ctl).expr = "in0 +"
	if f == 5870 and test_log.get("controller_mounted", false):
		var ctl: Dictionary = _first("controller_mk1")
		test_log["script_error_caught"] = logic.cfg(ctl).has("error")
		# a camp conveyor carries a pile along
		econ.cargo.scrap_plate = 40
		econ.cargo.scrap_metal = 40
		econ.cargo.iron_gear = 20
		test_log["field_bench"] = _test_place_ground("workbench_mk1", st.com.x + 6.0)
		var cv_ok: String = _test_place_ground("conveyor_straight_scrap", st.com.x - 6.0)
		test_log["conveyor"] = cv_ok
		var cv: Dictionary = camp.parts[camp.parts.size() - 1]
		var top: Vector2 = camp_center(cv) + Vector2(0, 0.25 + 0.36)
		var pile: Dictionary = wrecks.add(top.x, "pile", [], {"scrap_metal": 1})
		pile.y = top.y - 0.35
		pile["test_tag"] = "belt_pile"
		test_log["belt_x0"] = top.x
	if f == 6000 and test_log.has("belt_x0"):
		var bp: Array = wrecks.list.filter(func(w): return w.get("test_tag", "") == "belt_pile")
		test_log["belt_moved"] = snappedf(bp[0].x - test_log.belt_x0, 0.01) if bp.size() > 0 else 0.0
		# a mine laid behind the rig goes off under a raider
		test_log["no_combat"] = false
		test_log["mine_layer_mounted"] = _test_attach("mine_layer")
		econ.cargo.land_mine = 2
		test_log["lay"] = lay_mine()
		if combat.mines.size() > 0:
			combat.mines[0].arm = 0.0
			var r: Dictionary = combat.spawn_raider(combat.mines[0].pos.x, null)
			test_log["raider_hp0"] = r.hp
	if f == 6040:
		test_log["mine_left"] = combat.mines.size()
		test_log["raider_after_mine"] = combat.raiders[0].hp if combat.raiders.size() > 0 else -1.0
		for r in combat.raiders.duplicate():
			combat.kill_raider(r, false)
		# smoke: enemy fire from outside the cloud at the rig inside it does not happen
		test_log["smoke_mounted"] = _test_attach("smoke_launcher")
		econ.cargo.smoke_canister = 2
		test_log["smoke"] = pop_smoke()
		var b0: int = combat.bullets.size()
		var from: Vector2 = st.com + Vector2(15, 6)
		combat._shoot(from, (st.com - from).normalized() * 22.0, 2.0, false, 1.0)
		test_log["shot_blocked_by_smoke"] = combat.bullets.size() == b0
		combat.smokes.clear()
		combat._shoot(from, (st.com - from).normalized() * 22.0, 2.0, false, 1.0)
		test_log["shot_without_smoke"] = combat.bullets.size() == b0 + 1
		print("AUTOTEST ", JSON.stringify(test_log))
		_finish_autotest.call_deferred()
	return 1.0 if f < 600 or test_log.get("drive_tracks", false) else 0.0

# ---------------- soak test (godot --headless -- --soak=MINUTES) ----------------
## autopilot east at 4x time through real terrain and combat; keeps the rig repaired and fuelled and logs distance,
## frame cost, memory and object counts every 30 s of game time, to catch leaks, slowdowns and crashes in long runs
var soak_minutes := 0.0
var prof := {}   # section -> [total usec, max usec, calls]

func prof_add(k: String, us: int) -> void:
	var e: Array = prof.get(k, [0, 0, 0])
	e[0] += us
	e[1] = maxi(e[1], us)
	e[2] += 1
	prof[k] = e
	prof_cur[k] = int(prof_cur.get(k, 0)) + us
var prof_cur := {}   # this frame's sections, for the stall report
var soak := {"t": 0.0, "next_log": 0.0, "stuck": 0.0, "proc": 0.0, "frames": 0, "max_proc": 0.0, "teleports": 0, "log": []}

func _soak_init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--soak="):
			soak_minutes = float(a.substr(7))
		if a.begins_with("--soak-start="):
			# start the run further along (post-game runs start past the terminus, the campaign marked done)
			var sx := float(a.substr(13))
			(func():
				if sx > RoadLog.END_X:
					road_log.index = road_log.GOALS.size()
					road_log.finished = true
				dev_teleport(sx)).call_deferred()
	if soak_minutes > 0.0:
		Engine.time_scale = 4.0
		# the soak drives a new game's rig (with its bumper winch), not the bare test starter
		(func():
			parts = Parts.new_game_rig()
			for p in parts:
				p["hp_left"] = Parts.def(p.t).hp
			welds = []
			ensure_steering()
			_rebuild()).call_deferred()

func _soak_winch_off(st: Dictionary) -> void:
	for w in sim.vehicle_state().get("winches", []):
		if w.attached:
			sim.winch_release(w.part)
	soak["winched"] = false

## the soak autopilot gets out and salvages a wreck load lying just ahead that the rig keeps nosing onto (a part it
## lost, a dead raider's buggy): its parts to stock, its materials to cargo, and the load is gone from the road
func _soak_clear_wreck(st: Dictionary) -> bool:
	for w in wrecks.list:
		if w.get("lid") == null or not Wrecks.has_loot(w):
			continue
		var dx: float = float(w.x) - st.pos.x
		if dx < -1.0 or dx > 4.5:
			continue
		for t in w.parts:
			econ.stock.append({"t": t if t is String else String(t.get("t", "")), "stars": 1})
			part_found(String(econ.stock[-1].t), 1)
		for k in w.mats:
			econ.cargo[k] = int(econ.cargo.get(k, 0)) + int(w.mats[k])
		w.parts = []
		w.mats = {}
		wrecks.sync(st.pos)
		soak["cleared"] = int(soak.get("cleared", 0)) + 1
		return true
	return false

func _soak_step(dt: float) -> float:
	var now := Time.get_ticks_usec()
	if soak.has("last_us"):
		prof_add("frame_wall", now - soak.last_us)
		# a stall: say what took the time (sections over 4 ms), to hunt hitches in long runs
		if now - soak.last_us > 60000 and soak.t > 3.0:
			var bits := []
			for k in prof_cur:
				if k != "frame_wall" and prof_cur[k] > 4000:
					bits.append("%s %.0f" % [k, prof_cur[k] / 1000.0])
			print("SOAK stall %.0f ms at x=%.0f: %s" % [(now - soak.last_us) / 1000.0, float(sim.vehicle_state().get("pos", Vector2.ZERO).x), ", ".join(bits) if not bits.is_empty() else "(outside the profiled sections)"])
	prof_cur.clear()
	soak["last_us"] = now
	var st: Dictionary = sim.vehicle_state()
	soak.t += dt
	soak.frames += 1
	var pt: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	soak.proc += pt
	soak.max_proc = maxf(soak.max_proc, pt)
	if st.is_empty():
		return 0.0
	# keep going: fuel, ammo, repairs every 60 s
	if int(soak.t) % 60 == 0:
		econ.cargo["diesel"] = maxi(econ.cargo.get("diesel", 0), 30)
		econ.cargo["ammo_mg"] = maxi(econ.cargo.get("ammo_mg", 0), 6)
		for p in parts:
			p.hp_left = Parts.def(p.t).hp
	if parts.size() < 5 or parts.filter(func(p): return Parts.is_wheel(p.t)).size() < 2 or not _has_engine():
		parts = Parts.new_game_rig()
		for p in parts:
			p["hp_left"] = Parts.def(p.t).hp
		sim.build_vehicle(_sim_parts(), Vector2(st.pos.x, sim.surface_height(st.pos.x) + spawn_clearance()), 0.0)
	# the autopilot shifts like a player: low range in soft ground (sand, mud, snow, tar), high range on firm
	var soft: bool = st.wheels.any(func(w): return String(w.get("ground", "")) in ["Sand", "Mud", "Snow", "Tar"])
	if soft != bool(drivetrain.get("low", false)):
		drivetrain["low"] = soft
		apply_drivetrain()
	# unstick by progress: right the rig after 4 s without 1 m of progress, hop it 12 m on after 12 s
	if st.pos.x > soak.get("best_x", -1e9) + 1.0:
		soak["best_x"] = st.pos.x
		soak.stuck = 0.0
		soak["backups"] = 0
		if soak.get("winched", false) and float(soak.get("winch_t", 0.0)) > 2.0:
			_soak_winch_off(st)
	else:
		soak.stuck += dt
	# winch up what it can't climb, as a player would: hook the ground ahead and up the slope, keep driving
	if soak.get("winched", false):
		soak["winch_t"] = float(soak.get("winch_t", 0.0)) + dt
		if soak.winch_t > 12.0:
			_soak_winch_off(st)
	elif soak.stuck > 3.5 and int(soak.get("backups", 0)) < 2 and float(soak.get("back_t", 0.0)) <= 0.0 and float(soak.get("back_cool", 0.0)) <= 0.0:
		# hung up (nosed onto a wreck, high-centred on a lip): back off a couple of metres and go again, as a driver would
		soak["back_t"] = 1.8
		soak["backups"] = int(soak.get("backups", 0)) + 1
		soak["backups_total"] = int(soak.get("backups_total", 0)) + 1
	elif soak.stuck > 6.0 and int(soak.get("backups", 0)) >= 1 and _soak_clear_wreck(st):
		pass   # hopped out and hauled off the wreck it kept nosing onto
	elif soak.stuck > 8.0 and not st.get("winches", []).is_empty():
		mouse_override = st.pos + Vector2(7.0, 4.0)
		_fire_winch()
		mouse_override = null
		soak["winched"] = st.get("winches", []).any(func(w): return w.attached) or sim.vehicle_state().get("winches", []).any(func(w): return w.attached)
		soak["winch_t"] = 0.0
		soak["winches"] = int(soak.get("winches", 0)) + (1 if soak.winched else 0)
	if float(soak.get("back_t", 0.0)) > 0.0:
		soak.back_t -= dt
		soak["back_cool"] = 2.5
		return -1.0
	soak["back_cool"] = maxf(0.0, float(soak.get("back_cool", 0.0)) - dt)
	if soak.stuck > 14.0:
		var ahead: float = sim.surface_height(st.pos.x + 3.0) - sim.surface_height(st.pos.x)
		var near_load := 99.0
		for ls in sim.loose_states():
			near_load = minf(near_load, ls.pos.distance_to(st.com))
		var near_op := 999.0
		for o in combat.outposts:
			near_op = minf(near_op, absf(o.x - st.pos.x))
		print("SOAK   mode=%s anchored=%s hiding=%s brake=%s diesel=%d" % [mode, anchored, hiding, str(sim.vehicle_state().get("brake", "?")), int(econ.cargo.get("diesel", 0))])
		print("SOAK   drive=%s wheels=%d torque=%d parts=%d jacked=%s airborne=%s near_load=%.1f near_outpost=%.0f coal=%d hull=%d" % [rig_can_drive(), st.wheels.size(), st.torque, parts.size(), st.jacked, st.airborne, near_load, near_op, econ.cargo.get("coal", 0), hud._hull(parts)])
		print("SOAK stuck at x=%.0f angle=%.2f vel=%s step_ahead=%.2fm zone=%s biome=%s gate=%s" % [st.pos.x, st.angle, st.vel, ahead, ["plains", "rolling", "rock", "badlands"][sim.zone_at(st.pos.x)], sim.biome_at(st.pos.x), gates.any(func(g): return st.pos.x > g.x - 6 and st.pos.x < g.x + 2)])
		var prof := []
		for k in range(-6, 9):
			var gx: float = st.pos.x + k * 0.5
			var gt: Vector2 = sim.ground_top(gx, sim.surface_height(gx) + 1.5)
			prof.append("%.2f%s" % [gt.x - sim.surface_height(gx), "r" if sim.rut_at(gx) > 0.03 else ""])
		for w in wrecks.list:
			if w.get("lid") != null and absf(float(w.x) - st.pos.x) < 6.0:
				print("SOAK   wreck near: kind=%s x=%.1f (rig %.1f) mass %.0f half %s angle %.2f" % [w.kind, w.x, st.pos.x, Wrecks.mass_of(w), Wrecks.HALF[w.kind], float(w.get("angle", 0.0))])
		print("SOAK   gear %s" % str(sim.gearbox_state()))
		print("SOAK   rig touches: %s" % str(sim.rig_contacts().map(func(c): return [c[0], c[1], parts[src_of(c[2])].t if src_of(c[2]) >= 0 and src_of(c[2]) < parts.size() else c[2]])))
		for rs in sim.raider_states():
			if absf(float(rs.pos.x) - st.pos.x) < 8.0:
				print("SOAK   raider buggy near: x=%.1f (rig %.1f) y=%.1f size %.2f vel %s" % [rs.pos.x, st.pos.x, rs.pos.y, float(rs.size), rs.vel])
		for o in combat.outposts:
			if absf(float(o.x) - st.pos.x) < 10.0:
				print("SOAK   outpost: x=%.1f variant %s dead %s hp %.0f" % [o.x, o.get("variant", "?"), o.dead, float(o.hp)])
		print("SOAK   ground vs generated, -3..+4 m: %s · wheels %s" % [" ".join(prof), str(st.wheels.map(func(w): return [w.ground, snappedf(float(w.get("rut", 0.0)), 0.01), snappedf(float(w.get("spin", 0.0)), 0.1)]))])
		var nx: float = st.pos.x + 12.0
		sim.build_vehicle(_sim_parts(), Vector2(nx, sim.surface_height(nx) + spawn_clearance() + 0.5), 0.0)
		sim.set_vehicle_velocity(Vector2.ZERO)
		soak.teleports += 1
		soak.stuck = 0.0
	elif soak.stuck > 4.0 and int(soak.stuck * 10) % 40 == 0 and absf(st.angle) > 0.8:
		sim.recover_upright()
	if soak.t >= soak.next_log:
		soak.next_log += 30.0
		var line := "SOAK t=%4ds x=%6.0fm proc=%.2fms(avg %.2f, max %.1f) mem=%.1fMB obj=%d chunks=%d wrecks=%d loose=%d outposts=%d drones=%d raiders=%d bullets=%d teleports=%d" % [
			int(soak.t), st.pos.x, pt, soak.proc / soak.frames, soak.max_proc, OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.OBJECT_COUNT), chunk_nodes.size(), wrecks.list.size(), sim.loose_states().size(),
			combat.outposts.size(), combat.drones.size(), combat.raiders.size(), combat.bullets.size(), soak.teleports]
		print(line)
		soak.log.append({"t": soak.t, "x": st.pos.x, "mem": OS.get_static_memory_usage() / 1048576.0, "proc": soak.proc / soak.frames})
	if not soak.has("start_x") and soak.t > 2.0:
		soak["start_x"] = st.pos.x
	if st.pos.x > RoadLog.END_X + 40.0 and not soak.has("arrived") and float(soak.get("start_x", 1e9)) < RoadLog.END_X:
		soak["arrived"] = soak.t
		print("SOAK reached the terminus at t=%ds, teleports %d · %s · end banner %s" % [int(soak.t), soak.teleports, road_log.status(), road_log.finished])
		soak_minutes = soak.t / 60.0
	if soak.t >= soak_minutes * 60.0:
		var first: Dictionary = soak.log[0]
		var lastl: Dictionary = soak.log[soak.log.size() - 1]
		for k in prof:
			print("SOAK prof %-13s avg %.2f ms  max %.1f ms" % [k, prof[k][0] / 1000.0 / maxi(1, prof[k][2]), prof[k][1] / 1000.0])
		print("SOAK winched %d times, backed up %d times, cleared %d wrecks off the road" % [int(soak.get("winches", 0)), int(soak.get("backups_total", 0)), int(soak.get("cleared", 0))])
		print("SOAK done: %.0f m in %.0f s, memory %.1f -> %.1f MB, avg frame %.2f -> %.2f ms, teleports %d" % [lastl.x - first.x, soak.t, first.mem, lastl.mem, first.proc, lastl.proc, soak.teleports])
		get_tree().quit()
	return 1.0

# ---------------- scripted input playthrough (godot --headless -- --playtest) ----------------
## drives the opening through the real input handlers: keys and mouse clicks, not direct calls
var play_log := {}
var play_step := 0

func _key_event(k: Key, shift: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	e.shift_pressed = shift
	_unhandled_input(e)

func _click(button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	_unhandled_input(e)

## aim the mouse so the ghost of part t lands on a valid ground spot near the rig
func _aim_ground(t: String) -> bool:
	var st: Dictionary = sim.vehicle_state()
	for dx in range(4, 40):
		for side in [-1, 1]:
			var wx: float = st.com.x + dx * 0.5 * side
			var gy: int = int(floor(sim.ground_below(wx, sim.surface_height(wx) + 4.0, 20.0) / PG)) + 1
			for up in range(0, 3):
				var p := {"t": t, "x": int(floor(wx / PG)), "y": gy + up, "rot": 0}
				if _ground_fit(p) == "":
					var sz: Vector2i = Parts.dims(p)
					mouse_override = Vector2((p.x + (sz.x - 1) * 0.5 + 0.5) * PG, (p.y + (sz.y - 1) * 0.5 + 0.5) * PG)
					return true
	return false

func _pick_in_build(t: String) -> void:
	build_cat = 0
	var cat: String = Parts.category(t)
	while Parts.CATEGORIES[build_cat] != cat:
		_key_event(KEY_TAB)
	var i: int = build_list().find(t)
	build_sel = 0
	for k in i:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = true
		_unhandled_input(e)

func _playtest_step() -> void:
	if frame_count < 30:
		return
	match play_step:
		0:
			_key_event(KEY_B)
			play_log["build_mode"] = mode
			_key_event(KEY_G)
			play_log["target"] = build_target
			_pick_in_build("workbench_mk1")
			play_log["picked"] = build_part()
			play_log["aimed"] = _aim_ground("workbench_mk1")
			_click(MOUSE_BUTTON_LEFT)
			play_log["camp_after_bench"] = camp.parts.size()
			_pick_in_build("research_lab_mk1")
			_aim_ground("research_lab_mk1")
			_click(MOUSE_BUTTON_LEFT)
			play_log["camp_after_lab"] = camp.parts.size()
			play_log["cargo_scrap_metal"] = econ.cargo.scrap_metal
			mouse_override = null
			_key_event(KEY_B)
			play_log["back_to"] = mode
		1:
			_key_event(KEY_K)
			play_log["prod_open"] = prod_open
			_key_event(KEY_1)
			_key_event(KEY_BRACKETRIGHT)
			var ms := all_machines()
			play_log["bench_recipe"] = ms[0][1].get("recipe", "") if ms.size() > 0 else "no machine"
			_key_event(KEY_K)
			_key_event(KEY_U)
			play_log["research_open"] = research_open
			_key_event(KEY_1)
			play_log["researching"] = research.current
			_key_event(KEY_U)
		2:
			_key_event(KEY_F5)
			_key_event(KEY_F9)
			play_log["camp_after_load"] = camp.parts.size()
			play_log["recipe_after_load"] = all_machines()[0][1].get("recipe", "") if all_machines().size() > 0 else ""
			play_log["research_after_load"] = research.current
		3:
			_key_event(KEY_E)
			play_log["on_foot"] = mode
			_key_event(KEY_E)
			play_log["boarded"] = mode
			_key_event(KEY_H)
			play_log["help"] = help_open
			_key_event(KEY_H)
			print("PLAYTEST ", JSON.stringify(play_log))
			get_tree().quit()
	play_step += 1

## test helper: the first rig part of a type, or {} (parts can break off mid-test)
func _first(t: String) -> Dictionary:
	for p in parts:
		if p.t == t:
			return p
	return {}

## test helper: mount a part on the rig at the first spot (and rotation) the attach rules accept;
## rearmost=true keeps to the back of the rig (drills)
func _test_attach(t: String, rearmost: bool = false, chassis_only: bool = false) -> bool:
	for rot in [0, 2, 1, 3]:
		for y in [1, 2, 3, 4, 5, 0, -1, -2, -3]:
			for x in range(-8, 9):
				var p := {"t": t, "x": x, "y": y, "rot": rot, "hp_left": Parts.def(t).hp}
				if rearmost and parts.any(func(q): return not Parts.is_wheel(q.t) and q.x < x):
					continue
				var test: Array = parts.duplicate()
				test.append(p)
				if Parts.connected_ok(test):
					if chassis_only and Parts.assign_bodies(test).body[test.size() - 1] != 0:
						continue
					parts.append(p)
					_rebuild()
					return true
	return false

## test helper: build a camp part on the ground near x (searching for a clear, supported spot)
func _test_place_ground(t: String, x: float) -> String:
	for dx in range(0, 30):
		for side in [-1, 1]:
			var wx: float = x + dx * 0.5 * side
			var gy: int = int(floor(sim.ground_below(wx, sim.surface_height(wx) + 4.0, 20.0) / PG)) + 1
			for up in range(0, 4):
				var p := {"t": t, "x": int(floor(wx / PG)), "y": gy + up, "rot": 0, "hp_left": Parts.def(t).hp}
				if _ground_fit(p) == "":
					var why: String = production.can_make(t)
					if why != "":
						return why
					for k in Parts.def(t).cost:
						econ.cargo[k] -= Parts.def(t).cost[k]
					_add_camp_part(p)
					return "ok"
	return "no spot"

func _finish_autotest() -> void:
	if "--shot" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var path := "user://autotest.png"
		get_viewport().get_texture().get_image().save_png(path)
		print("AUTOTEST screenshot ", ProjectSettings.globalize_path(path))
	get_tree().quit()
