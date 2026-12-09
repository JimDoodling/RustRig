class_name PanelTool
extends GarageTool
## Cuts panels from sheet: click round an outline, point by point, and click the first point again to
## close it. A panel can then be dragged about, its points moved, painted, rusted and stencilled.

const STENCIL_SIZES := Vector2(0.08, 1.2)   # m across: the smallest and largest a stencil can be sprayed

var selected := -1            # the panel picked out
var stencil := -1             # the stencil picked out on that panel
var _outline := PackedVector2Array()   # the points put down so far of a panel being cut
var _stamp := ""              # the stencil in hand, to be sprayed where the panel is next clicked
var _stamp_colour := "f2efe6"
var _grabbed := ""            # what is being dragged: "point", "stencil" or "panel"
var _grab_point := -1
var _grab_last := Vector2.ZERO
var _press_at := Vector2.ZERO
var _moved := false
var _pointer := Vector2.ZERO


func title() -> String:
	return "Panels"


func hint() -> String:
	return "Click round the outline of a panel, point by point; click the first point again (or press Enter) to cut it. Click a panel to pick it out, drag it to move it, drag its points to reshape it, click an edge for a new point. Delete takes off what is picked out."


func press(at: Vector2) -> void:
	_pointer = at
	var model := garage.model
	if _stamp != "":
		if selected < 0 or not Geometry2D.is_point_in_polygon(at, model.panels[selected]["points"]):
			garage.say("Click on the panel that is picked out to spray it there.")
			return
		garage.remember()
		var stuck: Array = model.panels[selected]["stickers"]
		stuck.append({ "art": _stamp, "at": at, "size": 0.3, "turn": 0.0, "colour": _stamp_colour })
		model.settle("panels", selected)
		stencil = stuck.size() - 1
		_stamp = ""
		garage.changed()
		garage.refresh_panel()
		return
	if not _outline.is_empty():
		if _outline.size() >= 3 and at.distance_to(_outline[0]) <= garage.reach():
			_cut()
		elif _outline.size() >= RigModel.PANEL_MOST_POINTS:
			garage.say("That is as many points as a panel can have. Click the first one to close it.")
		elif at.distance_to(_outline[-1]) > garage.reach() * 0.5:
			_outline.append(at)
		garage.redraw()
		return
	if selected >= 0:
		var panel := model.panels[selected]
		var outline: PackedVector2Array = panel["points"]
		var point := _point_near(outline, at)
		if point >= 0:
			_grab("point", at)
			_grab_point = point
			return
		for k in range(panel["stickers"].size() - 1, -1, -1):
			if at.distance_to(panel["stickers"][k]["at"]) <= maxf(garage.reach(), panel["stickers"][k]["size"] * 0.35):
				stencil = k
				_grab("stencil", at)
				garage.refresh_panel()
				return
		var edge := _edge_near(outline, at)
		if edge >= 0 and outline.size() < RigModel.PANEL_MOST_POINTS:  # a click on an edge: a new point there, in hand
			garage.remember()
			outline.insert(edge + 1, at)
			panel["points"] = outline
			model.settle("panels", selected)
			garage.changed()
			_grab("point", at)
			_grab_point = edge + 1
			_moved = true
			return
	var under := model.panel_at(at)
	if under >= 0:
		if under != selected:
			stencil = -1
		selected = under
		_grab("panel", at)
		garage.refresh_panel()
		garage.redraw()
		return
	if selected >= 0:  # a click on nothing lets go of the panel picked out
		selected = -1
		stencil = -1
		garage.refresh_panel()
		garage.redraw()
		return
	_outline.append(at)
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
	var model := garage.model
	var panel := model.panels[selected]
	match _grabbed:
		"point":
			var outline: PackedVector2Array = panel["points"]
			var was := outline[_grab_point]
			outline[_grab_point] = at
			if RigModel.outline_ok(outline):  # a point cannot be dragged across the panel's other edges
				panel["points"] = outline
			else:
				outline[_grab_point] = was
		"stencil":  # its middle stays on the panel, or it could be lost off the edge
			var to: Vector2 = panel["stickers"][stencil]["at"] + at - _grab_last
			if not Geometry2D.is_point_in_polygon(to, panel["points"]):
				return
			panel["stickers"][stencil]["at"] = to
		"panel":
			model.move_panel(selected, at - _grab_last)
	model.settle("panels", selected)
	_grab_last = at
	garage.changed()


func release(_at: Vector2) -> void:
	if _moved:
		garage.refresh_panel()
	_grabbed = ""
	_moved = false


func hover(at: Vector2) -> void:
	_pointer = at
	garage.redraw()


func busy() -> bool:
	return not _outline.is_empty() or _stamp != "" or selected >= 0


func cancel() -> void:
	if not _outline.is_empty():
		_outline.clear()
	elif _stamp != "":
		_stamp = ""
	elif stencil >= 0:
		stencil = -1
	else:
		selected = -1
	_grabbed = ""
	garage.refresh_panel()
	garage.redraw()


func delete() -> void:
	var model := garage.model
	if not _outline.is_empty():  # the last point put down
		_outline.remove_at(_outline.size() - 1)
		garage.redraw()
		return
	if selected < 0:
		return
	var panel := model.panels[selected]
	var outline: PackedVector2Array = panel["points"]
	var point := _point_near(outline, _pointer)
	garage.remember()
	if stencil >= 0:
		panel["stickers"].remove_at(stencil)
		stencil = -1
	elif point >= 0 and outline.size() > 3:
		var without := outline.duplicate()
		without.remove_at(point)
		if RigModel.outline_ok(without):
			panel["points"] = without
		else:
			garage.say("Without that point the outline would cross itself.")
	else:
		model.panels.remove_at(selected)
		model.forget_straight("panels", selected)
		selected = -1
	if selected >= 0:
		model.settle("panels", selected)
	garage.changed()
	garage.refresh_panel()


func key(keycode: Key) -> bool:
	if (keycode == KEY_ENTER or keycode == KEY_KP_ENTER) and _outline.size() >= 3:
		_cut()
		return true
	return false


## Take a stencil in hand, to be sprayed where the panel picked out is next clicked.
func pick_stencil(id: String) -> void:
	_stamp = id
	garage.say("Click on the panel where it goes.")
	garage.refresh_panel.call_deferred()


func fill_panel(into: VBoxContainer) -> void:
	var model := garage.model
	if selected >= model.panels.size():
		selected = -1
	if selected < 0:
		var count := model.panels.size()
		into.add_child(PanelKit.text(Label.new(), "No panels yet." if count == 0 else ("One panel on the rig." if count == 1 else "%d panels on the rig." % count), 15, PanelKit.INK))
		return
	var panel := model.panels[selected]
	stencil = mini(stencil, panel["stickers"].size() - 1)
	into.add_child(PanelKit.text(Label.new(), "Panel %d: %.2f m², %d kg the pair" % [selected + 1, model.panel_area(selected), roundi(model.panel_mass(selected))], 17, PanelKit.INK))
	if garage.check.panels[selected] != "":
		into.add_child(PanelKit.text(Label.new(), "Not held on: it %s. Drag it onto the frame." % garage.check.panels[selected], 15, PanelKit.AMBER))
	var sheets: PackedStringArray = model.catalog.ids("panel_stock")
	var sheet_names := PackedStringArray()
	for id in sheets:
		sheet_names.append(model.catalog.entry("panel_stock", id)["name"])
	var row := PanelKit.row()
	into.add_child(row)
	var cut_from := PanelKit.line("Cut from", 15, PanelKit.INK)
	cut_from.custom_minimum_size.x = 92.0
	row.add_child(cut_from)
	row.add_child(PanelKit.chooser(sheet_names, sheets.find(panel["stock"]), func(at: int) -> void: _change("stock", sheets[at], true)))
	into.add_child(PanelKit.text(Label.new(), "%s One each side of the rig, like the frame's tubes." % model.catalog.entry("panel_stock", panel["stock"]).get("about", ""), 13, PanelKit.DIM))
	PaintRows.add(into, garage, "Paint", panel["paint"], "Bare metal", panel["wear"], func(colour: String) -> void: _change("paint", colour, false), func(wear: float) -> void: _change("wear", wear, false))
	into.add_child(PanelKit.button("It is on the far side, behind the parts" if panel["behind"] else "It is on the near side, over the frame", func() -> void:
		garage.remember()
		_change("behind", not panel["behind"], true)))

	into.add_child(HSeparator.new())
	into.add_child(PanelKit.line("Stencils", 14, PanelKit.DIM))
	var kinds: PackedStringArray = model.catalog.ids("stickers")
	var grid := GridContainer.new()
	grid.columns = 9
	for id in kinds:
		var pick := Button.new()
		pick.icon = load(PanelArt.STICKERS + String(model.catalog.entry("stickers", id)["file"]))
		pick.expand_icon = true
		pick.custom_minimum_size = Vector2(40.0, 40.0)
		pick.tooltip_text = model.catalog.entry("stickers", id)["name"]
		pick.focus_mode = Control.FOCUS_NONE
		pick.disabled = id == _stamp
		pick.pressed.connect(pick_stencil.bind(id))
		grid.add_child(pick)
	into.add_child(grid)
	if stencil < 0:
		into.add_child(PanelKit.text(Label.new(), "Pick one, then click on the panel. Click a stencil on the panel to change it." if _stamp == "" else "Click on the panel where it goes.", 13, PanelKit.DIM))
		return
	var stuck: Dictionary = panel["stickers"][stencil]
	into.add_child(PanelKit.text(Label.new(), "%s, picked out: drag it to move it." % model.catalog.entry("stickers", stuck["art"])["name"], 14, PanelKit.INK))
	row = PanelKit.row()
	into.add_child(row)
	var colour_name := PanelKit.line("Colour", 15, PanelKit.INK)
	colour_name.custom_minimum_size.x = 92.0
	row.add_child(colour_name)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size = Vector2(110.0, 30.0)
	picker.focus_mode = Control.FOCUS_NONE
	picker.edit_alpha = false
	picker.color = Color(String(stuck["colour"]))
	picker.pressed.connect(garage.remember)
	picker.color_changed.connect(func(picked: Color) -> void:
		_stamp_colour = picked.to_html(false)
		_set_stencil("colour", _stamp_colour))
	row.add_child(picker)
	var off := PanelKit.button("Take it off", delete)
	off.custom_minimum_size.y = 30.0
	row.add_child(off)
	_stencil_slider(into, "Size", STENCIL_SIZES.x, STENCIL_SIZES.y, 0.01, stuck["size"], "size", func(value: float) -> String: return "%d cm" % roundi(value * 100.0))
	_stencil_slider(into, "Turned", -180.0, 180.0, 5.0, stuck["turn"], "turn", func(value: float) -> String: return "%d deg" % roundi(value))


func draw(marks: GarageMarks) -> void:
	var model := garage.model
	if not _outline.is_empty():
		var closes := _outline.size() >= 3 and _pointer.distance_to(_outline[0]) <= garage.reach()
		var to := _outline[0] if closes else _pointer
		marks.path(_outline, GarageMarks.WARN)
		marks.line(_outline[-1], to, Color(GarageMarks.WARN, 0.7))
		for point in _outline:
			marks.dot(point, 4.0, GarageMarks.WARN)
		marks.ring(_outline[0], 9.0, GarageMarks.GOOD if closes else GarageMarks.WARN)
		if closes:
			marks.label(_outline[0], "click to cut the panel", GarageMarks.GOOD)
		else:
			marks.label(_pointer, "%.2f m" % _pointer.distance_to(_outline[-1]), GarageMarks.WARN)
		return
	if selected < 0 or selected >= model.panels.size():
		var under := model.panel_at(_pointer)
		if under >= 0:
			marks.path(_closed(model.panels[under]["points"]), Color(GarageMarks.INK, 0.6))
		return
	var panel := model.panels[selected]
	var outline: PackedVector2Array = panel["points"]
	var colour := GarageMarks.GOOD if garage.check.panels[selected] == "" else GarageMarks.BAD
	marks.path(_closed(outline), colour)
	var near := _point_near(outline, _pointer)
	for k in outline.size():
		marks.ring(outline[k], 9.0 if k == near else 5.0, colour if k == near else Color(GarageMarks.INK, 0.7), 2.0 if k == near else 1.5)
	if near < 0 and _grabbed == "" and _stamp == "":
		var edge := _edge_near(outline, _pointer)
		if edge >= 0:
			marks.dot(Geometry2D.get_closest_point_to_segment(_pointer, outline[edge], outline[(edge + 1) % outline.size()]), 4.0, GarageMarks.GOOD)
	for k in panel["stickers"].size():
		var stuck: Dictionary = panel["stickers"][k]
		if k == stencil:
			marks.circle(stuck["at"], stuck["size"] * 0.5, GarageMarks.WARN, 1.5)
	if _stamp != "":
		marks.label(_pointer, "click on the panel to spray it", GarageMarks.WARN)


# ---- inside ----

func _cut() -> void:
	if not RigModel.outline_ok(_outline):
		garage.say("That outline crosses itself or has no room inside. Delete takes back the last point.")
		return
	garage.remember()
	selected = garage.model.add_panel(_outline)
	stencil = -1
	_outline.clear()
	garage.changed()
	garage.refresh_panel()
	if garage.check.panels[selected] != "":
		garage.say("It touches no tube yet. Drag it onto the frame.")


func _grab(what: String, at: Vector2) -> void:
	_grabbed = what
	_grab_last = at
	_press_at = at
	_moved = false


# Change one thing about the panel picked out, and build the tool's panel again if what it shows changes with it.
func _change(key: String, value: Variant, redo_panel: bool) -> void:
	if key == "stock":
		garage.remember()
	garage.model.panels[selected][key] = value
	garage.changed()
	if redo_panel:
		garage.refresh_panel.call_deferred()


func _set_stencil(key: String, value: Variant) -> void:
	garage.model.panels[selected]["stickers"][stencil][key] = value
	garage.changed()


func _stencil_slider(into: VBoxContainer, label: String, lowest: float, highest: float, step: float, value: float, key: String, words: Callable) -> void:
	var row := PanelKit.row()
	into.add_child(row)
	var name := PanelKit.line(label, 15, PanelKit.INK)
	name.custom_minimum_size.x = 92.0
	row.add_child(name)
	var slider := PanelKit.slider(lowest, highest, step, value)
	row.add_child(slider)
	var says := PanelKit.line(words.call(value), 15, PanelKit.AMBER)
	says.custom_minimum_size.x = 70.0
	row.add_child(says)
	slider.drag_started.connect(garage.remember)
	slider.value_changed.connect(func(now: float) -> void:
		says.text = words.call(now)
		_set_stencil(key, now))


# The point of an outline within reach of a place, or -1.
func _point_near(outline: PackedVector2Array, at: Vector2) -> int:
	var best := -1
	var least := garage.reach()
	for k in outline.size():
		if outline[k].distance_to(at) <= least:
			least = outline[k].distance_to(at)
			best = k
	return best


# The edge of an outline within reach of a place (the edge from point k to the next is k), or -1.
func _edge_near(outline: PackedVector2Array, at: Vector2) -> int:
	var best := -1
	var least := garage.reach() * 0.7
	for k in outline.size():
		var away := Geometry2D.get_closest_point_to_segment(at, outline[k], outline[(k + 1) % outline.size()]).distance_to(at)
		if away <= least:
			least = away
			best = k
	return best


static func _closed(outline: PackedVector2Array) -> PackedVector2Array:
	var out := outline.duplicate()
	out.append(outline[0])
	return out
