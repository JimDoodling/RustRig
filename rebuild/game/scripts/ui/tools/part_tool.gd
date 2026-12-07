class_name PartTool
extends GarageTool
## Hangs parts on the frame: pick one from the list and it rides on the mouse; click where it goes, or
## drag it there from the list and let go. A part is held if it touches a tube (or a part that is). Click
## a part that is there to move it, turn it round or take it off.

var selected := -1
var _carrying := ""          # the part picked from the list and not yet put down
var _flip := false
var _dragged_from_list := false  # true from the press that picked the part up until that button comes up
var _grabbed := false
var _grab_offset := Vector2.ZERO
var _press_at := Vector2.ZERO
var _moved := false
var _pointer := Vector2.ZERO
var _engine := ""           # the engine showing in the list


func title() -> String:
	return "Parts"


func hint() -> String:
	return "Pick a part below and it rides on your mouse: click where it goes, or drag it there and let go. It is held if it touches a tube. Click a part on the rig to drag it. F turns it round, Delete takes it off."


func press(at: Vector2) -> void:
	_pointer = at
	var model := garage.model
	if _carrying != "":
		garage.remember()
		selected = model.add_part(_carrying, at, _flip)
		_put_down()
		garage.changed()
		garage.refresh_panel()
		if garage.check.parts[selected] != "":
			garage.say("It touches no tube yet. Drag it onto the frame.")
		return
	selected = _part_at(at)
	if selected >= 0:
		_grabbed = true
		_grab_offset = model.parts[selected]["at"] - at
		_press_at = at
		_moved = false
	garage.refresh_panel()
	garage.redraw()


func drag(at: Vector2) -> void:
	_pointer = at
	if not _grabbed:
		return
	if not _moved:
		if at.distance_to(_press_at) < garage.reach() * 0.3:
			return
		_moved = true
		garage.remember()
	garage.model.parts[selected]["at"] = at + _grab_offset
	garage.changed()


func release(_at: Vector2) -> void:
	if _moved:
		garage.refresh_panel()
	_grabbed = false
	_moved = false


func hover(at: Vector2) -> void:
	_pointer = at
	if _carrying != "":
		garage.view.carry_at(at)
		garage.redraw()


func mouse_up(at: Vector2, over_rig: bool) -> void:
	if _dragged_from_list and _carrying != "" and over_rig:  # dragged from the list and let go over the rig
		press(at)
	_dragged_from_list = false


func busy() -> bool:
	return _carrying != "" or selected >= 0


func cancel() -> void:
	_put_down()
	selected = -1
	garage.refresh_panel()
	garage.redraw()


func delete() -> void:
	if selected < 0:
		return
	garage.remember()
	garage.model.remove_part(selected)
	selected = -1
	garage.changed()
	garage.refresh_panel()


func key(keycode: Key) -> bool:
	if keycode != KEY_F:
		return false
	turn_round()
	return true


## Face the part in hand, or the one picked out, the other way.
func turn_round() -> void:
	if _carrying != "":
		_flip = not _flip
		garage.view.carry(garage.model.pieces(_carrying, Vector2.ZERO, _flip))
		garage.redraw()
	elif selected >= 0:
		garage.remember()
		garage.model.parts[selected]["flip"] = not garage.model.parts[selected]["flip"]
		garage.changed()


## Take a part from the list onto the mouse, to be put down with the next click (or where the button that
## picked it comes up, if that is over the rig).
func pick_up(id: String) -> void:
	var model := garage.model
	var only_one: String = model.catalog.part(id).get("one_per_rig", "")
	if only_one != "":
		for placed in model.parts:
			if model.catalog.part(placed["part"]).get("one_per_rig", "") == only_one:
				garage.say("The rig has its %s already. Take that off first." % only_one)
				return
	_carrying = id
	_flip = false
	_dragged_from_list = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	selected = -1
	_pointer = garage.view.pointer()
	garage.view.carry(model.pieces(id, Vector2.ZERO, false))
	garage.view.carry_at(_pointer)
	garage.refresh_panel.call_deferred()  # not now: the button that was pressed is in that panel
	garage.say("Click where it goes. F turns it round.")


func fill_panel(into: VBoxContainer) -> void:
	var model := garage.model
	if selected >= model.parts.size():
		selected = -1
	if selected >= 0:
		var why := garage.check.parts[selected]
		var weight := 0.0
		for piece in model.fitted():
			if piece["of"] == selected:
				weight += piece["def"]["mass"]
		into.add_child(PanelKit.text(Label.new(), "%s, %d kg" % [model.catalog.part(model.parts[selected]["part"])["name"], roundi(weight)], 17, PanelKit.INK))
		if why != "":
			into.add_child(PanelKit.text(Label.new(), "Not held on: it %s." % why, 15, PanelKit.AMBER))
		var about: String = model.catalog.part(model.parts[selected]["part"]).get("about", "")
		if about != "":
			into.add_child(PanelKit.text(Label.new(), about, 13, PanelKit.DIM))
		var row := PanelKit.row()
		into.add_child(row)
		row.add_child(PanelKit.button("Turn it round (F)", turn_round))
		row.add_child(PanelKit.button("Take it off (Delete)", delete))
		into.add_child(HSeparator.new())
	_fill_engines(into)
	into.add_child(HSeparator.new())
	for id in model.catalog.placeable():
		var def := model.catalog.part(id)
		if def.has("engine"):
			continue
		var pick := PanelKit.button("%s   %d kg" % [def["name"], roundi(_weight(id))], func() -> void: pass)
		pick.button_down.connect(pick_up.bind(id))
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.custom_minimum_size.y = 36.0
		pick.disabled = id == _carrying
		into.add_child(pick)


# The engines in one list, each with what it makes and weighs. With an engine on the rig the list changes
# it where it sits; with none, the one chosen is put on with the button under it.
func _fill_engines(into: VBoxContainer) -> void:
	var model := garage.model
	var engines := PackedStringArray()
	var names := PackedStringArray()
	for id in model.catalog.placeable():
		var def := model.catalog.part(id)
		if def.has("engine"):
			var most := PartsCatalog.engine_peaks(def["engine"])
			engines.append(id)
			names.append("%s   %d hp, %d N m, %d kg" % [String(def["name"]).get_slice(" with ", 0), roundi(most["hp"]), roundi(most["nm"]), roundi(_weight(id))])
	if engines.is_empty():
		return
	var fitted := _engine_on_rig()
	if fitted >= 0:
		_engine = model.parts[fitted]["part"]
	elif not engines.has(_engine):
		_engine = engines[0]
	into.add_child(PanelKit.line("Engine", 14, PanelKit.DIM))
	into.add_child(PanelKit.chooser(names, engines.find(_engine), func(at: int) -> void: _choose_engine(engines[at])))
	var def := model.catalog.part(_engine)
	into.add_child(PanelKit.text(Label.new(), "%s. %s" % [def["name"], def.get("about", "")], 13, PanelKit.DIM))
	if fitted < 0:
		var pick := PanelKit.button("Put it on the rig", func() -> void: pass)
		pick.button_down.connect(pick_up.bind(_engine))
		pick.disabled = _engine == _carrying
		into.add_child(pick)


func _choose_engine(id: String) -> void:
	var fitted := _engine_on_rig()
	_engine = id
	if fitted >= 0 and garage.model.parts[fitted]["part"] != id:
		garage.remember()
		garage.model.parts[fitted]["part"] = id
		selected = fitted
		garage.changed()
		garage.say("Swapped where the old one sat. Check it still touches a tube and clears the frame.")
	garage.refresh_panel.call_deferred()  # not now: the list that was picked from is in that panel


# The place in the rig's parts of its engine, or -1.
func _engine_on_rig() -> int:
	var model := garage.model
	for i in model.parts.size():
		if model.catalog.part(model.parts[i]["part"]).has("engine"):
			return i
	return -1


# What a part weighs with everything that comes bolted to it.
func _weight(id: String) -> float:
	var weight := 0.0
	for piece in garage.model.pieces(id, Vector2.ZERO, false):
		weight += piece["def"]["mass"]
	return weight


func draw(marks: GarageMarks) -> void:
	var model := garage.model
	if selected >= 0 and selected < model.parts.size():
		var colour := GarageMarks.GOOD if garage.check.parts[selected] == "" else GarageMarks.BAD
		for piece in model.fitted():
			if piece["of"] == selected:
				marks.box(RigModel.rect_of(piece), colour)
	if _carrying != "":
		var touching := false
		var boxes: Array[Rect2] = []
		for piece in model.pieces(_carrying, _pointer, _flip):
			boxes.append(RigModel.rect_of(piece))
			touching = touching or garage.check.touches_a_tube(boxes[-1].grow(model.tube_radius() + RigCheck.TOUCH))
		for outline in boxes:
			marks.box(outline, GarageMarks.GOOD if touching else GarageMarks.WARN)
		var under := boxes[0]
		for outline in boxes:
			under = under.merge(outline)
		marks.label(under.position, "touches a tube: it will hold" if touching else "touches no tube here", GarageMarks.GOOD if touching else GarageMarks.WARN, Vector2(0.0, 22.0))


func _put_down() -> void:
	_carrying = ""
	garage.view.carry([])


# The placed part under a point (the one drawn on top if there are several), or -1.
func _part_at(at: Vector2) -> int:
	var fitted := garage.model.fitted()
	for k in range(fitted.size() - 1, -1, -1):
		if RigModel.rect_of(fitted[k]).grow(garage.reach() * 0.5).has_point(at):
			return fitted[k]["of"]
	return -1
