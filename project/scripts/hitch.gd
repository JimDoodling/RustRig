class_name Hitch
extends Node2D
## Hitchhikers: now and then a traveller waits by the road (one every few km, never at a camp, in water or tar).
## (on fairly level ground). Stop beside them and press N: if the rig has a free seat (a cab or seat, or a welded chair or milk crate, besides
## the driver's) they climb aboard and say where they're going, a few km east; drop them there (stop within 20 m)
## and they pay: scrap metal for the distance, and often a part from their pack. With no free seat they tell you so.
## One passenger at a time. Drawn standing by the road (the painted traders); aboard, sat in their seat.

var main
const HALF := 7.0
const NAMES := ["Ada", "Burl", "Cass", "Dov", "Esme", "Fitch", "Gail", "Hob", "Iris", "Jory", "Kit", "Lark", "Moss",
	"Nell", "Orrin", "Pip", "Quill", "Rook", "Sable", "Tam", "Ule", "Vesper", "Wren", "Yarrow"]
var done := {}            # traveller index -> true once carried (or gone)
var aboard := {}          # {k, dest, pay, name}: who rides along now ({} = nobody)
var _ok := {}
var _hint_k := -1
var _t := 0.0

## where traveller k waits: the first about 1.8 km out, then gaps averaging about 3 km
static func hitch_x(k: int) -> float:
	var x := 1800.0 + Wrecks.h1(0.0, 4501) * 500.0
	for i in k:
		var u: float = minf(Wrecks.h1(float(i) + 1.0, 4502), 0.97)
		x += 1500.0 - log(1.0 - u) * 1600.0
	return x

static func hitch_name(k: int) -> String:
	return NAMES[int(Wrecks.h1(float(k), 4503) * NAMES.size()) % NAMES.size()]

## where traveller k is going: 2-6 km further east
static func hitch_dest(k: int) -> float:
	return hitch_x(k) + 2000.0 + Wrecks.h1(float(k), 4504) * 4000.0

## a traveller only waits on dry, firm ground away from the roadside camps
func spot_ok(k: int) -> bool:
	if _ok.has(k):
		return _ok[k]
	var x := hitch_x(k)
	var ok: bool = main.sim.water_level(x) < main.sim.surface_height(x) - 0.3 \
		and String(main.sim.ground_material(Vector2(x, main.sim.surface_height(x) - 0.3))) != "Tar"
	# and on fairly level ground, where you can pull up beside them (not on a hillside or a waterfall's ledge)
	if ok and absf(main.sim.surface_height(x + 4.0) - main.sim.surface_height(x - 4.0)) > 1.2:
		ok = false
	if ok and main.get("roadside") != null:
		var c := 0
		while Roadside.camp_x(c) < x + 80.0:
			if absf(Roadside.camp_x(c) - x) < 80.0:
				ok = false
			c += 1
	_ok[k] = ok
	return ok

## the traveller waiting at x (within HALF), or -1
func waiting_at(x: float) -> int:
	var k := 0
	while hitch_x(k) < x + HALF + 1.0:
		if absf(hitch_x(k) - x) < HALF and not done.has(k) and int(aboard.get("k", -1)) != k and spot_ok(k):
			return k
		k += 1
	return -1

## the seats a passenger could take (rig-local hip points): every cab, seat or welded seat but the driver's
func free_seats() -> Array:
	var vv = main.vehicle_view
	var out := []
	for i in main.parts.size():
		if Parts.def(main.parts[i].t).role == "cockpit" and i != vv.driver_seat:
			out.append(Parts.center(main.parts[i]) + Vector2(-0.04, -0.03))
	for wd in main.welds:
		if not Parts.def(String(wd.t)).get("stats", {}).get("seat", false):
			continue
		var sp: Vector2 = Vector2(float(wd.x), float(wd.y)) * Parts.PG
		var hh: float = Parts.weld_size(String(wd.t)).y * Parts.PG
		var top: bool = "crate" in String(wd.t) or "stool" in String(wd.t)
		var hip: Vector2 = sp + Vector2(-0.04, -hh * 0.5 + hh * (0.98 if top else 0.45))
		if vv.driver_seat < 0 and vv.driver_at != Vector2.INF and hip.distance_to(vv.driver_at) < 0.3:
			continue   # the driver sits on this one
		out.append(hip)
	return out

## N beside a waiting traveller: take them aboard if there's a seat. True if there was a traveller here
func talk(x: float) -> bool:
	var k: int = waiting_at(x)
	if k < 0:
		return false
	var nm: String = hitch_name(k)
	if not aboard.is_empty():
		main.hud.toast("%s wants a ride, but you already have %s aboard" % [nm, String(aboard.name)], 4.0)
		return true
	if free_seats().is_empty():
		main.hud.toast("%s: \"No seat for me? Weld a chair or a milk crate on (B, Decor tab) and I'll ride along.\"" % nm, 6.0)
		return true
	var dest: float = hitch_dest(k)
	var pay: int = 10 + int((dest - hitch_x(k)) / 150.0)
	aboard = {"k": k, "dest": dest, "pay": pay, "name": nm}
	main.hud.toast("%s climbs aboard: \"Take me %.1f km east and I'll make it worth your while.\" (the map strip marks it)" % [nm, (dest - x) / 1000.0], 6.0)
	return true

func _process(dt: float) -> void:
	queue_redraw()
	if main != null and main.has_method("is_frozen") and main.is_frozen():
		return   # paused (P) or the controls sheet up: the world waits
	_t += dt
	if main == null or main.sim == null:
		return
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty():
		return
	var x: float = float(st.pos.x)
	var vv = main.vehicle_view
	vv.passenger_at = Vector2.INF
	if not aboard.is_empty():
		var seats: Array = free_seats()
		if seats.is_empty():
			main.hud.toast("%s lost their seat and jumped off: \"I'll walk from here!\"" % String(aboard.name), 5.0)
			done[int(aboard.k)] = true
			aboard = {}
		elif main.mode == "drive" or main.mode == "build":
			vv.passenger_at = seats[0]
		if not aboard.is_empty() and absf(x - float(aboard.dest)) < 20.0 and Vector2(st.vel).length() < 3.0 and main.mode == "drive":
			_pay()
	# a word when you pull up beside someone waiting
	if main.mode == "drive" and Vector2(st.vel).length() < 1.5:
		var k: int = waiting_at(x)
		if k >= 0 and k != _hint_k:
			_hint_k = k
			main.hud.toast("A traveller, %s, is thumbing a ride: press N to offer them a seat" % hitch_name(k), 5.0)

func _pay() -> void:
	var k: int = int(aboard.k)
	var pay: int = int(aboard.pay)
	main.econ.cargo["scrap_metal"] = int(main.econ.cargo.get("scrap_metal", 0)) + pay
	var gift := ""
	if Wrecks.h1(float(k), 4505) < 0.6:
		var t: String = Wrecks.roll_part(float(aboard.dest) + 2000.0, Wrecks.h1(float(k), 4506))
		main.econ.stock.append({"t": t, "stars": 2})
		main.part_found(t, 2)
		gift = " and a %s from their pack" % Parts.def(t).name
	main.hud.toast("%s hops off: \"This'll do. Thanks for the ride!\" They pay %d scrap metal%s" % [String(aboard.name), pay, gift], 6.0)
	if main.get("road_log") != null:
		main.road_log.count("passengers")
	done[k] = true
	aboard = {}

func _draw() -> void:
	if main == null or main.camera == null or main.sim == null:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 10.0
	var k := 0
	while hitch_x(k) < cam.x + half:
		var hx := hitch_x(k)
		if hx > cam.x - half and not done.has(k) and int(aboard.get("k", -1)) != k and spot_ok(k):
			var ids: Array = Roadside.IDLE
			var who: String = ids[int(Wrecks.h1(float(k), 4507) * ids.size()) % ids.size()]
			var fr: Array = main.roadside._chars(who) if main.get("roadside") != null else []
			if not fr.is_empty():
				var tex: Texture2D = fr[int(_t / 3.0 + float(k)) % fr.size()]
				var g: float = main.sim.surface_height(hx)
				var w: float = Roadside.PERSON_H * tex.get_width() / tex.get_height()
				draw_set_transform(Vector2(hx, g - 0.1), 0.0, Vector2(-1.0, 1.0))   # facing back down the road, at you
				draw_texture_rect(tex, Rect2(-w * 0.5, 0.0, w, -Roadside.PERSON_H), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# a cardboard sign on a stick
				var sp := Vector2(hx + 0.45, g + 0.9)
				draw_line(Vector2(hx + 0.45, g), sp, Color("6a5038"), 0.05)
				draw_rect(Rect2(sp + Vector2(-0.25, 0.0), Vector2(0.5, 0.32)), Color("b89a6a"))
				draw_rect(Rect2(sp + Vector2(-0.25, 0.0), Vector2(0.5, 0.32)), Color("3a2a1c"), false, 0.03)
				draw_line(sp + Vector2(-0.15, 0.16), sp + Vector2(0.14, 0.16), Color("3a2a1c"), 0.04)   # an arrow, east
				draw_line(sp + Vector2(0.14, 0.16), sp + Vector2(0.06, 0.24), Color("3a2a1c"), 0.04)
				draw_line(sp + Vector2(0.14, 0.16), sp + Vector2(0.06, 0.08), Color("3a2a1c"), 0.04)
		k += 1

func to_save() -> Dictionary:
	return {"done": done.keys(), "aboard": aboard}

func from_save(d: Dictionary) -> void:
	done.clear()
	for k in d.get("done", []):
		done[int(k)] = true
	aboard = d.get("aboard", {})
