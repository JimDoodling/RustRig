class_name RouteEditing
extends RefCounted
## The hand that changes a route on a map (MapView) with the mouse, the way a drawing program's pen changes
## a line. Press on the route and drag: a waypoint is made there and goes with the mouse, the route bending
## smoothly through it. Drag a waypoint to move it. Click a waypoint and its two knobs show: drag a knob to
## bend the route through the waypoint (the other knob turns to stay in line; with Shift it is left alone).
## Right-click a waypoint to take it out. Click the land to carry the route on to there.
##
## The changes are made to a copy of the route, which the map draws meanwhile, and the copy is handed
## over when the mouse lets go. Whoever owns the route says how much of it can be changed (on a drive,
## what lies ahead of the rig): see `change_from` and `change_to`.

signal told(line: String)   # something for the player to read

enum { NOTHING, POINT, KNOB_IN, KNOB_OUT, LINE, LAND }

const GRAB := 11.0          # pixels from a waypoint, a knob or the route within which a press takes hold of it
const KNOB := 4.5           # pixels from the middle of a knob to its sides
const INK := Color(0.98, 0.96, 0.9)
const CASING := Color(0.08, 0.08, 0.1, 0.85)
const ONLY_AHEAD := "The way can only be changed ahead of the rig"

var chosen := -1            # the waypoint whose knobs are shown, by its number in the route as it stands; -1 for none
var rig_km := -INF          # how far along the route nothing is offered to the mouse (the rig is there, on a drive)
var _view: MapView
var _route: Route           # the route as it stands
var _change_from: Callable  # () -> { route (a copy to change), fixed (its waypoint up to which nothing may change), cut_leg (-1, or the leg of the route that waypoint was put on to make it) ... }; empty if it cannot be changed now
var _change_to: Callable    # (that, changed) -> whether it was taken as the route
var _takes: Callable        # (lon, lat) -> whether a waypoint can be put there
var _change := {}           # the copy being changed, while the mouse has hold of something
var _held := NOTHING
var _point := -1            # the waypoint held, or whose knob is, by its number in the copy
var _fresh := false         # the waypoint held was made by this drag: it is kept smooth as it goes
var _corner := false        # the waypoint whose knob is held had no knobs when it was taken hold of
var _lead := Vector2.ZERO   # the way the route is heading where the change leaves it (east, north), when the change is to leave it smoothly
var _line_leg := 0          # where on the copy the route was pressed
var _line_km := 0.0
var _pressed_at := Vector2.ZERO
var _dragged := false
var _changed := false
var _hint := Vector2(INF, INF)   # where on the view the route can be taken hold of under the mouse


func _init(view: MapView, route: Route, change_from: Callable, change_to: Callable, takes: Callable) -> void:
	_view = view
	_route = route
	_change_from = change_from
	_change_to = change_to
	_takes = takes


## Whether the mouse has hold of something.
func holding() -> bool:
	return _held != NOTHING


## Whether the mouse has hold of a part of the route (a waypoint, a knob or the line), not the land.
func holds_route() -> bool:
	return _held != NOTHING and _held != LAND


## Let go of the land the mouse pressed on, leaving the map as it is: the press is the map's (to move it, or a click).
func drop() -> void:
	if _held == LAND:
		_held = NOTHING
		_change = {}


## The left button has gone down at a point of the view.
func press(at: Vector2) -> void:
	_held = NOTHING
	_dragged = false
	_changed = false
	_pressed_at = at
	_hint = Vector2(INF, INF)
	var change: Dictionary = _change_from.call()
	if change.is_empty():
		return
	var route: Route = change["route"]
	var fixed: int = change["fixed"]
	_change = change
	_lead = Vector2.ZERO
	if change["cut_leg"] >= 0:
		# where the change leaves the route was no waypoint: the changed way sets off the way the route was heading
		var leg := fixed - 1
		var before := route.place_on_leg(leg, maxf(route.leg_length_km(leg) - Route.HEADING_OVER_KM, 0.0))
		var heading := Route.off_km(before[0], before[1], route.lons[fixed], route.lats[fixed])
		_lead = Vector2(heading[0], heading[1]).normalized()
	var shown := _in_copy(chosen)
	if shown > fixed:
		for side in 2:
			var knob := _knob(route, shown, side)
			if not knob.is_empty() and at.distance_to(_view.place_on_screen(knob[0], knob[1])) <= GRAB:
				_held = KNOB_IN + side
				_point = shown
				var has := route.knobs(shown)
				_corner = has[0] == 0.0 and has[1] == 0.0 and has[2] == 0.0 and has[3] == 0.0
				return
	for n in range(route.waypoints() - 1, -1, -1):
		if at.distance_to(_view.place_on_screen(route.lons[n], route.lats[n])) <= GRAB:
			if n <= fixed:
				_let_go(ONLY_AHEAD)
				return
			_held = POINT
			_point = n
			_fresh = false
			return
	var place := _view.place_under(at)
	var near := _nearest(route, place, 0)
	if near[2] <= GRAB:
		if near[0] < fixed:
			_let_go(ONLY_AHEAD)
			return
		_held = LINE
		_line_leg = int(near[0])
		_line_km = near[1]
		return
	_held = LAND


## The mouse has moved with the left button down. `alone`: a knob moves by itself (Shift is down).
func drag(at: Vector2, alone: bool) -> void:
	if _held == NOTHING:
		return
	if not _dragged and at.distance_to(_pressed_at) <= MapView.DRAG_BEFORE_MOVING:
		return
	_dragged = true
	var route: Route = _change["route"]
	var place := _view.place_under(at)
	if _held == LINE:
		if _line_km <= 0.0 or _line_km >= route.leg_length_km(_line_leg):
			return
		_point = route.split(_line_leg, _line_km)
		_held = POINT
		_fresh = true
	if _held == POINT:
		if not _takes.call(place[0], place[1]):
			return   # (it waits at the shore)
		route.move(_point, place[0], place[1])
		if _fresh:
			var smooth := route.smooth_knobs(_point)
			route.set_knobs(_point, smooth[0], smooth[1], smooth[2], smooth[3])
		if _point == _change["fixed"] + 1:
			_lead_out(route)
		_changed = true
	elif _held == KNOB_IN or _held == KNOB_OUT:
		var side := _held - KNOB_IN
		var other := 1 - side
		var to := Route.off_km(route.lons[_point], route.lats[_point], place[0], place[1])
		var has := route.knobs(_point)
		has[2 * side] = to[0]
		has[2 * side + 1] = to[1]
		if not alone:
			var length := Vector2(has[2 * other], has[2 * other + 1]).length()
			if length == 0.0 and _corner:   # knobs drawn out of a corner come out both ways
				var smooth := route.smooth_knobs(_point)
				length = Vector2(smooth[2 * other], smooth[2 * other + 1]).length()
			var away := -Vector2(to[0], to[1]).normalized() * length
			has[2 * other] = away.x
			has[2 * other + 1] = away.y
		if _point == route.waypoints() - 1:   # nothing leaves the last waypoint
			has[2] = 0.0
			has[3] = 0.0
		route.set_knobs(_point, has[0], has[1], has[2], has[3])
		_changed = true
	_view.show_instead(route)


## The left button has come up.
func release(at: Vector2) -> void:
	if _held == NOTHING:
		return
	var route: Route = _change["route"]
	var picked := chosen
	if _held == LAND and not _dragged:
		var place := _view.place_under(at)
		if _takes.call(place[0], place[1]):
			route.add(place[0], place[1])
			_point = route.waypoints() - 1
			_changed = true
		else:
			told.emit("That is the sea")
	elif _held == POINT and not _dragged:
		picked = _in_route(_point)   # a click on a waypoint shows its knobs
	if _changed and _change_to.call(_change):
		picked = _point   # (the copy is the route now)
	chosen = picked
	_let_go()


## The right button has been clicked: the waypoint under it is taken out. Gives whether there was a
## waypoint under it (taken out or not).
func right_click(at: Vector2) -> bool:
	if _held != NOTHING:
		return false
	var change: Dictionary = _change_from.call()
	if change.is_empty():
		return false
	var route: Route = change["route"]
	for n in range(route.waypoints() - 1, -1, -1):
		if at.distance_to(_view.place_on_screen(route.lons[n], route.lats[n])) > GRAB:
			continue
		if n <= change["fixed"]:
			told.emit(ONLY_AHEAD)
		elif route.waypoints() <= 2:
			return false   # (the map screen takes the last place back instead)
		else:
			route.remove(n)
			_change = change
			_lead = Vector2.ZERO
			if _change_to.call(change):
				chosen = -1
			_change = {}
		return true
	return false


## The mouse is over a point of the view with no button down (far off the view: it has left).
func hover(at: Vector2) -> void:
	var hint := Vector2(INF, INF)
	if Rect2(Vector2.ZERO, _view.size).has_point(at):
		var place := _view.place_under(at)
		var near := _nearest(_route, place, 0)
		if near[2] <= GRAB and _route.km_at_waypoint(int(near[0])) + near[1] > rig_km:
			var on := _route.place_on_leg(int(near[0]), near[1])
			hint = _view.place_on_screen(on[0], on[1])
	if hint != _hint:
		_hint = hint
		_view.queue_redraw()


## The route has been changed by another hand: nothing is chosen any more.
func forget() -> void:
	chosen = -1
	_hint = Vector2(INF, INF)
	_let_go()


## Draw the chosen waypoint's knobs, and where the route can be taken hold of. Called by the view as it draws.
func draw() -> void:
	var route := _route
	var shown := chosen
	if not _change.is_empty() and _held != NOTHING:
		route = _change["route"]
		shown = _point if _held == POINT or _held == KNOB_IN or _held == KNOB_OUT else _in_copy(chosen)
	if _hint.x < INF and _held == NOTHING:
		_view.draw_circle(_hint, 6.0, CASING, false, 4.0, true)
		_view.draw_circle(_hint, 6.0, INK, false, 1.5, true)
	if shown < 0 or shown >= route.waypoints():
		return
	var at := _view.place_on_screen(route.lons[shown], route.lats[shown])
	var has := route.knobs(shown)
	for side in 2:
		var knob := _knob(route, shown, side)
		if knob.is_empty():
			continue
		var real := has[2 * side] != 0.0 or has[2 * side + 1] != 0.0
		var to := _view.place_on_screen(knob[0], knob[1])
		_view.draw_line(at, to, CASING, 4.0, true)
		_view.draw_line(at, to, INK, 1.5, true)
		var box := Rect2(to - Vector2(KNOB, KNOB), Vector2(KNOB, KNOB) * 2.0)
		_view.draw_rect(box.grow(1.5), CASING)
		if real:
			_view.draw_rect(box, INK)
		else:
			_view.draw_rect(box, INK, false, 1.5)   # a knob not yet drawn out is hollow
	_view.draw_circle(at, 9.0, CASING, false, 4.5, true)
	_view.draw_circle(at, 9.0, INK, false, 2.0, true)


# Where a waypoint's knob is on the map, [lon, lat]: where it is, or for a side with none, where it
# would be drawn out to (Route.smooth_knobs). Empty for a side that can have none (an end of the route).
func _knob(route: Route, waypoint: int, side: int) -> PackedFloat64Array:
	if (side == 0 and waypoint == 0) or (side == 1 and waypoint == route.waypoints() - 1):
		return PackedFloat64Array()
	var has := route.knobs(waypoint)
	if has[2 * side] == 0.0 and has[2 * side + 1] == 0.0:
		has = route.smooth_knobs(waypoint)
		if has[2 * side] == 0.0 and has[2 * side + 1] == 0.0:
			return PackedFloat64Array()
	return Route.off_from(route.lons[waypoint], route.lats[waypoint], has[2 * side], has[2 * side + 1])


# The part of a route nearest a place, from leg `first` on: [leg, km along it, pixels of the view away].
func _nearest(route: Route, place: PackedFloat64Array, first: int) -> PackedFloat64Array:
	var found := PackedFloat64Array([first, 0.0, INF])
	for leg in range(first, route.legs()):
		var near := route.nearest_on_leg(leg, place[0], place[1])
		if near[1] < found[2]:
			found = PackedFloat64Array([leg, near[0], near[1]])
	found[2] /= _view.km_per_pixel()
	return found


# The changed way sets off from where it leaves the route the way the route was heading there.
func _lead_out(route: Route) -> void:
	var fixed: int = _change["fixed"]
	if _lead == Vector2.ZERO or fixed + 1 >= route.waypoints():
		return
	var to := Route.off_km(route.lons[fixed], route.lats[fixed], route.lons[fixed + 1], route.lats[fixed + 1])
	var out := _lead * Vector2(to[0], to[1]).length() / 3.0
	var has := route.knobs(fixed)
	route.set_knobs(fixed, has[0], has[1], out.x, out.y)


# A waypoint of the route as it stands, by its number in the copy being changed (which may have one more), and back.
func _in_copy(waypoint: int) -> int:
	var cut: int = _change.get("cut_leg", -1)
	return waypoint + 1 if cut >= 0 and waypoint > cut else waypoint


func _in_route(waypoint: int) -> int:
	var cut: int = _change.get("cut_leg", -1)
	if cut < 0 or waypoint <= cut:
		return waypoint
	return -1 if waypoint == cut + 1 else waypoint - 1


func _let_go(why: String = "") -> void:
	_held = NOTHING
	_change = {}
	_view.show_instead(null)
	if why != "":
		told.emit(why)
