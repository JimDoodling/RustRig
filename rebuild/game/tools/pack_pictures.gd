extends SceneTree
## Build tool: packs a continent's pictures for the game (see PackedPictures).
##   godot --headless --path rebuild/game -s tools/pack_pictures.gd -- --pack=north_america [--sheets=../artmaker/sheets] [--only=map|plants]
## Plants: reads the art maker's sheets (<sheets>/<pack>/flora_T.png and so on) and the pack's sprites.json,
## writes data/maps/<pack>/flora_<letter>.pictures. Map: reads data/maps/<pack>/picture.jpg, writes picture.pictures.
## Run it after the art maker or the map maker has made new files; the results are kept in the repository.


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var pack: String = args.get("pack", "")
	var folder := "res://data/maps".path_join(pack)
	var failed := pack == "" or not DirAccess.dir_exists_absolute(folder)
	if failed:
		push_error("pack_pictures: --pack=<a folder of data/maps>")
	var only: String = args.get("only", "")
	if not failed and only != "plants":
		failed = not _pack_map(folder)
	if not failed and only != "map":
		var sheets: String = args.get("sheets", "../artmaker/sheets")
		if sheets.is_relative_path():
			sheets = ProjectSettings.globalize_path("res://").path_join(sheets).simplify_path()
		failed = not _pack_plants(folder, sheets.path_join(pack))
	quit(1 if failed else 0)


func _pack_map(folder: String) -> bool:
	var info: Variant = JsonFile.read(folder.path_join("map.json"))
	if info == null:
		return false
	var source := ProjectSettings.globalize_path(folder.path_join(info["picture"]))
	var image := Image.load_from_file(source)
	if image == null:
		push_error("pack_pictures: could not read %s" % source)
		return false
	image.generate_mipmaps()
	image.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGB)
	var to := folder.path_join(MapData.PICTURE)
	var images: Array[Image] = [image]
	print("%s: %d x %d, %s" % [to, image.get_width(), image.get_height(), _size(to, images)])
	return FileAccess.file_exists(to)


func _pack_plants(folder: String, sheets: String) -> bool:
	var list: Variant = JsonFile.read(folder.path_join(FloraArt.LIST))
	if list == null:
		return false
	var most := {}   # the last cell used on each sheet
	for name: String in list["plants"]:
		for picture: Dictionary in list["plants"][name]["pictures"]:
			most[picture["sheet"]] = maxi(most.get(picture["sheet"], 0), maxi(int(picture["layer"]), int(picture.get("bare", -1))))   # (bare twins lie after the sheet's own pictures)
	for letter: String in list["sheets"]:
		var cell: Array = list["sheets"][letter]["cell"]
		# a sheet too big for one picture is in parts of whole rows: flora_W.png, flora_W.1.png, ...
		var parts: Array[Image] = []
		var source := sheets.path_join("flora_%s.png" % letter)
		while FileAccess.file_exists(source):
			var part := Image.load_from_file(source)
			if part == null or part.is_empty():
				push_error("pack_pictures: could not read %s" % source)
				return false
			parts.append(part)
			source = sheets.path_join("flora_%s.%d.png" % [letter, parts.size()])
		if parts.is_empty():
			push_error("pack_pictures: could not read %s (paint it with rebuild/artmaker/make_flora_art.py)" % source)
			return false
		var across := parts[0].get_width() / int(cell[0])
		var part_rows := parts[0].get_height() / int(cell[1])
		var images: Array[Image] = []
		for layer in maxi(int(most.get(letter, -1)) + 1, 1):   # (a sheet no kind uses keeps one clear cell: the game loads every sheet)
			var row := layer / across
			if row / part_rows >= parts.size():
				push_error("pack_pictures: %s has no picture %d" % [letter, layer])
				return false
			var image := parts[row / part_rows].get_region(Rect2i(layer % across * int(cell[0]), row % part_rows * int(cell[1]), cell[0], cell[1]))
			image.generate_mipmaps()
			image.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGBA)
			images.append(image)
		var to := folder.path_join(String(list["sheets"][letter]["file"]))
		print("%s: %d pictures of %d x %d, %s" % [to, images.size(), cell[0], cell[1], _size(to, images)])
	return true


func _size(to: String, images: Array[Image]) -> String:
	if not PackedPictures.save(images, to):
		return "NOT WRITTEN"
	var raw := 0
	for image in images:
		raw += image.get_data().size()
	return "%.1f MB on disk, %.1f MB unpacked" % [FileAccess.get_file_as_bytes(to).size() / 1048576.0, raw / 1048576.0]
