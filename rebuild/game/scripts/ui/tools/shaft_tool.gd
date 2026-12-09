class_name ShaftTool
extends GarageTool
## Draws the driveline: prop shafts from the gearbox to the wheels they turn. Click the engine, click tubes
## for any bends (each needs a tube to hang its bearing on), click the wheels. A click straight on the
## wheels runs a straight shaft. Joints go in where the shaft bends, and a transfer case is fitted when a
## second axle is driven.

var selected := -1            # the station whose shaft is picked out
var _drawing := false
var _bends := PackedVector2Array()
var _pointer := Vector2.ZERO


func title() -> String:
	return "Driveline"


func hint() -> String:
	return "Click wheels to run a shaft to them from the gearbox. For a shaft with bends click the engine first, then a tube for each bend, then the wheels. Click wheels that have a shaft to pick it out, Delete takes it off."


func press(at: Vector2) -> void:
	_pointer = at
	var model := garage.model
	var driveline := RigDriveline.new(model)
	if driveline.gearbox.is_empty():
		garage.say("There is no gearbox to run a shaft from. Put an engine on the rig first.")
		return
	var wheels := WheelTool.wheels_at(model, at)
	if _drawing:
		if wheels >= 0:
			_finish(wheels, driveline)
			return
		var on := model.nearest_on_tubes(at)
		if on["distance"] <= garage.reach() + model.tube_radius():
			_bends.append(on["at"])
			garage.redraw()
		else:
			garage.say("A bend needs a tube to hang its bearing on. Click a tube, or the wheels to finish.")
		return
	if wheels >= 0:
		if model.stations[wheels]["shaft"] != null:
			selected = wheels
		else:
			_bends.clear()
			_finish(wheels, driveline)
			return
	else:
		selected = -1
		for piece in model.fitted():
			if piece["of"] == driveline.gearbox["of"] and RigModel.rect_of(piece).has_point(at):
				_drawing = true
				_bends.clear()
	garage.refresh_panel()
	garage.redraw()


func hover(at: Vector2) -> void:
	_pointer = at
	if _drawing:
		garage.redraw()


func busy() -> bool:
	return _drawing or selected >= 0


func cancel() -> void:
	_drawing = false
	selected = -1
	garage.refresh_panel()
	garage.redraw()


func delete() -> void:
	if selected < 0:
		return
	garage.remember()
	garage.model.stations[selected]["shaft"] = null
	selected = -1
	garage.changed()
	garage.refresh_panel()


func fill_panel(into: VBoxContainer) -> void:
	var model := garage.model
	if selected >= model.stations.size() or (selected >= 0 and model.stations[selected]["shaft"] == null):
		selected = -1
	var driveline := RigDriveline.new(model)
	var names := model.station_names()
	var lines := PackedStringArray()
	var through := ", through the axle before them"
	if driveline.gearbox.is_empty():
		lines.append("No engine on the rig yet.")
	elif driveline.shafts.is_empty():
		lines.append("No shafts yet: the engine drives nothing.")
	for shaft in driveline.shafts:
		var why := garage.check.shafts[shaft["station"]]
		if why != "":
			lines.append("%s wheels: the shaft turns nothing, %s." % [names[shaft["station"]], why])
		elif shaft["part_time"]:
			lines.append("%s wheels: driven with the front drive in (F when driving)%s." % [names[shaft["station"]], through if shaft["through"] else ""])
		else:
			lines.append("%s wheels: always driven%s." % [names[shaft["station"]], through if shaft["through"] else ""])
	if driveline.crawl() > 0.0:
		lines.append("A transfer case is fitted: high, low and a crawl range of %s to 1 (L steps through them when driving)." % String.num(driveline.crawl(), 1))
	elif driveline.has_transfer_case():
		lines.append("%s shafts: a transfer case is fitted, and with it low range (L when driving)." % ("Two" if driveline.shafts.size() == 2 else "More than one"))
	elif driveline.shafts.size() == 1:
		lines.append("One shaft straight from the gearbox: no transfer case, no low range.")
	into.add_child(PanelKit.text(Label.new(), "\n".join(lines), 15, PanelKit.INK))
	if driveline.has_transfer_case():
		var cases := garage.model.transfer_cases()
		var fitted: String = driveline.transfer["id"]
		var case_names := PackedStringArray()
		for id in cases:
			var case := garage.model.catalog.part(id)
			case_names.append("%s   %d kg" % [case["name"], roundi(case["mass"])])
		into.add_child(PanelKit.line("Transfer case", 14, PanelKit.DIM))
		into.add_child(PanelKit.chooser(case_names, cases.find(fitted), func(at: int) -> void: fit_transfer_case(cases[at])))
		into.add_child(PanelKit.text(Label.new(), garage.model.catalog.part(fitted).get("about", ""), 13, PanelKit.DIM))
	if selected >= 0:
		into.add_child(PanelKit.button("Take the shaft to the %s wheels off (Delete)" % names[selected].to_lower(), delete))


## Fit another transfer case in place of the one on the gearbox.
func fit_transfer_case(id: String) -> void:
	garage.remember()
	garage.model.transfer_case = id
	garage.changed()
	garage.refresh_panel.call_deferred()


func draw(marks: GarageMarks) -> void:
	var model := garage.model
	var driveline := RigDriveline.new(model)
	if driveline.gearbox.is_empty():
		return
	for shaft in driveline.shafts:
		var station: int = shaft["station"]
		var colour := GarageMarks.GOOD if garage.check.shafts[station] == "" else GarageMarks.BAD
		marks.path(shaft["path"], Color(colour, 1.0 if station == selected else 0.5), 4.0 if station == selected else 2.0)
		for joint: Vector2 in shaft["path"]:
			marks.ring(joint, 6.0, colour, 1.5)
	for i in model.stations.size():
		if model.stations[i]["shaft"] == null:
			marks.ring(model.stations[i]["hub"], 6.0, Color(GarageMarks.INK, 0.55), 1.5)
	var output := driveline.gearbox_output()
	if not _drawing:
		if driveline.shafts.is_empty():
			marks.ring(output, 8.0, GarageMarks.WARN)
			marks.label(output, "shafts start here: click the wheels to drive", GarageMarks.WARN)
		return
	var drawn := PackedVector2Array([output])
	drawn.append_array(_bends)
	drawn.append(_pointer)
	marks.path(drawn, GarageMarks.WARN, 3.0)
	for bend in _bends:
		marks.ring(bend, 6.0, GarageMarks.WARN)
	marks.label(_pointer, "click a tube for a bend, the wheels to finish", GarageMarks.WARN)


func _finish(station: int, driveline: RigDriveline) -> void:
	var model := garage.model
	# with a transfer case every axle can be driven: the ones past the first two through the axle before them
	if model.stations[station]["shaft"] == null and not model.shafted().is_empty() and not driveline.gearbox["def"].has("transfer_case"):
		garage.say("This gearbox has one output: one axle can be driven.")
		return
	garage.remember()
	model.stations[station]["shaft"] = _bends.duplicate()
	model.settle("stations", station, "shaft")
	_drawing = false
	selected = station
	garage.changed()
	garage.refresh_panel()
	if garage.check.shafts[station] != "":
		garage.say("That shaft turns nothing: %s." % garage.check.shafts[station])
