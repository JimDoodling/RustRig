class_name FloraMap
extends RefCounted
## What the map knows of the country at a place, for working out what grows there: which ecoregion it is
## in, how much of the ground is under trees, shrubs, grass, crops, swamp or nothing, how big a creek runs
## through it and how near the sea is. The maps are built by rebuild/mapmaker and described under
## "country" in data/maps/australia.json.

enum { TREE, SHRUB, GRASS, CROP, SWAMP, BARE, CREEK, COAST, READINGS }

var regions := PackedStringArray()   # the red channel's value is a place in this list; 0 is no land
var _west := 0.0
var _east := 0.0
var _north := 0.0
var _south := 0.0
var _wide := 0
var _high := 0
var _country := PackedByteArray()   # three bytes a pixel: region, creek, coast
var _cover := PackedByteArray()     # tree, shrub, grass
var _cover2 := PackedByteArray()    # crop, swamp, bare


static func load_file(info_path: String) -> FloraMap:
	var map := FloraMap.new()
	var info: Variant = JsonFile.read(info_path)
	if info == null or not info.has("country"):
		push_error("%s has no country maps" % info_path)
		return map
	var folder := info_path.get_base_dir()
	var country: Dictionary = info["country"]
	map._west = info["west"]
	map._east = info["east"]
	map._north = info["north"]
	map._south = info["south"]
	map._wide = info["land"]["width"]
	map._high = info["land"]["height"]
	map.regions = PackedStringArray(country["ecoregions"])
	map._country = MapData.pixels_of(folder.path_join(country["file"]), Image.FORMAT_RGB8, map._wide, map._high)
	map._cover = MapData.pixels_of(folder.path_join(country["cover"]), Image.FORMAT_RGB8, map._wide, map._high)
	map._cover2 = MapData.pixels_of(folder.path_join(country["cover2"]), Image.FORMAT_RGB8, map._wide, map._high)
	return map


func is_ready() -> bool:
	return not _country.is_empty() and not _cover.is_empty() and not _cover2.is_empty()


## Degrees of longitude and of latitude across one pixel of these maps.
func grain() -> Vector2:
	return Vector2((_east - _west) / _wide, (_north - _south) / _high)


## The ecoregion of the pixel a place falls in (a place in `regions`).
func region_at(lon: float, lat: float) -> int:
	var i := clampi(floori((lon - _west) / (_east - _west) * _wide), 0, _wide - 1)
	var j := clampi(floori((_north - lat) / (_north - _south) * _high), 0, _high - 1)
	return _country[(j * _wide + i) * 3]


## What covers the ground at a place, run smoothly between the maps' pixels, each from 0 to 1: put in
## `into` in the order TREE ... COAST.
func read(lon: float, lat: float, into: PackedFloat32Array) -> void:
	var px := clampf((lon - _west) / (_east - _west) * _wide - 0.5, 0.0, _wide - 1.001)
	var py := clampf((_north - lat) / (_north - _south) * _high - 0.5, 0.0, _high - 1.001)
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var at := (j * _wide + i) * 3
	var below := at + _wide * 3
	var w00 := (1.0 - tx) * (1.0 - ty) / 255.0
	var w10 := tx * (1.0 - ty) / 255.0
	var w01 := (1.0 - tx) * ty / 255.0
	var w11 := tx * ty / 255.0
	for part in 3:
		into[part] = _cover[at + part] * w00 + _cover[at + 3 + part] * w10 + _cover[below + part] * w01 + _cover[below + 3 + part] * w11
		into[3 + part] = _cover2[at + part] * w00 + _cover2[at + 3 + part] * w10 + _cover2[below + part] * w01 + _cover2[below + 3 + part] * w11
	into[CREEK] = _country[at + 1] * w00 + _country[at + 4] * w10 + _country[below + 1] * w01 + _country[below + 4] * w11
	into[COAST] = _country[at + 2] * w00 + _country[at + 5] * w10 + _country[below + 2] * w01 + _country[below + 5] * w11
