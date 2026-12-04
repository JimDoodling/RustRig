class_name PartPopup
extends MenuWindow
## Finding a part. The first time you find a kind of part you don't know, a card drops in under the goal bar: NEW PART
## DISCOVERED, the part on a slow turning burst in its tier's colour, its name and stars, and the collection meter
## ticking up by one; it holds a few seconds and fades. A part you know (or have found before) gets a small "Found"
## chip on the right with its picture that drifts up and fades; the same part again soon after adds to its count
## (x2, x3) instead of stacking. Main.part_found calls show().

const TIER_COL := {1: Color("d8d0c0"), 2: Color("8fd18a"), 3: Color("6fb0ff"), 4: Color("c58aff"), 5: Color("ffc440")}
const BIG_HOLD := 3.6
const BIG_IN := 0.35
const BIG_OUT := 0.6
const CHIP_LIFE := 2.6

var _big: Array = []      # queued discoveries: {t, stars, n_before, n_after, total, age}
var _chips: Array = []    # {t, stars, n, age, known}
var _spin := 0.0
static var _total := 0

func _ready() -> void:
	super._ready()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = true

## everything wrecks can turn up along the road, plus what you start knowing
static func collection_total(rs) -> int:
	if _total == 0:
		Wrecks.roll_part(1.0e9, 0.5)
		var mt: int = Wrecks._loot_pool.keys().max()
		var ids := {}
		for e in Wrecks._loot_pool[mt]:
			ids[e[0]] = true
		for t in rs.known:
			ids[t] = true
		_total = ids.size()
	return _total

## a part found: `fresh` = the first of its kind you've ever found and you can't make it yet
func show_find(t: String, stars: int, fresh: bool, discovered: int) -> void:
	if fresh:
		_big.append({"t": t, "stars": stars, "n": discovered, "total": collection_total(main.research), "age": 0.0})
		if main.sfx != null:
			main.sfx.play("chime", 0.75, 0.05, 1.0)
		return
	for c in _chips:
		if c.t == t and c.age < CHIP_LIFE * 0.7:
			c.n += 1
			c.age = minf(c.age, 0.3)
			c.stars = maxi(c.stars, stars)
			c.bump = 0.25
			if main.sfx != null:
				main.sfx.play("blip", 0.45, 0.05, 1.15 + 0.08 * mini(c.n, 5))
			return
	_chips.append({"t": t, "stars": stars, "n": 1, "age": 0.0, "known": main.research.part_unlocked(t), "bump": 0.0})
	if _chips.size() > 5:
		_chips.pop_front()
	if main.sfx != null:
		main.sfx.play("blip", 0.45, 0.05, 1.25)

func _process(dt: float) -> void:
	_spin += dt * 0.35
	if not _big.is_empty():
		_big[0].age += dt
		if _big[0].age > BIG_IN + BIG_HOLD + BIG_OUT:
			_big.pop_front()
	for c in _chips:
		c.age += dt
		c.bump = maxf(0.0, float(c.get("bump", 0.0)) - dt)
	_chips = _chips.filter(func(c): return c.age < CHIP_LIFE)
	size = get_viewport_rect().size
	position = Vector2.ZERO
	queue_redraw()

func _gui_input(_event: InputEvent) -> void:
	pass

func _draw() -> void:
	_btns = []
	_thumb_list = []
	var font := ThemeDB.fallback_font
	if not _big.is_empty():
		_draw_big(font, _big[0])
	# found chips stack up from above the toolbar on the right, newest at the bottom
	var y: float = size.y - Toolbar.H - 170.0
	for i in range(_chips.size() - 1, -1, -1):
		_draw_chip(font, _chips[i], y)
		y -= 52.0
	thumbs.thumbs = _thumb_list
	thumbs.queue_redraw()

func _ease_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)

func _draw_big(font: Font, e: Dictionary) -> void:
	var age: float = e.age
	var a := 1.0
	var drop := 0.0
	if age < BIG_IN:
		var k: float = age / BIG_IN
		a = k
		drop = (1.0 - _ease_back(k)) * -40.0
	elif age > BIG_IN + BIG_HOLD:
		a = clampf(1.0 - (age - BIG_IN - BIG_HOLD) / BIG_OUT, 0.0, 1.0)
	var t: String = e.t
	var d: Dictionary = Parts.def(t)
	var tier: int = clampi(int(d.get("tier", 1)), 1, 5)
	var col: Color = TIER_COL[tier]
	var w := 440.0
	var h := 150.0
	var r := Rect2(floor((size.x - w) / 2.0), 150.0 + drop, w, h)
	draw_rect(r, Color(0.05, 0.04, 0.035, 0.94 * a))
	draw_rect(r, Color(col, 0.85 * a), false, 2.0)
	# a soft glow along the top edge
	for k in 6:
		draw_rect(Rect2(r.position.x, r.position.y + k * 3.0, r.size.x, 3.0), Color(col, (0.16 - k * 0.025) * a))
	draw_string(font, Vector2(r.position.x, r.position.y + 24), "NEW PART DISCOVERED", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(col, a))
	# the part on a slowly turning burst
	var pc := Vector2(r.position.x + 70, r.position.y + 88)
	for k in 12:
		var ang: float = _spin + k * TAU / 12.0
		draw_colored_polygon(PackedVector2Array([pc, pc + Vector2.from_angle(ang - 0.11) * 56.0, pc + Vector2.from_angle(ang + 0.11) * 56.0]), Color(col, 0.13 * a))
	var pulse: float = 1.0 + 0.04 * sin(age * 5.0) if age > BIG_IN else 1.0
	draw_circle(pc, 34.0 * pulse, Color(col, 0.12 * a))
	part_pic(Rect2(pc - Vector2(32, 32), Vector2(64, 64)), t, a)
	# name, tier and stars, the category
	var tx: float = r.position.x + 136.0
	draw_string(font, Vector2(tx, r.position.y + 56), d.name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 150, 18, Color(TEXT, a))
	var x2: float = tag(font, Vector2(tx, r.position.y + 66), ["", "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY"][tier], Color(col, a)) + 6.0
	x2 = tag(font, Vector2(x2, r.position.y + 66), String(Parts.CATEGORIES[mini(main.build_home(t), Parts.CATEGORIES.size() - 1)]).to_upper().replace("_", " "), Color(DIM, a)) + 8.0
	for k in 3:
		_star(Vector2(x2 + 6 + k * 13, r.position.y + 74), 5.5, Color(AMBER, a) if k < int(e.stars) else Color(1, 1, 1, 0.15 * a))
	# the collection, ticking up by one
	var fill: float = clampf((age - BIG_IN) / 0.6, 0.0, 1.0)
	var n: float = float(e.n) - 1.0 + fill
	var tot: float = maxf(1.0, float(e.total))
	draw_string(font, Vector2(tx, r.position.y + 108), "Collection", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(DIM, a))
	draw_string(font, Vector2(tx, r.position.y + 108), "%d / %d" % [int(e.n) if fill >= 1.0 else int(e.n) - 1, int(tot)], HORIZONTAL_ALIGNMENT_RIGHT, r.end.x - tx - 14, 11, Color(TEXT, a))
	var bar_r := Rect2(tx, r.position.y + 114, r.end.x - tx - 14, 6)
	draw_rect(bar_r, Color(1, 1, 1, 0.08 * a))
	draw_rect(Rect2(bar_r.position, Vector2(bar_r.size.x * clampf(n / tot, 0.0, 1.0), 6)), Color(col, 0.9 * a))
	if fill > 0.0 and fill < 1.0:
		var gx: float = bar_r.position.x + bar_r.size.x * n / tot
		draw_circle(Vector2(gx, bar_r.position.y + 3), 5.0 * (1.0 - fill) + 2.0, Color(1, 1, 1, 0.6 * a * (1.0 - fill)))
	draw_string(font, Vector2(tx, r.position.y + 138), "Take it apart in a lab (U) to build more of it", HORIZONTAL_ALIGNMENT_LEFT, r.end.x - tx - 10, 11, Color(DIM, a))

func _draw_chip(font: Font, c: Dictionary, y: float) -> void:
	var age: float = c.age
	var a: float = clampf(age / 0.18, 0.0, 1.0) * clampf((CHIP_LIFE - age) / 0.7, 0.0, 1.0)
	var rise: float = -age * 10.0
	var slide: float = (1.0 - _ease_back(clampf(age / 0.3, 0.0, 1.0))) * 60.0
	var pop: float = 1.0 + float(c.get("bump", 0.0)) * 0.6
	var w := 250.0
	var r := Rect2(size.x - w - 20.0 + slide, y + rise, w, 44)
	draw_rect(r, Color(0.05, 0.04, 0.035, 0.88 * a))
	var col: Color = GOOD if c.known else AMBER
	draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Color(col, a))
	draw_rect(r, Color(col, 0.45 * a), false, 1.0)
	part_pic(Rect2(r.position + Vector2(10, 4), Vector2(36, 36)), String(c.t), a)
	draw_string(font, r.position + Vector2(54, 17), "FOUND" if c.known else "FOUND · not learned yet", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, a))
	draw_string(font, r.position + Vector2(54, 34), Parts.def(String(c.t)).name, HORIZONTAL_ALIGNMENT_LEFT, w - 110, 13, Color(TEXT, a))
	for k in 3:
		_star(Vector2(r.end.x - 46 + k * 11, r.position.y + 13), 4.5, Color(AMBER, a) if k < int(c.stars) else Color(1, 1, 1, 0.15 * a))
	if int(c.n) > 1:
		draw_string(font, Vector2(r.end.x - 50, r.position.y + 37), "x%d" % int(c.n), HORIZONTAL_ALIGNMENT_RIGHT, 42, int(13 * pop), Color(AMBER, a))

func _star(c: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for j in 10:
		pts.append(c + Vector2.from_angle(-PI / 2.0 + j * PI / 5.0) * (rad if j % 2 == 0 else rad * 0.45))
	draw_colored_polygon(pts, col)
