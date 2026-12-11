class_name FloatingPanel
extends Control
## A panel the player puts where they like: a widget. Every panel on every screen is one of these, so they all
## move, size, fold away and fade the same way.
##
## Its bar along the top holds its name and three small buttons: fold (the panel shrinks to its bar), more
## (see-through, lock in place, put back where it began, change what it holds) and close. Drag the bar to move
## it; it snaps to the screen's edges and to the edges of the other panels near it. Drag its right edge, its
## bottom edge or the grip in its bottom right corner to size it. A panel that shows a picture of its own
## (the maps) can leave its bar out of sight until the mouse is over it (`bar_always` false).
##
## It holds one thing, its first child. How it was left is kept in a PanelPlaces under `id`, with whatever the
## thing it holds wants kept as well (see _kept and _take). The thing it holds may have a signal kept_changed.

signal shown_changed(shown: bool)
signal edit_requested   # the player asked to change what a widget holds (see CustomWidget)

@export var id := ""
@export var title := ""
@export var starts_size := Vector2(320.0, 240.0)   # a height of 0: as tall as what it holds asks
## Where it starts on the screen, as a share of the room it has to move in: (0, 0) top left, (1, 1) bottom right.
@export var starts_at := Vector2(1.0, 1.0)
@export var smallest := Vector2(160.0, 90.0)
## The bar always shows, and what the panel holds sits under it on a steel body. False for a panel that draws
## its own picture edge to edge: the bar shows over it only while the mouse is there.
@export var bar_always := true
## What it holds scrolls up and down when the panel is shorter than it.
@export var scrolls := true
@export var can_close := true

const BAR_HEIGHT := 32.0
const GRIP := 22.0
const EDGE := 12.0            # pixels kept between a panel and the edge of the screen
const SNAP := 12.0            # pixels within which an edge being dragged jumps to another edge
const SIDE := 7.0             # pixels of a panel's right and bottom edge that size it
const FAINTEST := 0.15
const GROUP := "widgets"

## Pixels at the top of the screen kept clear for the screen's top bar (ScreenBar).
static var top_room := 46.0

var at := Vector2(1.0, 1.0)  # as starts_at
var solid := 1.0            # how solid it is drawn: 1 is solid, FAINTEST nearly gone
var folded := false         # only its bar shows
var locked := false         # it cannot be moved or sized
var _places: PanelPlaces
var _held: Control
var _body := Panel.new()
var _bar := PanelContainer.new()
var _title := Label.new()
var _fold_icon: UiIcon
var _grip := Control.new()
var _slider: HSlider
var _more := PopupPanel.new()
var _lock_box := CheckBox.new()
var _scroll: ScrollContainer
var _moving := false
var _resizing := Vector2.ZERO   # which way the size is being dragged: (1, 1) the corner, (1, 0) the right edge, (0, 1) the bottom
var _open_height := 0.0         # the height to come back to when unfolded
var _open_width := 0.0          # and the width
const FOLDED_WIDE := 260.0      # a folded panel is no wider than this: just its bar
var _sized_by_player := false
var _hovered := false


func _ready() -> void:
	add_to_group(GROUP)
	_held = get_child(0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	if bar_always:
		_body.add_theme_stylebox_override("panel", UiTheme.panel_box(false))
		_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_body.mouse_filter = Control.MOUSE_FILTER_STOP   # clicks on a panel's body do not fall through to the world under it
		add_child(_body)
		move_child(_body, 0)
		if _held is PanelContainer:   # the panel's own body is drawn: what it holds needs none
			var none := StyleBoxEmpty.new()
			_held.add_theme_stylebox_override("panel", none)
	var inside: Control = _held
	# what scrolls itself is not put in a second scroller: the inner one would be squeezed to nothing
	if scrolls and bar_always and _held.find_children("*", "ScrollContainer", true, false).is_empty():
		_scroll = ScrollContainer.new()
		_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll.follow_focus = true
		remove_child(_held)
		_scroll.add_child(_held)
		_held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(_scroll)
		move_child(_scroll, 1)
		inside = _scroll
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if bar_always:
		inside.offset_top = BAR_HEIGHT + 6.0
		inside.offset_left = 14.0
		inside.offset_right = -14.0
		inside.offset_bottom = -12.0

	_hide_repeated_heading(_held)
	_build_bar()
	_build_more()
	_grip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_grip.offset_left = -GRIP
	_grip.offset_top = -GRIP
	_grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	_grip.gui_input.connect(_size_input.bind(Vector2.ONE))
	_grip.draw.connect(_draw_grip)
	add_child(_grip)
	for edge: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
		var side := Control.new()
		side.mouse_default_cursor_shape = Control.CURSOR_HSIZE if edge.x > 0.0 else Control.CURSOR_VSIZE
		side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE if edge.x > 0.0 else Control.PRESET_BOTTOM_WIDE)
		if edge.x > 0.0:
			side.offset_left = -SIDE
			side.offset_top = BAR_HEIGHT
			side.offset_bottom = -GRIP
		else:
			side.offset_top = -SIDE
			side.offset_right = -GRIP
		side.gui_input.connect(_size_input.bind(edge))
		side.name = "Side%d" % int(edge.x)
		add_child(side)

	at = starts_at
	size = starts_size
	if starts_size.y <= 0.0:
		size.y = _fitting_height()
	_open_height = size.y
	get_viewport().size_changed.connect(_lay_out)
	if _held.has_signal("kept_changed"):
		_held.connect("kept_changed", _keep)
	if starts_size.y <= 0.0:
		_held.minimum_size_changed.connect(_fit_to_held)
	_held.minimum_size_changed.connect(_lay_out)   # grows wider if what it holds needs it
	_show_handles(bar_always)
	_lay_out()


# A panel's own heading that says what the bar says is left out: the bar says it.
func _hide_repeated_heading(under: Node, depth := 0) -> void:
	if depth > 3 or title == "":
		return
	for child in under.get_children():
		if child is Label and child.text.strip_edges().to_lower() == title.to_lower():
			child.visible = false
			return
		if child is Container:
			_hide_repeated_heading(child, depth + 1)


func _build_bar() -> void:
	_bar.theme_type_variation = "Bar"
	_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bar.offset_bottom = BAR_HEIGHT
	_bar.custom_minimum_size.y = BAR_HEIGHT
	_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_bar.gui_input.connect(_bar_input)
	add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(row)
	_title.text = title.to_upper()
	_title.theme_type_variation = "Heading"
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_constant_override("outline_size", 0)
	_title.clip_text = true
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_title)
	var fold := UiIcon.button("fold", "Fold away (double-click the bar too)", func() -> void: fold_to(not folded), 24.0)
	_fold_icon = fold.get_child(0)
	row.add_child(fold)
	row.add_child(UiIcon.button("more", "See-through, lock, put back", _open_more, 24.0))
	if can_close:
		row.add_child(UiIcon.button("close", "Close (bring it back from Panels in the top bar)", func() -> void: turn(false), 24.0))


func _build_more() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.custom_minimum_size.x = 240.0
	_more.add_child(column)
	column.add_child(PanelKit.heading(title, 18))
	var fade_row := PanelKit.row()
	fade_row.add_child(PanelKit.line("See-through", 15, PanelKit.INK))
	_slider = PanelKit.slider(FAINTEST, 1.0, 0.01, FAINTEST)
	_slider.value_changed.connect(_fade)
	_slider.drag_ended.connect(func(_changed: bool) -> void: _keep())
	fade_row.add_child(_slider)
	column.add_child(fade_row)
	PanelKit.tick_box(_lock_box, "Locked in place", locked)
	_lock_box.toggled.connect(func(on: bool) -> void:
		locked = on
		_keep())
	column.add_child(_lock_box)
	column.add_child(PanelKit.button("Put back where it began", put_back))
	if has_signal("edit_requested"):
		var edit := PanelKit.button("Change what it holds", func() -> void:
			_more.hide()
			edit_requested.emit())
		edit.name = "Edit"
		edit.visible = false   # only a widget the player can fill shows it: see CustomWidget
		column.add_child(edit)
	add_child(_more)


func _open_more() -> void:
	_lock_box.set_pressed_no_signal(locked)
	_more.reset_size()
	var spot := get_global_rect().position + Vector2(size.x - 250.0, BAR_HEIGHT)
	_more.popup(Rect2i(Vector2i(get_viewport().get_screen_transform() * spot), Vector2i.ZERO))


## Put the panel back as the player left it, and from now on keep what they do with it.
func setup(places: PanelPlaces) -> void:
	_places = places
	var kept := places.of(id)
	if not kept.is_empty() and not kept.has("at"):   # an older file kept only whether it was shown
		visible = bool(kept.get("shown", true))
	elif not kept.is_empty():
		at = JsonFile.vec(kept["at"])
		size = JsonFile.vec(kept["size"])
		visible = kept["shown"]
		_slider.set_value_no_signal(1.0 + FAINTEST - float(kept["solid"]))
		_fade(_slider.value)
		locked = bool(kept.get("locked", false))
		_sized_by_player = true
		_open_height = size.y
		if bool(kept.get("folded", false)):
			_open_height = float(kept.get("open_height", size.y))
			fold_to(true, false)
			_open_width = float(kept.get("open_width", size.x))
		if _held.has_method("_take"):
			_held.call("_take", kept.get("holds", {}))
	_lay_out()


## Show or hide the panel, as the player asks.
func turn(on: bool) -> void:
	var was := visible
	visible = on
	if on:
		move_to_front()
	_keep()
	if was != on:
		shown_changed.emit(on)


## Fold the panel to its bar, or open it again.
func fold_to(on: bool, keep_it := true) -> void:
	if on == folded:
		return
	folded = on
	if on:
		_open_height = size.y
		_open_width = size.x
		size.y = BAR_HEIGHT
		size.x = minf(size.x, FOLDED_WIDE)
	else:
		size.y = maxf(_open_height, smallest.y)
		size.x = maxf(_open_width, smallest.x) if _open_width > 0.0 else size.x
	(_scroll if _scroll != null else _held).visible = not on
	_body.visible = bar_always
	_grip.visible = not on and _bar.visible
	if _fold_icon != null:
		_fold_icon.set_shape("unfold" if on else "fold")
	_lay_out()
	if keep_it:
		_keep()


## Back to where and how big it was made, solid, unlocked and open.
func put_back() -> void:
	fold_to(false, false)
	locked = false
	at = starts_at
	size = starts_size
	if starts_size.y <= 0.0:
		size.y = _fitting_height()
	_sized_by_player = false
	_slider.set_value_no_signal(FAINTEST)
	_fade(_slider.value)
	_lay_out()
	_keep()


## Move the panel so its top left corner is at a point on the screen, as near as the screen allows.
func move_to(top_left: Vector2) -> void:
	var room := _room()
	at = Vector2(_share(top_left.x - EDGE, room.x), _share(top_left.y - EDGE - top_room, room.y))
	_lay_out()


## Make the panel this big, as near as its smallest size and the screen allow. Its top left corner stays put.
func resize_to(new_size: Vector2) -> void:
	var corner := position
	var screen := get_viewport_rect().size
	size = new_size.clamp(smallest, (screen - corner - Vector2(EDGE, EDGE)).max(smallest))
	size.y = minf(size.y, maxf(screen.y - top_room - 2.0 * EDGE, smallest.y))
	_open_height = size.y
	move_to(corner)


# The bar and the grip of a map show while the mouse is over the panel, and for as long as one of them is held.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_visible_in_tree():
		var over: bool = get_global_rect().has_point(event.position)
		if over != _hovered or _moving or _resizing != Vector2.ZERO:
			_hovered = over
			_show_handles(bar_always or _moving or _resizing != Vector2.ZERO or over)


func _show_handles(on: bool) -> void:
	_bar.visible = on
	_grip.visible = on and not folded


func _bar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.double_click:
			fold_to(not folded)
			return
		_moving = event.pressed and not locked
		if event.pressed:
			move_to_front()
		if not event.pressed:
			_keep()
	elif event is InputEventMouseMotion and _moving:
		_drag_to(position + event.relative)


# Move with the mouse, snapping to the screen's edges and to the other panels' edges near by.
func _drag_to(top_left: Vector2) -> void:
	var screen := get_viewport_rect().size
	var lines_x: Array[float] = [EDGE, screen.x - EDGE]
	var lines_y: Array[float] = [EDGE + top_room, screen.y - EDGE]
	for other in _neighbours():
		var r := other.get_rect()
		lines_x.append_array([r.position.x, r.end.x, r.position.x - 6.0, r.end.x + 6.0])
		lines_y.append_array([r.position.y, r.end.y, r.position.y - 6.0, r.end.y + 6.0])
	top_left.x = _snapped(top_left.x, size.x, lines_x)
	top_left.y = _snapped(top_left.y, size.y, lines_y)
	move_to(top_left)


static func _snapped(start: float, length: float, lines: Array[float]) -> float:
	var best := SNAP
	var to := start
	for line in lines:
		if absf(start - line) < best:
			best = absf(start - line)
			to = line
		if absf(start + length - line) < best:
			best = absf(start + length - line)
			to = line - length
	return to


func _neighbours() -> Array[FloatingPanel]:
	var found: Array[FloatingPanel] = []
	if get_parent() == null:
		return found
	for other in get_parent().get_children():
		if other != self and other is FloatingPanel and other.visible:
			found.append(other)
	return found


func _size_input(event: InputEvent, way: Vector2) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_resizing = way if event.pressed and not locked and not folded else Vector2.ZERO
		if not event.pressed:
			_keep()
	elif event is InputEventMouseMotion and _resizing != Vector2.ZERO:
		_sized_by_player = true
		resize_to(size + event.relative * _resizing)


# The slider runs from solid on the left to faint on the right.
func _fade(slid_to: float) -> void:
	solid = 1.0 + FAINTEST - slid_to
	_held.modulate.a = solid
	_body.self_modulate.a = solid


func _draw_grip() -> void:
	for n in 3:
		var inset := 6.0 + n * 5.0
		_grip.draw_line(Vector2(GRIP - 3.0, inset), Vector2(inset, GRIP - 3.0), Color(UiTheme.DIM, 0.8), 1.6, true)


func _fitting_height() -> float:
	var held := _held.get_combined_minimum_size().y
	return held + (BAR_HEIGHT + 18.0 if bar_always else 0.0)


func _fit_to_held() -> void:
	if folded:
		return
	if _sized_by_player:   # sized by hand it keeps its size, but never hides what it holds: it grows to show it all
		if _fitting_height() <= size.y + 0.5:
			return
	size.y = _fitting_height()
	_open_height = size.y
	_lay_out()


# Fit the panel on the screen where `at` says, whatever size the screen is now.
func _lay_out() -> void:
	var screen := get_viewport_rect().size
	var least := Vector2(minf(smallest.x, FOLDED_WIDE) if folded else smallest.x, BAR_HEIGHT if folded else smallest.y)
	if not folded and _held != null:   # never narrower than what it holds: nothing runs off its side
		least.x = maxf(least.x, _held.get_combined_minimum_size().x + (28.0 if bar_always else 0.0))
	size = size.clamp(least, (screen - Vector2(EDGE, EDGE) * 2.0 - Vector2(0.0, top_room)).max(least))
	var room := _room()
	position = Vector2(EDGE + at.x * room.x, EDGE + top_room + at.y * room.y)


# How far the panel's top left corner can go across and down.
func _room() -> Vector2:
	return (get_viewport_rect().size - size - Vector2(EDGE, EDGE) * 2.0 - Vector2(0.0, top_room)).max(Vector2.ZERO)


static func _share(offset: float, room: float) -> float:
	return 0.0 if room <= 0.0 else clampf(offset / room, 0.0, 1.0)


func _keep() -> void:
	if _places == null:
		return
	var kept := { "at": [at.x, at.y], "size": [size.x, size.y], "solid": solid, "shown": visible, "folded": folded, "locked": locked }
	if folded:
		kept["open_height"] = _open_height
		kept["open_width"] = _open_width
	if _held.has_method("_kept"):
		kept["holds"] = _held.call("_kept")
	_places.keep(id, kept)
