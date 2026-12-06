class_name Backdrop
extends Node2D
## The land beside the route, seen behind the drive: strips of the map's real land at a row of distances,
## drawn far to near as one eye would see them. The eye stands back from the drive far enough to take the
## screen in at the view angle, level with the middle of the screen, so the horizon runs across the middle.
## How it looks is set in data/backdrop.json.

const LOOK := "res://data/backdrop.json"
const FINEST := 16.0        # readings to a map pixel on the nearest strips; the land's shape is no finer
const ROW := 512            # readings a strip can hold: the width of the shared picture
const GRAIN_REPEAT := 4096.0  # as in the shader

var haze := Color("dbd1bd")
var _slices: Array[BackdropSlice] = []  # nearest first
var _eye_per_view := 1.2  # metres the eye stands back, for each metre of the drive the screen shows top to bottom
var _numbers := PackedFloat32Array()  # every strip's readings, a row each: what the shared picture is made from
var _picture: ImageTexture


## Lay out the strips for the land beside a route. Without this the backdrop draws nothing.
func setup(land: LandBeside) -> void:
	var look: Variant = JsonFile.read(LOOK)
	if look == null:
		return
	if int(look.get("format", 0)) != 1:
		push_error("%s: this build reads backdrop format 1" % LOOK)
		return
	var light := LandLight.new(look)
	haze = light.haze
	var half_angle := deg_to_rad(look["view_angle_deg"]) * 0.5
	_eye_per_view = 0.5 / tan(half_angle)
	var screen := get_viewport_rect().size
	var across := screen.x / screen.y / _eye_per_view  # metres across the screen for each metre away, far off
	var nearest: float = look["nearest_m"]
	var farthest := land.out_at(look["farthest_km"])
	var count: int = look["distances"]
	_numbers.resize(ROW * count * 4)
	_picture = ImageTexture.create_from_image(_image(count))
	for n in count:
		var out := nearest * pow(farthest / nearest, float(n) / (count - 1))
		var spacing := maxf(out * across / float(look["skyline_points"]), land.grain / FINEST)
		var screenful := (ChaseCamera.MAX_VIEW + ChaseCamera.PULL_BACK_MOST) + out / _eye_per_view  # metres, top to bottom
		_slices.append(BackdropSlice.new(land, light, out, spacing, screenful, ROW, _picture))
	for n in range(count - 1, -1, -1):  # far ones first, so near ones are drawn over them
		add_child(_slices[n])


## Call every frame with where the middle of the screen is on the drive (metres) and how many metres of the
## drive the screen shows from top to bottom.
func look_from(x: float, y: float, view_m: float) -> void:
	if _slices.is_empty():
		return
	var screen := get_viewport_rect().size
	var eye := view_m * _eye_per_view
	var half := 0.5 * view_m * screen.x / screen.y
	var filled := screen.y  # from here down the screen, nearer land has already covered everything
	var nearer := Vector4(eye, 1.0, 0.0, -1.0)  # nearer than the first strip is the drive itself
	var changed := false
	for n in _slices.size():
		var slice := _slices[n]
		var reach := half * (eye + slice.out) / eye
		if slice.hold(x - reach, x + reach):
			slice.write_row(_numbers, n * ROW * 4)
			changed = true
		var pixels := screen.y / view_m * eye / (eye + slice.out)  # per metre at this distance
		slice.scale = Vector2(pixels, pixels)
		slice.position = Vector2(screen.x * 0.5 + (slice.start_x() - x) * pixels, screen.y * 0.5 + y * pixels)
		var strip := Vector4(eye + slice.out, slice.spacing, x - slice.start_x(), n)
		slice.show_from(strip, nearer, Vector4(y, eye, fposmod(x, GRAIN_REPEAT), (filled - slice.position.y) / pixels))
		nearer = strip
		filled = minf(filled, slice.position.y - slice.lowest * pixels + 1.0)
	if changed:
		_picture.update(_image(_slices.size()))


func _image(rows: int) -> Image:
	return Image.create_from_data(ROW, rows, false, Image.FORMAT_RGBAF, _numbers.to_byte_array())
