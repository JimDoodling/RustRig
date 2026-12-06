class_name MapData
extends RefCounted
## The map of Australia as data: the real height and the surface at any longitude and latitude, the picture
## the player sees, and the named places. The maps are built by rebuild/mapmaker and described by
## data/maps/australia.json.

const EARTH_RADIUS_KM := 6371.0088

var west := 0.0
var east := 0.0
var north := 0.0
var south := 0.0
var width := 0
var height := 0
var surface_names := PackedStringArray()  # a surface map value is a place in this list
var places: Array = []                    # { name, lon, lat, people, rank }
var credits := PackedStringArray()
var _heights := PackedByteArray()   # three bytes a pixel, Terrain-RGB
var _surfaces := PackedByteArray()  # one byte a pixel
var _step := 0.1
var _offset := -10000.0
var _picture_path := ""


static func load_file(info_path: String) -> MapData:
	var map := MapData.new()
	var info: Variant = JsonFile.read(info_path)
	if info == null:
		return map
	if int(info.get("format", 0)) != 1:
		push_error("%s: this build reads map format 1" % info_path)
		return map
	var folder := info_path.get_base_dir()
	map.west = info["west"]
	map.east = info["east"]
	map.north = info["north"]
	map.south = info["south"]
	map.width = info["width"]
	map.height = info["height"]
	map.surface_names = PackedStringArray(info["surfaces"]["values"])
	map.places = info["places"]
	map.credits = PackedStringArray(info["credits"])
	map._step = info["heights"]["metres_per_step"]
	map._offset = info["heights"]["offset_m"]
	map._picture_path = folder.path_join(info["picture"])
	map._heights = _pixels(folder.path_join(info["heights"]["file"]), Image.FORMAT_RGB8, map.width, map.height)
	map._surfaces = _pixels(folder.path_join(info["surfaces"]["file"]), Image.FORMAT_L8, map.width, map.height)
	return map


func is_ready() -> bool:
	return not _heights.is_empty() and not _surfaces.is_empty()


func picture() -> Texture2D:
	return load(_picture_path)


func contains(lon: float, lat: float) -> bool:
	return lon >= west and lon <= east and lat <= north and lat >= south


## Pixel position of a place on the maps (and so on the picture); whole numbers are pixel corners.
func pixel_of(lon: float, lat: float) -> Vector2:
	return Vector2((lon - west) / (east - west) * width, (north - lat) / (north - south) * height)


func lon_of(pixel_x: float) -> float:
	return west + pixel_x / width * (east - west)


func lat_of(pixel_y: float) -> float:
	return north - pixel_y / height * (north - south)


## Real height in metres above sea level, curved smoothly through the map's pixels (Catmull-Rom both ways),
## so the ground between two pixels has no corners in it.
func height_at(lon: float, lat: float) -> float:
	var px := (lon - west) / (east - west) * width - 0.5
	var py := (north - lat) / (north - south) * height - 0.5
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var rows: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for n in 4:
		var row := clampi(j + n - 1, 0, height - 1) * width
		rows[n] = _spline(_metres(row + clampi(i - 1, 0, width - 1)), _metres(row + clampi(i, 0, width - 1)),
				_metres(row + clampi(i + 1, 0, width - 1)), _metres(row + clampi(i + 2, 0, width - 1)), tx)
	return _spline(rows[0], rows[1], rows[2], rows[3], ty)


## The surface map's value at the pixel a place falls in (a place in surface_names).
func surface_at(lon: float, lat: float) -> int:
	var i := clampi(floori((lon - west) / (east - west) * width), 0, width - 1)
	var j := clampi(floori((north - lat) / (north - south) * height), 0, height - 1)
	return _surfaces[j * width + i]


## The named place nearest to a point, and how far away it is: { name, km }.
func nearest_place(lon: float, lat: float) -> Dictionary:
	var best := {}
	var best_km := INF
	for place: Dictionary in places:
		var km := distance_km(lon, lat, place["lon"], place["lat"])
		if km < best_km:
			best_km = km
			best = place
	return { "name": best.get("name", ""), "km": best_km }


## Distance over the ground between two places (great circle).
static func distance_km(lon0: float, lat0: float, lon1: float, lat1: float) -> float:
	var a0 := deg_to_rad(lat0)
	var a1 := deg_to_rad(lat1)
	var h := sin((a1 - a0) * 0.5) ** 2 + cos(a0) * cos(a1) * sin(deg_to_rad(lon1 - lon0) * 0.5) ** 2
	return 2.0 * EARTH_RADIUS_KM * asin(sqrt(h))


func _metres(pixel: int) -> float:
	var at := pixel * 3
	return (_heights[at] * 65536 + _heights[at + 1] * 256 + _heights[at + 2]) * _step + _offset


static func _spline(a: float, b: float, c: float, d: float, t: float) -> float:
	return b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)))


# The data maps are kept as plain PNG files (not imported as textures), so every pixel is exactly as built.
static func _pixels(path: String, format: Image.Format, width_wanted: int, height_wanted: int) -> PackedByteArray:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Could not read the map %s" % path)
		return PackedByteArray()
	if image.get_width() != width_wanted or image.get_height() != height_wanted:
		push_error("%s is %d x %d, but the map is %d x %d" % [path, image.get_width(), image.get_height(), width_wanted, height_wanted])
		return PackedByteArray()
	if image.get_format() != format:
		image.convert(format)
	return image.get_data()
