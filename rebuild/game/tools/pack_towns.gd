extends SceneTree
## Build tool: packs a set of town pictures for the game (see PackedPictures and TownArt).
##   godot --headless --path rebuild/game -s tools/pack_towns.gd -- [--set=outback] [--sheets=../artmaker/sheets]
## Reads the art maker's cells (<sheets>/towns/<set>/<name>.png, painted by rebuild/artmaker/towns.py) in the
## order data/towns/<set>.json lists them, and writes data/towns/<set>.pictures. The results are kept in the
## repository.


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var set_name: String = args.get("set", "outback")
	var sheets: String = args.get("sheets", "../artmaker/sheets")
	if sheets.is_relative_path():
		sheets = ProjectSettings.globalize_path("res://").path_join(sheets).simplify_path()
	var list: Variant = JsonFile.read(TownArt.FOLDER.path_join(set_name + ".json"))
	if list == null:
		quit(1)
		return
	var images: Array[Image] = []
	for picture: Dictionary in list["pictures"]:
		var source := sheets.path_join("towns").path_join(set_name).path_join(String(picture["name"]) + ".png")
		var image := Image.load_from_file(source)
		if image == null:
			push_error("pack_towns: could not read %s (paint it with rebuild/artmaker/towns.py)" % source)
			quit(1)
			return
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		image.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGBA)
		images.append(image)
	var to := TownArt.FOLDER.path_join(set_name + ".pictures")
	if not PackedPictures.save(images, to):
		quit(1)
		return
	print("%s: %d pictures, %.1f MB" % [to, images.size(), FileAccess.get_file_as_bytes(to).size() / 1048576.0])
	# the light each gives off at night (lit windows, signs), in a sheet of its own; black where none
	var glows: Array[Image] = []
	for picture: Dictionary in list["pictures"]:
		var source := sheets.path_join("towns").path_join(set_name).path_join(String(picture["name"]) + "_glow.png")
		var image := Image.load_from_file(source) if FileAccess.file_exists(source) else null
		if image == null:
			image = Image.create(images[0].get_width(), images[0].get_height(), false, Image.FORMAT_RGB8)
		image.convert(Image.FORMAT_RGB8)
		image.generate_mipmaps()
		image.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGB)
		glows.append(image)
	var glow_to := TownArt.FOLDER.path_join(set_name + TownArt.GLOW)
	if not PackedPictures.save(glows, glow_to):
		quit(1)
		return
	print("%s: %.1f MB" % [glow_to, FileAccess.get_file_as_bytes(glow_to).size() / 1048576.0])
	quit(0)
