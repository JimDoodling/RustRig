class_name WheelTool
extends GarageTool
## Hangs wheels on the rig, three clicks a pair: where the wheels go, where their swinging arm is hinged
## (on a tube), where the top of their coilover is bolted (on a tube). Click wheels that are there to
## change them. The crawler track is here too: its sprocket, idler and rollers are put on, picked and dragged
## (by a PartTool kept for the track's parts alone), and its tension, links and idler arm are set.

const HANDLES: Array[String] = ["shock_top", "arm_pivot", "hub"]
const HANDBRAKE_MOST := 12000.0   # N m on the pair of wheels; the buggy's wheels lock on dry ground at about 8000
const HANDBRAKE_STEP := 500.0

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
var _tyre := ""             # what new wheels are hung on: the kinds last chosen or last looked at
var _coilover := ""
var _rim := ""
var _handbrake_value: Label
var track_parts: PartTool   # the track's sprocket, idler and rollers
var _on_parts := false      # the press that is being dragged went to the track's parts


func _init(owner: Garage) -> void:
	super(owner)
	track_parts = PartTool.new(owner)
	track_parts.tracks = true


func title() -> String:
	return "Wheels & tracks"


func hint() -> String:
	return "Three clicks hang wheels: where they go, their arm's hinge on a tube, their coilover's top on a tube. Click wheels to change them or drag their points. The crawler track is below. Right-click lets go."


func press(at: Vector2) -> void:
	_pointer = at
	var model := garage.model
	_on_parts = false
	# a track part in hand, the idler's arm points, or a track part clicked (when not hanging wheels): the track's
	if _placing == 0 and (track_parts._carrying != "" or track_parts._arm_handle_at(at) != "" or (wheels_at(model, at) < 0 and not _on_handle(at) and track_parts._part_at(at) >= 0)):
		_on_parts = true
		selected = -1
		track_parts.press(at)
		return
	if track_parts.selected >= 0:   # anything else clicked lets go of the track part
		track_parts.selected = -1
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
		selected = model.add_station(_hub, _pivot, on, _tyre, _coilover, _rim)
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
	if _on_parts:
		track_parts.drag(at)
		return
	if _grabbed == "":
		return
	if not _moved:
		if at.distance_to(_press_at) < garage.reach() * 0.3:
			return
		_moved = true
		garage.remember()
	garage.model.stations[selected][_grabbed] = at + _grab_offset
	garage.model.settle("stations", selected, _grabbed)
	garage.changed()


func release(_at: Vector2) -> void:
	if _on_parts:
		track_parts.release(_at)
		_on_parts = false
		return
	if _grabbed != "" and _grabbed != "hub" and _moved:  # a mount let go near a tube is welded to it
		var on := _on_tube(garage.model.stations[selected][_grabbed])
		if on != Vector2.INF:
			garage.model.stations[selected][_grabbed] = on
			garage.model.settle("stations", selected, _grabbed)
			garage.changed()
	if _moved:
		garage.refresh_panel()
	_grabbed = ""
	_moved = false


func hover(at: Vector2) -> void:
	_pointer = at
	track_parts.hover(at)
	garage.redraw()


func mouse_up(at: Vector2, over_rig: bool) -> void:
	track_parts.mouse_up(at, over_rig)


func key(keycode: Key) -> bool:
	return track_parts.key(keycode) if track_parts.busy() else false


func busy() -> bool:
	return _placing > 0 or selected >= 0 or track_parts.busy()


func cancel() -> void:
	_placing = 0
	selected = -1
	track_parts._put_down()
	track_parts.selected = -1
	garage.refresh_panel()
	garage.redraw()


func delete() -> void:
	if track_parts.selected >= 0:
		track_parts.delete()
		return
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
	if selected < 0:   # nothing picked, or a track part: the crawler track's section
		track_parts.fill_panel(into)
		return
	var station := model.stations[selected]
	var why := garage.check.stations[selected]
	_tyre = station["tyre"]
	_coilover = station["coilover"]
	_rim = station["rim"]
	into.add_child(PanelKit.text(Label.new(), "%s wheels" % model.station_names()[selected], 19, PanelKit.INK))
	if why != "":
		into.add_child(PanelKit.text(Label.new(), "Not held on: %s." % why, 15, PanelKit.AMBER))
	else:
		var travel := SpringFit.travel(model, selected)
		into.add_child(PanelKit.text(Label.new(), "From where they are drawn the wheels can move %d cm up and %d cm down." % [roundi(travel["up"] * 100.0), roundi(travel["down"] * 100.0)], 15, PanelKit.INK))

	var track := RigTrack.of(model)
	if not track.is_empty() and track["stations"].has(selected):
		into.add_child(PanelKit.text(Label.new(), "These are road wheels under the crawler track: they roll on its links, and the sprocket drives the track. Road wheels (the last tyres in the list) suit it best. Click off the wheels for the track's own settings.", 14, PanelKit.INK))
	_pod_choice(into)
	var pod := TrackPods.of(model, selected)
	if pod.is_empty():
		_choice(into, "Tyres", "tyres", "tyre")
		into.add_child(PanelKit.text(Label.new(), model.tyre_of(selected).get("about", ""), 13, PanelKit.DIM))
		_choice(into, "Rims", "rims", "rim")
		into.add_child(PanelKit.text(Label.new(), "%s Each wheel weighs %d kg with its tyre." % [model.rim_of(selected).get("about", ""), roundi(model.wheel_mass(selected))], 13, PanelKit.DIM))
		PaintRows.add(into, garage, "Rim paint", station["rim_paint"], "Stock colour", station["rim_wear"], _set_rim_paint, _set_rim_wear)
		_grip_choice(into)
	else:
		into.add_child(PanelKit.text(Label.new(), "%s Each pod weighs %d kg with its sprocket; the hub stands %d cm off the ground on it. Its tyres and rims go back on when the pods come off." % [pod.get("about", ""), roundi(TrackPods.side_mass(pod)), roundi(TrackPods.hub_height(pod) * 100.0)], 13, PanelKit.DIM))
	_choice(into, "Coilovers", "coilovers", "coilover")
	into.add_child(PanelKit.text(Label.new(), model.coilover_of(selected).get("about", ""), 13, PanelKit.DIM))

	var gears := catalog_gears()
	var gear_names := PackedStringArray()
	for id in gears:
		gear_names.append(model.catalog.entry("axle_gears", id)["name"])
	var gear_row := PanelKit.row()
	into.add_child(gear_row)
	var gear_name := PanelKit.line("Axle gears", 15, PanelKit.INK)
	gear_name.custom_minimum_size.x = 84.0
	gear_row.add_child(gear_name)
	gear_row.add_child(PanelKit.chooser(gear_names, gears.find(model.gears_of(selected)), func(at: int) -> void: fit_gears(gears[at])))
	into.add_child(PanelKit.text(Label.new(), model.catalog.entry("axle_gears", model.gears_of(selected)).get("about", ""), 13, PanelKit.DIM))

	var row := PanelKit.row()
	into.add_child(row)
	row.add_child(PanelKit.line("Ride", 15, PanelKit.INK))
	var ride := PanelKit.slider(0.8, 2.0, 0.05, station["ride_hz"])
	ride.drag_started.connect(garage.remember)
	ride.value_changed.connect(_set_ride)
	row.add_child(ride)
	_ride_value = PanelKit.line("", 15, PanelKit.AMBER)
	_ride_value.custom_minimum_size.x = 130.0
	row.add_child(_ride_value)
	_show_ride()
	into.add_child(PanelKit.text(Label.new(), "Bounces a second on these springs. Low is soft and wallows, high is firm and shakes. The rig stands as drawn either way.", 13, PanelKit.DIM))

	row = PanelKit.row()
	into.add_child(row)
	row.add_child(PanelKit.line("Handbrake", 15, PanelKit.INK))
	var handbrake := PanelKit.slider(0.0, HANDBRAKE_MOST, HANDBRAKE_STEP, station["handbrake_nm"])
	handbrake.drag_started.connect(garage.remember)
	handbrake.value_changed.connect(_set_handbrake)
	row.add_child(handbrake)
	_handbrake_value = PanelKit.line("", 15, PanelKit.AMBER)
	_handbrake_value.custom_minimum_size.x = 130.0
	row.add_child(_handbrake_value)
	_show_handbrake()
	into.add_child(PanelKit.text(Label.new(), "How hard Space clamps these wheels. Far left is off. Once they lock, more does nothing.", 13, PanelKit.DIM))
	into.add_child(PanelKit.button("Take these wheels off (Delete)", delete))


func draw(marks: GarageMarks) -> void:
	var model := garage.model
	track_parts.draw(marks)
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
	var tyre := model.catalog.tyre(_tyre if _tyre != "" else model.catalog.ids("tyres")[0])
	var shock := model.catalog.coilover(_coilover if _coilover != "" else model.catalog.ids("coilovers")[0])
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


# Is a point on one of the picked wheels' three points?
func _on_handle(at: Vector2) -> bool:
	if selected < 0 or selected >= garage.model.stations.size():
		return false
	for handle in HANDLES:
		if garage.model.stations[selected][handle].distance_to(at) <= garage.reach():
			return true
	return false


func _grab(handle: String, at: Vector2) -> void:
	_grabbed = handle
	_grab_offset = garage.model.stations[selected][handle] - at
	_press_at = at
	_moved = false


# The spot on a tube under a point, or Vector2.INF if there is no tube there.
func _on_tube(at: Vector2) -> Vector2:
	var on := garage.model.nearest_on_tubes(at)
	return on["at"] if on["distance"] <= garage.reach() + garage.model.tube_radius() else Vector2.INF


# A row that picks which thing from a shelf of the catalogue the selected wheels have, under `key`.
func _choice(into: VBoxContainer, label: String, shelf: String, key: String) -> void:
	var catalog := garage.model.catalog
	var ids := catalog.ids(shelf)
	var names := PackedStringArray()
	for id in ids:
		names.append(catalog.entry(shelf, id)["name"])
	var row := PanelKit.row()
	into.add_child(row)
	var name := PanelKit.line(label, 15, PanelKit.INK)
	name.custom_minimum_size.x = 84.0
	row.add_child(name)
	row.add_child(PanelKit.chooser(names, ids.find(garage.model.stations[selected][key]), func(at: int) -> void:
		garage.remember()
		garage.model.stations[selected][key] = ids[at]
		garage.changed()
		garage.refresh_panel.call_deferred()))


# A row that puts studs or snow chains on the selected wheels' tyres, or takes them off.
func _grip_choice(into: VBoxContainer) -> void:
	var model := garage.model
	var ids := PackedStringArray([""])
	var names := PackedStringArray(["None: bare rubber"])
	for id in model.catalog.ids(RigModel.GRIPS):
		if id != "about":
			ids.append(id)
			names.append(model.catalog.entry(RigModel.GRIPS, id)["name"])
	var row := PanelKit.row()
	into.add_child(row)
	var name := PanelKit.line("On ice", 15, PanelKit.INK)
	name.custom_minimum_size.x = 84.0
	row.add_child(name)
	row.add_child(PanelKit.chooser(names, maxi(ids.find(model.stations[selected].get("grip", "")), 0), func(at: int) -> void:
		garage.remember()
		model.stations[selected]["grip"] = ids[at]
		garage.changed()
		garage.refresh_panel.call_deferred()))
	var grip := model.grip_of(selected)
	if not grip.is_empty():
		into.add_child(PanelKit.text(Label.new(), "%s Adds %s kg to each wheel." % [grip["about"], str(grip["mass"])], 13, PanelKit.DIM))


# A row that puts track pods on the selected wheels' hubs in place of their tyres, or takes them off.
func _pod_choice(into: VBoxContainer) -> void:
	var model := garage.model
	var ids := PackedStringArray([""])
	var names := PackedStringArray(["None: tyres and rims"])
	for id in TrackPods.ids(model.catalog):
		ids.append(id)
		names.append(model.catalog.entry(TrackPods.SHELF, id)["name"])
	var row := PanelKit.row()
	into.add_child(row)
	var name := PanelKit.line("Track pods", 15, PanelKit.INK)
	name.custom_minimum_size.x = 84.0
	row.add_child(name)
	row.add_child(PanelKit.chooser(names, ids.find(model.stations[selected].get("pod", "")), func(at: int) -> void: fit_pods(ids[at])))


## Put track pods on the selected wheels' hubs (or take them off with ""), the bottom of what they stand on where it was.
func fit_pods(id: String) -> void:
	garage.remember()
	TrackPods.fit(garage.model, selected, id)
	garage.changed()
	garage.refresh_panel.call_deferred()


func catalog_gears() -> PackedStringArray:
	return garage.model.catalog.ids("axle_gears")


## Give the wheels picked out another ring and pinion.
func fit_gears(id: String) -> void:
	garage.remember()
	garage.model.stations[selected]["final_drive"] = garage.model.catalog.entry("axle_gears", id)["ratio"]
	garage.changed()
	garage.refresh_panel.call_deferred()


func _set_ride(value: float) -> void:
	var station := garage.model.stations[selected]
	station["ride_hz"] = value
	garage.changed()
	_show_ride()


func _set_rim_paint(colour: String) -> void:
	garage.model.stations[selected]["rim_paint"] = colour
	garage.changed()


func _set_rim_wear(wear: float) -> void:
	garage.model.stations[selected]["rim_wear"] = wear
	garage.changed()


func _show_ride() -> void:
	_ride_value.text = "%.2f a second" % garage.model.stations[selected]["ride_hz"]


func _set_handbrake(value: float) -> void:
	garage.model.stations[selected]["handbrake_nm"] = value
	garage.changed()
	_show_handbrake()


func _show_handbrake() -> void:
	var clamp: float = garage.model.stations[selected]["handbrake_nm"]
	_handbrake_value.text = "off" if clamp <= 0.0 else "%d N m" % roundi(clamp)
