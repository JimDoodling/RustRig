class_name PackedPictures
extends RefCounted
## Pictures kept the way the graphics card wants them (S3TC blocks, with their smaller copies) and squeezed
## on disk. The engine's own imported textures are not squeezed, and the plant sheets are mostly empty
## blocks: kept its way they made the game 1.1 GB, this way they take a sixth of the room and unpack in
## well under a second. A file holds one picture (a map) or many of one size (a sheet of plants).
## Made by tools/pack_pictures.gd from the art maker's and map maker's files.

const MARK := 0x50505252   # "RRPP"
const VERSION := 1
const CHUNK_BYTES := 32 * 1024 * 1024   # squeezed and unpacked a piece at a time, so memory stays small


## Write `images` (all one size and format, already compressed for the card) to `path`.
static func save(images: Array[Image], path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null or images.is_empty():
		push_error("Could not write %s" % path)
		return false
	var first := images[0]
	var each := first.get_data().size()
	var a_piece := maxi(1, CHUNK_BYTES / each)
	for number: int in [MARK, VERSION, first.get_width(), first.get_height(), images.size(), first.get_format(), int(first.has_mipmaps()), each, a_piece]:
		file.store_32(number)
	for from in range(0, images.size(), a_piece):
		var raw := PackedByteArray()
		for n in range(from, mini(from + a_piece, images.size())):
			if images[n].get_data().size() != each or images[n].get_format() != first.get_format():
				push_error("%s: picture %d is not like the first" % [path, n])
				return false
			raw.append_array(images[n].get_data())
		var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
		file.store_32(raw.size())
		file.store_32(packed.size())
		file.store_buffer(packed)
	return true


## The pictures in `path`, or an empty list (with the error said) if it cannot be read.
static func images(path: String) -> Array[Image]:
	var out: Array[Image] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open %s" % path)
		return out
	if file.get_32() != MARK or file.get_32() != VERSION:
		push_error("%s: not packed pictures this build can read" % path)
		return out
	var width := file.get_32()
	var height := file.get_32()
	var count := file.get_32()
	var format := file.get_32() as Image.Format
	var mipmaps := file.get_32() != 0
	var each := file.get_32()
	file.get_32()   # how many to a piece: the pieces say their own sizes
	while out.size() < count:
		var raw_size := file.get_32()
		var packed := file.get_buffer(file.get_32())
		var raw := packed.decompress(raw_size, FileAccess.COMPRESSION_ZSTD)
		if raw.size() != raw_size or raw_size % each != 0:
			push_error("%s: damaged" % path)
			out.clear()
			return out
		for n in raw_size / each:
			out.append(Image.create_from_data(width, height, mipmaps, format, raw.slice(n * each, (n + 1) * each)))
	return out


## A sheet of pictures as the layers of one texture; null if it cannot be read.
static func layers(path: String) -> Texture2DArray:
	var read := images(path)
	if read.is_empty():
		return null
	var texture := Texture2DArray.new()
	return texture if texture.create_from_images(read) == OK else null


## A file's one picture; null if it cannot be read.
static func one(path: String) -> ImageTexture:
	var read := images(path)
	return null if read.is_empty() else ImageTexture.create_from_image(read[0])
