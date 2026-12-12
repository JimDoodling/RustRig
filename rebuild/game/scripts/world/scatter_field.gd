class_name ScatterField
extends RefCounted
## Which plants, rocks and mounds stand on the land beside a route, and exactly where. The land is cut
## into bands by distance from the route (the ground between one strip of the backdrop and the next) and
## each band into cells along the route; `cell` works out everything standing in one cell, the same every
## time it is asked. What stands there comes from Flora; where each thing stands, how big it is and which
## of its kind's pictures it is are settled by numbers made from the cell's own place, so the bush is the
## same on every visit. Nothing here changes once made, so cells can be worked out on other threads.
##
## A cell comes back as rows of twelve numbers, far ones first, laid out as a MultiMesh of 2D transforms
## with custom data takes them (see shaders/scatter.gdshader):
##   size, turned and season, 0, metres along the route from the cell's start, picture, sunk (0..1; or 1 and the metres of flood water over its foot), 0, metres out, tint r g b, sway
## "turned and season" is 1 if the picture is turned to face the other way, plus twice the season's code for the
## thing (see _season_code): its leaves, their autumn colour, the snow on it and the frost.

const LOOK := "res://data/flora/scatter.json"
const ROW := 12
const SITES_ALONG := 9    # the most places across a cell at which the country is looked up,
const SITES_OUT := 5      # and going out
# Jim, 2026-12-11 9:58 PM: "jungles should have more trees right next to the road, make some sections very dense".
const JUNGLE_CLEAR := [2.2, 1.6, 1.2, 2.0]   # metres from the track's middle that jungle trees, shrubs, ground plants and things keep
const JUNGLE_THICKEST := 2.4   # in the thickest stretches of jungle this many times as many plants stand
const JUNGLE_EDGE := 1.5       # and by the road this much more again (the light comes in from the cut)
const JUNGLE_STRETCH_M := 140.0   # about how long a stretch of thick or thinner jungle runs along the route
const BLEND_M := 30.0     # metres over which the plants of one kind of country run into the next
const DEPTHS := 32        # a cell is sorted far to near into this many steps of distance
const LEAST_SEEN := 0.02  # however edge-on the ground is, this much of it counts as seen
const NARROWEST := 16.0   # metres along the route: no cell is narrower
const WIDE_PER_AWAY := 0.6   # a cell is about this wide for each metre it is from the eye
const TREE_TALL := 4.0    # metres: a thing taller than this keeps as far from the track as trees do
const ALIKE_NEAR := 2.5   # two pictures of one form (two stumps, two leaning slabs) count as the same picture this many times nearer, by the square of the distance
const LOOK_BACK := 256    # how many of a kind already standing in a stretch a new one is checked against
const STRETCHES_KEPT := 48
const MASK := 0xFFFFFFFF
const WADES_FROM := 0.03  # metres of flood water over a thing's foot from which it is drawn standing in it,
const DROWNED := 0.9      # and the share of its height under water at which it is left out: wholly under

var outs := PackedFloat64Array()     # metres out from the route to each strip of the backdrop; band n lies between n - 1 and n
var widths := PackedFloat64Array()   # metres along the route a cell of each band is
var wind := 1.0
var town: TownPlan = null   # where buildings stand: nothing grows in them (null: no town beside the route)
var sink_most := 0.95   # the most of its height a rock, log or mound is sunk in the ground

var _land: LandBeside
var _flora: Flora
var _art: FloraArt
var _px_far := 1300.0   # pixels a metre shows as, a metre from the eye: divide by the distance for anywhere else
var _eye := 12.0        # metres the eye is taken to stand back from the route
var _clear := PackedFloat32Array()
var _size_from := PackedFloat32Array()
var _size_by := PackedFloat32Array()
var _cover := 3.0
var _smallest := 2.0
var _crowd_px := 48.0   # square pixels of screen: `cover` things to this much is as close as small things crowd
var _eye_up := 3.0
var _bright := 0.1
var _warm := 0.05
var _site_m := 12.0
var _apart := PackedFloat32Array()   # for each layer: a picture is kept this many metres from itself for each metre it is from the eye (0: not at all)
var _apart_px := 24.0                # and only where the thing shows at least this tall
var _apart_bands := 0                # the bands near enough for it: 1 to this
var _stretch_m := 16.0               # the land is gone over for it a stretch of the route at a time: this long
var _stretches := {}                 # the stretches gone over so far: see _stretch
var _stretch_lock := Mutex.new()
var _patch := PackedFloat32Array()   # the flora's waves as how thick a layer stands: thin .. thick
var _patch_per_m := 1.0              # readings of it to a metre
var _kind_per_m := 1.0


## `strips` are the backdrop's distances; `px_far` is how many pixels a metre shows as when it is a metre
## from the eye, and `eye` how far the eye stands back from the route, at an everyday zoom.
func _init(land: LandBeside, flora: Flora, strips: PackedFloat64Array, px_far: float, eye: float) -> void:
	_land = land
	_flora = flora
	_art = flora.art
	outs = strips
	_px_far = px_far
	_eye = eye
	var look: Dictionary = JsonFile.read(LOOK)
	for layer in Flora.LAYERS:
		_clear.append(look["clear_m"][layer])
		_size_from.append(look["size"][layer][0])
		_size_by.append(look["size"][layer][1] - look["size"][layer][0])
		_apart.append(look["apart"]["per_m_away"].get(layer, 0.0))
	_apart_px = look["apart"]["tall_px"]
	_cover = look["cover"]
	_smallest = look["smallest_px"]
	_crowd_px = look["crowd_px"]
	_eye_up = look["eye_up_m"]
	_bright = look["tint"]["brightness"]
	_warm = look["tint"]["warmth"]
	_site_m = look["site_m"]
	wind = look["wind"]
	sink_most = look["sink_most"]
	widths.resize(outs.size())
	for band in outs.size():
		widths[band] = maxf(NARROWEST, pow(2.0, ceilf(log((_eye + outs[band]) * WIDE_PER_AWAY) / log(2.0))))
	for band in range(1, outs.size()):
		if _eye + outs[band - 1] <= float(look["apart"]["within_m"]):
			_apart_bands = band
			_stretch_m = widths[band]   # every nearer band's cells are this wide or a half, a quarter... of it
	_patch.resize(flora.waves.size())
	for n in _patch.size():
		_patch[n] = lerpf(flora.patch_thin, flora.patch_thick, smoothstep(0.25, 0.75, flora.waves[n]))
	_patch_per_m = Flora.LUMP / flora.patch_across
	_kind_per_m = Flora.LUMP / flora.kind_across


## True if anything could be seen standing on a band at all: beyond some distance even the tallest tree
## is too small to draw.
## The land is other land than it was (the route was changed further on): what has been gone over is gone
## over again when it is next wanted. Not while another thread is working a cell out (Scatter.finish).
func forget() -> void:
	_stretch_lock.lock()
	_stretches.clear()
	_stretch_lock.unlock()


## How far before a change to the route the land of a band may be other land (LandBeside.bends_before).
func bends_before(band: int) -> float:
	return _land.bends_before(outs[band])


func band_shows(band: int) -> bool:
	var tallest := 0.0
	for height in _art.tall:
		tallest = maxf(tallest, height)
	return band >= 1 and tallest * _px_far / (_eye + outs[band - 1]) >= _smallest


## Everything standing in one cell of a band: see the top of this file for the rows.
func cell(band: int, index: int) -> PackedFloat32Array:
	var chosen := PackedInt32Array()
	if band <= _apart_bands:
		var wide := widths[band]
		chosen = _stretch(floori(index * wide / _stretch_m + 0.001))[0].get(Vector2i(band, index), chosen)
	return _cell(band, index, false, chosen)


## Two of the same picture side by side are seen at once for what they are, so trees and things keep
## their distance from their own picture, and a little less from another picture of the same form. That
## cannot be done a cell at a time: near the route the bands are a metre or two deep, and two stumps a
## stride apart are in different ones. So the land near the route is gone over a stretch at a time, all
## its near bands together: every tree and thing in it is found, and each in turn is given the picture
## that keeps furthest from its like. Across the line between two stretches it is done by turns: the even
## ones choose with no thought for their neighbours, and an odd one first finds out what its two chose.
## Comes back as [for each cell (band, index) the pictures chosen, in the order the cell makes its things;
## for each kind, where it stands: metres along from the stretch's start, metres out, picture].
func _stretch(number: int) -> Array:
	_stretch_lock.lock()
	var known: Variant = _stretches.get(number)
	_stretch_lock.unlock()
	if known != null:
		return known
	var standing: Array[PackedFloat32Array] = []
	standing.resize(_art.count.size())
	if (number & 1) == 1:
		for side: int in [-1, 1]:
			var theirs: Array[PackedFloat32Array] = _stretch(number + side)[1]
			for kind in theirs.size():
				var held := standing[kind]
				for n in range(0, theirs[kind].size(), 3):
					held.append(theirs[kind][n] + side * _stretch_m)
					held.append(theirs[kind][n + 1])
					held.append(theirs[kind][n + 2])
				standing[kind] = held
	var chosen := {}
	for band in range(1, _apart_bands + 1):
		var wide := widths[band]
		var first := roundi(number * _stretch_m / wide)
		for index in range(first, first + roundi(_stretch_m / wide)):
			var found := _cell(band, index, true, PackedInt32Array())
			var pictures := PackedInt32Array()
			for n in range(0, found.size(), 5):
				var kind := int(found[n + 2])
				var x := (index - first) * wide + found[n]
				var held := standing[kind]
				var picture := _unlike(held, x, found[n + 1], _art.count[kind], _art.forms[kind], int(found[n + 3]), found[n + 4])
				held.append(x)
				held.append(found[n + 1])
				held.append(picture)
				standing[kind] = held
				pictures.append(picture)
			if not pictures.is_empty():
				chosen[Vector2i(band, index)] = pictures
	var made := [chosen, standing]
	_stretch_lock.lock()
	if _stretches.size() > STRETCHES_KEPT:
		_stretches.clear()
	_stretches[number] = made
	_stretch_lock.unlock()
	return made


## The season on a thing as the shader takes it (one whole number): `leaves` 0 bare to 1 full, `turned` how far
## they have turned to autumn colour, `snow` how deep snow lies on it (0 to 1), `frost` how frozen (0 to 1).
static func season_code(leaves: float, turned: float, snow: float, frost: float) -> int:
	return (roundi(clampf(leaves, 0.0, 1.0) * 31.0) + 32 * roundi(clampf(turned, 0.0, 1.0) * 31.0)
			+ 1024 * roundi(clampf(snow, 0.0, 1.0) * 15.0) + 16384 * roundi(clampf(frost, 0.0, 1.0) * 3.0))


# How many times as thick a jungle stands at x along the route and `out` from it: stretches where it closes in
# round the road among stretches as the map has it.
# It is thickest by the road, where the light comes in from the cut.
func _jungle_thicket(x: float, out: float) -> float:
	var n := Flora.NOISE
	var at := x / JUNGLE_STRETCH_M * 4.0
	var k := floori(at)
	var wave := lerpf(_flora.waves[posmod(k, n) + 17 * n], _flora.waves[posmod(k + 1, n) + 17 * n], at - k)
	return (1.0 + (JUNGLE_THICKEST - 1.0) * smoothstep(0.4, 0.65, wave)) * (1.0 + JUNGLE_EDGE * (1.0 - smoothstep(8.0, 40.0, out)))


## True if a picture painted for one time of year (FloraArt.BARE_TIME ...) may be shown when a tree of its kind
## has `leaves` (x: its share of its leaves; y: how far they have turned). `growing`: it is the growing season
## where it stands (the broadleaves are in leaf, not turning, and no snow lies): flowers are out (FLOWER_TIME).
static func shown_now(season: int, leaves: Vector2, growing: bool = true) -> bool:
	match season:
		FloraArt.FLOWER_TIME:
			return growing
		FloraArt.BARE_TIME:
			return leaves.x < 0.3
		FloraArt.AUTUMN_TIME:
			return leaves.y > 0.5 and leaves.x > 0.2
		FloraArt.SPRING_TIME:
			return leaves.y < 0.01 and leaves.x < 0.999
	return true


## Which of a kind's `count` pictures to stand at (x, out) so that it is not near the same picture, nor
## near another picture of the same form. `mine` is where the kind already stands, in threes: x, out,
## picture. `wanted` is the picture chance chose: it stands if it is far enough from its like, or the
## next that is; and where none is, the one whose like is farthest off.
func _unlike(mine: PackedFloat32Array, x: float, out: float, count: int, forms: int, wanted: int, want: float) -> int:
	var near := PackedFloat32Array()
	near.resize(count)
	near.fill(INF)
	for n in range(maxi(0, mine.size() - LOOK_BACK * 3), mine.size(), 3):
		var dx := mine[n] - x
		var dz := mine[n + 1] - out
		var picture := int(mine[n + 2])
		near[picture] = minf(near[picture], dx * dx + dz * dz)
	var best := wanted
	var best_far := -1.0
	for step in count:
		var picture := (wanted + step) % count
		var far := near[picture]
		if forms > 1 and forms < count:
			for other in range(picture % forms, count, forms):
				if other != picture:
					far = minf(far, near[other] * ALIKE_NEAR)
		if far >= want * want:
			return picture
		if far > best_far:
			best_far = far
			best = picture
	return best


## A cell's rows; `chosen` is the pictures its trees and things are to take, from _stretch. With
## `finding`, instead what _stretch needs to know of the cell's trees and things that keep apart from their
## like, in fives: metres along from the cell's start, metres out, kind, the picture chance would give it,
## and how many metres it wants to keep from its like.
func _cell(band: int, index: int, finding: bool, chosen: PackedInt32Array) -> PackedFloat32Array:
	var far := outs[band]
	var near := outs[band - 1]
	var deep := far - near
	var wide := widths[band]
	var x0 := index * wide

	# what the country is, at a few places across the cell
	var across := clampi(ceili(wide / _site_m) + 1, 2, SITES_ALONG)
	var down := clampi(ceili(deep / _site_m) + 1, 2, SITES_OUT)
	var stands := PackedInt32Array()
	var dense := PackedFloat32Array()
	var lons := PackedFloat64Array()
	var lats := PackedFloat64Array()
	stands.resize(across * down)
	dense.resize(across * down * 4)
	lons.resize(across * down)
	lats.resize(across * down)
	var here := PackedFloat32Array()
	here.resize(Flora.LOOK_ROOM)
	var any := false
	var wets := PackedFloat32Array()   # how much of the ground at each place is water: nothing stands inside its edge
	wets.resize(across * down)
	var any_wet := false
	var flooding := _land.flooding()
	var deeps := PackedFloat32Array()   # and how deep a flood stands over it: what grows there stands in the water
	deeps.resize(across * down if flooding else 0)
	var any_deep := false
	var thickest := 1.0   # the most a jungle in the cell is thickened (_jungle_thicket)
	for j in down:
		var out := far - deep * j / (down - 1)
		for i in across:
			var at := _land.place(x0 + wide * i / (across - 1), out)
			var site := j * across + i
			# the kind of country is looked up a little way off, this way or that: where one kind gives way to
			# the next their plants run into each other over BLEND_M, with no straight edge between (Jim's F2 of
			# 2026-12-11 4:35 PM, "blend the transition in biomes")
			var mixed := hash(Vector2(roundf(x0 + wide * i / (across - 1)), roundf(out)))
			var off := _land.place(x0 + wide * i / (across - 1) + ((mixed & 0xFFFF) / 65535.0 - 0.5) * 2.0 * BLEND_M,
					out + (((mixed >> 16) & 0xFFFF) / 65535.0 - 0.5) * BLEND_M)
			stands[site] = _flora.look(off[0], off[1], here)
			wets[site] = _land.wet(at[0], at[1], true)   # (as the map has its water: a flood stands over what grows)
			any_wet = any_wet or wets[site] > 0.0
			if flooding:
				deeps[site] = _land.water_over(at[0], at[1])
				any_deep = any_deep or deeps[site] > 0.0
			lons[site] = at[0]
			lats[site] = at[1]
			var thicket := _jungle_thicket(x0 + wide * i / (across - 1), out) if _flora.is_jungle(stands[site]) else 1.0
			thickest = maxf(thickest, thicket)
			for layer in 4:
				dense[site * 4 + layer] = here[layer] * thicket
			any = any or stands[site] >= 0
	if not any:
		return PackedFloat32Array()

	# the season on the cell's things, looked up once at its middle: each kind's leaves by how it keeps them,
	# and the snow and frost on all of them
	var codes := PackedInt32Array()   # by habit (FloraArt.EVERGREEN ...): the season's code
	var leaves_now: Array[Vector2] = []
	var seasons_on := _land.has_seasons()
	var middle := _land.place(x0 + wide * 0.5, (near + far) * 0.5)
	var middle_high := _land.height(middle[0], middle[1])
	var leaf := _land.foliage(middle[0], middle[1], middle_high)
	var on_things := _land.on_things(middle[0], middle[1], middle_high)
	var cold_too := absf(middle[1]) > 30.0   # a semi-deciduous kind out of the tropics thins in the cold too
	leaves_now = [Vector2(1.0, 0.0), Vector2(leaf.x, leaf.y), Vector2(leaf.x, leaf.y), Vector2(leaf.z, leaf.w),
			Vector2(maxf(0.45, minf(leaf.z, leaf.x if cold_too else 1.0)), 0.7 * maxf(leaf.w, leaf.y if cold_too else 0.0)),
			Vector2(1.0 - 0.85 * leaf.z, 0.0)]
	var growing := leaf.x > 0.6 and leaf.y < 0.1 and Seasons.snow_level(on_things.x) == 0
	for lc in leaves_now:
		codes.append(ScatterField.season_code(lc.x, lc.y, on_things.x, on_things.y))
	var kind_habit := _art.habit
	var kind_dies_back := _art.dies_back
	# the flowering herbs (FloraArt.DIES_BACK) are gone in a cold winter, when the broadleaves are bare, and
	# wherever snow lies more than a dusting
	var herbs_gone := seasons_on and ((cold_too and leaf.x < 0.3) or Seasons.snow_level(on_things.x) >= 2)
	var kind_seasonal := _art.seasonal
	var picture_season := _art.season

	# How much of the ground the eye sees, at each of those places across the cell: looking across level
	# ground far away, hardly any; a hillside facing the road, a great deal. It is worked out across the
	# cell and not once for all of it, because one cell can hold a hill's face and the flat beside it; and
	# the places at a cell's two edges are its neighbours' too, so they agree where they meet.
	var away := _eye + (near + far) * 0.5
	var seen := PackedFloat32Array()
	seen.resize(across)
	for i in across:
		var x := x0 + wide * i / (across - 1)
		var far_place := _land.place(x, far)
		var near_place := _land.place(x, near)
		var road_place := _land.place(x, 0.0)
		var far_height := _land.height(far_place[0], far_place[1])
		var near_height := _land.height(near_place[0], near_place[1])
		var eye_height := _land.height(road_place[0], road_place[1]) + _eye_up
		seen[i] = clampf((eye_height - (far_height + near_height) * 0.5) / away + (far_height - near_height) / deep, LEAST_SEEN, 1.0)
	var px_most := _px_far / (_eye + near)   # pixels to a metre at the cell's near edge

	# the lists the loop below reads for every plant, taken hold of once: reaching through their owner each time is slow
	var patch := _patch
	var waves := _flora.waves
	var stand_kinds := _flora.kinds
	var stand_upto := _flora.upto
	var limited := _flora.limited
	var kind_tall := _art.tall
	var kind_first := _art.first
	var kind_count := _art.count
	var apart_px := _apart_px
	var kind_wide := _art.wide
	var taken := 0
	var found := PackedFloat32Array()
	var patch_thick := _flora.patch_thick
	var patch_per_m := _patch_per_m
	var kind_per_m := _kind_per_m
	var px_far := _px_far
	var eye := _eye
	var smallest := _smallest
	var rows := PackedFloat32Array()
	var depths := PackedInt32Array()
	var counts := PackedInt32Array()
	counts.resize(DEPTHS)
	var made := 0
	var patch_mask := Flora.NOISE - 1
	var base := (band * 0x9E3779B1 + index * 0x85EBCA6B) & MASK
	for layer in 4:
		var apart := _apart[layer] if band <= _apart_bands else 0.0
		if finding and apart <= 0.0:
			continue
		var most := 0.0
		var footprint := INF
		var tallest := 0.0
		for site in stands.size():
			if stands[site] < 0:
				continue
			var stand_layer := stands[site] * 4 + layer
			if dense[site * 4 + layer] > 0.0:
				most = maxf(most, dense[site * 4 + layer])
				footprint = minf(footprint, _flora.area[stand_layer])
				tallest = maxf(tallest, _flora.tallest[stand_layer])
		var size_from := _size_from[layer]
		var size_by := _size_by[layer]
		if most <= 0.0 or tallest * (size_from + size_by) * px_most < smallest:
			continue
		# No more than cover the ground they can be seen on `cover` times over; and where they are drawn
		# small, no more than one to every few pixels of that ground: more could not be told apart.
		var px_here := _px_far / away
		var crowd := _cover * minf(1.0 / footprint, px_here * px_here / _crowd_px)   # the most to a square metre of ground seen square on
		if layer <= 1:
			crowd *= thickest   # (a jungle's trees and shrubs crowd in, one hiding the next)
		var clear := _clear[layer]
		var tree_clear := _clear[0]
		var patch_off := layer * 97
		# The cell is done a strip at a time, between one place the ground was looked at and the next: places
		# to stand are tried as thickly as the strip could need and no thicker, so a hill's face beside a
		# flat costs what each is worth.
		for strip in across - 1:
			var most_here := minf(most, crowd * maxf(seen[strip], seen[strip + 1]))
			var room_from := minf(1.0, crowd * seen[strip] / most_here)   # the share of the places tried that the ground seen has room for, at the strip's two edges
			var room_to := minf(1.0, crowd * seen[strip + 1] / most_here)
			var step := 1.0 / sqrt(most_here * patch_thick)
			var strip_wide := wide / (across - 1)
			var columns := maxi(1, ceili(strip_wide / step))
			var lines := maxi(1, ceili(deep / step))
			var ground_each := (strip_wide / columns) * (deep / lines)   # square metres to each place a plant might stand
			rows.resize((made + columns * lines) * ROW)
			depths.resize(made + columns * lines)
			for line in lines:
				var line_base := (base + layer * 0xC2B2AE35 + line * 0x27D4EB2F + strip * 0x61C88647) & MASK
				for column in columns:
					var s := (line_base + column * 0x165667B1) & MASK
					s = ((s ^ (s >> 16)) * 0x7FEB352D) & MASK
					s = ((s ^ (s >> 15)) * 0x846CA68B) & MASK
					s ^= s >> 16
					var in_strip := (column + (s & 0xFFFF) / 65536.0) / columns   # 0..1 across the strip
					var back := (line + (s >> 16) / 65536.0) / lines              # 0 at the far edge .. 1 at the near
					var out := far - back * deep
					if out < minf(clear, JUNGLE_CLEAR[layer]):
						continue
					var room := lerpf(room_from, room_to, in_strip)
					s = (s * 1664525 + 1013904223) & MASK
					if (s >> 8) / 16777216.0 >= room:
						continue
					var along := (strip + in_strip) / (across - 1)   # 0..1 across the cell
					s = (s * 1664525 + 1013904223) & MASK
					var i := clampi(int(along * (across - 1) + (s >> 8) / 16777216.0), 0, across - 1)
					s = (s * 1664525 + 1013904223) & MASK
					var j := clampi(int(back * (down - 1) + (s >> 8) / 16777216.0), 0, down - 1)
					var site := j * across + i
					var stand := stands[site]
					if stand < 0:
						continue
					var jungle := _flora.is_jungle(stand)
					if out < clear and not jungle:
						continue
					if any_wet:
						# the water's edge runs between the places looked at: how wet it is just here
						var across_at := along * (across - 1)
						var i0 := mini(int(across_at), across - 2)
						var down_at := back * (down - 1)
						var j0 := mini(int(down_at), down - 2)
						var corner := j0 * across + i0
						if lerpf(lerpf(wets[corner], wets[corner + 1], across_at - i0), lerpf(wets[corner + across], wets[corner + across + 1], across_at - i0), down_at - j0) >= MapData.SHORE:
							continue
					var x := x0 + along * wide
					if town != null and town.covers(x, out):
						continue
					var thick := patch[((floori(x * patch_per_m) + patch_off) & patch_mask) + ((floori(out * patch_per_m) + patch_off) & patch_mask) * Flora.NOISE]
					s = (s * 1664525 + 1013904223) & MASK
					var seen_here := lerpf(seen[strip], seen[strip + 1], in_strip)
					if (s >> 8) / 16777216.0 * room >= minf(dense[site * 4 + layer], crowd * seen_here) * thick * ground_each:
						continue
					# which kind: one kind tends to hold a patch of ground
					var stand_layer := stand * 4 + layer
					var kinds := stand_kinds[stand_layer]
					var upto := stand_upto[stand_layer]
					var holds := waves[((floori(x * kind_per_m) + patch_off + 41) & patch_mask) + ((floori(out * kind_per_m) + 13) & patch_mask) * Flora.NOISE]
					s = (s * 1664525 + 1013904223) & MASK
					var pick := fposmod(holds * 3.0 + (s >> 8) / 16777216.0 * 0.6, 1.0)
					var which := 0
					while upto[which] < pick:
						which += 1
					var kind := kinds[which]
					if limited[kind] == 1 and not _flora.grows(kind, lons[site], lats[site]):
						# not here: whatever comes next in the stand takes its place, if that grows here
						kind = kinds[(which + 1) % kinds.size()]
						if not _flora.grows(kind, lons[site], lats[site]):
							continue
					if out < (JUNGLE_CLEAR[0] if jungle else tree_clear) and kind_tall[kind] > TREE_TALL:
						continue   # anything as big as a tree stands back as trees do, whatever layer it is in
					s = (s * 1664525 + 1013904223) & MASK
					var size := size_from + size_by * ((s >> 8) / 16777216.0)
					var shows := kind_tall[kind] * size * px_far / (eye + out)   # pixels tall
					if shows < smallest:
						continue
					s = (s * 1664525 + 1013904223) & MASK
					var which_picture := int((s >> 8) / 16777216.0 * kind_count[kind])
					if apart > 0.0 and kind_count[kind] > 1 and maxf(shows, kind_wide[kind] * size * px_far / (eye + out)) >= apart_px:
						if finding:
							found.append_array(PackedFloat32Array([x - x0, out, kind, which_picture, apart * (eye + out)]))
							continue
						if taken < chosen.size():
							which_picture = chosen[taken]
							taken += 1
					var habit := kind_habit[kind]
					if herbs_gone and kind_dies_back[kind] == 1:
						continue   # a flowering herb dies back to its roots in winter, and is under the snow
					if seasons_on and kind_seasonal[kind] == 1:
						# a picture painted for one time of year (bare, in autumn colour, in blossom) only then
						var tries := 0
						var first_choice := which_picture
						while tries < kind_count[kind] and not ScatterField.shown_now(picture_season[kind_first[kind] + which_picture], leaves_now[habit], growing):
							which_picture = (which_picture + 1) % kind_count[kind]
							tries += 1
						if tries == kind_count[kind]:
							if picture_season[kind_first[kind] + first_choice] != FloraArt.FLOWER_TIME:
								continue
							which_picture = first_choice   # (a kind painted only in flower stands as it is)
					var picture := kind_first[kind] + which_picture
					s = (s * 1664525 + 1013904223) & MASK
					var bright := 1.0 + _bright * ((s >> 8) / 8388608.0 - 1.0)
					s = (s * 1664525 + 1013904223) & MASK
					var warm := _warm * ((s >> 8) / 8388608.0 - 1.0)
					s = (s * 1664525 + 1013904223) & MASK
					var at := made * ROW
					rows[at] = size
					rows[at + 1] = ((s >> 8) & 1) + 2 * codes[habit]   # 1: its picture is turned to face the other way; and its season
					rows[at + 2] = 0.0
					rows[at + 3] = x - x0
					rows[at + 4] = picture
					rows[at + 5] = ((s >> 9) & 0x7FFF) / 32768.0   # how far it is sunk in the ground, of as far as things sink (only what lies on the ground does)
					if any_deep:
						# flood water stands over its foot: 1 and the metres of it (the shader lets it down to the ground under the water)
						var across_at := along * (across - 1)
						var i0 := mini(int(across_at), across - 2)
						var down_at := back * (down - 1)
						var j0 := mini(int(down_at), down - 2)
						var corner := j0 * across + i0
						var over := lerpf(lerpf(deeps[corner], deeps[corner + 1], across_at - i0), lerpf(deeps[corner + across], deeps[corner + across + 1], across_at - i0), down_at - j0)
						if over >= DROWNED * kind_tall[kind] * size:
							continue   # wholly under
						if over >= WADES_FROM:
							rows[at + 5] = 1.0 + over
					rows[at + 6] = 0.0
					rows[at + 7] = out
					rows[at + 8] = bright * (1.0 + warm)
					rows[at + 9] = bright
					rows[at + 10] = bright * (1.0 - warm)
					rows[at + 11] = (s >> 8) / 16777216.0
					var depth := mini(int(back * DEPTHS), DEPTHS - 1)
					depths[made] = depth
					counts[depth] += 1
					made += 1
	if finding:
		return found
	if made == 0:
		return PackedFloat32Array()

	# far ones first, so near ones are drawn over them
	var next := PackedInt32Array()
	next.resize(DEPTHS)
	var sum := 0
	for depth in DEPTHS:
		next[depth] = sum
		sum += counts[depth]
	var sorted := PackedFloat32Array()
	sorted.resize(made * ROW)
	for plant in made:
		var to := next[depths[plant]] * ROW
		next[depths[plant]] += 1
		var from := plant * ROW
		for part in ROW:
			sorted[to + part] = rows[from + part]
	return sorted
