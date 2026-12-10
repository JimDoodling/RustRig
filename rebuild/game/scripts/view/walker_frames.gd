class_name WalkerFrames
extends Sprite2D
## The person on foot as whole painted pictures, rendered from the 3D model in its own animations (idle, walk,
## run, jump): art/driver_body/walker_<clip>.png and data/walker_frames.json (rebuild/artmaker/driver_body,
## frames.py and paint_frames.py). Placed with the ground under the hips at this node's origin.

const DATA := "res://data/walker_frames.json"
const ART := "res://art/driver_body/walker_%s.png"
const JUMP_LEAVES := 8.0    # frames of the model's jump: leaving the ground, at the top, reaching for the ground,
const JUMP_TOP := 12.0      # and standing again after landing
const JUMP_REACHES := 16.0
const JUMP_LANDS := 17.0
const JUMP_STANDS := 23.0

static var _data := {}
static var _sheets := {}


func _init() -> void:
	centered = false
	_load()


## Show frame `n` of a clip (looping), facing +x (1) or -x (-1), at `grown` times a 1.75 m body.
func show_frame(clip: String, n: int, facing: float, grown := 1.0) -> void:
	var frames: Array = _data["clips"][clip]["frames"]
	var f: Dictionary = frames[posmod(n, frames.size())]
	var r: Array = f["region"]
	var g: Array = f["ground"]
	var atlas := texture as AtlasTexture
	if atlas == null:
		atlas = AtlasTexture.new()
		texture = atlas
	atlas.atlas = _sheets[clip]
	atlas.region = Rect2(r[0], r[1], r[2], r[3])
	var size := ViewSpace.PIXELS_PER_METRE / float(_data["px_per_m"]) * grown
	scale = Vector2(size * facing, size)
	position = Vector2(-g[0] * size * facing, -g[1] * size)


## Whether the pictures have this clip.
static func has(clip: String) -> bool:
	_load()
	return _data["clips"].has(clip)


## How much larger than the posed points a clip was drawn (the model's own size against the jointed body's).
static func clip_scale(clip: String) -> float:
	_load()
	return float(_data["clips"][clip].get("scale", 1.0))


## How many frames a clip has.
static func count(clip: String) -> int:
	_load()
	return (_data["clips"][clip]["frames"] as Array).size()


## The clip's frame nearest to the model's own frame number (24 a second).
static func nearest(clip: String, model_frame: float) -> int:
	_load()
	var best := 0
	var frames: Array = _data["clips"][clip]["frames"]
	for i in frames.size():
		if absf(frames[i]["frame"] - model_frame) < absf(frames[best]["frame"] - model_frame):
			best = i
	return best


## Metres covered in one loop of a clip (its legs' two steps), if the pictures say; else `otherwise`.
static func stride(clip: String, otherwise: float) -> float:
	_load()
	return float(_data["clips"][clip].get("stride", otherwise))


## Seconds a clip's frame lasts.
static func frame_time(clip: String) -> float:
	_load()
	return 1.0 / float(_data["clips"][clip]["fps"])


static func _load() -> void:
	if not _data.is_empty():
		return
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for clip: String in _data["clips"]:
		_sheets[clip] = load(ART % clip)
