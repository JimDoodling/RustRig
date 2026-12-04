class_name Story
extends Node2D
## Story landmarks between 10 and 20 km: six named ruins of the old road, each at a seeded spot near its kilometre.
## Driving up to one tells its story (a banner, once, saved) and counts for the Road Log; each holds a unique stash
## beside it (a "relic" cache with a named, better-than-usual part and rich salvage) that is there once per world.
## Drawn in world metres (y up) with the painted world art.

var main
const FIND_R := 28.0
## id, name, km, the pieces it is built from [group, name, dx, h, flip], its story
const SITES := [
	["relay", "The Last Relay", 10.8, [["outpost", "antenna", -3.0, 9.0, false], ["outpost", "radar", 2.5, 5.0, true], ["outpost", "generator", 6.0, 1.9, false]],
		"The relay crews kept the road's radio alive for years after the cities went quiet. The mast still hums when the wind is right."],
	["ballast", "Saint Ballast's Bus", 12.4, [["caravan", "bus_market", 0.0, 3.0, false], ["trade", "lamp", -5.0, 4.2, false], ["trade", "crates", 4.5, 2.0, true]],
		"A travelling preacher sold spare parts and blessings from this bus. They say he never charged a stranded driver."],
	["windmills", "Windmill Row", 13.9, [["trade", "windmill", -8.0, 9.0, false], ["trade", "windmill", 0.0, 7.5, true], ["trade", "windmill", 8.0, 8.5, false]],
		"The first settlers pumped water here for every rig on the road. The blades still turn, but the wells went dry long ago."],
	["depot", "The Drowned Depot", 15.6, [["outpost", "fuel_tanks", -4.0, 3.4, false], ["trade", "fuel_pump", 1.5, 3.6, false], ["outpost", "fuel_tanks", 5.5, 2.6, true]],
		"The last diesel depot on the Ironroad. The raiders fought three summers over it, and the losers set it alight."],
	["cradle", "The Cradle Yard", 17.2, [["trade", "crane", -4.0, 7.0, false], ["trade", "containers", 3.0, 5.0, false], ["trade", "parts_rack", 8.0, 2.6, true]],
		"Here the old crews built the great road-trains, one module at a time. Their cranes still stand over the empty slips."],
	["gate", "The Iron Gate", 18.7, [["outpost", "wall", -7.0, 3.2, false], ["outpost", "gate", 0.0, 4.6, false], ["outpost", "wall", 7.0, 3.2, true], ["outpost", "banner", 3.4, 4.4, false]],
		"Whoever held this gate held the road to the terminus. Its last keepers left their banner up and walked east."],
]

var found := {}      # site id -> true once its story is told
var stashed := {}    # site id -> true once its relic stash is laid down (it then lives in the wreck list)

## where a site stands: its kilometre, nudged by the world seed up to 120 m either way
static func site_x(i: int) -> float:
	return float(SITES[i][2]) * 1000.0 + (Wrecks.h1(float(i) * 31.7, 2100) - 0.5) * 240.0

func site_at(x: float) -> int:
	for i in SITES.size():
		if absf(site_x(i) - x) < FIND_R:
			return i
	return -1

func _process(_dt: float) -> void:
	if main != null and main.has_method("is_frozen") and main.is_frozen():
		return   # paused (P) or the controls sheet up: the world waits
	if main == null or main.sim == null:
		return
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty():
		return
	var x: float = float(st.pos.x)
	for i in SITES.size():
		var sx := site_x(i)
		var id: String = SITES[i][0]
		if not stashed.has(id) and absf(sx - x) < 300.0:
			_lay_stash(i)
		if not found.has(id) and absf(sx - x) < FIND_R:
			found[id] = true
			main.road_log.count("landmarks")
			main.hud.banner = [String(SITES[i][1]).to_upper(), String(SITES[i][4]), 7.0]
			main.hud.toast("Landmark found (%d/6): a relic stash lies just past it, stop and salvage it (F)" % found.size(), 8.0)
	queue_redraw()

## the relic stash: a cache beside the ruin with a far-east part at 3 stars, plus the usual pickings doubled
func _lay_stash(i: int) -> void:
	var id: String = SITES[i][0]
	stashed[id] = true
	var sx := site_x(i) + 11.0
	var w: Dictionary = main.wrecks.make_wreck(sx, "cache", 8)
	for k in w.mats:
		w.mats[k] = int(w.mats[k]) * 2
	w.parts.append({"t": Wrecks.roll_part(sx + 8000.0, Wrecks.h1(sx, 2101)), "stars": 3})
	w["story"] = id
	main.wrecks.list.append(w)

func _draw() -> void:
	if main == null or main.sim == null:
		return
	var cam_m: float = main.camera.position.x / main.PPM
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 20.0
	for i in SITES.size():
		var sx := site_x(i)
		if absf(sx - cam_m) < half:
			_site(i, sx)

## the ruin's pieces on the ground (darkened, weathered), and a signboard with its name
func _site(i: int, sx: float) -> void:
	var old := Color(0.78, 0.72, 0.66)
	for pc in SITES[i][3]:
		var px: float = sx + float(pc[2])
		var hw: float = WorldArt.width(String(pc[0]), String(pc[1]), float(pc[3])) * 0.4
		var g: float = minf(main.sim.surface_height(px), minf(main.sim.surface_height(px - hw), main.sim.surface_height(px + hw)))   # settle into dips, never float
		WorldArt.draw(self, String(pc[0]), String(pc[1]), Vector2(px, g - 0.15), float(pc[3]), bool(pc[4]), old)
	var bx: float = sx - 11.0
	var g: float = main.sim.surface_height(bx)
	draw_rect(Rect2(bx - 0.08, g - 0.3, 0.16, 2.6), Color("5a3a22"))
	var sign := Rect2(bx - 1.9, g + 1.9, 3.8, 0.9)
	draw_rect(sign, Color("2a2622"))
	draw_rect(sign, Color("ffb347") if found.has(String(SITES[i][0])) else Color("7a6a50"), false, 0.05)
	draw_set_transform(Vector2(bx, g + 2.42), 0.0, Vector2(0.02, -0.02))
	draw_string(ThemeDB.fallback_font, Vector2(-95, 0), String(SITES[i][1]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 190, 16, Color("ffb347"))
	draw_string(ThemeDB.fallback_font, Vector2(-95, 16), "KM %.1f" % (sx / 1000.0), HORIZONTAL_ALIGNMENT_CENTER, 190, 11, Color("c8b07a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func to_save() -> Dictionary:
	return {"found": found.keys(), "stashed": stashed.keys()}

func from_save(d: Dictionary) -> void:
	found.clear()
	stashed.clear()
	for k in d.get("found", []):
		found[String(k)] = true
	for k in d.get("stashed", []):
		stashed[String(k)] = true
