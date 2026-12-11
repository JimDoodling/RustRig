class_name GlobeView
extends Control
## All the maps joined on one turning globe. The world picture (data/maps/world_globe.jpg, made by
## rebuild/mapmaker/world_globe.py from every pack's own picture) is wrapped round a ball drawn by
## globe.gdshader; each map's box is outlined on it and named, and the one under the mouse lights up.
## Drag to turn the globe, roll the wheel to come closer, click a map to open it there (or roll in on it).
## Left alone it turns slowly by itself. Land no map covers yet is drawn plain and grey. It decides nothing:
## it says which map was picked and where.

signal map_picked(pack: String, lon: float, lat: float)
signal pointed_at(words: String)

const WORLD := "res://data/maps/world_globe.jpg"
const SHADER := preload("res://shaders/globe.gdshader")
const SPIN_DEG_PER_S := 5.0      # turning by itself
const SPIN_AFTER_S := 5.0        # seconds after the player last touched it
const CLOSEST := 6.0             # times the whole-globe size the wheel can bring it to
const FARTHEST := 0.6
const ZOOM_STEP := 1.15
const ENTER_AT := 5.0            # rolling in past this over a map opens it
const DRAG_BEFORE_MOVING := 6.0
const OUTLINE := Color(1.0, 0.86, 0.3, 0.55)
const OUTLINE_LIT := Color(1.0, 0.86, 0.3, 1.0)
const CASING := Color(0.05, 0.05, 0.08, 0.75)
const INK := Color(0.98, 0.96, 0.9)
const RIG := Color(0.45, 1.0, 0.6)
const EDGE_STEPS := 24           # points along each side of a map's box as drawn

var centre_lon := 135.0
var centre_lat := -20.0
var zoom := 1.0
var spins := true                # turns by itself when left alone
var rig := PackedFloat64Array()  # [lon, lat] of the rig, or empty
var _packs: Array[Dictionary] = []   # { pack, name, west, east, north, south, area }
var _lit := ""                   # the map under the mouse
var _idle := SPIN_AFTER_S
var _pressed_at := Vector2()
var _moving := false
var _look := ShaderMaterial.new()
var _font: Font = ThemeDB.fallback_font
var _world: Texture2D
var _overlay := Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_look.shader = SHADER
	_world = load(WORLD) if ResourceLoader.exists(WORLD) else null
	_look.set_shader_parameter("world", _world)
	if _world != null:
		_look.set_shader_parameter("world_width", float(_world.get_width()))
	material = _look
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(func() -> void: draw_overlay(_overlay))
	add_child(_overlay)


## The maps the game has, by their folder names, in the order offered.
func set_packs(packs: PackedStringArray) -> void:
	_packs.clear()
	for pack in packs:
		var info: Variant = JsonFile.read(MapData.path_of(pack))
		if not info is Dictionary or not info.has("west"):
			continue
		var box := { "pack": pack, "name": String(info.get("name", pack.capitalize())), "west": float(info["west"]), "east": float(info["east"]),
				"north": float(info["north"]), "south": float(info["south"]) }
		box["area"] = (box["east"] - box["west"]) * (box["north"] - box["south"])
		_packs.append(box)
	queue_redraw()


## Turn the globe to have this place in the middle.
func look_at_place(lon: float, lat: float) -> void:
	centre_lon = lon
	centre_lat = clampf(lat, -80.0, 80.0)
	_idle = 0.0
	queue_redraw()


## The radius of the ball on screen, in pixels.
func radius() -> float:
	return minf(size.x, size.y) * 0.42 * zoom


## The map a place is on: the smallest box holding it ("" if none), so Hawaii wins over North America.
func pack_at(lon: float, lat: float) -> String:
	var best := ""
	var best_area := INF
	for box in _packs:
		if lon >= box["west"] and lon <= box["east"] and lat >= box["south"] and lat <= box["north"] and box["area"] < best_area:
			best = box["pack"]
			best_area = box["area"]
	return best


## Where a place is on screen, and whether it is on the near side: Vector3(x, y, z), z > 0 if it can be seen.
func on_screen(lon: float, lat: float) -> Vector3:
	var la := deg_to_rad(centre_lat)
	var phi := deg_to_rad(lat)
	var dl := deg_to_rad(lon - centre_lon)
	var wx := cos(phi) * sin(dl)
	var wy := sin(phi)
	var wz := cos(phi) * cos(dl)
	var vy := wy * cos(la) - wz * sin(la)
	var vz := wy * sin(la) + wz * cos(la)
	var r := radius()
	return Vector3(size.x * 0.5 + wx * r, size.y * 0.5 - vy * r, vz)


## The place under a point of the screen: [lon, lat], or empty off the ball.
func place_at(point: Vector2) -> PackedFloat64Array:
	var p := (point - size * 0.5) / radius()
	var r2 := p.length_squared()
	if r2 > 1.0:
		return PackedFloat64Array()
	var v := Vector3(p.x, -p.y, sqrt(1.0 - r2))
	var la := deg_to_rad(centre_lat)
	var wy := v.y * cos(la) + v.z * sin(la)
	var wz := -v.y * sin(la) + v.z * cos(la)
	var lat := rad_to_deg(asin(clampf(wy, -1.0, 1.0)))
	var lon := wrapf(rad_to_deg(atan2(v.x, wz)) + centre_lon, -180.0, 180.0)
	return PackedFloat64Array([lon, lat])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_idle += delta
	if spins and _idle >= SPIN_AFTER_S:
		centre_lon = wrapf(centre_lon + SPIN_DEG_PER_S * delta, -180.0, 180.0)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_idle = 0.0
		var closer: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
		var under := place_at(event.position)
		zoom = clampf(zoom * (ZOOM_STEP if closer else 1.0 / ZOOM_STEP), FARTHEST, CLOSEST)
		if closer and not under.is_empty():   # the globe turns a little towards what the mouse is over
			centre_lon = lerp_angle_deg(centre_lon, under[0], 0.18)
			centre_lat = clampf(lerpf(centre_lat, under[1], 0.18), -80.0, 80.0)
			if zoom >= ENTER_AT:
				var pack := pack_at(under[0], under[1])
				if pack != "":
					map_picked.emit(pack, under[0], under[1])
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_idle = 0.0
		if event.pressed:
			_pressed_at = event.position
			_moving = false
		elif not _moving:
			var place := place_at(event.position)
			if not place.is_empty():
				var pack := pack_at(place[0], place[1])
				if pack != "":
					map_picked.emit(pack, place[0], place[1])
				else:
					pointed_at.emit("No map of this land yet. The lit boxes are the maps you can drive.")
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_idle = 0.0
			if _moving or event.position.distance_to(_pressed_at) > DRAG_BEFORE_MOVING:
				_moving = true
				var degrees_per_pixel := rad_to_deg(1.0 / radius())
				centre_lon = wrapf(centre_lon - event.relative.x * degrees_per_pixel, -180.0, 180.0)
				centre_lat = clampf(centre_lat + event.relative.y * degrees_per_pixel, -80.0, 80.0)
				queue_redraw()
		var place := place_at(event.position)
		var lit := "" if place.is_empty() else pack_at(place[0], place[1])
		if lit != _lit:
			_lit = lit
			queue_redraw()
		if place.is_empty():
			pointed_at.emit("")
		else:
			var words := MapData.gps(place[0], place[1])
			for box in _packs:
				if box["pack"] == lit:
					words += "    %s: click to open this map" % box["name"]
			pointed_at.emit(words)


static func lerp_angle_deg(from: float, to: float, by: float) -> float:
	return rad_to_deg(lerp_angle(deg_to_rad(from), deg_to_rad(to), by))


func _draw() -> void:
	var r := radius()
	_look.set_shader_parameter("middle", size * 0.5)
	_look.set_shader_parameter("radius", r)
	_look.set_shader_parameter("centre_lon", centre_lon)
	_look.set_shader_parameter("centre_lat", centre_lat)
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)   # the ball itself, through the shader
	_overlay.queue_redraw()   # the boxes, names and the rig, drawn over it without the shader


## The maps' boxes and names and the rig over the ball, drawn on `on` (a child with no shader).
func draw_overlay(on: Control) -> void:
	var font_size := 16
	for box in _packs:
		var lit: bool = box["pack"] == _lit
		var outline := PackedVector2Array()
		var seen := false
		var corners := [[box["west"], box["north"]], [box["east"], box["north"]], [box["east"], box["south"]], [box["west"], box["south"]]]
		for side in 4:
			var a: Array = corners[side]
			var b: Array = corners[(side + 1) % 4]
			for step in EDGE_STEPS:
				var t := float(step) / EDGE_STEPS
				var point := on_screen(lerpf(a[0], b[0], t), lerpf(a[1], b[1], t))
				if point.z > 0.02:
					outline.append(Vector2(point.x, point.y))
					seen = true
				elif outline.size() >= 2:
					on.draw_polyline(outline, OUTLINE_LIT if lit else OUTLINE, 3.0 if lit else 1.5, true)
					outline.clear()
				else:
					outline.clear()
		var first := on_screen(box["west"], box["north"])
		if first.z > 0.02:
			outline.append(Vector2(first.x, first.y))
		if outline.size() >= 2:
			on.draw_polyline(outline, OUTLINE_LIT if lit else OUTLINE, 3.0 if lit else 1.5, true)
		if not seen:
			continue
		var middle := on_screen((box["west"] + box["east"]) * 0.5, (box["north"] + box["south"]) * 0.5)
		if middle.z < 0.25:
			continue
		var words: String = box["name"]
		var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var at := Vector2(middle.x - wide * 0.5, middle.y)
		on.draw_string_outline(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, 5, CASING)
		on.draw_string(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, OUTLINE_LIT if lit else INK)
	if rig.size() >= 2:
		var point := on_screen(rig[0], rig[1])
		if point.z > 0.0:
			var at := Vector2(point.x, point.y)
			on.draw_circle(at, 7.0, CASING, true, -1.0, true)
			on.draw_circle(at, 5.0, RIG, true, -1.0, true)
			on.draw_string_outline(_font, at + Vector2(10.0, 5.0), "The rig", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, 5, CASING)
			on.draw_string(_font, at + Vector2(10.0, 5.0), "The rig", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, RIG)
