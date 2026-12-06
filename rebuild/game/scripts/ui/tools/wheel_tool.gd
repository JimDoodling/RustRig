class_name WheelTool
extends GarageTool
## Hangs wheels on the rig, three clicks a pair: where the wheels go, where their swinging arm is hinged
## (on a tube), where the top of their coilover is bolted (on a tube). Click wheels that are there to
## change them.

const HANDLES: Array[String] = ["shock_top", "arm_pivot", "hub"]

var selected := -1
var _placing := 0           # 0: not placing. 1: the hub is down, the arm's pivot is next. 2: the coilover's top mount is next.
var _hub := Vector2.ZERO
var _pivot := Vector2.ZERO
var _grabbed := ""          # which of the selected station's three points is being dragged
var _grab_offset := Vector2.ZERO
var _press_at := Vector2.ZERO
var _moved := false
var _pointer := Vector2.ZERO
var _ride_value: Label


func title() -> String:
	return "Wheels"


func hint() -> String:
	return "Three clicks: where the wheels go, then where their arm is hinged on a tube, then where the top of their coilover is bolted on a tube. Click wheels that are there to change them, drag their three points to move them. Right-click lets go."


func press(at: Vector2) -> void:
	_pointer = at
	var model := garage.model
	if _placing == 1:
		var on := _on_tube(at)
		if on == Vector2.INF:
			garage.say("The arm's hinge has to be on a tube.")
			return
		_pivot = on
		_placing = 2
		garage.redraw()
		return
	if _placing == 2:
		var on := _on_tube(at)
		if on == Vector2.INF:
			garage.say("The top of the coilover has to be on a tube.")
			return
		garage.remember()
		selected = model.add_station(_hub, _pivot, on)
		_placing = 0
		garage.changed()
		garage.refresh_panel()
		if garage.check.stations[selected] != "":
			garage.say("Not held on: %s." % garage.check.stations[selected])
		return
	if selected >= 0:
		for handle in HANDLES:
			if model.stations[selected][handle].distance_to(at) <= garage.reach():
				_grab(handle, at)
				return
	var wheels := wheels_at(garage.model, at)
	if wheels >= 0:
		selected = wheels
		_grab("hub", at)
	else:
		selected = -1
		_hub = at
		_placing = 1
	garage.refresh_panel()
	garage.redraw()


func drag(at: Vector2) -> void:
	_pointer = at
	if _grabbed == "":
		return
	if not _moved:
		if at.distance_to(_press_at) < garage.reach() * 0.3:
			return
		_moved = true
		garage.remember()
	garage.model.stations[selected][_grabbed] = at + _grab_offset
	garage.changed()


func release(_at: Vector2) -> void:
	if _grabbed != "" and _grabbed != "hub" and _moved:  # a mount let go near a tube is welded to it
		var on := _on_tube(garage.model.stations[selected][_grabbed])
		if on != Vector2.INF:
			garage.model.stations[selected][_grabbed] = on
			garage.changed()
	if _moved:
		garage.refresh_panel()
	_grabbed = ""
	_moved = false


func hover(at: Vector2) -> void:
	_pointer = at
	garage.redraw()


func busy() -> bool:
	return _placing > 0 or selected >= 0


func cancel() -> void:
	_placing = 0
	selected = -1
	garage.refresh_panel()
	garage.redraw()


func delete() -> void:
	if selected < 0:
		return
	garage.remember()
	garage.model.remove_station(selected)
	selected = -1
	garage.changed()
	garage.refresh_panel()


func fill_panel(into: VBoxContainer) -> void:
	var model := garage.model
	if selected >= model.stations.size():
		selected = -1
	if selected < 0:
		return
	var station := model.stations[selected]
	var why := garage.check.stations[selected]
	into.add_child(PanelKit.text(Label.new(), "%s wheels" % model.station_names()[selected], 19, PanelKit.INK))
	if why != "":
		into.add_child(PanelKit.text(Label.new(), "Not held on: %s." % why, 15, PanelKit.AMBER))
	else:
		var travel := SpringFit.travel(model, selected)
		into.add_child(PanelKit.text(Label.new(), "From where they are drawn the wheels can move %d cm up and %d cm down." % [roundi(travel["up"] * 100.0), roundi(travel["down"] * 100.0)], 15, PanelKit.INK))

	var row := PanelKit.row()
	into.add_child(row)
	row.add_child(PanelKit.line("Ride", 15, PanelKit.INK))
	var ride := HSlider.new()
	ride.min_value = 0.8
	ride.max_value = 2.0
	ride.step = 0.05
	ride.set_value_no_signal(station["ride_hz"])
	ride.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ride.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ride.focus_mode = Control.FOCUS_NONE
	ride.drag_started.connect(garage.remember)
	ride.value_changed.connect(_set_ride)
	row.add_child(ride)
	_ride_value = PanelKit.line("", 15, PanelKit.AMBER)
	_ride_value.custom_minimum_size.x = 130.0
	row.add_child(_ride_value)
	_show_ride()
	into.add_child(PanelKit.text(Label.new(), "How many times a second the rig bounces on these springs. Soft soaks up bumps and wallows; firm holds the rig steady and shakes it. Either way the springs are wound so the rig stands as you drew it.", 13, PanelKit.DIM))

	var handbrake := CheckBox.new()
	handbrake.text = "The handbrake works on these wheels"
	handbrake.focus_mode = Control.FOCUS_NONE
	handbrake.set_pressed_no_signal(station["handbrake"])
	handbrake.toggled.connect(_set_handbrake)
	into.add_child(handbrake)
	into.add_child(PanelKit.button("Take these wheels off (Delete)", delete))


func draw(marks: GarageMarks) -> void:
	var model := garage.model
	for i in model.stations.size():
		if i != selected:
			marks.ring(model.stations[i]["hub"], 6.0, Color(GarageMarks.INK, 0.55), 1.5)
	if selected >= 0 and selected < model.stations.size():
		var station := model.stations[selected]
		var colour := GarageMarks.GOOD if garage.check.stations[selected] == "" else GarageMarks.BAD
		marks.line(station["arm_pivot"], station["hub"], colour)
		marks.line(model.shock_bottom(selected), station["shock_top"], colour)
		for handle in HANDLES:
			marks.ring(station[handle], 8.0, colour)
	if _placing == 0:
		return
	var tyre := model.catalog.tyre(model.catalog.ids("tyres")[0])
	var shock := model.catalog.coilover(model.catalog.ids("coilovers")[0])
	marks.circle(_hub, tyre["radius"], GarageMarks.WARN)
	marks.dot(_hub, 4.0, GarageMarks.WARN)
	var on := _on_tube(_pointer)
	var to := _pointer if on == Vector2.INF else on
	if _placing == 1:
		marks.line(_hub, to, GarageMarks.WARN if on != Vector2.INF else GarageMarks.BAD)
		marks.label(to, "the arm's hinge: click a tube", GarageMarks.WARN)
	else:
		marks.line(_hub, _pivot, GarageMarks.WARN)
		marks.dot(_pivot, 5.0, GarageMarks.WARN)
		var bottom := _pivot + (_hub - _pivot) * 0.78
		var length := bottom.distance_to(to)
		var fits: bool = on != Vector2.INF and length <= shock["extended"] and length >= shock["compressed"] + shock["bump_stop"]
		marks.line(bottom, to, GarageMarks.GOOD if fits else GarageMarks.BAD, 3.0)
		marks.label(to, "coilover %.2f m (it fits %.2f to %.2f): click a tube" % [length, shock["compressed"] + shock["bump_stop"], shock["extended"]], GarageMarks.GOOD if fits else GarageMarks.BAD)


## The station whose wheels are under a point, or -1.
static func wheels_at(model: RigModel, at: Vector2) -> int:
	for i in model.stations.size():
		if model.stations[i]["hub"].distance_to(at) <= model.tyre_of(i)["radius"]:
			return i
	return -1


func _grab(handle: String, at: Vector2) -> void:
	_grabbed = handle
	_grab_offset = garage.model.stations[selected][handle] - at
	_press_at = at
	_moved = false


# The spot on a tube under a point, or Vector2.INF if there is no tube there.
func _on_tube(at: Vector2) -> Vector2:
	var on := garage.model.nearest_on_tubes(at)
	return on["at"] if on["distance"] <= garage.reach() + garage.model.tube_radius() else Vector2.INF


func _set_ride(value: float) -> void:
	var station := garage.model.stations[selected]
	station["ride_hz"] = value
	station["springs"] = {}
	garage.changed()
	_show_ride()


func _show_ride() -> void:
	var station := garage.model.stations[selected]
	if station["springs"].is_empty():
		_ride_value.text = "%.2f a second" % station["ride_hz"]
	else:
		_ride_value.text = "as it came"


func _set_handbrake(on: bool) -> void:
	garage.remember()
	garage.model.stations[selected]["handbrake"] = on
	garage.changed()
