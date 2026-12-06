class_name FloatingPanel
extends Control
## A panel on the drive's screen that the player puts where they like. While the mouse is over it a bar shows
## along its top and a grip in its bottom right corner: drag the bar to move the panel, drag the grip to
## resize it, and slide the bar's slider to make it more or less see-through. It holds one thing, its first
## child, which fills it. How it was left is kept in a PanelPlaces under `id`, with whatever the thing it
## holds wants kept as well (see _kept and _take).

@export var id := ""
@export var title := ""
@export var starts_size := Vector2(320.0, 240.0)
## Where it starts on the screen, as a share of the room it has to move in: (0, 0) top left, (1, 1) bottom right.
@export var starts_at := Vector2(1.0, 1.0)
@export var smallest := Vector2(160.0, 90.0)

const BAR_HEIGHT := 30.0
const GRIP := 22.0
const EDGE := 12.0            # pixels kept between a panel and the edge of the screen
const FAINTEST := 0.15
const BAR := Color(0.07, 0.07, 0.08, 0.9)
const LINE := Color(0.93, 0.9, 0.84, 0.75)

var at := Vector2(1.0, 1.0)  # as starts_at
var solid := 1.0            # how solid it is drawn: 1 is solid, FAINTEST nearly gone
var _places: PanelPlaces
var _held: Control
var _bar := Panel.new()
var _grip := Control.new()
var _slider: HSlider
var _moving := false
var _resizing := false


func _ready() -> void:
	_held = get_child(0)
	_held.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS

	var box := StyleBoxFlat.new()
	box.bg_color = BAR
	_bar.add_theme_stylebox_override("panel", box)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bar.offset_bottom = BAR_HEIGHT
	_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_bar.gui_input.connect(_bar_input)
	add_child(_bar)
	var row := PanelKit.row()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10.0
	row.offset_right = -10.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(row)
	var name_label := PanelKit.line(title, 15, PanelKit.INK)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_label)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var faint := PanelKit.line("see-through", 13, PanelKit.DIM)
	faint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(faint)
	_slider = PanelKit.slider(FAINTEST, 1.0, 0.01, FAINTEST)
	_slider.size_flags_horizontal = Control.SIZE_FILL
	_slider.custom_minimum_size.x = 90.0
	_slider.value_changed.connect(_fade)
	_slider.drag_ended.connect(func(_changed: bool) -> void: _keep())
	row.add_child(_slider)

	_grip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_grip.offset_left = -GRIP
	_grip.offset_top = -GRIP
	_grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	_grip.gui_input.connect(_grip_input)
	_grip.draw.connect(_draw_grip)
	add_child(_grip)

	at = starts_at
	size = starts_size
	get_viewport().size_changed.connect(_lay_out)
	if _held.has_signal("kept_changed"):
		_held.connect("kept_changed", _keep)
	_show_handles(false)
	_lay_out()


## Put the panel back as the player left it, and from now on keep what they do with it.
func setup(places: PanelPlaces) -> void:
	_places = places
	var kept := places.of(id)
	if not kept.is_empty():
		at = JsonFile.vec(kept["at"])
		size = JsonFile.vec(kept["size"])
		visible = kept["shown"]
		_slider.set_value_no_signal(1.0 + FAINTEST - float(kept["solid"]))
		_fade(_slider.value)
		if _held.has_method("_take"):
			_held.call("_take", kept.get("holds", {}))
	_lay_out()


## Show or hide the panel, as the player asks.
func turn(on: bool) -> void:
	visible = on
	_keep()


## Move the panel so its top left corner is at a point on the screen, as near as the screen allows.
func move_to(top_left: Vector2) -> void:
	var room := _room()
	at = Vector2(_share(top_left.x - EDGE, room.x), _share(top_left.y - EDGE, room.y))
	_lay_out()


## Make the panel this big, as near as its smallest size and the screen allow. Its top left corner stays put.
func resize_to(new_size: Vector2) -> void:
	var corner := position
	var screen := get_viewport_rect().size
	size = new_size.clamp(smallest, screen - corner - Vector2(EDGE, EDGE))
	move_to(corner)


# The bar and the grip show while the mouse is over the panel, and for as long as one of them is held.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_visible_in_tree():
		_show_handles(_moving or _resizing or get_global_rect().has_point(event.position))


func _show_handles(on: bool) -> void:
	_bar.visible = on
	_grip.visible = on


func _bar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_moving = event.pressed
		if not event.pressed:
			_keep()
	elif event is InputEventMouseMotion and _moving:
		move_to(position + event.relative)


func _grip_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_resizing = event.pressed
		if not event.pressed:
			_keep()
	elif event is InputEventMouseMotion and _resizing:
		resize_to(size + event.relative)


# The slider runs from solid on the left to faint on the right.
func _fade(slid_to: float) -> void:
	solid = 1.0 + FAINTEST - slid_to
	_held.modulate.a = solid


func _draw_grip() -> void:
	_grip.draw_colored_polygon(PackedVector2Array([Vector2(GRIP, 0.0), Vector2(GRIP, GRIP), Vector2(0.0, GRIP)]), BAR)
	for n in 3:
		var inset := 5.0 + n * 5.0
		_grip.draw_line(Vector2(GRIP - 2.0, inset), Vector2(inset, GRIP - 2.0), LINE, 1.5, true)


# Fit the panel on the screen where `at` says, whatever size the screen is now.
func _lay_out() -> void:
	var screen := get_viewport_rect().size
	size = size.clamp(smallest, (screen - Vector2(EDGE, EDGE) * 2.0).max(smallest))
	var room := _room()
	position = Vector2(EDGE + at.x * room.x, EDGE + at.y * room.y)


# How far the panel's top left corner can go across and down.
func _room() -> Vector2:
	return (get_viewport_rect().size - size - Vector2(EDGE, EDGE) * 2.0).max(Vector2.ZERO)


static func _share(offset: float, room: float) -> float:
	return 0.0 if room <= 0.0 else clampf(offset / room, 0.0, 1.0)


func _keep() -> void:
	if _places == null:
		return
	var kept := { "at": [at.x, at.y], "size": [size.x, size.y], "solid": solid, "shown": visible }
	if _held.has_method("_kept"):
		kept["holds"] = _held.call("_kept")
	_places.keep(id, kept)
