class_name FloraMap
extends RefCounted
## What the map knows of the country at a place, for working out what grows there: which ecoregion it is
## in, how much of the ground is under trees, shrubs, grass, crops, swamp, nothing, snow, moss or
## buildings, how big a creek runs through it and how near the sea is. The maps are built by
## rebuild/mapmaker and described under "country" in the map's map.json; they are read a sheet at a time,
## as wanted (MapSheets).

enum { TREE, SHRUB, GRASS, CROP, SWAMP, BARE, SNOW, MOSS, BUILT, CREEK, COAST, READINGS }
const MEASURED: Array[String] = ["tree", "shrub", "grass", "crop", "swamp", "bare", "snow", "moss", "built"]   # the shares, in that order
const SHEETS_MB := 48.0     # the most of each of the five maps held at once
const NOISE := 20.0 / 255.0 # snow, moss and buildings come from a map kept as a JPEG: less than this is nothing

var regions := PackedStringArray()   # the red channel's value is a place in this list; 0 is no land
var _west := 0.0
var _east := 0.0
var _north := 0.0
var _south := 0.0
var _wide := 0
var _high := 0
var _sheet := 1
var _columns := 1
var _country: MapSheets   # three bytes a pixel: region, creek, coast
var _cover: MapSheets     # tree, shrub, grass
var _cover2: MapSheets    # crop, swamp, bare
var _cover3: MapSheets    # snow and ice, moss and lichen, buildings (null on a map that has none)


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
	map._sheet = country["sheet"]
	map.regions = PackedStringArray(country["ecoregions"])
	map._country = MapSheets.open(folder.path_join(country["folder"]), country["as"], map._sheet, map._wide, map._high, Image.FORMAT_RGB8, SHEETS_MB)
	map._cover = MapSheets.open(folder.path_join(country["cover"]), country["covers_as"], map._sheet, map._wide, map._high, Image.FORMAT_RGB8, SHEETS_MB)
	map._cover2 = MapSheets.open(folder.path_join(country["cover2"]), country["covers_as"], map._sheet, map._wide, map._high, Image.FORMAT_RGB8, SHEETS_MB)
	if country.has("cover3"):
		map._cover3 = MapSheets.open(folder.path_join(country["cover3"]), country["covers_as"], map._sheet, map._wide, map._high, Image.FORMAT_RGB8, SHEETS_MB)
	map._columns = map._country.columns
	return map


func is_ready() -> bool:
	return _country != null and _country.is_ready() and _cover.is_ready() and _cover2.is_ready() and (_cover3 == null or _cover3.is_ready())


## The maps, for anyone counting what is held.
func layers() -> Array[MapSheets]:
	var all: Array[MapSheets] = [_country, _cover, _cover2]
	if _cover3 != null:
		all.append(_cover3)
	return all


## Degrees of longitude and of latitude across one pixel of these maps.
func grain() -> Vector2:
	return Vector2((_east - _west) / _wide, (_north - _south) / _high)


## The ecoregion of the pixel a place falls in (a place in `regions`).
func region_at(lon: float, lat: float) -> int:
	var i := clampi(floori((lon - _west) / (_east - _west) * _wide), 0, _wide - 1)
	var j := clampi(floori((_north - lat) / (_north - _south) * _high), 0, _high - 1)
	var index := j / _sheet * _columns + i / _sheet
	return _country.pixels(index)[(j % _sheet * _country.widths[index] + i % _sheet) * 3]


## How big a creek line runs through a place, from 0 (none) to 1 (the biggest rivers), run smoothly between
## the map's pixels. Only the country map is read for it.
func creek_at(lon: float, lat: float) -> float:
	var px := clampf((lon - _west) / (_east - _west) * _wide - 0.5, 0.0, _wide - 1.001)
	var py := clampf((_north - lat) / (_north - _south) * _high - 0.5, 0.0, _high - 1.001)
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	return _across(_country, i, j, 1, (1.0 - tx) * (1.0 - ty) / 255.0, tx * (1.0 - ty) / 255.0, (1.0 - tx) * ty / 255.0, tx * ty / 255.0)


## What covers the ground at a place, run smoothly between the maps' pixels, each from 0 to 1: put in
## `into` in the order TREE ... COAST.
func read(lon: float, lat: float, into: PackedFloat32Array) -> void:
	var px := clampf((lon - _west) / (_east - _west) * _wide - 0.5, 0.0, _wide - 1.001)
	var py := clampf((_north - lat) / (_north - _south) * _high - 0.5, 0.0, _high - 1.001)
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var w00 := (1.0 - tx) * (1.0 - ty) / 255.0
	var w10 := tx * (1.0 - ty) / 255.0
	var w01 := (1.0 - tx) * ty / 255.0
	var w11 := tx * ty / 255.0
	if i % _sheet == _sheet - 1 or j % _sheet == _sheet - 1:   # the four pixels are not all on one sheet
		for part in 3:
			into[part] = _across(_cover, i, j, part, w00, w10, w01, w11)
			into[3 + part] = _across(_cover2, i, j, part, w00, w10, w01, w11)
			into[SNOW + part] = 0.0 if _cover3 == null else _clear(_across(_cover3, i, j, part, w00, w10, w01, w11))
		into[CREEK] = _across(_country, i, j, 1, w00, w10, w01, w11)
		into[COAST] = _across(_country, i, j, 2, w00, w10, w01, w11)
		return
	var index := j / _sheet * _columns + i / _sheet
	var at := (j % _sheet * _country.widths[index] + i % _sheet) * 3
	var below := at + _country.widths[index] * 3
	var cover := _cover.pixels(index)
	var cover2 := _cover2.pixels(index)
	var country := _country.pixels(index)
	for part in 3:
		into[part] = cover[at + part] * w00 + cover[at + 3 + part] * w10 + cover[below + part] * w01 + cover[below + 3 + part] * w11
		into[3 + part] = cover2[at + part] * w00 + cover2[at + 3 + part] * w10 + cover2[below + part] * w01 + cover2[below + 3 + part] * w11
	into[CREEK] = country[at + 1] * w00 + country[at + 4] * w10 + country[below + 1] * w01 + country[below + 4] * w11
	into[COAST] = country[at + 2] * w00 + country[at + 5] * w10 + country[below + 2] * w01 + country[below + 5] * w11
	if _cover3 == null:
		into[SNOW] = 0.0
		into[MOSS] = 0.0
		into[BUILT] = 0.0
		return
	var cover3 := _cover3.pixels(index)
	for part in 3:
		into[SNOW + part] = _clear(cover3[at + part] * w00 + cover3[at + 3 + part] * w10 + cover3[below + part] * w01 + cover3[below + 3 + part] * w11)


# One number of four pixels that lie across the edge of a sheet, run between as the rest are.
static func _across(sheets: MapSheets, i: int, j: int, part: int, w00: float, w10: float, w01: float, w11: float) -> float:
	return sheets.byte_at(i, j, part) * w00 + sheets.byte_at(i + 1, j, part) * w10 + sheets.byte_at(i, j + 1, part) * w01 + sheets.byte_at(i + 1, j + 1, part) * w11


# A share from the third cover map with the JPEG's noise taken off: nothing stays nothing, all stays all.
static func _clear(share: float) -> float:
	return maxf(share - NOISE, 0.0) / (1.0 - NOISE)
