extends SceneTree
## Test: the plants, rocks and mounds scattered over the land: their pictures, what grows where, and
## what stands in a piece of land beside a route.
## godot --headless --path rebuild/game -s tests/flora_check.gd      (exit code 0 = all passed)


var _failed := 0
var _map: MapData
var _flora: Flora
var _rules: RouteRules


func _init() -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	_map = MapData.load_pack("australia")
	_rules = RouteRules.load_file("res://data/route_ground.json", soils)
	_flora = Flora.shared(_map)
	_check(_flora != null, "the plant lists, pictures and country maps load and agree with each other")
	if _flora != null:
		_the_pictures_are_whole()
		_things_are_their_real_size()
		_the_country_is_told_right()
		_kinds_keep_to_their_country()
		_scarce_kinds_are_scarce()
		_every_country_has_its_floor()
		_crops_only_near_towns()
		_a_cell_of_land()
		_far_land_and_sea()
		_cells_meet_without_a_seam()
		_look_alikes_keep_apart()
		_another_continent()
		_a_pack_with_anothers_pictures()
		_a_flood_stands_over_what_grows()
	print("flora_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


# No picture touches the frame of its cell on the sheet, so nothing is ever cut off or bleeds into its neighbour.
func _the_pictures_are_whole() -> void:
	var art := _flora.art
	var list: Dictionary = JsonFile.read(_map.beside(FloraArt.LIST))
	var pictures := 0
	var touching := 0
	for letter: String in list["sheets"]:
		var sheet: Dictionary = list["sheets"][letter]
		var wide: int = sheet["cell"][0]
		var high: int = sheet["cell"][1]
		var packed := PackedPictures.images(_map.beside(sheet["file"]))
		_check(packed.size() == int(sheet["pictures"]) and packed.size() > 0 and packed[0].get_width() == wide and packed[0].get_height() == high,
				"sheet %s holds its %d pictures of %d x %d" % [letter, sheet["pictures"], wide, high])
		# the pictures are packed in blocks of 4 x 4 pixels: the blocks wholly inside the margin must be empty
		var margin := int(sheet["margin"]) / 4 * 4
		for image in packed:
			image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			var data := image.get_data()   # the whole picture first, then its smaller copies
			var row := wide * 4
			var clear := true
			for edge in margin:
				for x in wide:
					clear = clear and data[edge * row + x * 4 + 3] == 0 and data[(high - 1 - edge) * row + x * 4 + 3] == 0
				for y in high:
					clear = clear and data[y * row + edge * 4 + 3] == 0 and data[y * row + (wide - 1 - edge) * 4 + 3] == 0
			pictures += 1
			if not clear:
				touching += 1
	var twins := 0   # the bare twins of the trees that lose their leaves lie on the sheets after the pictures
	for layer in art.bare:
		twins += int(layer >= 0)
	_check(pictures == art.total + twins and pictures > 250, "there are %d pictures of %d kinds of thing (%d of them bare twins)" % [pictures, art.kinds.size(), twins])
	_check(touching == 0, "every one keeps a sixteenth of its picture clear all round, so none is cut off at its frame however small it is drawn (%d are)" % touching)
	var inside := true
	for name: String in list["plants"]:
		for picture: Dictionary in list["plants"][name]["pictures"]:
			var cell: Array = list["sheets"][picture["sheet"]]["cell"]
			var clear: int = list["sheets"][picture["sheet"]]["margin"]
			inside = inside and picture["left"] >= clear and picture["top"] >= clear and picture["right"] <= cell[0] - clear and picture["bottom"] <= cell[1] - clear
			inside = inside and picture["ground"] > picture["top"] and picture["ground"] <= picture["bottom"] + 1 and picture["x"] > picture["left"] and picture["x"] < picture["right"]
	_check(inside, "and its foot and its edges are where the list says, inside its cell")


func _things_are_their_real_size() -> void:
	for want: Array in [["river_red_gum", 14.0, 35.0], ["mountain_ash", 45.0, 90.0], ["mulga", 3.0, 9.0], ["boab", 6.0, 16.0], ["saltbush", 0.4, 1.6],
			["spinifex", 0.2, 1.2], ["grass_tree", 1.0, 4.0], ["termite_cathedral", 2.0, 6.0], ["termite_magnetic", 1.8, 4.2], ["termite_spinifex", 0.6, 2.8],
			["granite_tor", 2.0, 9.0], ["granite_red_stack", 2.5, 9.0], ["breakaway", 1.5, 5.0], ["log_wet", 1.0, 5.0], ["wheat", 0.5, 1.3]]:
		var kind := _flora.art.kind_of(want[0])
		var tall := _flora.art.tall[kind] if kind >= 0 else -1.0
		_check(tall >= want[1] and tall <= want[2], "%s stands %.1f m, as the real thing does (%.1f to %.1f m)" % [String(want[0]).replace("_", " "), tall, want[1], want[2]])
	# loose stones are part of the ground, not things standing on it
	var loose := 0
	for kind in _flora.art.kinds:
		loose += int(kind in ["gibber", "gibber_purple", "calcrete_rubble", "laterite_gravel", "river_cobbles"])
	var gibber := _flora.stand_of("gibber_plain")
	var forest := _flora.stand_of("wet_forest_east")
	_check(loose == 0 and _flora.stone_cover[gibber] > 0.6 and _flora.stone_cover[forest] == 0.0 and _flora.stone_colour[gibber].r > _flora.stone_colour[gibber].b,
			"gibber, gravel and cobbles are painted into the land where they lie (the gibber plain is %.0f%% stone), not stood on it as pictures" % (_flora.stone_cover[gibber] * 100.0))


func _the_country_is_told_right() -> void:
	for want: Array in [
			["west of Alice Springs", 133.6, -23.95, "mulga_shrubland"], ["Mount Kosciuszko", 148.263, -36.456, "alpine"],
			["the Nullarbor", 129.0, -31.0, "chenopod_plain"], ["the Simpson Desert", 137.5, -25.5, "desert_dunes"],
			["the Daintree", 145.4, -16.2, "tropical_rainforest"], ["Lake Eyre's bed", 137.3, -28.5, "salt_lake"],
			["the Perth hills", 116.2, -32.0, "jarrah_forest"], ["the Southern Ocean", 120.0, -40.0, ""]]:
		var stand := _stand_at(want[1], want[2])
		_check(stand == want[3], "%s is %s (%s)" % [want[0], String(want[3]).replace("_", " ") if want[3] != "" else "bare of anything", stand if stand != "" else "nothing"])
	# a region's layers thin and thicken with what the map measures
	var into := PackedFloat32Array()
	into.resize(Flora.LOOK_ROOM)
	_flora.look(145.4, -16.2, into)
	var forest := into[0]
	_flora.look(129.0, -31.0, into)
	_check(forest > 0.02 and into[0] < 0.0005, "rainforest stands thick with trees (%.0f to the hectare), the Nullarbor has next to none (%.1f)" % [forest * 1e4, into[0] * 1e4])
	# every stand the regions name is somewhere on the map
	var seen := {}
	var hasher := RandomNumberGenerator.new()
	hasher.seed = 7
	for n in 60000:
		var stand := _flora.look(hasher.randf_range(_map.west, _map.east), hasher.randf_range(_map.south, _map.north), into)
		if stand >= 0:
			seen[stand] = true
	_check(seen.size() >= _flora.stand_names.size() * 0.8, "looking all over the map finds %d of the %d stands" % [seen.size(), _flora.stand_names.size()])


func _kinds_keep_to_their_country() -> void:
	var boab := _flora.art.kind_of("boab")
	var karri := _flora.art.kind_of("karri")
	var ash := _flora.art.kind_of("mountain_ash")
	_check(_flora.grows(boab, 126.0, -17.0) and not _flora.grows(boab, 146.0, -20.0) and not _flora.grows(boab, 126.0, -30.0), "boabs grow in the Kimberley and nowhere else")
	_check(_flora.grows(karri, 116.0, -34.6) and not _flora.grows(karri, 146.0, -38.0), "karri grows in the south-west only")
	var marbles := _flora.art.kind_of("granite_red_stack")
	_check(_flora.grows(marbles, 134.26, -20.57) and not _flora.grows(marbles, 133.9, -23.7) and not _flora.grows(marbles, 117.5, -31.5),
			"stacked red marbles stand round the Devils Marbles, and not at Alice Springs or in the wheatbelt")
	_check(_flora.grows(ash, 146.0, -37.6) and not _flora.grows(ash, 152.0, -29.0), "mountain ash grows in Victoria and Tasmania, not northern New South Wales")


# Jim's long flat ledges stand a twentieth as often as the stands' numbers say, and nothing else changes.
func _scarce_kinds_are_scarce() -> void:
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_map.beside(Flora.COUNTRY)))
	var scarce: Dictionary = written["scarce"]
	var found := 0
	var wrong := ""
	for stand in _flora.stand_names.size():
		if not written["stands"].has(_flora.stand_names[stand]):
			continue   # a farm's wild twin, made from it (Flora._make_wild_twins)
		for layer in Flora.LAYERS.size():
			var row: Array = written["stands"][_flora.stand_names[stand]].get(Flora.LAYERS[layer], [0.0, {}])
			var all := 0.0
			for kind_name: String in row[1]:
				all += row[1][kind_name]
			var at := stand * Flora.LAYERS.size() + layer
			var before := 0.0
			for n in _flora.kinds[at].size():
				var kind_name := _flora.art.kinds[_flora.kinds[at][n]]
				var stands := _flora.per_m2[at] * (_flora.upto[at][n] - before) * Flora.HA
				before = _flora.upto[at][n]
				var share := float(scarce[kind_name]) if scarce.has(kind_name) and kind_name != "about" else 1.0
				found += 1 if share < 1.0 else 0
				var should: float = row[0] * row[1][kind_name] / all * share
				if absf(stands - should) > 0.02 * should + 1e-6 and _flora.kinds[at].size() > 1:
					wrong = "%s in %s: %.4f to the hectare, should be %.4f" % [kind_name, _flora.stand_names[stand], stands, should]
	_check(found >= 5 and wrong == "", "the long flat ledges stand a twentieth as often in the %d places they are named, and every other kind keeps its number%s" % [found, "" if wrong == "" else " (" + wrong + ")"])


# Every stand says what fine things lie on its ground, and the shader that paints them numbers the kinds
# of floor as Flora does.
func _every_country_has_its_floor() -> void:
	var bare := PackedStringArray()
	var kinds := {}
	for stand in _flora.stand_names.size():
		kinds[_flora.floor_kind[stand]] = true
		if _flora.floor_kind[stand] <= 0 or _flora.floor_much[stand] <= 0.0 or _flora.floor_colour[stand].get_luminance() <= 0.0:
			bare.append(_flora.stand_names[stand])
	var not_here := 5   # snow, moss, the two lavas and conifer needles are other continents' floors
	_check(bare.is_empty() and kinds.size() == Flora.FLOORS.size() - 1 - not_here, "all %d stands have a floor with a strength and a colour, and every kind of floor but snow, moss, the two lavas and needles is used somewhere%s" % [
			_flora.stand_names.size(), "" if bare.is_empty() else " (none: %s)" % ", ".join(bare)])
	var shader := FileAccess.get_file_as_string("res://shaders/backdrop.gdshader")
	var out_of_step := PackedStringArray()
	for kind in range(1, Flora.FLOORS.size()):
		if not shader.contains("const int %s = %d;" % [Flora.FLOORS[kind].to_upper(), kind]):
			out_of_step.append(Flora.FLOORS[kind])
	_check(out_of_step.is_empty(), "the shader that paints the floors numbers them as the stands do%s" % ("" if out_of_step.is_empty() else " (not %s)" % ", ".join(out_of_step)))
	for want: Array in [["the Simpson's dunes", 135.761, -25.896, "sand"], ["Lake Eyre", 137.374, -29.323, "salt"], ["the Mitchell grass downs", 144.214, -23.060, "clay"],
			["the karri forest", 116.079, -34.758, "litter"], ["a wheatbelt paddock by Northam", 116.657, -31.628, "crop"], ["a wheatbelt paddock far from a town, its own wild woodland again", 118.324, -31.907, "litter"],
			["the Daintree", 145.40, -16.17, "jungle"], ["Arnhem Land's stone country", 132.674, -13.511, "rock"],
			["a mangrove shore", 147.260, -19.442, "mud"]]:
		var stand := _flora.stand_names.find(_stand_at(want[1], want[2]))
		var has: String = Flora.FLOORS[_flora.floor_kind[stand]] if stand >= 0 else "nothing"
		_check(has == want[3], "%s has a floor of %s (%s)" % [want[0], want[3], has])


# Jim, 2026-12-10: crops only near towns. A farm stand away from the towns is its wild twin: no crop in
# its ground, and the country's own wild ground in their place.
func _crops_only_near_towns() -> void:
	_check(_flora.crops_here(116.67, -31.65) and not _flora.crops_here(118.324, -31.907), "crops grow by Northam and not out in the wheatbelt far from a town")
	var farm := _flora.stand_of("wheat_west")
	var wild := _flora.stand_of("wheat_west~wild")
	var crops := PackedStringArray()
	for kind in _flora.kinds[wild * 4 + 2]:
		if _flora.art.kinds[kind] in Flora.CROPS:
			crops.append(_flora.art.kinds[kind])
	_check(farm >= 0 and wild >= 0 and crops.is_empty() and not _flora.kinds[wild * 4 + 2].is_empty() and _flora.kinds[wild * 4] == _flora.kinds[farm * 4],
			"the wheatbelt's wild twin keeps its trees and has wild ground and no crops%s" % ("" if crops.is_empty() else " (has %s)" % ", ".join(crops)))
	var into := PackedFloat32Array()
	into.resize(Flora.LOOK_ROOM)
	var farmed := 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for n in 3000:
		var stand := _flora.look(dice.randf_range(117.5, 119.0), dice.randf_range(-32.5, -31.0), into)
		if stand >= 0 and not _flora.kinds[stand * 4 + 2].is_empty():
			for kind in _flora.kinds[stand * 4 + 2]:
				if _flora.art.kinds[kind] in Flora.CROPS:
					farmed += 1
					break
	_check(farmed > 0 and farmed < 1500, "in the wheatbelt only some of the ground is cropped, round its towns (%d of 3000)" % farmed)
	# town trees (Flora.TOWN_TREES): the plumeria is planted in Australia's tropical towns but wild only in the Americas,
	# so here it grows within a town's reach (Cairns) and not out on Cape York, a hundred km from any town
	var plumeria := _flora.art.kind_of("plumeria")
	_check(plumeria >= 0 and _flora.town_only[plumeria] == 1 and _flora.grows(plumeria, 145.7633, -16.8878) and not _flora.grows(plumeria, 142.5, -14.5),
			"plumeria, a town tree here, grows by Cairns and not out on Cape York")


func _a_cell_of_land() -> void:
	var ground := _ground([[132.6, -23.95], [134.6, -23.95]])
	var land := ground.beside()
	var field := _field(land)
	var art := _flora.art
	var x := ground.x_at(100.0)
	var band := 14
	var index := floori(x / field.widths[band])
	var rows := field.cell(band, index)
	var count := rows.size() / ScatterField.ROW
	_check(count > 20, "a cell of mulga country %.0f m out has things standing in it (%d)" % [field.outs[band], count])
	_check(rows == field.cell(band, index), "and the same things every time it is asked")
	_check(rows != field.cell(band, index + 1), "the next cell along has its own")
	var inside := true
	var ordered := true
	var real := true
	var seen := true
	var here := true
	var step := (field.outs[band] - field.outs[band - 1]) / ScatterField.DEPTHS
	var last := INF
	var kinds := {}
	for plant in count:
		var at := plant * ScatterField.ROW
		var along := rows[at + 3]
		var out := rows[at + 7]
		inside = inside and along >= 0.0 and along <= field.widths[band] and out >= field.outs[band - 1] - 0.001 and out <= field.outs[band] + 0.001
		ordered = ordered and out <= last + step
		last = minf(last, out)
		var picture := int(rows[at + 4])
		var kind := -1
		for k in art.kinds.size():
			if picture >= art.first[k] and picture < art.first[k] + art.count[k]:
				kind = k
		real = real and kind >= 0 and rows[at] > 0.5 and rows[at] < 1.35
		if kind >= 0:
			kinds[art.kinds[kind]] = true
			seen = seen and art.tall[kind] * rows[at] * 1080.0 * 1.207 / (12.07 + out) >= 2.4
			var place := land.place(index * field.widths[band] + along, out)
			here = here and _flora.grows(kind, place[0], place[1])
	_check(inside, "every one stands inside its cell")
	_check(ordered, "they come far ones first, so near ones are drawn over them")
	_check(real, "each is a picture of a real kind, at about its painted size")
	_check(seen, "none is too small to see from the road")
	_check(here, "and none is a kind that does not grow there")
	_check(kinds.has("mulga") and not kinds.has("boab") and not kinds.has("mountain_ash") and not kinds.has("mangrove"),
			"it is mulga country: %s" % ", ".join(PackedStringArray(kinds.keys())).replace("_", " "))
	# trees stand back from the track, grass comes close
	var nearest_tree := INF
	var nearest_any := INF
	for near_band in range(1, 6):
		for cell in range(index * int(field.widths[band] / field.widths[near_band]), index * int(field.widths[band] / field.widths[near_band]) + 40):
			var near := field.cell(near_band, cell)
			for plant in near.size() / ScatterField.ROW:
				var picture := int(near[plant * ScatterField.ROW + 4])
				var out := near[plant * ScatterField.ROW + 7]
				nearest_any = minf(nearest_any, out)
				for name: String in ["mulga", "gidgee", "bloodwood", "ghost_gum", "dead_tree", "desert_oak", "river_red_gum", "coolabah"]:
					var kind := art.kind_of(name)
					if picture >= art.first[kind] and picture < art.first[kind] + art.count[kind]:
						nearest_tree = minf(nearest_tree, out)
	_check(nearest_any >= 1.6 and nearest_any < 2.6, "the track itself is clear, and grass comes to within %.1f m of its middle" % nearest_any)
	_check(nearest_tree >= 5.0, "no tree stands nearer than 5 m (%.1f m)" % nearest_tree)


# Two of the same picture side by side are seen at once: logs, stumps, rocks and trees keep away from their own picture.
func _look_alikes_keep_apart() -> void:
	var art := _flora.art
	for country: Array in [["Tasmania's wet forest", [[145.6, -42.2], [146.4, -42.9]], 40.0, "log_wet"], ["Kakadu", [[132.6, -12.6], [133.2, -12.9]], 20.0, "termite_cathedral"], ["the Pilbara", [[118.5, -22.3], [119.5, -22.3]], 40.0, "termite_spinifex"]]:
		var ground := _ground(country[1])
		var field := _field(ground.beside())
		var x := ground.x_at(country[2])
		var kind := art.kind_of(country[3])
		var twins := 0
		var nearest := INF
		var there: Array[Vector3] = []
		for band in range(1, 13):   # out to 28 m, where there are pictures enough to go round; the bands near the route are a metre or two deep: two stumps a stride apart are in different ones
			var wide := field.widths[band]
			var first := floori(x / wide)
			for index in range(first, first + int(640.0 / wide)):
				var rows := field.cell(band, index)
				for plant in rows.size() / ScatterField.ROW:
					var picture := int(rows[plant * ScatterField.ROW + 4]) - art.first[kind]
					if picture >= 0 and picture < art.count[kind]:
						there.append(Vector3(index * wide - x + rows[plant * ScatterField.ROW + 3], rows[plant * ScatterField.ROW + 7], picture))
		var stood := there.size()
		for a in stood:
			for b in a:
				if there[a].z == there[b].z:
					var apart := Vector2(there[a].x - there[b].x, there[a].y - there[b].y).length()
					nearest = minf(nearest, apart / (12.07 + minf(there[a].y, there[b].y)))
					if apart < 0.6 * (12.07 + minf(there[a].y, there[b].y)):
						twins += 1
		_check(stood > 5 and twins == 0, "in %s no %s stands near another of the same picture (%d of them along 640 m, out to 28 m; the nearest pair is %.1f m apart for each metre from the eye)" % [country[0], country[3].replace("_", " "), stood, nearest])


func _far_land_and_sea() -> void:
	var ground := _ground([[115.78, -32.25], [115.76, -31.65]])   # north along the coast at Perth: the sea is to the left
	var land := ground.beside()
	var field := _field(land)
	var x := ground.x_at(30.0)
	var at_sea := 0
	for band in range(28, 37):
		at_sea += field.cell(band, floori(x / field.widths[band])).size()
	_check(at_sea == 0, "nothing stands on the sea")
	var island := field.cell(39, floori(x / field.widths[39])).size() + field.cell(40, floori(x / field.widths[40])).size()
	_check(island > 0, "but Rottnest Island, 25 km off, has its own scrub (%d things)" % (island / ScatterField.ROW))
	var most := 0
	var total := 0
	for band in range(1, field.outs.size()):
		if not field.band_shows(band):
			continue
		var reach := 12.4 * (16.9 + field.outs[band]) / 16.9 * 1.3 + 30.0
		for index in range(floori((x - reach) / field.widths[band]), floori((x + reach) / field.widths[band]) + 1):
			var count := field.cell(band, index).size() / ScatterField.ROW
			most = maxi(most, count)
			total += count
	_check(total > 3000 and total < 400000 and most < 40000, "what a screen takes in there is %d things; the fullest cell has %d" % [total, most])
	# the same on a mountain side thick with forest: a great many, but never without end
	ground = _ground([[148.0, -35.9], [148.0, -36.7]])
	field = _field(ground.beside())
	x = ground.x_at(55.0)
	total = 0
	for band in range(1, field.outs.size()):
		var reach := 12.4 * (16.9 + field.outs[band]) / 16.9 * 1.3 + 30.0
		for index in range(floori((x - reach) / field.widths[band]), floori((x + reach) / field.widths[band]) + 1):
			total += field.cell(band, index).size() / ScatterField.ROW
	_check(total > 20000 and total < 400000, "in the Snowy Mountains' forest a screen takes in %d" % total)


# A band of land is worked out a cell at a time, and how thickly things may stand depends on how much of the
# ground the eye sees, which changes across a mountain side. Where two cells meet they must agree, or the
# land would show stripes: the eighths of land on either side of a join differ no more than two eighths
# side by side in the middle of a cell do.
func _cells_meet_without_a_seam() -> void:
	var ground := _ground([[148.0, -35.9], [148.0, -36.7]])
	var field := _field(ground.beside())
	var x := ground.x_at(55.0)
	var at_joins := Vector2i.ZERO    # things counted, and how far the two sides are apart
	var in_cells := Vector2i.ZERO
	for band in range(16, field.outs.size()):
		if not field.band_shows(band):
			continue
		var wide: float = field.widths[band]
		var first := floori((x - 12.4 * (16.9 + field.outs[band]) / 16.9) / wide)
		var before := -1
		for index in range(first, first + 5):
			var rows := field.cell(band, index)
			var eighths := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
			for plant in rows.size() / ScatterField.ROW:
				eighths[clampi(int(rows[plant * ScatterField.ROW + 3] / wide * 8.0), 0, 7)] += 1
			if before >= 0 and before + eighths[0] >= 40:
				at_joins += Vector2i(before + eighths[0], absi(before - eighths[0]))
			if eighths[3] + eighths[4] >= 40:
				in_cells += Vector2i(eighths[3] + eighths[4], absi(eighths[3] - eighths[4]))
			before = eighths[7]
	var join := float(at_joins.y) / maxi(at_joins.x, 1)
	var inside := float(in_cells.y) / maxi(in_cells.x, 1)
	_check(at_joins.x > 20000 and join < inside * 1.25 + 0.02,
			"where two cells of a mountain side meet they hold alike: the two sides of a join differ by %.0f%%, neighbours inside a cell by %.0f%%" % [join * 100.0, inside * 100.0])


# North America: its own plant lists if it has them yet, and the things its country needs that Australia's
# does not (ice ground, moss, snow and moss floors, a region cut at a longitude), tried on its real maps
# with a trial list made from Australia's.
func _another_continent() -> void:
	var map := MapData.load_pack("north_america")
	var has_lists := FileAccess.file_exists(map.beside(Flora.COUNTRY)) and FileAccess.file_exists(map.beside(FloraArt.LIST))
	var into := PackedFloat32Array()
	into.resize(Flora.LOOK_ROOM)
	if has_lists:
		var its_own := Flora.shared(map)
		_check(its_own != null, "North America's plant lists, pictures and country maps load and agree with each other")
		if its_own != null:
			var seen := {}
			var hasher := RandomNumberGenerator.new()
			hasher.seed = 11
			var on_land := 0
			var bare := 0
			for n in 40000:
				var stand := its_own.look(hasher.randf_range(map.west, map.east), hasher.randf_range(map.south, map.north), into)
				if stand >= 0:
					seen[stand] = true
					on_land += 1
					bare += int(into[0] + into[1] + into[2] + into[3] <= 0.0)
			_check(seen.size() > its_own.stand_names.size() * 0.7 and bare < on_land / 50, "%d of its %d stands are met at 40,000 places taken at random, and all but %d of the %d on land have something standing" % [
					seen.size(), its_own.stand_names.size(), bare, on_land])
			var ice := its_own.look(-151.007, 63.069, into)
			_check(ice >= 0 and its_own.floor_kind[ice] == Flora.FLOORS.find("snow") and into[0] == 0.0, "Denali's ice has a floor of snow and no trees (%s)" % (its_own.stand_names[ice] if ice >= 0 else "nothing"))
	else:
		_check(Flora.shared(map) == null, "North America has no plant lists yet, so nothing is stood on its land (and no error is raised)")
	# the trial list
	var trial: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_map.beside(Flora.COUNTRY)))
	var any_stand: String = trial["stands"].keys()[0]
	trial["telling"]["ice"] = 0.5
	trial["layers"]["ground"]["follows"]["moss"] = 1.0
	trial["stands"]["trial_ice"] = { "about": "Ice.", "thing": [10, { "granite_boulder": 1 }], "floor": ["snow", 0.8, "c9d6e6"] }
	trial["stands"]["trial_tundra"] = { "about": "Tundra.", "ground": [8000, { "green_tussock": 1 }], "floor": ["moss", 0.7, "7a8450"] }
	trial["stands"]["trial_west"] = { "about": "West.", "ground": [8000, { "dry_grass": 1 }], "floor": ["grit", 0.5, "8a7a60"] }
	trial["stands"]["trial_east"] = { "about": "East.", "ground": [8000, { "pasture": 1 }], "floor": ["grass", 0.5, "8a9a50"] }
	var country := FloraMap.load_file(map.info_path())
	for region in country.regions:
		trial["ecoregions"][region] = { "plain": any_stand, "ice": "trial_ice" }
	trial["ecoregions"]["Canadian Low Arctic tundra"] = { "plain": "trial_tundra", "ice": "trial_ice" }
	trial["ecoregions"]["Great Basin shrub steppe"] = { "split": { "lon": -116.0, "west": "Great Basin, west", "east": "Great Basin, east" } }
	trial["ecoregions"]["Great Basin, west"] = { "plain": "trial_west" }
	trial["ecoregions"]["Great Basin, east"] = { "plain": "trial_east" }
	var path := "user://flora_check_country.json"
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(trial))
	var flora := Flora.from_files(map, path, _map.beside(FloraArt.LIST))
	_check(flora != null, "a plant list with ice ground, a moss-following layer, snow and moss floors and a region cut at a longitude is read")
	if flora != null:
		var stand := flora.look(-151.007, 63.069, into)
		_check(stand == flora.stand_of("trial_ice") and flora.floor_kind[stand] == Flora.FLOORS.find("snow"), "Denali, where the surface is ice, is ice ground with a floor of snow")
		stand = flora.look(-121.7, 46.85, into)
		_check(stand == flora.stand_of("trial_ice"), "so is the top of Mount Rainier")
		stand = flora.look(-95.0, 63.0, into)
		var shares := PackedFloat32Array()
		shares.resize(FloraMap.READINGS)
		country.read(-95.0, 63.0, shares)
		var at := flora.stand_of("trial_tundra") * 4 + 2
		_check(stand == flora.stand_of("trial_tundra") and flora.floor_kind[stand] == Flora.FLOORS.find("moss") and shares[FloraMap.MOSS] > 0.3 and shares[FloraMap.GRASS] < 0.3
				and into[2] > flora.per_m2[at] * 0.6, "on the Barren Lands the ground is %d%% moss and lichen, and the ground layer that follows moss stands thick there (%d%% of whole)" % [
				roundi(shares[FloraMap.MOSS] * 100.0), roundi(into[2] / flora.per_m2[at] * 100.0)])
		country.read(-112.07, 33.45, shares)
		_check(shares[FloraMap.BUILT] > 0.8 and shares[FloraMap.SNOW] == 0.0 and shares[FloraMap.MOSS] == 0.0, "the map knows Phoenix is built over (%d%%), with no snow or moss" % roundi(shares[FloraMap.BUILT] * 100.0))
		var west := flora.look(-118.0, 40.5, into)
		var east := flora.look(-114.0, 40.0, into)
		_check(west == flora.stand_of("trial_west") and east == flora.stand_of("trial_east"), "the Great Basin cut at 116 W has its western stand in Nevada's west and its eastern in the east")
	Flora.shared(_map)   # the pictures are Australia's again for anything that follows


# Hawaii: a pack that keeps no plant pictures of its own but uses North America's, and its plant list, where
# a beach or a lava shore keeps its own ground by the sea. Hawaii's own map may not be built yet, so its
# lists are tried on the islands as North America's map has them (coarser, so with a wider coast strip).
func _a_pack_with_anothers_pictures() -> void:
	var map := MapData.load_pack("north_america")
	var hawaii := MapData.path_of("hawaii").get_base_dir()
	var borrowed: Dictionary = JsonFile.read(hawaii.path_join(FloraArt.LIST))
	_check(borrowed.get(FloraArt.USES, "") == "north_america" and not borrowed.has("plants") and not FileAccess.file_exists(hawaii.path_join("flora_T.pictures")),
			"Hawaii's picture list holds no pictures: it says it uses North America's")
	var own := FloraArt.shared(map.beside(FloraArt.LIST))
	var own_kinds := own.kinds.duplicate() if own != null else PackedStringArray()
	var own_total := own.total if own != null else -1
	var art := FloraArt.shared(hawaii.path_join(FloraArt.LIST))
	_check(art != null and own_total > 0 and art.kinds == own_kinds and art.total == own_total and art.sheets.size() == FloraArt.SHEETS.size(),
			"and the game reads North America's %d pictures of %d kinds for it, sheets and all" % [own_total, own_kinds.size()])
	var trial: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(hawaii.path_join(Flora.COUNTRY)))
	var listed: int = trial["ecoregions"].size()
	var country := FloraMap.load_file(map.info_path())
	var in_map := 0
	for region in country.regions:
		in_map += int(trial["ecoregions"].has(region))
		if not trial["ecoregions"].has(region):
			trial["ecoregions"][region] = { "plain": "hawaii_low_scrub" }   # the rest of the continent: anything
	_check(listed == 4 and in_map == 4, "Hawaii's plant list names the four Hawaiian ecoregions as the maps spell them")
	trial["telling"]["coast_km"] = 3.0
	var path := "user://flora_check_hawaii.json"
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(trial))
	var flora := Flora.from_files(map, path, hawaii.path_join(FloraArt.LIST))
	_check(flora != null, "Hawaii's plant list is read with those pictures: every kind it names has one")
	if flora != null:
		var into := PackedFloat32Array()
		into.resize(Flora.LOOK_ROOM)
		var top := flora.look(-155.468, 19.821, into)
		var forest := flora.look(-155.25, 19.62, into)
		var trees := into[0]
		_check(top == flora.stand_of("hawaii_alpine_desert") and forest == flora.stand_of("hawaii_wet_forest") and trees > 0.02,
				"Mauna Kea's summit is alpine stone desert and the slopes above Hilo rain forest (%d trees to the hectare)" % roundi(trees * Flora.HA))
		var shore := flora.look(-155.10, 19.30, into)
		_check(map.surface_names[map.surface_at(-155.10, 19.30)] == "rock" and (shore == flora.stand_of("hawaii_dry_lava") or shore == flora.stand_of("hawaii_dry_rubble")) and into[0] * Flora.HA < 1.0,
				"Kilauea's lava shore is rock by the sea, and stays lava ground with under one tree to the hectare (%s)" % (flora.stand_names[shore] if shore >= 0 else "nothing"))
		var beach := flora.stand_of("hawaii_beach")
		_check(beach >= 0 and flora.per_m2[beach * 4] == 0.0 and flora.per_m2[beach * 4 + 1] * Flora.HA <= 30.0 and flora.per_m2[beach * 4 + 2] * Flora.HA <= 500.0
				and flora.floor_kind[beach] == Flora.FLOORS.find("sand"), "a Hawaiian beach has no trees at all, and few low plants on its sand")
		for region: String in ["Hawai'i tropical moist forests", "Hawai'i tropical dry forests", "Hawai'i tropical low shrublands"]:
			if trial["ecoregions"][region].get("sand", "") != "hawaii_beach":
				_check(false, "%s has a beach for its sand" % region)
		# the same list without the rule: the shore strip takes the lava
		trial["telling"].erase("coast_not_on")
		FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(trial))
		var without := Flora.from_files(map, path, hawaii.path_join(FloraArt.LIST))
		_check(without != null and without.look(-155.10, 19.30, into) == without.stand_of("hawaii_leeward_coast"),
				"without coast_not_on in the list the same shore would be the coast strip, palms and all")
	Flora.shared(_map)   # the pictures are Australia's again for anything that follows


func _stand_at(lon: float, lat: float) -> String:
	var into := PackedFloat32Array()
	into.resize(Flora.LOOK_ROOM)
	var stand := _flora.look(lon, lat, into)
	return _flora.stand_names[stand] if stand >= 0 else ""


# In a flood (RouteRules.water) the trees and the clutter stay where they grew, on the ground under the water:
# each has how deep the water stands over its foot, and the picture is let down that far and cut off at the
# water's face. Only what is wholly under is gone.
func _a_flood_stands_over_what_grows() -> void:
	var points := [[142.3, -25.4], [143.0, -25.4]]   # across Cooper Creek's channels below Windorah
	_rules.water = 1.0
	var flooded := _ground(points)
	var land := flooded.beside()
	var field := _field(land)
	var band := 12
	var out := 0.5 * (field.outs[band] + field.outs[band - 1])
	var index := -1
	var x := 0.0
	while x < flooded.end_x and index < 0:   # a cell with a metre or so of water over all of it
		var whole := true
		for along: float in [0.0, 0.5, 1.0]:
			var at := land.place(x + along * field.widths[band], out)
			var over := land.water_over(at[0], at[1])
			whole = whole and over > 0.5 and over < 1.5 and land.wet(at[0], at[1], true) == 0.0
		if whole:
			index = floori(x / field.widths[band])
			if field.cell(band, index).is_empty():
				index = -1
		x += field.widths[band]
	_check(index >= 0, "in the worst flood a route across Cooper Creek has land under a metre of water beside it")
	if index < 0:
		_rules.water = 0.0
		_rules.wet(_map)
		return
	var rows := field.cell(band, index)
	var standing := 0
	var deepest := 0.0
	var tallest_under := 0.0
	for plant in rows.size() / ScatterField.ROW:
		var sunk := rows[plant * ScatterField.ROW + 5]
		if sunk >= 1.0:
			standing += 1
			deepest = maxf(deepest, sunk - 1.0)
			var tall: float = _flora.art.tall[_kind_of(int(rows[plant * ScatterField.ROW + 4]))] * rows[plant * ScatterField.ROW]
			tallest_under = maxf(tallest_under, (sunk - 1.0) / tall)
	_rules.water = 0.0
	var dry_field := _field(_ground(points).beside())
	var before := dry_field.cell(band, index)
	var none_sunk := true
	for plant in before.size() / ScatterField.ROW:
		none_sunk = none_sunk and before[plant * ScatterField.ROW + 5] < 1.0
	_check(standing > 0 and standing == rows.size() / ScatterField.ROW and deepest > 0.5 and deepest < 1.5,
			"what grows there still stands, each thing with the water over its foot (%d things, %.2f m at the deepest)" % [standing, deepest])
	_check(tallest_under < ScatterField.DROWNED and rows.size() <= before.size() and rows.size() > 0,
			"only what is wholly under water is gone: %d things of the %d that stand there as the map has it" % [rows.size() / ScatterField.ROW, before.size() / ScatterField.ROW])
	_check(none_sunk and not before.is_empty(), "and with no flood nothing stands in water")


# The kind a picture is of.
func _kind_of(picture: int) -> int:
	var art := _flora.art
	for kind in art.first.size():
		if picture >= art.first[kind] and picture < art.first[kind] + art.count[kind]:
			return kind
	return -1


func _ground(points: Array) -> RouteGround:
	var route := Route.new()
	for point: Array in points:
		route.add(point[0], point[1])
	return RouteGround.new(RouteSurvey.new(route, _map), _map, _rules)


# The field as the backdrop makes it on a 1920 x 1080 screen.
func _field(land: LandBeside) -> ScatterField:
	var look: Dictionary = JsonFile.read(Backdrop.LOOK)
	var outs := PackedFloat64Array([0.0])
	var nearest: float = look["nearest_m"]
	var farthest := land.out_at(look["farthest_km"])
	for n in int(look["distances"]):
		outs.append(nearest * pow(farthest / nearest, float(n) / (int(look["distances"]) - 1)))
	return ScatterField.new(land, _flora, outs, 1080.0 * 1.207, 12.07)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
