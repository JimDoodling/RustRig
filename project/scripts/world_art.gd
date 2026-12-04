class_name WorldArt
## Painted world art (Krea Turbo sheets, cut and outlined): raider outpost structures, trading post structures, trader
## caravan bodies and wildlife, in res://art/world/<group>/<name>.png (world.json lists them). Each piece has a real
## height in metres here, so callers place it by its foot and a height and the width follows the painting.

const DIR := "res://art/world/"
## height in metres of each piece as it stands in the world
const HEIGHT := {
	"outpost": {"watchtower": 6.4, "radar": 5.8, "shack": 3.0, "gate": 3.2, "gun_nest": 1.7, "drone_pad": 2.2, "wall": 2.6,
		"antenna": 7.5, "fuel_tanks": 2.8, "generator": 1.9, "banner": 3.8, "barricade": 1.4},
	"trade": {"shop": 4.2, "stall": 2.9, "water_tower": 7.0, "fuel_pump": 3.6, "containers": 5.0, "parts_rack": 2.6,
		"crane": 5.0, "lamp": 4.2, "sign": 3.4, "crates": 2.0, "ramp": 1.2, "windmill": 8.0},
	"caravan": {"box_truck": 2.9, "wagon": 2.6, "tanker": 2.4, "flatbed": 2.4, "bus_market": 3.0, "pickup": 1.9,
		"workshop_van": 2.6, "escort": 2.4},
	"city": {},
	# generated journey art: trees, grass and reeds, desert shrubs, roadside ruins, destroyed raiders, ground scrap
	"journey": {"tree_0": 9.0, "tree_1": 8.0, "tree_2": 8.5, "tree_3": 8.5, "rwreck_0": 1.5, "rwreck_1": 1.5,
		"rwreck_2": 1.5, "rwreck_3": 1.5, "rwreck_4": 1.5},   # the mobile cities' pieces (MobileCity sizes them itself)
	"trees": {"pine_0": 7.5, "pine_3": 9.5, "oak_0": 6.0},   # cut from the pinewood backdrop's middle layer
	# animals at life size beside a 1.44 m person (heights of the whole picture: back, horns, raised tail)
	"wild": {"boar": 0.95, "scorpion": 0.85, "wolf": 0.95, "vulture": 0.85, "ox": 1.75, "dog": 0.75, "beetle": 0.7,
		"snake": 0.45, "rat": 0.5, "lizard": 0.45},
}
static var _tex := {}

static func tex(group: String, name: String) -> Texture2D:
	var k := group + "/" + name
	if not _tex.has(k):
		var path := DIR + k + ".png"
		_tex[k] = load(path) if ResourceLoader.exists(path) else null
	return _tex[k]

## load every piece up front (at start): the first raider camp or caravan in view then doesn't hitch on its textures
static func warm() -> void:
	for g in HEIGHT:
		for n in HEIGHT[g]:
			tex(String(g), String(n))

static func height(group: String, name: String) -> float:
	return float(HEIGHT.get(group, {}).get(name, 2.0))

## width in metres the piece takes at its height (or at `h` if given)
static func width(group: String, name: String, h := -1.0) -> float:
	var t := tex(group, name)
	if t == null:
		return 0.0
	return (h if h > 0.0 else height(group, name)) * t.get_width() / float(t.get_height())

## draw a piece standing on `foot` (bottom centre, world metres, y up) on any canvas item in the metre-scaled world
static func draw(ci: CanvasItem, group: String, name: String, foot: Vector2, h := -1.0, flip := false, tint := Color.WHITE) -> void:
	var t := tex(group, name)
	if t == null:
		return
	var hh: float = h if h > 0.0 else height(group, name)
	var w: float = hh * t.get_width() / float(t.get_height())
	if flip:
		# mirrored by a negative width, not a draw transform: that would replace the caller's own (a load's rotated
		# frame) and put the piece at the world origin
		ci.draw_texture_rect(t, Rect2(Vector2(foot.x - w * 0.5, foot.y), Vector2(-w, -hh)), false, tint)   # a negative size mirrors the picture in place: same corner as unflipped
	else:
		ci.draw_texture_rect(t, Rect2(Vector2(foot.x - w * 0.5, foot.y), Vector2(w, -hh)), false, tint)
