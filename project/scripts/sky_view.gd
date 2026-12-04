class_name SkyView
extends Node2D
## Screen-space sky gradient, sun and the parallax backdrop: two painted layers (far and mid, from art/backdrop) chosen
## by the biome under the camera, cross-fading when it changes; the drawn mesa ridges stand in when the art is missing
## or visual detail is off.

var cam_x := 0.0
var cam_dy := 0.0               # the view's recent vertical drop in screen px (main sets it): vertical parallax
var cam_m := 0.0                # the camera's x in world metres (cam_x is in pixels)

func _hash(i: float, s: float) -> float:
	var v: float = sin(i * 127.1 + s * 311.7) * 43758.5453
	return v - floorf(v)

func _vn(x: float, s: float) -> float:
	var i: float = floorf(x)
	var f: float = x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_hash(i, s), _hash(i + 1.0, s), f)

func _fbm(x: float, s: float) -> float:
	var a := 0.0
	var amp := 1.0
	var n := 0.0
	var f := 1.0
	for k in 4:
		a += amp * _vn(x * f, s + k * 13)
		n += amp
		amp *= .5
		f *= 2.0
	return a / n

func _draw() -> void:
	var size := get_viewport_rect().size
	var top := Color("2a1c38").lerp(Color("070912"), night)
	var mid := Color("a5503c").lerp(Color("161a2c"), night)
	var bot := Color("f2ad66").lerp(Color("2e2c44"), night)
	var bands := 48
	for i in bands:
		var f := float(i) / bands
		var c: Color = top.lerp(mid, f * 2.0) if f < .5 else mid.lerp(bot, (f - .5) * 2.0)
		draw_rect(Rect2(0, size.y * f, size.x, size.y / bands + 1), c)
	# stars and clouds are drawn by the cloud shader (child ColorRect), the ridge layers by a child Node2D
	var sun := Vector2(size.x * .78, size.y * (.32 + night * .4))   # sets behind the ridges as night falls
	for k in range(8, 0, -1):
		draw_circle(sun, 46 + k * 22, Color(1, .88, .7, .035 * (1.0 - night)))
	draw_circle(sun, 46, Color("ffe2b0", 1.0 - night * 0.85))
	# clouds (shader, child ColorRect) and the ridge layers (child Node2D) draw over this, in that order

var detail := true
var t := 0.0
var night := 0.0   # 0 dusk .. 1 night (main._update_night)

var _clouds: ColorRect
var _ridges: Node2D
var _haze: ColorRect            # heat shimmer over the painted distance in hot country (shaders/heat_haze)
const HOT := ["desert", "salt_flats", "volcanic", "wreck_fields", "mars"]
var _haze_amt := 0.0

## painted backdrop themes per biome; the theme also varies by region (every REGION_M metres) inside a biome
const THEMES := {
	"grassland": ["grassdunes", "tundra", "marsh"], "forest": ["pinewood", "juniper", "boulders"], "jungle": ["jungle", "swamp"],
	"desert": ["redrock", "dunes", "sandstone", "hoodoos"], "salt_flats": ["badlands"], "tundra": ["snowpeaks", "glacier"],
	"mountains": ["snowpeaks", "boulders", "pinewood"], "volcanic": ["volcanic"], "ocean_shelf": ["glacier", "marsh"],
	"deep_crust": ["boulders", "hoodoos", "redrock"], "wreck_fields": ["sandstone", "redrock", "badlands"], "mars": ["mars"], "moon": ["moon"],
	"highway": ["highway"], "town": ["ruraltown"], "ruins": ["ruincity"]}
const REGION_M := 420.0
## layered backdrops painted one layer per image (each filling its own frame): how tall each layer stands, as a share
## of the screen's height (their feet sit at the horizon like the stacked strips)
const LAYER_H := {"pinewood": {"far": 0.30, "mid": 0.50, "near": 0.24}, "jungle": {"far": 0.30, "mid": 0.52},
	"highway": {"far": 0.22, "mid": 0.52, "near": 0.3}, "ruraltown": {"far": 0.26, "mid": 0.48, "near": 0.28},
	"ruincity": {"far": 0.42, "mid": 0.55, "near": 0.28}}
## where each backdrop layer sits on the screen, shared with the Asset Studio's backdrop stage (what is placed there
## is what the game draws): {foot, height, x, fill_below}. foot = the layer's bottom edge and height = its height,
## both as shares of the screen's height; x = how far its tiling is slid right, as a share of the screen's width;
## fill_below = carry its bottom colour on down to the screen's edge. res://art/backdrop/layout.json overrides the
## defaults (which reproduce the old fixed rules) per theme and layer.
const LAYERS := ["far", "mid", "near"]
## sets painted as one stacked 672 px frame (each layer a strip cut from it): drawn at that frame's scale. (This used
## to be guessed from a strip being wider than 4:1, but the looped strips are all wide now.)
const STACKED := ["redrock"]
const LAYER_PAR := {"far": 0.05, "mid": 0.16, "near": 0.3}       # scroll rate (parallax)
const LAYER_BASE := {"far": 0.74, "mid": 0.86, "near": 0.95}     # default foot
const LAYER_DEF_H := {"far": 0.40, "mid": 0.42, "near": 0.34}    # default height
const LAYER_HAZE := {"far": 0.32, "mid": 0.08, "near": 0.03}     # how much sky colour tints it
const LAYOUT_PATH := "res://art/backdrop/layout.json"
## the editor's stage: the screen the game's layout is drawn on, in pixels (the game scales it to the real window)
const STAGE := Vector2(1600, 900)
static var _layout := {}
static var _layout_loaded := false

static func layout() -> Dictionary:
	if not _layout_loaded:
		_layout_loaded = true
		if FileAccess.file_exists(LAYOUT_PATH):
			var j = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
			_layout = j if j is Dictionary else {}
	return _layout

static func reload_layout() -> void:
	_layout_loaded = false
	layout()

## the rule the game has always used for a layer of this size, before any layout.json override
static func default_place(theme_name: String, layer: String, tex_size: Vector2) -> Dictionary:
	var lh: Dictionary = LAYER_H.get(theme_name, {})
	var base: float = LAYER_BASE[layer]
	var h: float = lh.get(layer, LAYER_DEF_H[layer])
	if lh.has(layer):
		base -= 0.16      # one layer per frame (LAYER_H): its foot raised to the horizon
	elif theme_name in STACKED:
		h = tex_size.y / 672.0   # a layered strip painted to stack in a 672 px tall frame: drawn at that scale
		base -= 0.16
	return {"foot": base, "height": h, "x": 0.0, "fill_below": layer == "far" and lh.has("far")}

## where a layer sits (see above): the layout.json entry over the default
static func place(theme_name: String, layer: String, tex_size: Vector2) -> Dictionary:
	var d := default_place(theme_name, layer, tex_size)
	var o = layout().get(theme_name, {}).get(layer, null)
	if o is Dictionary:
		for k in o:
			d[k] = o[k]
	return d

var biome := ""                 # set by main from the sim each frame
var overcast := 0.0             # 0..1 rain cloud: greys the sky and the painted backdrop (main sets it from the weather)
var theme := ""                 # the backdrop being shown
var _prev_theme := ""
var _fade := 1.0                # 0..1 cross-fade from _prev_theme to theme
var _tex := {}                  # "theme_layer" -> Texture2D (or null if missing)

func _bg(theme_name: String, layer: String) -> Texture2D:
	var k := theme_name + "_" + layer
	if not _tex.has(k):
		var path := "res://art/backdrop/%s.png" % k
		_tex[k] = load(path) if ResourceLoader.exists(path) else null
	return _tex[k]

## the theme for the camera's place: the biome's list, one picked per region so a long biome still changes
var theme_override := ""      # dev: show this backdrop everywhere ("" = by biome)
func _theme_here() -> String:
	return theme_override if theme_override != "" else theme_for(biome, cam_m)

## the backdrop theme for a place (biome and x in metres): the ground under it is dressed to match (marsh, swamp ...)
static func theme_for(b: String, x_m: float) -> String:
	var opts: Array = THEMES.get(b, ["sandstone"])
	var region := float(floor(x_m / REGION_M))
	var v: float = sin(region * 127.1 + 3.7 * 311.7) * 43758.5453
	v = v - floorf(v)
	return String(opts[int(v * opts.size()) % opts.size()])

func _ready() -> void:
	_clouds = ColorRect.new()
	_clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sky_clouds.gdshader")
	_clouds.material = m
	add_child(_clouds)
	_ridges = Node2D.new()
	_ridges.draw.connect(_draw_ridges)
	add_child(_ridges)
	var lsh: Shader = preload("res://shaders/backdrop_layer.gdshader")
	var gsh: Shader = preload("res://shaders/backdrop_group.gdshader")
	for g in 2:   # a layer group per theme: [0] the outgoing one, [1] the incoming (or only) one
		var grp := CanvasGroup.new()
		var gm := ShaderMaterial.new()
		gm.shader = gsh
		grp.material = gm
		grp.visible = false
		_ridges.add_child(grp)
		_groups.append(grp)
	for i in 6:   # the outgoing theme's far, mid, near, then the incoming theme's
		var slot := Node2D.new()
		slot.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var lm := ShaderMaterial.new()
		lm.shader = lsh
		slot.material = lm
		slot.visible = false
		slot.draw.connect(_draw_slot.bind(slot))
		_groups[i / 3].add_child(slot)
		_slots.append(slot)
	_haze = ColorRect.new()
	_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hm := ShaderMaterial.new()
	hm.shader = preload("res://shaders/heat_haze.gdshader")
	_haze.material = hm
	_haze.visible = false
	add_child(_haze)

func _process(delta: float) -> void:
	t += delta
	var size := get_viewport_rect().size
	_clouds.visible = detail
	_clouds.size = size
	var m: ShaderMaterial = _clouds.material
	m.set_shader_parameter("cam_x", cam_x)
	m.set_shader_parameter("time", t)
	m.set_shader_parameter("screen", size)
	m.set_shader_parameter("night", night)
	var grey := Color(0.62, 0.64, 0.68)
	_clouds.modulate = Color.WHITE.lerp(Color(0.3, 0.33, 0.45), night) * Color.WHITE.lerp(grey, overcast * 0.6)
	_ridges.modulate = Color.WHITE.lerp(Color(0.22, 0.24, 0.36), night * 0.9) * Color.WHITE.lerp(grey, overcast * 0.6)
	var want := _theme_here()
	if want != theme:
		_prev_theme = theme
		theme = want
		_fade = 0.0 if _prev_theme != "" else 1.0
	_fade = minf(1.0, _fade + delta / 2.5)
	_ridges.queue_redraw()
	_update_layers(size)
	# heat shimmer: hot lands by day, gone in rain and at night
	var want_haze: float = (1.0 - night) * (1.0 - overcast) if detail and biome in HOT else 0.0
	_haze_amt = move_toward(_haze_amt, want_haze, delta * 0.4)
	_haze.visible = _haze_amt > 0.02
	if _haze.visible:
		_haze.size = size
		var hmat: ShaderMaterial = _haze.material
		hmat.set_shader_parameter("time", t)
		hmat.set_shader_parameter("amount", _haze_amt)
		hmat.set_shader_parameter("screen", size)
		hmat.set_shader_parameter("band_y", clampf(LAYER_BASE["mid"] - 0.2 + (-cam_dy * 0.16 * 1.2) / maxf(1.0, size.y), 0.3, 0.9))

func _draw_ridges() -> void:
	var size := get_viewport_rect().size
	if detail and _bg(theme, "far") != null:
		# painted backdrop: drawn by the layer slots (shaders/backdrop_layer), set up in _update_layers
		return
	if detail:
		_ridge(_ridges, size, 0.035, 0.6, 0.07, Color("a55e52"), false, 7.0)   # a far, hazy ridge behind the mesas
	for L in [[.08, .62, .3, Color("8d5a52"), true], [.2, .72, .26, Color("6b3d35"), true], [.4, .8, .14, Color("47282a"), false]]:
		_ridge(_ridges, size, L[0], L[1], L[2], L[3], L[4], 0.0)

## one parallax layer: silhouette (mesas: flat tops and cliffs), and with detail a sunlit rim along the top edge,
## erosion streaks down the cliffs and haze at the foot
var _heights := {}   # layer key -> {sample index -> height}: ridge profiles are fixed in each layer's parallax space

const RIDGE_STEP := 12.0   # pixels between ridge samples

## height (0..1) of a layer at sample j (every RIDGE_STEP px of its parallax space), computed once and kept
func _height(key: float, j: int, par: float, mesa: bool, seed_off: float) -> float:
	var hs: Dictionary = _heights.get(key, {})
	if not hs.has(j):
		if hs.size() > 4000:
			hs.clear()
		var wx: float = j * RIDGE_STEP / 34.0
		var n: float = _fbm(wx * .06, par * 100.0 + seed_off)
		hs[j] = (clampf((n - .42) * 7.0, 0, 1) + _fbm(wx * .4, par * 50.0 + seed_off) * .12) if mesa else n
		_heights[key] = hs
	return hs[j]

func _ridge(cv: CanvasItem, size: Vector2, par: float, base: float, amp: float, col: Color, mesa: bool, seed_off: float) -> void:
	var pts := PackedVector2Array()
	var top := PackedVector2Array()
	pts.append(Vector2(0, size.y))
	var key := par * 1000.0 + seed_off
	var shift: float = cam_x * par
	var j0 := int(floor(shift / RIDGE_STEP))
	for j in range(j0, j0 + int(size.x / RIDGE_STEP) + 3):
		var p := Vector2(j * RIDGE_STEP - shift, size.y * base - _height(key, j, par, mesa, seed_off) * size.y * amp)
		pts.append(p)
		top.append(p)
	pts.append(Vector2(size.x, size.y))
	# filled as a strip of column quads down to the bottom edge: mesa ridges (flat tops, sheer drops) can defeat
	# polygon triangulation
	var tri := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in top.size():
		tri.append(top[i])
		tri.append(Vector2(top[i].x, size.y))
	for i in top.size() - 1:
		var k := i * 2
		idx.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])
	var cols := PackedColorArray()
	cols.resize(tri.size())
	cols.fill(col)
	RenderingServer.canvas_item_add_triangle_array(cv.get_canvas_item(), idx, tri, cols)
	if not detail:
		return
	cv.draw_polyline(top, col.lightened(0.16), 2.0)
	if mesa:
		# erosion streaks: darker vertical runs hanging from the edge, spaced by a hash of world position
		for i in top.size():
			var hv := _hash(float(j0 + i), par * 7.0)
			if hv > 0.72:
				var slen: float = 10.0 + (hv - 0.72) * 160.0
				var sc := Color(col.darkened(0.22), 0.16 + (hv - 0.72) * 0.6)
				cv.draw_line(top[i] + Vector2(0, 3), top[i] + Vector2(0, slen), sc, 1.0 + (hv - 0.72) * 6.0)
				cv.draw_line(top[i] + Vector2(0, slen), top[i] + Vector2(0, slen * 1.5), Color(sc, sc.a * 0.4), 1.0 + (hv - 0.72) * 4.0)
	# haze rising from the layer's foot
	var foot: float = size.y * base
	for k in 3:
		var h: float = size.y * amp * 0.24
		cv.draw_rect(Rect2(0, foot - h * (k + 1), size.x, h), Color(0.95, 0.62, 0.45, 0.05 - k * 0.012))

## one painted backdrop layer, repeated across the screen: its foot at `base` of the screen height, `h` of the screen
## tall, scrolled by `par` of the camera's travel, tinted towards the sky haze
var _foot_cols := {}   # texture -> its bottom rows' average colour
func _foot_color(tex: Texture2D) -> Color:
	if not _foot_cols.has(tex):
		var img: Image = tex.get_image()
		var acc := Color(0, 0, 0, 0)
		var n := 0
		if img != null:
			if img.is_compressed():
				img.decompress()
			for y in range(maxi(0, img.get_height() - 4), img.get_height()):
				for x in range(0, img.get_width(), 8):
					var px := img.get_pixel(x, y)
					if px.a > 0.5:
						acc += px
						n += 1
		_foot_cols[tex] = Color(acc.r / n, acc.g / n, acc.b / n, 1.0) if n > 0 else Color(0, 0, 0, 0)
	return _foot_cols[tex]

## the backdrop's compositing knobs (shaders/backdrop_layer.gdshader says what each pass does)
const WIPE_FEATHER := 0.2        # half width of a theme change's dissolve band, as a share of the screen width
const NOISE_AMP := 0.15          # how far the noise pushes the dissolve and fade edges about
const GRADE := 0.22              # Soft Light opacity of the sky gradient over the land
const HEAL_PX := 48.0            # texture px each side of a strip's wrap column that get frequency-healed
const TOP_FEATHER := {"far": [8.0, 0.6], "mid": [5.0, 0.35], "near": [0.0, 0.0]}   # [px, amount]: silhouette fade into the haze
var _slots: Array = []           # a Node2D per drawn layer, each with its own backdrop_layer material
var _groups: Array = []          # CanvasGroup per theme (backdrop_group: the theme change's mask on the whole set)

## one painted backdrop layer per slot: its foot at `foot` of the screen height, `height` of the screen tall, scrolled
## by its parallax share of the camera's travel. A theme change sweeps the new set in across the screen.
func _update_layers(size: Vector2) -> void:
	var jobs := []
	jobs.resize(6)
	var changing: bool = _fade < 1.0 and _prev_theme != "" and _bg(_prev_theme, "far") != null
	if detail and _bg(theme, "far") != null:
		for pass_theme in ([_prev_theme, theme] if changing else [theme]):
			var front: String = ""
			for ln in LAYERS:
				if _bg(pass_theme, ln) != null: front = ln
			var at: int = 3 if pass_theme == theme else 0
			for ln in LAYERS:
				var tx := _bg(pass_theme, ln)
				if tx != null:
					jobs[at] = [pass_theme, ln, tx, ln == front]
					at += 1
	var top := Color("2a1c38").lerp(Color("070912"), night)
	var mid := Color("a5503c").lerp(Color("161a2c"), night)
	var bot := Color("f2ad66").lerp(Color("2e2c44"), night)
	for i in _slots.size():
		var slot: Node2D = _slots[i]
		slot.visible = jobs[i] != null
		if not slot.visible:
			continue
		var jb: Array = jobs[i]
		var tex: Texture2D = jb[2]
		var ln: String = jb[1]
		var pl: Dictionary = place(jb[0], ln, tex.get_size())
		var par: float = LAYER_PAR[ln]
		var th: float = size.y * float(pl.height)
		var tw: float = tex.get_width() * th / tex.get_height()
		var dy: float = -cam_dy * par * 1.2     # vertical parallax: a layer rises less the further off it is
		var ty: float = roundf(size.y * float(pl.foot) - th + dy)
		var fill: bool = jb[3] or pl.get("fill_below", false)   # the frontmost layer carries its ground on down
		var rh: float = (size.y - ty + 2.0) if fill else th
		var m: ShaderMaterial = slot.material
		m.set_shader_parameter("rect_size", Vector2(size.x, rh))
		m.set_shader_parameter("tile_size", Vector2(tw, th))
		m.set_shader_parameter("shift", fposmod(cam_x * par - float(pl.get("x", 0.0)) * size.x, tw))
		m.set_shader_parameter("tex_px", tex.get_size())
		m.set_shader_parameter("fill_below", fill)
		m.set_shader_parameter("foot_col", _foot_color(tex))
		m.set_shader_parameter("noise_amp", NOISE_AMP)
		m.set_shader_parameter("top_feather_px", TOP_FEATHER[ln][0])
		m.set_shader_parameter("top_feather_amt", TOP_FEATHER[ln][1])
		m.set_shader_parameter("heal_px", HEAL_PX)
		m.set_shader_parameter("haze_col", bot)
		m.set_shader_parameter("depth", float(LAYER_HAZE[ln]) * 0.8)
		m.set_shader_parameter("sky_top", mid.lerp(top, 0.3))
		m.set_shader_parameter("sky_bot", bot)
		m.set_shader_parameter("screen_h", size.y)
		m.set_shader_parameter("rect_top", ty)
		m.set_shader_parameter("grade_amount", GRADE)
		m.set_shader_parameter("world_x", cam_x * par)
		slot.set_meta("tex", tex)
		slot.set_meta("rect", Rect2(0, ty, size.x, rh))
		slot.queue_redraw()
	_update_groups(size, changing)

func _update_groups(size: Vector2, changing: bool) -> void:
	for g in _groups.size():
		var grp: CanvasGroup = _groups[g]
		grp.visible = (g == 1 or changing) and _slots.slice(g * 3, g * 3 + 3).any(func(sl): return sl.visible)
		var gm: ShaderMaterial = grp.material
		gm.set_shader_parameter("wipe", smoothstep(0.0, 1.0, _fade) if changing else 1.0)
		gm.set_shader_parameter("incoming", g == 1)
		gm.set_shader_parameter("wipe_feather", WIPE_FEATHER)
		gm.set_shader_parameter("noise_amp", NOISE_AMP)
		gm.set_shader_parameter("wipe_x", cam_x * 0.1)
		gm.set_shader_parameter("screen", size)

func _draw_slot(slot: Node2D) -> void:
	if slot.has_meta("tex"):
		slot.draw_texture_rect(slot.get_meta("tex"), slot.get_meta("rect"), false)
