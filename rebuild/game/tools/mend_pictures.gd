extends SceneTree
## Puts mended pictures back into a pack's packed sheets without painting the pack again.
## godot --headless --path rebuild/game -s tools/mend_pictures.gd -- --list=<file>
## Each line of the list: pack sheet layer png (the png the size of one cell). Used 2026-12-12 to take
## the floating chunks off rock pictures (Jim's report), which the art maker now leaves off itself.

func _init() -> void:
	var list := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--list="):
			list = arg.substr(7)
	var jobs := {}
	for line in FileAccess.get_file_as_string(list).split("\n", false):
		var bits := line.split(" ")
		var key := "%s %s" % [bits[0], bits[1]]
		if not jobs.has(key):
			jobs[key] = []
		jobs[key].append([int(bits[2]), bits[3]])
	for key: String in jobs:
		var pack := key.get_slice(" ", 0)
		var sheet := key.get_slice(" ", 1)
		var sprites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s/sprites.json" % pack))
		var path := "res://data/maps/%s/%s" % [pack, sprites["sheets"][sheet]["file"]]
		var images := PackedPictures.images(path)
		for job in jobs[key]:
			var image := Image.load_from_file(job[1])
			image.convert(Image.FORMAT_RGBA8)
			image.generate_mipmaps()
			image.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGBA)
			images[job[0]] = image
		PackedPictures.save(images, ProjectSettings.globalize_path(path))
		print("%s: %d mended" % [path, jobs[key].size()])
	quit()
