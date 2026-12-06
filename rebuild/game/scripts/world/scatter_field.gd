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
##   size, 0, 0, metres along the route from the cell's start, picture, 0, 0, metres out, tint r g b, sway

const LOOK := "res://data/flora/scatter.json"
const ROW := 12
const SITES_ALONG := 9    # the most places across a cell at which the country is looked up,
const SITES_OUT := 5      # and going out
const DEPTHS := 32        # a cell is sorted far to near into this many steps of distance
const LEAST_SEEN := 0.02  # however edge-on the ground is, this much of it counts as seen
const NARROWEST := 16.0   # metres along the route: no cell is narrower
const WIDE_PER_AWAY := 0.6   # a cell is about this wide for each metre it is from the eye
const TREE_TALL := 4.0    # metres: a thing taller than this keeps as far from the track as trees do
const MASK := 0xFFFFFFFF

var outs := PackedFloat64Array()     # metres out from the route to each strip of the backdrop; band n lies between n - 1 and n
var widths := PackedFloat64Array()   # metres along the route a cell of each band is
var wind := 1.0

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
	_cover = look["cover"]
	_smallest = look["smallest_px"]
	_crowd_px = look["crowd_px"]
	_eye_up = look["eye_up_m"]
	_bright = look["tint"]["brightness"]
	_warm = look["tint"]["warmth"]
	_site_m = look["site_m"]
	wind = look["wind"]
	widths.resize(outs.size())
	for band in outs.size():
		widths[band] = maxf(NARROWEST, pow(2.0, ceilf(log((_eye + outs[band]) * WIDE_PER_AWAY) / log(2.0))))
	_patch.resize(flora.waves.size())
	for n in _patch.size():
		_patch[n] = lerpf(flora.patch_thin, flora.patch_thick, smoothstep(0.25, 0.75, flora.waves[n]))
	_patch_per_m = Flora.LUMP / flora.patch_across
	_kind_per_m = Flora.LUMP / flora.kind_across


## True if anything could be seen standing on a band at all: beyond some distance even the tallest tree
## is too small to draw.
func band_shows(band: int) -> bool:
	var tallest := 0.0
	for height in _art.tall:
		tallest = maxf(tallest, height)
	return band >= 1 and tallest * _px_far / (_eye + outs[band - 1]) >= _smallest


## Everything standing in one cell of a band: see the top of this file for the rows.
func cell(band: int, index: int) -> PackedFloat32Array:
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
	for j in down:
		var out := far - deep * j / (down - 1)
		for i in across:
			var at := _land.place(x0 + wide * i / (across - 1), out)
			var site := j * across + i
			stands[site] = _flora.look(at[0], at[1], here)
			lons[site] = at[0]
			lats[site] = at[1]
			for layer in 4:
				dense[site * 4 + layer] = here[layer]
			any = any or stands[site] >= 0
	if not any:
		return PackedFloat32Array()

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
					if out < clear:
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
					var x := x0 + along * wide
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
					if out < tree_clear and kind_tall[kind] > TREE_TALL:
						continue   # anything as big as a tree stands back as trees do, whatever layer it is in
					s = (s * 1664525 + 1013904223) & MASK
					var size := size_from + size_by * ((s >> 8) / 16777216.0)
					if kind_tall[kind] * size * px_far / (eye + out) < smallest:
						continue
					s = (s * 1664525 + 1013904223) & MASK
					var picture := kind_first[kind] + int((s >> 8) / 16777216.0 * kind_count[kind])
					s = (s * 1664525 + 1013904223) & MASK
					var bright := 1.0 + _bright * ((s >> 8) / 8388608.0 - 1.0)
					s = (s * 1664525 + 1013904223) & MASK
					var warm := _warm * ((s >> 8) / 8388608.0 - 1.0)
					s = (s * 1664525 + 1013904223) & MASK
					var at := made * ROW
					rows[at] = size
					rows[at + 1] = 0.0
					rows[at + 2] = 0.0
					rows[at + 3] = x - x0
					rows[at + 4] = picture
					rows[at + 5] = 0.0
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
