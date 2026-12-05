class_name RoadMap
extends Control
## The road's map. The top strip only shows what the rig can see now; this remembers everything, on an endless road:
## - Memory: the ground line and every trading post, camp, city, outpost, wreck, lake, landmark and land you have
##   seen (in sight, or in radar range) is kept, so the strip can show it faded after it leaves your sight.
## - The road log (Tab): a full-screen, zoomable side-on ribbon of the whole road so far, with all of that marked,
##   the lands in bands under it, km posts, your pins and how far your diesel will take you.
## - Fuel range: diesel burned per km is measured as you drive; the strip and the log show where the tank runs dry.
## - Pins: click the log's ribbon to pin a place (a stash you could not reach, a wreck to come back for); right-click
##   a pin to lift it.
## - Survey charts: traders sell them and some wrecks carry one. A chart shows the next few km before you drive them.
## - Km milestones: every new km east pays a small bag of scrap, every 5th km a bigger one with diesel.
## - Junctions: every few km the road forks (see the fork rules below). The log shows the turns you took.

const STEP := 10.0                 # ground-line sample spacing (m)
const LAND_STEP := 100.0           # land sample spacing (m)
const CHART_KM := 3.0              # a bought chart shows this far east
const CHART_PRICE := 30            # scrap metal
const WRECK_CHART_CHANCE := 0.12   # a stripped wreck held a chart
const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const FUEL_COL := Color("ff6a50")
const PIN_COL := Color("f2f2f2")
const LAND_COL := {"grassland": Color("7a9a4a"), "forest": Color("3f6a34"), "jungle": Color("2f7050"), "desert": Color("c8a060"),
	"salt_flats": Color("d8d4c8"), "tundra": Color("a8c0cc"), "mountains": Color("8a7e70"), "volcanic": Color("6a3a2a"),
	"wreck_fields": Color("8a5a3a"), "highway": Color("5a5a60"), "town": Color("9a7a5a"), "ruins": Color("6a6a7a"),
	"ocean_shelf": Color("3a5a7a"), "deep_crust": Color("4a3a3a")}
const KIND_COL := {"post": Color("6fe06f"), "camp": Color("8fe08a"), "city": Color("d08040"), "outpost": Color("ff7040"),
	"wreck": Color("ffd080"), "stash": Color("ffd080"), "lake": Color("5fa8e0"), "site": Color("ffb347"), "fork": Color("e0d040")}
const KIND_NAME := {"post": "Trading post", "camp": "Roadside camp", "city": "Mobile city", "outpost": "Raider camp",
	"wreck": "Wreck", "stash": "Buried stash", "lake": "Lake", "site": "Landmark", "fork": "Junction"}

var main = null
# ---- memory (saved) ----
var prof := {}         # int(x / STEP) -> ground height
var lands := {}        # int(x / LAND_STEP) -> land name
var seen := {}         # "kind:x" -> {k, x, label}
var lo_x := 0.0        # the explored span (m)
var hi_x := 0.0
var charted := []      # [[x0, x1]]: spans a survey chart showed
var pins := []         # [{x, note}]
var km_paid := 0       # milestones paid up to this km
var per_km := -1.0     # diesel burned per km (measured; -1 until known)
var forks := {}        # junction k -> "highway" or "trail": the turns you took
# ---- fuel measuring ----
var _fx := NAN
var _fd := -1
var _dist := 0.0
var _burn := 0.0
var _scan_t := 0.0
# ---- the log view ----
var view_x := 0.0      # the log's centre (m)
var view_w := 2000.0   # metres across the log
var _drag := false
var _drag_from := 0.0
var _hover_x := NAN

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)

func open() -> void:
	visible = true
	position = Vector2.ZERO
	size = get_viewport_rect().size
	view_x = main.ref_pos.x if main != null else 0.0
	view_w = clampf(maxf(2000.0, (hi_x - lo_x) * 0.6), 600.0, 60000.0)

func close() -> void:
	visible = false
	_drag = false

func toggle() -> void:
	if visible:
		close()
	else:
		open()

# ================= memory =================
func tick(dt: float) -> void:
	if main == null or main.sim == null:
		return
	_fuel_tick()
	_fork_tick()
	_scan_t -= dt
	if _scan_t > 0.0:
		return
	_scan_t = 0.5
	var x: float = main.ref_pos.x
	if lo_x == 0.0 and hi_x == 0.0:
		lo_x = x
		hi_x = x
	var vis: float = maxf(120.0, main.radar_range())
	record(x - vis, x + vis, true)
	lo_x = minf(lo_x, x - vis)
	hi_x = maxf(hi_x, x + vis)
	_milestones(x)

## note down the ground, lands and places between x0 and x1. `live` scans see wrecks and raider camps (a chart only
## shows what an old survey would: the ground, lands, lakes, traders and landmarks)
func record(x0: float, x1: float, live: bool) -> void:
	var s = main.sim
	for i in range(int(floor(x0 / STEP)), int(ceil(x1 / STEP)) + 1):
		if live or not prof.has(i):
			prof[i] = s.surface_height(i * STEP)
	for i in range(int(floor(x0 / LAND_STEP)), int(ceil(x1 / LAND_STEP)) + 1):
		if not lands.has(i):
			lands[i] = String(s.biome_at(i * LAND_STEP))
	if main.get("trade") != null:
		var k := 0
		while main.trade.post_x(k) < x1:
			if main.trade.post_x(k) >= x0:
				_note("post", main.trade.post_x(k), "Trading post")
			k += 1
	if main.get("roadside") != null:
		var k := 0
		while Roadside.camp_x(k) < x1:
			if Roadside.camp_x(k) >= x0 and main.roadside.camp_ok(k):
				_note("camp", Roadside.camp_x(k), "Roadside camp")
			k += 1
	if main.get("story") != null:
		for i in Story.SITES.size():
			var lx: float = Story.site_x(i)
			if lx >= x0 and lx <= x1:
				_note("site", lx, String(Story.SITES[i][1]))
	var fk := 0
	while fork_x(fk) < x1:
		if fork_x(fk) >= x0:
			_note("fork", fork_x(fk), ROUTES[forks[fk]][0].capitalize() if forks.has(fk) else "Junction: the road forks")
		fk += 1
	for L in s.lakes_between(x0, x1):
		_note("lake", (float(L.x0) + float(L.x1)) * 0.5, "Frozen lake" if bool(L.get("frozen", false)) else "Lake")
	if not live:
		return
	if main.get("city") != null:
		var ck := 0
		while MobileCity.home_x(ck) < x1 + 800.0:
			var cx: float = main.city.city_x(ck)
			# cities move: forget where this one was, keep where it is
			for key in seen.keys():
				if key.begins_with("city:") and int(seen[key].get("ck", -1)) == ck:
					seen.erase(key)
			if cx >= x0 and cx <= x1:
				_note("city", cx, main.city.city_name(ck))["ck"] = ck
			ck += 1
	for o in main.combat.outposts:
		if float(o.x) >= x0 and float(o.x) <= x1:
			var e: Dictionary = _note("outpost", float(o.x), "Raider camp LV%d" % Combat.outpost_level(o))
			e["dead"] = bool(o.dead)
	for w in main.wrecks.list:
		if float(w.x) < x0 or float(w.x) > x1 or not (w.kind in ["field", "raider", "outpost", "cache", "warlord", "stash"]):
			continue
		var key := "%s:%d" % ["stash" if w.kind == "stash" else "wreck", int(round(float(w.x)))]
		if not Wrecks.has_loot(w):
			seen.erase(key)   # stripped: nothing to come back for
			continue
		if w.kind == "stash" and not s.is_revealed(Vector2(w.x, float(w.y) + 0.3)):
			continue
		_note("stash" if w.kind == "stash" else "wreck", float(w.x), "Buried stash" if w.kind == "stash" else ("Salvage cache" if w.kind == "cache" else "Wreck"))

func _note(kind: String, x: float, label: String) -> Dictionary:
	var key := "%s:%d" % [kind, int(round(x))]
	if not seen.has(key):
		seen[key] = {"k": kind, "x": x, "label": label}
	else:
		seen[key].label = label
	return seen[key]

func known(x: float) -> bool:
	if x >= lo_x and x <= hi_x:
		return true
	for c in charted:
		if x >= float(c[0]) and x <= float(c[1]):
			return true
	return false

func known_end() -> float:
	var e := hi_x
	for c in charted:
		e = maxf(e, float(c[1]))
	return e

func land_at(x: float) -> String:
	return String(lands.get(int(round(x / LAND_STEP)), ""))

## the next land change east of x that you know of: [x, land] or []
func next_land(x: float) -> Array:
	var here := land_at(x)
	var i := int(round(x / LAND_STEP)) + 1
	var end := int(known_end() / LAND_STEP)
	while i <= end:
		var l := String(lands.get(i, ""))
		if l != "" and l != here and String(lands.get(i + 1, l)) == l:
			return [i * LAND_STEP, l]
		i += 1
	return []

# ================= fuel =================
func _fuel_tick() -> void:
	if main.mode != "drive":
		_fx = NAN
		return
	var x: float = main.ref_pos.x
	var d: int = int(main.econ.cargo.get("diesel", 0))
	if is_nan(_fx):
		_fx = x
		_fd = d
		return
	_dist += absf(x - _fx)
	if d < _fd:
		_burn += _fd - d
	_fx = x
	_fd = d
	if _dist >= 250.0:
		var r: float = _burn / _dist * 1000.0
		per_km = r if per_km < 0.0 else lerpf(per_km, r, 0.35)
		_dist = 0.0
		_burn = 0.0

## diesel per km: measured, or until then, a guess from the engines at full throttle and an average 8 m/s
func burn_per_km() -> float:
	if per_km > 0.0:
		return per_km
	var per_s := 0.0
	for p in main.working_parts():
		var d := Parts.def(p.t)
		if d.get("role", "") == "engine" and d.get("fuel", []).has("diesel"):
			per_s += float(d.get("fuel_per_s", 0.0))
	return maxf(0.05, per_s * GameTune.g("fuel_burn") * 125.0)

## how far the diesel aboard will take you (m)
func fuel_range() -> float:
	return float(main.econ.cargo.get("diesel", 0)) / burn_per_km() * 1000.0

# ================= charts, pins, milestones =================
## a survey chart: the ground, lands, lakes, traders and landmarks of the next `km` km east of x
func chart(x: float, km := CHART_KM) -> void:
	var x0 := maxf(x, hi_x)
	var x1 := x0 + km * 1000.0
	record(x0, x1, false)
	charted.append([x0, x1])

func buy_chart(x: float) -> bool:
	if int(main.econ.cargo.get(Trade.CURRENCY, 0)) < CHART_PRICE and not main.get("dev_free_build"):
		main.hud.toast("Not enough scrap metal for a survey chart (%d needed)" % CHART_PRICE)
		return false
	if not main.get("dev_free_build"):
		main.econ.cargo[Trade.CURRENCY] = int(main.econ.cargo.get(Trade.CURRENCY, 0)) - CHART_PRICE
	chart(x)
	main.hud.toast("Survey chart: the next %d km east are on your map (Tab)" % int(CHART_KM), 4.0)
	return true

## a stripped wreck now and then held a chart
func wreck_chart(w: Dictionary) -> void:
	if Wrecks.h1(float(w.x), 2401) < WRECK_CHART_CHANCE:
		chart(float(w.x), 2.0)
		main.hud.toast("Found a survey chart in the wreck: 2 km of the road ahead are on your map (Tab)", 4.0)

func add_pin(x: float) -> void:
	pins.append({"x": x, "note": "Pin %d" % (pins.size() + 1)})

func remove_pin_near(x: float, tol: float) -> bool:
	for i in pins.size():
		if absf(float(pins[i].x) - x) <= tol:
			pins.remove_at(i)
			return true
	return false

func _milestones(x: float) -> void:
	if not main.get("testing"):
		pay_milestones(x)

func pay_milestones(x: float) -> void:
	var km := int(floor(x / 1000.0))
	if km_paid == 0 and km > 1:
		km_paid = km   # an old save: no back pay
	while km_paid < km:
		km_paid += 1
		var big: bool = km_paid % 5 == 0
		var scrap: int = mini(40, 4 + km_paid / 2) * (3 if big else 1)
		var bag := {Trade.CURRENCY: scrap}
		if big:
			bag["diesel"] = 10
		main.econ.add_cargo(bag)
		main.hud.toast("KM %d · %s: +%d scrap metal%s" % [km_paid, "milestone cache" if big else "milestone", scrap, ", +10 diesel" if big else ""], 4.0)

# ================= junctions =================
## Every few km the road forks. Coming up to a junction a card asks which way: the OLD HIGHWAY, graded flat (easy on
## the rig and the fuel) but worked by a raider band, or the BACK TRAIL, the rough country as it lies, with a salvage
## cache waiting where the two meet again. Say nothing and you keep to the trail. The road log shows each turn taken.
const FORK_ASK_M := 700.0     # the card comes up this far before a junction
const FORK_LOCK_M := 120.0    # and the choice is made this close to it
const ROUTES := {"highway": ["THE OLD HIGHWAY", "Graded flat: easy going, easy on the fuel. A raider band works it."],
	"trail": ["THE BACK TRAIL", "Rough country as it lies. A salvage cache waits where the roads meet again."]}

static func fork_x(k: int) -> float:
	var x := 2600.0 + Wrecks.h1(0.0, 2501) * 800.0
	for i in k:
		x += 3000.0 + Wrecks.h1(float(i) + 1.0, 2502) * 2500.0
	return x

static func fork_len(k: int) -> float:
	return 1200.0 + Wrecks.h1(float(k), 2503) * 900.0

## the junction you're coming up to and haven't chosen at yet: its k, or -1
func fork_ahead() -> int:
	if main == null or main.mode not in ["drive", "foot"]:
		return -1
	var x: float = main.ref_pos.x
	var k := 0
	while fork_x(k) < x - FORK_LOCK_M:
		k += 1
		if k > 100000:
			return -1
	if forks.has(k) or fork_x(k) - x > FORK_ASK_M:
		return -1
	return k

func _fork_tick() -> void:
	if main.get("testing") and not main.get("forks_in_test"):
		return
	var x: float = main.ref_pos.x
	var k := 0
	while fork_x(k) < x + FORK_ASK_M:
		if not forks.has(k) and x > fork_x(k) - FORK_LOCK_M:
			take_fork(k, "trail")
		k += 1

func take_fork(k: int, route: String) -> void:
	if forks.has(k):
		return
	forks[k] = route
	var fx := fork_x(k)
	var fl := fork_len(k)
	_note("fork", fx, ROUTES[route][0].capitalize())
	if route == "highway":
		main.sim.add_grade(fx, fx + fl)
		var cb = main.combat
		var n: int = 2 + int(Wrecks.h1(float(k), 2504) * 3.0)
		cb.bands.append({"id": 5000 + k, "x": fx + fl * 0.55, "a": fx + fl * 0.3, "b": fx + fl * 0.8, "dir": 1.0, "spd": 2.5,
			"n": n, "nd": n / 2, "state": "roam", "members": [], "start": 0, "fleeing": false})
		main.hud.toast("You take the old highway: %.1f km of graded road. Watch for the band that works it." % (fl / 1000.0), 5.0)
	else:
		var w: Dictionary = main.wrecks.make_wreck(fx + fl - 25.0, "cache", 4)
		main.wrecks.list.append(w)
		main.hud.toast("You keep to the back trail: rough going, and a salvage cache at %.1f km." % ((fx + fl - 25.0) / 1000.0), 5.0)

## re-lay the highways you took (a loaded game: before its dug terrain is laid over them)
func apply_grades() -> void:
	main.sim.clear_grades()
	for k in forks:
		if forks[k] == "highway":
			main.sim.add_grade(fork_x(int(k)), fork_x(int(k)) + fork_len(int(k)))

# ================= save =================
func to_save() -> Dictionary:
	var p := {}
	for k in prof:
		p[str(k)] = snappedf(float(prof[k]), 0.01)
	var l := {}
	for k in lands:
		l[str(k)] = lands[k]
	return {"prof": p, "lands": l, "seen": seen.values(), "lo": lo_x, "hi": hi_x, "charted": charted, "pins": pins, "km": km_paid, "per_km": per_km, "forks": forks}

func from_save(d: Dictionary) -> void:
	prof = {}
	for k in d.get("prof", {}):
		prof[int(k)] = float(d.prof[k])
	lands = {}
	for k in d.get("lands", {}):
		lands[int(k)] = String(d.lands[k])
	seen = {}
	for e in d.get("seen", []):
		seen["%s:%d" % [String(e.k), int(round(float(e.x)))]] = e
	lo_x = float(d.get("lo", 0.0))
	hi_x = float(d.get("hi", 0.0))
	charted = d.get("charted", [])
	pins = d.get("pins", [])
	km_paid = int(d.get("km", 0))
	per_km = float(d.get("per_km", -1.0))
	forks = {}
	for k in d.get("forks", {}):
		forks[int(k)] = String(d.forks[k])

# ================= the road log (Tab) =================
func _process(_dt: float) -> void:
	if visible:
		position = Vector2.ZERO
		size = get_viewport_rect().size
		queue_redraw()

func _rib() -> Rect2:
	return Rect2(40, 110, size.x - 80, size.y - 260)

func _mx(x: float) -> float:
	var r := _rib()
	return r.position.x + (x - (view_x - view_w * 0.5)) / view_w * r.size.x

func _wx(px: float) -> float:
	var r := _rib()
	return view_x - view_w * 0.5 + (px - r.position.x) / r.size.x * view_w

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var at: float = _wx(event.position.x)
				view_w = clampf(view_w * (0.8 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.25), 200.0, 200000.0)
				view_x += at - _wx(event.position.x)   # zoom about the mouse
			MOUSE_BUTTON_LEFT:
				if _rib().has_point(event.position):
					_drag = true
					_drag_from = event.position.x
			MOUSE_BUTTON_RIGHT:
				var tol: float = view_w / _rib().size.x * 8.0
				if not remove_pin_near(_wx(event.position.x), tol) and _rib().has_point(event.position):
					add_pin(_wx(event.position.x))
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _drag and absf(event.position.x - _drag_from) < 4.0 and _rib().has_point(event.position):
			add_pin(_wx(event.position.x))   # a click, not a drag: pin it
		_drag = false
		accept_event()
	elif event is InputEventMouseMotion:
		_hover_x = _wx(event.position.x) if _rib().has_point(event.position) else NAN
		if _drag:
			view_x -= event.relative.x / _rib().size.x * view_w
		accept_event()

## keys while the log is up (it holds the keyboard: the game is paused under it)
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_TAB:
				close()
			KEY_HOME:
				view_x = main.ref_pos.x
			KEY_LEFT:
				view_x -= view_w * 0.25
			KEY_RIGHT:
				view_x += view_w * 0.25
			KEY_EQUAL, KEY_KP_ADD:
				view_w = maxf(200.0, view_w * 0.8)
			KEY_MINUS, KEY_KP_SUBTRACT:
				view_w = minf(200000.0, view_w * 1.25)

func _draw() -> void:
	if main == null:
		return
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.025, 0.94))
	var r := _rib()
	var x0 := view_x - view_w * 0.5
	var x1 := view_x + view_w * 0.5
	var ref: Vector2 = main.ref_pos
	# header
	draw_string(font, Vector2(40, 46), "ROAD LOG", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, AMBER)
	var fr := fuel_range()
	var head := "explored %.1f to %.1f km · you are at %.1f km · %d km milestones · fuel for about %.1f km (%.1f diesel/km%s)" % [
		lo_x / 1000.0, hi_x / 1000.0, ref.x / 1000.0, km_paid, fr / 1000.0, burn_per_km(), "" if per_km > 0.0 else ", estimated"]
	if known_end() > hi_x + 1.0:
		head += " · charted to %.1f km" % (known_end() / 1000.0)
	draw_string(font, Vector2(40, 72), head, HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 14, TEXT)
	draw_string(font, Vector2(40, 92), "wheel: zoom · drag: pan · click: drop a pin · right-click a pin: lift it · Home: back to the rig · Tab / Esc: close", HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 12, DIM)
	HudSkin.plate(self, r.grow(10.0), 10.0)
	draw_rect(r, Color(0.02, 0.02, 0.02, 0.9))
	# height scale: fit the known ground in view
	var hmin := INF
	var hmax := -INF
	var i0 := int(floor(x0 / STEP))
	var i1 := int(ceil(x1 / STEP))
	var stride: int = maxi(1, int((i1 - i0) / r.size.x))   # about one sample per pixel
	for i in range(i0, i1 + 1, stride):
		if prof.has(i):
			hmin = minf(hmin, prof[i])
			hmax = maxf(hmax, prof[i])
	if hmin == INF:
		hmin = ref.y - 20.0
		hmax = ref.y + 20.0
	var band_h := 22.0
	var gy0 := r.position.y + 34.0
	var gy1 := r.end.y - band_h - 30.0
	# keep the hills' shape: at most about 8x taller than true, the ground centred in the ribbon
	var span: float = maxf(maxf(30.0, hmax - hmin), view_w * (gy1 - gy0) / r.size.x / 8.0)
	hmin = (hmin + hmax) * 0.5 - span * 0.5
	var MY := func(h: float) -> float: return gy1 - (h - hmin) / span * (gy1 - gy0)
	# the lands, in a band under the ribbon, named where there's room
	var by := r.end.y - band_h - 4.0
	var lstep: int = maxi(1, int(view_w / r.size.x * 2.0 / LAND_STEP))
	var li := int(floor(x0 / LAND_STEP))
	var run_l := ""
	var run_x := 0.0
	while li * LAND_STEP <= x1 + LAND_STEP:
		var l := String(lands.get(li, ""))
		var lx := li * LAND_STEP
		if l != run_l:
			if run_l != "":
				_land_run(font, run_l, run_x, lx, by, band_h, r)
			run_l = l
			run_x = lx
		li += lstep
	if run_l != "":
		_land_run(font, run_l, run_x, x1, by, band_h, r)
	# km posts
	var kstep := 1000.0
	while view_w / kstep > 14.0:
		kstep *= 5.0 if str(int(kstep / 1000.0)).begins_with("1") else 2.0
	var kx: float = ceil(x0 / kstep) * kstep
	while kx <= x1:
		var px := _mx(kx)
		draw_line(Vector2(px, r.position.y), Vector2(px, by), Color(1, 1, 1, 0.06), 1.0)
		draw_string(font, Vector2(px - 30, r.position.y + 16), "%d km" % int(kx / 1000.0), HORIZONTAL_ALIGNMENT_CENTER, 60, 12, DIM)
		kx += kstep
	# charted spans: a faint wash
	for c in charted:
		var cx0: float = maxf(_mx(float(c[0])), r.position.x)
		var cx1: float = minf(_mx(float(c[1])), r.end.x)
		if cx1 > cx0:
			draw_rect(Rect2(cx0, r.position.y + 20, cx1 - cx0, by - r.position.y - 20), Color(0.37, 0.66, 0.88, 0.07))
	# the ground line: walked or seen (amber), charted (blue), gaps where nothing is known
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in range(i0, i1 + 1, stride):
		if not prof.has(i):
			if pts.size() > 1:
				_ground(pts, cols[0], by)
			pts = PackedVector2Array()
			cols = PackedColorArray()
			continue
		var wx := i * STEP
		pts.append(Vector2(_mx(wx), MY.call(prof[i])))
		cols.append(AMBER if wx >= lo_x and wx <= hi_x else Color("6aa8d8"))
	if pts.size() > 1:
		_ground(pts, cols[0], by)
	# the turns you took: the highway's graded stretch as a road line, the trail's as a dashed one
	for k in forks:
		var fa := fork_x(int(k))
		var fb := fa + fork_len(int(k))
		if fb < x0 or fa > x1:
			continue
		var hw: bool = forks[k] == "highway"
		var ya: float = r.position.y + 40.0
		draw_line(Vector2(maxf(_mx(fa), r.position.x), ya), Vector2(minf(_mx(fb), r.end.x), ya), Color("b8b8c0") if hw else Color("a08060"), 3.0 if hw else 1.5)
		draw_string(font, Vector2(maxf(_mx(fa), r.position.x) + 4, ya - 5), ROUTES[forks[k]][0].capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	# the places
	var near: Dictionary = {}
	var near_d := 14.0
	for e in seen.values():
		var ex: float = float(e.x)
		if ex < x0 or ex > x1:
			continue
		var px := _mx(ex)
		var gi := int(round(ex / STEP))
		var py: float = MY.call(prof.get(gi, ref.y)) - 4.0
		_icon(String(e.k), Vector2(px, py), bool(e.get("dead", false)))
		if not is_nan(_hover_x) and absf(px - _mx(_hover_x)) < near_d:
			near_d = absf(px - _mx(_hover_x))
			near = e
		if view_w < 2500.0 and String(e.k) in ["post", "city", "site", "camp", "fork"]:
			draw_string(font, Vector2(px - 60, py - 18), String(e.label), HORIZONTAL_ALIGNMENT_CENTER, 120, 11, KIND_COL.get(e.k, TEXT))
	# pins
	for p in pins:
		var px := _mx(float(p.x))
		if px < r.position.x or px > r.end.x:
			continue
		var py: float = MY.call(prof.get(int(round(float(p.x) / STEP)), ref.y))
		draw_line(Vector2(px, py), Vector2(px, py - 22), PIN_COL, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(px, py - 22), Vector2(px + 10, py - 18), Vector2(px, py - 14)]), PIN_COL)
		draw_string(font, Vector2(px + 4, py - 26), String(p.note), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PIN_COL)
	# the fuel range: where the tank runs dry if you keep going east
	var fx := ref.x + fr
	if fx > x0 and fx < x1:
		var px := _mx(fx)
		draw_line(Vector2(px, r.position.y + 20), Vector2(px, by), Color(FUEL_COL, 0.8), 2.0)
		draw_string(font, Vector2(px + 4, r.position.y + 34), "fuel runs out", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FUEL_COL)
	# the rig
	var rx := _mx(ref.x)
	if rx > r.position.x and rx < r.end.x:
		var ry: float = MY.call(ref.y)
		draw_rect(Rect2(rx - 5, ry - 6, 10, 6), Color("f2e6d0"))
		draw_string(font, Vector2(rx - 20, ry - 10), "YOU", HORIZONTAL_ALIGNMENT_CENTER, 40, 11, Color("f2e6d0"))
	# what's under the mouse
	if not is_nan(_hover_x):
		var hx := _mx(_hover_x)
		draw_line(Vector2(hx, r.position.y), Vector2(hx, by), Color(1, 1, 1, 0.15), 1.0)
		var tip := "%.2f km (%+.1f km from you)" % [_hover_x / 1000.0, (_hover_x - ref.x) / 1000.0]
		var l := land_at(_hover_x)
		if l != "" and main.LANDS.has(l):
			tip += " · " + String(main.LANDS[l][0]).capitalize()
		if not near.is_empty():
			tip += " · " + String(near.label)
		draw_string(font, Vector2(r.position.x, r.end.y + 34), tip, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 14, TEXT)
	# legend
	var lx0 := 40.0
	var ly := size.y - 40.0
	for k in ["post", "camp", "city", "outpost", "wreck", "stash", "lake", "site", "fork"]:
		_icon(k, Vector2(lx0 + 6, ly), false)
		draw_string(font, Vector2(lx0 + 16, ly + 4), KIND_NAME[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		lx0 += 26.0 + font.get_string_size(KIND_NAME[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_line(Vector2(lx0, ly), Vector2(lx0 + 14, ly), Color("6aa8d8"), 2.0)
	draw_string(font, Vector2(lx0 + 18, ly + 4), "charted, not yet driven", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)

## a run of known ground: the line, and the earth under it down to the land band
func _ground(pts: PackedVector2Array, col: Color, by: float) -> void:
	var poly := pts.duplicate()
	poly.append(Vector2(pts[pts.size() - 1].x, by))
	poly.append(Vector2(pts[0].x, by))
	if Geometry2D.triangulate_polygon(poly).size() > 0:
		draw_colored_polygon(poly, Color(col.darkened(0.6), 0.35))
	FastDraw.polyline(self, pts, col, 1.6)

func _land_run(font: Font, l: String, a: float, b: float, by: float, bh: float, r: Rect2) -> void:
	var pa := maxf(_mx(a), r.position.x)
	var pb := minf(_mx(b), r.end.x)
	if pb <= pa:
		return
	draw_rect(Rect2(pa, by, pb - pa, bh), Color(LAND_COL.get(l, Color(0.4, 0.4, 0.4)), 0.85))
	var nm: String = String(main.LANDS[l][0]).capitalize() if main.LANDS.has(l) else l.capitalize()
	if pb - pa > font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0:
		draw_string(font, Vector2(pa + 4, by + bh - 6), nm, HORIZONTAL_ALIGNMENT_LEFT, pb - pa - 6, 11, Color(0, 0, 0, 0.85))

func _icon(kind: String, c: Vector2, dead: bool) -> void:
	var col: Color = KIND_COL.get(kind, TEXT)
	if dead:
		col = Color(0.5, 0.5, 0.5)
	match kind:
		"post":
			draw_rect(Rect2(c.x - 3, c.y - 8, 6, 8), col)
		"camp":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(0, -8), c + Vector2(5, 0)]), col)
		"city":
			draw_rect(Rect2(c.x - 9, c.y - 7, 18, 7), col)
		"outpost":
			draw_rect(Rect2(c.x - 4, c.y - 10, 8, 10), col)
			draw_rect(Rect2(c.x - 1, c.y - 15, 2, 5), col)
		"wreck":
			draw_rect(Rect2(c.x - 3, c.y - 3, 6, 3), col)
		"stash":
			draw_circle(c + Vector2(0, -2), 3.0, col)
		"lake":
			draw_rect(Rect2(c.x - 7, c.y, 14, 3), col)
		"fork":
			draw_line(c, c + Vector2(0, -10), col, 2.0)
			draw_line(c + Vector2(0, -6), c + Vector2(-5, -12), col, 2.0)
			draw_line(c + Vector2(0, -6), c + Vector2(5, -12), col, 2.0)
		"site":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(4, -6), c + Vector2(0, -2), c + Vector2(-4, -6)]), col)
