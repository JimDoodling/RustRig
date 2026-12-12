class_name FinePicture
extends RefCounted
## The map's picture again, `times` as fine each way, for the map screen and the mini map to show where the
## map is looked at close (map.json "fine", made by rebuild/mapmaker/fine_picture.py). It is far too big to hold
## whole, so it is kept as sheets, each read only when it is first asked for: on a worker thread, so the map
## never waits for one (the coarse picture shows there until it comes). At most MOST sheets are held; the one
## asked for longest ago goes first. A sheet holds `border` pixels of the sheets about it on every side, so
## that a smooth reading of it meets the next sheet with no seam. Sheets that would be all sea are not there.

const MOST := 20          # sheets held at once (about 17 MB each on the graphics card, mipmaps and all)

var times := 2            # finer than the picture each way
var sheet := 2048         # pixels across a sheet, less its border
var border := 8
var width := 0            # pixels across the whole finer picture
var height := 0
var _folder := ""
var _held := {}           # Vector2i (row, column) -> ImageTexture
var _asked := {}          # Vector2i -> when it was last asked for (a count)
var _count := 0
var _reading := {}        # Vector2i -> the worker task reading it
var _read := {}           # Vector2i -> Image the worker has read (null: not there); guarded by _lock
var _lock := Mutex.new()


## The finer picture map.json tells of in `folder`; null if it tells of none.
static func open(folder: String, info: Dictionary) -> FinePicture:
	if not info.has("fine"):
		return null
	var fine: Dictionary = info["fine"]
	var out := FinePicture.new()
	out._folder = folder.path_join(fine["folder"])
	out.times = int(fine["times"])
	out.sheet = int(fine["sheet"])
	out.border = int(fine["border"])
	out.width = int(fine["width"])
	out.height = int(fine["height"])
	return out


## The sheets that hold the finer pixels of `rect` (a rectangle in the finer picture's pixels): [first, last] (row, column).
func sheets_under(rect: Rect2) -> Array[Vector2i]:
	var first := Vector2i(clampi(floori(rect.position.y / sheet), 0, rows() - 1), clampi(floori(rect.position.x / sheet), 0, columns() - 1))
	var last := Vector2i(clampi(floori(rect.end.y / sheet), 0, rows() - 1), clampi(floori(rect.end.x / sheet), 0, columns() - 1))
	return [first, last]


func rows() -> int:
	return ceili(float(height) / sheet)


func columns() -> int:
	return ceili(float(width) / sheet)


## The finer pixels a sheet is the picture of, its border left out.
func own(at: Vector2i) -> Rect2:
	var start := Vector2(at.y * sheet, at.x * sheet)
	return Rect2(start, Vector2(mini(sheet, width - at.y * sheet), mini(sheet, height - at.x * sheet)))


## Where the sheet's own pixels begin in its picture (past its border; none on the map's top and left edges).
func inset(at: Vector2i) -> Vector2:
	return Vector2(border if at.y > 0 else 0, border if at.x > 0 else 0)


## The picture of sheet (row, column), or null while it is being read (it is asked for) or where there is none (the sea).
func texture(at: Vector2i) -> Texture2D:
	_count += 1
	_asked[at] = _count
	if _held.has(at):
		return _held[at]
	if not _reading.has(at):
		_reading[at] = WorkerThreadPool.add_task(_read_sheet.bind(at), false, "map sheet")
	return null


## Whether any sheet is being read.
func busy() -> bool:
	return not _reading.is_empty()


## Take in the sheets the workers have read (from the main thread). True if any picture came that was not there.
func take_read() -> bool:
	_lock.lock()
	var read := _read
	_read = {}
	_lock.unlock()
	var came := false
	for at: Vector2i in read:
		WorkerThreadPool.wait_for_task_completion(_reading[at])
		_reading.erase(at)
		var image: Image = read[at]
		_held[at] = ImageTexture.create_from_image(image) if image != null else null
		came = came or image != null
	while _held.size() > MOST:
		var oldest := Vector2i(-1, -1)
		for at: Vector2i in _held:
			if oldest.x < 0 or _asked.get(at, 0) < _asked.get(oldest, 0):
				oldest = at
		_held.erase(oldest)
	return came


## Wait for every sheet being read, and let go of them all (before the map is let go of).
func finish() -> void:
	for at: Vector2i in _reading:
		WorkerThreadPool.wait_for_task_completion(_reading[at])
	_reading.clear()
	_read.clear()
	_held.clear()


func _read_sheet(at: Vector2i) -> void:
	var path := _folder.path_join("%d_%d.sheet" % [at.x, at.y])
	var image: Image = null
	if FileAccess.file_exists(path):
		image = Image.new()
		if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			image.generate_mipmaps()   # (looked at from a little further off than pixel for pixel, it would sparkle without them)
		else:
			image = null
	_lock.lock()
	_read[at] = image
	_lock.unlock()
