class_name MapSheets
extends RefCounted
## One layer of a map (its heights, say), kept as the mapmaker cuts it: in sheets, files named
## <row>_<column>.sheet, each a PNG or a JPEG `sheet` pixels square but in the last column and the last
## row, which hold what is left over. A sheet is read from its file the first time a pixel on it is asked
## for, and the sheets used longest ago are let go when more than `most` bytes would be held, so a map of
## any size costs the same memory. Many threads may ask at once: each remembers the sheet it read last
## (readings come in runs on one sheet) and only goes to the shared store, one at a time, for another.

const THREADS := 256   # threads that can each remember their last sheet; Godot numbers its threads from 1 as they start

var width := 0
var height := 0
var sheet := 1                      # pixels across a whole sheet
var columns := 0
var rows := 0
var bytes := 3                      # to a pixel
var widths := PackedInt32Array()    # how many pixels across each sheet really is, by row * columns + column
var loads := 0                      # sheets read from their files so far

var _folder := ""
var _jpeg := false
var _format := Image.FORMAT_RGB8
var _sheets: Array[PackedByteArray] = []   # empty where a sheet is not held (only read or changed under the lock)
var _asked := PackedInt64Array()           # when each sheet was last taken from the store: the count of takings then
var _takings := 0
var _held := 0                             # bytes held now
var _most := 0
var _lock := Mutex.new()
# What each thread read last, by the thread's number: no thread touches another's.
var _last := PackedInt32Array()            # the sheet (-1 none yet),
var _last_pixels: Array[PackedByteArray] = []   # and its pixels


## A layer in `folder`, `width` by `height` pixels in all. `kind` is "png" or "jpg"; `format` is how its
## pixels are wanted (Image.FORMAT_RGB8, FORMAT_RGBA8 or FORMAT_L8). At most `most_mb` megabytes of it are held at once
## (but always room for the four sheets that can meet at a corner).
static func open(folder: String, kind: String, sheet_px: int, width_px: int, height_px: int, format: Image.Format, most_mb: float) -> MapSheets:
	var layer := MapSheets.new()
	layer._folder = folder
	layer._jpeg = kind == "jpg"
	layer._format = format
	layer.bytes = 1 if format == Image.FORMAT_L8 else 4 if format == Image.FORMAT_RGBA8 else 3
	layer.sheet = maxi(sheet_px, 1)
	layer.width = width_px
	layer.height = height_px
	layer.columns = ceili(float(width_px) / layer.sheet)
	layer.rows = ceili(float(height_px) / layer.sheet)
	layer._sheets.resize(layer.columns * layer.rows)
	layer._asked.resize(layer.columns * layer.rows)
	layer._last.resize(THREADS)
	layer._last.fill(-1)
	layer._last_pixels.resize(THREADS)
	for index in layer.columns * layer.rows:
		layer.widths.append(mini(layer.sheet, width_px - index % layer.columns * layer.sheet))
	layer._most = maxi(int(most_mb * 1048576.0), 4 * layer.sheet * layer.sheet * layer.bytes)
	return layer


## True if the layer's files are there (its first and last sheets are looked for).
func is_ready() -> bool:
	return columns > 0 and rows > 0 and FileAccess.file_exists(_path(0)) and FileAccess.file_exists(_path(columns * rows - 1))


## The pixels of a sheet (row * columns + column), `widths[index]` to a row. Take them once and read
## from them: asking costs far more than reading.
func pixels(index: int) -> PackedByteArray:
	var me := OS.get_thread_caller_id()
	if me < THREADS and _last[me] == index:
		return _last_pixels[me]
	_lock.lock()
	var held := _sheets[index]
	if held.is_empty():
		held = _from_file(index)
		_make_room(held.size())
		_sheets[index] = held
		_held += held.size()
		loads += 1
	_takings += 1
	_asked[index] = _takings
	_lock.unlock()
	if me < THREADS:
		_last_pixels[me] = held
		_last[me] = index
	return held


## One number of one pixel anywhere on the layer (i across, j down, both kept on the map). For the few
## readings that fall across the edge of a sheet; the rest take `pixels` and read from it.
func byte_at(i: int, j: int, part: int) -> int:
	i = clampi(i, 0, width - 1)
	j = clampi(j, 0, height - 1)
	var index := j / sheet * columns + i / sheet
	return pixels(index)[(j % sheet * widths[index] + i % sheet) * bytes + part]


## Megabytes held now, and the most that ever are.
func held_mb() -> float:
	return _held / 1048576.0


func most_mb() -> float:
	return _most / 1048576.0


func _path(index: int) -> String:
	return "%s/%d_%d.sheet" % [_folder, index / columns, index % columns]


# The sheets are kept as plain image files (not imported as textures), so every pixel is as built.
func _from_file(index: int) -> PackedByteArray:
	var wide := widths[index]
	var high := mini(sheet, height - index / columns * sheet)
	var image := Image.new()
	var file := FileAccess.get_file_as_bytes(_path(index))
	var read := image.load_jpg_from_buffer(file) if _jpeg else image.load_png_from_buffer(file)
	if read != OK or image.get_width() != wide or image.get_height() != high:
		push_error("Could not read the map sheet %s (it should be %d x %d)" % [_path(index), wide, high])
		var blank := PackedByteArray()
		blank.resize(wide * high * bytes)
		return blank
	if image.get_format() != _format:
		image.convert(_format)
	return image.get_data()


# Let go of the sheets taken longest ago until `coming` more bytes fit. A thread still reading from a
# sheet let go keeps its own hold of the pixels until it moves to another. Called under the lock.
func _make_room(coming: int) -> void:
	while _held + coming > _most:
		var oldest := -1
		for index in _sheets.size():
			if not _sheets[index].is_empty() and (oldest < 0 or _asked[index] < _asked[oldest]):
				oldest = index
		if oldest < 0:
			return
		_held -= _sheets[oldest].size()
		_sheets[oldest] = PackedByteArray()
