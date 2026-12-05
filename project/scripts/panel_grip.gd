class_name PanelGrip
extends RefCounted
## Lets the player move and resize a panel. Each panel keeps one PanelGrip and asks it where to sit (place) instead of
## setting its own position and size; its _gui_input hands mouse events to the grip first (drag_input) and starts a
## move when a left press lands on an empty spot (start_move). So, on every panel that has one:
##   drag an empty spot             move it anywhere on screen
##   drag the bottom-right corner   resize it ("size" panels get a bigger box and lay out to fill it; "zoom" panels,
##                                  painted dash pieces and fixed grids, scale up or down as a whole)
##   double-click an empty spot     put it back where the game puts it, at its normal size
## A grabbed panel comes to the front. The place is kept as a fraction of the room left on screen (so a panel docked
## bottom-right stays docked bottom-right at any window size and can't end up off screen), with the size or zoom, in
## user://panel_layout.cfg.

const CFG := "user://panel_layout.cfg"
const CORNER := 18.0
const GRIP_COL := Color(1.0, 0.70, 0.28, 0.55)

static var _cf: ConfigFile = null
static var testing := false   # tests start every panel from its default place, and save nothing
static var _all: Array = []   # weakrefs to every grip, for reset_all

var key := ""
var mode := "size"              # "size" or "zoom"
var min_size := Vector2(240, 140)
var frac := Vector2(-1, -1)     # place as a fraction of the free room; x < 0 = where the game puts it
var user_size := Vector2.ZERO   # "size" panels: ZERO = the game's size
var zoom := 1.0                 # "zoom" panels
var drag := ""                  # "", "move" or "size"
var _from := Vector2.ZERO
var _start_pos := Vector2.ZERO
var _start_size := Vector2.ZERO
var _start_zoom := 1.0

func _init(k: String, m := "size", mn := Vector2(240, 140)) -> void:
	key = k
	mode = m
	min_size = mn
	_all.append(weakref(self))
	if testing:
		return
	var cf := _file()
	frac = cf.get_value(key, "frac", frac)
	user_size = cf.get_value(key, "size", user_size)
	zoom = float(cf.get_value(key, "zoom", zoom))

static func _file() -> ConfigFile:
	if _cf == null:
		_cf = ConfigFile.new()
		_cf.load(CFG)
	return _cf

func save() -> void:
	if testing:
		return
	var cf := _file()
	if cf.has_section(key):
		cf.erase_section(key)
	if frac.x >= 0.0:
		cf.set_value(key, "frac", frac)
	if user_size != Vector2.ZERO:
		cf.set_value(key, "size", user_size)
	if zoom != 1.0:
		cf.set_value(key, "zoom", zoom)
	cf.save(CFG)

## back to the game's own place and size
func reset() -> void:
	frac = Vector2(-1, -1)
	user_size = Vector2.ZERO
	zoom = 1.0
	save()

## every panel back to its default (Esc > Settings)
static func reset_all() -> void:
	for w in _all:
		var g = w.get_ref()
		if g != null:
			g.frac = Vector2(-1, -1)
			g.user_size = Vector2.ZERO
			g.zoom = 1.0
	_cf = ConfigFile.new()
	if not testing:
		_cf.save(CFG)

func moved() -> bool:
	return frac.x >= 0.0 or user_size != Vector2.ZERO or zoom != 1.0

## the size a "size" panel should have this frame: the player's, kept on screen, or the game's own
func size_for(c: Control, def_size: Vector2) -> Vector2:
	if mode != "size" or user_size == Vector2.ZERO:
		return def_size
	var vp := c.get_viewport_rect().size
	return user_size.clamp(min_size.min(vp), vp.max(min_size)).floor()

## set the panel's position (and size or scale) for this frame. def_pos / def_size: where and how big the game would
## put it. Returns the panel's rect on screen.
func place(c: Control, def_pos: Vector2, def_size: Vector2) -> Rect2:
	var vp := c.get_viewport_rect().size
	var on_screen: Vector2
	if mode == "zoom":
		c.size = def_size
		c.scale = Vector2(zoom, zoom)
		on_screen = def_size * zoom
	else:
		c.size = size_for(c, def_size)
		on_screen = c.size
	var free := (vp - on_screen).max(Vector2.ZERO)
	if frac.x < 0.0:
		c.position = def_pos
	else:
		c.position = (frac * free).round()
	return Rect2(c.position, on_screen)

## from the panel's _gui_input, before anything else: keeps a move or resize going, ends it, or starts a resize on the
## corner. True when it took the event (the panel then accepts it and stops).
func drag_input(c: Control, e: InputEvent) -> bool:
	if drag != "":
		if e is InputEventMouseMotion:
			var d: Vector2 = e.global_position - _from
			if drag == "move":
				_set_pos(c, _start_pos + d)
			elif mode == "zoom":
				var base: float = maxf(40.0, _start_size.x)
				zoom = clampf(_start_zoom * (base + d.x) / base, 0.5, 2.5)
				c.scale = Vector2(zoom, zoom)
				_set_pos(c, _start_pos)
			else:
				user_size = (_start_size + d).max(min_size)
				c.size = size_for(c, user_size)
				_set_pos(c, _start_pos)
			c.accept_event()
			return true
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			drag = ""
			save()
			c.accept_event()
			return true
		return e is InputEventMouseButton   # no other clicks while dragging
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and in_corner(c, e.position):
		_begin(c, e, "size")
		return true
	return false

## a left press on an empty spot of the panel: start moving it (a double-click resets it). True when it took it.
func start_move(c: Control, e: InputEvent) -> bool:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return false
	if e.double_click:
		reset()
		c.accept_event()
		return true
	_begin(c, e, "move")
	return true

func in_corner(c: Control, local: Vector2) -> bool:
	var k := CORNER / maxf(0.5, c.scale.x)   # a scaled-down panel keeps a corner big enough to grab
	return Rect2(c.size - Vector2(k, k), Vector2(k, k)).has_point(local)

func _begin(c: Control, e: InputEvent, what: String) -> void:
	drag = what
	_from = e.global_position
	_start_pos = c.position
	_start_size = c.size * c.scale.x   # on screen
	_start_zoom = zoom
	bring_to_front(c)
	c.accept_event()

func _set_pos(c: Control, p: Vector2) -> void:
	var vp := c.get_viewport_rect().size
	var on_screen := c.size * c.scale.x
	var free := (vp - on_screen).max(Vector2.ZERO)
	var q := p.clamp(Vector2.ZERO, free)
	frac = Vector2(q.x / free.x if free.x > 0.0 else 0.0, q.y / free.y if free.y > 0.0 else 0.0)
	c.position = q.round()

## a grabbed panel draws over the others; anything marked "stay_on_top" (the Esc menu) stays over it
static func bring_to_front(c: Control) -> void:
	var p := c.get_parent()
	if p == null:
		return
	c.move_to_front()
	for n in p.get_children():
		if n.has_meta("stay_on_top"):
			n.move_to_front()

## the resize grip: three short diagonal grooves in the bottom-right corner (call at the end of the panel's _draw)
static func draw_corner(c: CanvasItem, sz: Vector2, col := GRIP_COL) -> void:
	for k in 3:
		var o: float = 4.0 + k * 4.0
		c.draw_line(sz - Vector2(o, 3), sz - Vector2(3, o), col, 1.5)
