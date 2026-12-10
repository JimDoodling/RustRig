class_name PartTool
extends GarageTool
## Hangs parts on the frame: pick one from the list and it rides on the mouse; click where it goes, or
## drag it there from the list and let go. A part is held if it touches a tube (or a part that is). Click
## a part that is there to move it, turn it round or take it off. The bolt-on parts are listed under their
## headings, and a heading once opened stays open. With Shift held, a part put down stays in hand too, to
## put down another of it.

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
var _open := {}             # the headings of bolt-on parts the player has opened: their lists stay open until closed again
var several := false        # as if Shift were held (for the checks)
var _handle := ""           # with the idler picked: "pivot" or "adjuster" while one of its arm's points is dragged
## True for the one the Wheels & tracks tab keeps: it lists, picks up and moves only the crawler track's own parts
## (sprocket, idler, rollers), which the Parts tab leaves to it.
var tracks := false

const CARRY := "Carry another rig"   # the heading the saved rigs are listed under, to put one on this rig
const TOWING := "Tow hitches"           # the heading of the hitches, for the rig that pulls
const TRAILER := "Trailer parts"        # the heading of the coupling, jockey wheel and brakes, shown while a trailer is built
const TOW := "Tow a trailer"         # the heading the trailers and saved rigs are listed under, to tow one


func title() -> String:
	return "Parts"


func hint() -> String:
	return "Pick a part below and it rides on your mouse: click where it goes, or drag it there and let go. Hold Shift as you click to put down another of the same. It is held if it touches a tube. Click a part on the rig to drag it. F turns it round, Delete takes it off."


func press(at: Vector2) -> void:
	_pointer = at
	var model := garage.model
	if _carrying != "":
		garage.remember()
		selected = model.add_part(_carrying, at, _flip)
		# with Shift held the same part stays in hand for the next one (not a part a rig has only one of)
		var another: bool = (several or Input.is_key_pressed(KEY_SHIFT)) and model.catalog.part(_carrying).get("one_per_rig", "") == ""
		if not another:
			_put_down()
		garage.changed()
		var loose: bool = garage.check.parts[selected] != ""
		if loose and garage.onto_trailer(selected):   # a rig to carry put down on the trailer behind: it rides there
			selected = -1
			garage.changed()
			garage.refresh_panel_in_place()
			garage.say("Strapped down on the trailer. \"Build this trailer\" (Tow a trailer) moves it or takes it off.")
			return
		if another:
			selected = -1   # the list stays as it is under the hand
		garage.refresh_panel_in_place()   # the list it came from stays where it is, for the next part
		if loose:
			garage.say("It touches no tube yet. Drag it onto the frame.")
		elif another:
			garage.say("Click where the next one goes. Let go of Shift to put down the last.")
		return
	var handle := _arm_handle_at(at)
	if handle != "":   # the idler's arm: its pivot or its adjuster's mount, dragged like a wheel's points
		_handle = handle
		_press_at = at
		_moved = false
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
	if _handle != "":
		if not _moved:
			_moved = true
			garage.remember()
		var from: Vector2 = garage.model.parts[selected]["at"]
		if _handle == "pivot":
			garage.model.track_arm_pivot = at - from
		else:
			garage.model.track_adjuster = at - from
		garage.changed()
		return
	if not _grabbed:
		return
	if not _moved:
		if at.distance_to(_press_at) < garage.reach() * 0.3:
			return
		_moved = true
		garage.remember()
	garage.model.parts[selected]["at"] = at + _grab_offset
	garage.model.settle("parts", selected)
	garage.changed()


func release(_at: Vector2) -> void:
	if _moved and selected >= 0 and garage.check.parts[selected] != "" and garage.onto_trailer(selected):   # dragged off the rig onto its trailer
		selected = -1
		garage.changed()
		garage.say("Strapped down on the trailer. \"Build this trailer\" (Tow a trailer) moves it or takes it off.")
	if _moved:
		garage.refresh_panel()
	_grabbed = false
	_handle = ""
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
	if _is_load(selected):
		garage.say("That is part of your load: it stays on the rig until it is delivered.")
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
	garage.refresh_panel_in_place.call_deferred()  # not now: the button that was pressed is in that panel
	garage.say("Click where it goes. F turns it round. Hold Shift to put down more than one.")


func fill_panel(into: VBoxContainer) -> void:
	var model := garage.model
	if selected >= model.parts.size():
		selected = -1
	if tracks:
		_fill_tracks(into)
		return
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
		if _is_load(selected):
			about = "Part of your load. Drag it where you want it to ride: low and between the axles rides easiest."
		if about != "":
			into.add_child(PanelKit.text(Label.new(), about, 13, PanelKit.DIM))
		var art: Dictionary = model.catalog.part(model.parts[selected]["part"]).get("sprite", {})
		if art.has("file") and Finish.has(PartArt.ART + String(art["file"]).get_basename()) and not _is_load(selected):
			PaintRows.add(into, garage, "Paint", model.parts[selected]["paint"], "As it came", model.parts[selected]["wear"], _set_paint, _set_wear)
		var row := PanelKit.row()
		into.add_child(row)
		row.add_child(PanelKit.button("Turn it round (F)", turn_round))
		if not _is_load(selected):
			row.add_child(PanelKit.button("Take it off (Delete)", delete))
		into.add_child(HSeparator.new())
	if not garage.building_trailer() or _engine_on_rig() >= 0:   # a trailer needs none
		_fill_engines(into)
	var lists := HSeparator.new()
	lists.set_meta("stays", true)   # the lists from here down keep their place on the screen while parts are taken from them
	into.add_child(lists)
	var groups := {}   # the bolt-on parts, by the heading they are listed under
	for id in model.catalog.placeable():
		var def := model.catalog.part(id)
		if def.has("engine") or def.has("track"):   # the track's parts are in the Wheels & tracks tab
			continue
		if def.has("group"):
			if not groups.has(def["group"]):
				groups[def["group"]] = PackedStringArray()
			groups[def["group"]].append(id)
			continue
		var pick := PanelKit.button("%s   %d kg" % [def["name"], roundi(_weight(id))], func() -> void: pass)
		pick.button_down.connect(pick_up.bind(id))
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.custom_minimum_size.y = 32.0
		pick.disabled = id == _carrying
		into.add_child(pick)
	# one list a heading: a heading opens and closes its list and the list stays as it was left, so part after
	# part can be taken from it (a drop-down closed itself at every pick)
	for group: String in groups:
		if group == TRAILER and not garage.building_trailer():   # couplings go on a trailer; a hitch on any rig that pulls (a trailer's too)
			continue
		var ids: PackedStringArray = groups[group]
		var open: bool = _open.get(group, false)
		var heading := PanelKit.button("%s (%d)" % [group, ids.size()], open_list.bind(group, not open))
		heading.icon = load(UiTheme.UI + ("chevron.png" if open else "chevron_right.png"))   # open or folded
		heading.alignment = HORIZONTAL_ALIGNMENT_LEFT
		heading.custom_minimum_size.y = 36.0
		into.add_child(heading)
		if not open:
			continue
		for id in ids:
			var pick := PanelKit.button("      %s   %d kg" % [model.catalog.part(id)["name"], roundi(_weight(id))], func() -> void: pass)
			pick.button_down.connect(pick_up.bind(id))
			pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
			pick.custom_minimum_size.y = 32.0
			pick.disabled = id == _carrying
			into.add_child(pick)
	# the rigs put by, any of which can ride on this one (CarriedRig)
	var kept := garage.shelf.names()
	var shared: Array[Dictionary] = []   # and rigs from mods
	if garage.mods != null:
		shared = garage.mods.rigs()
	if not kept.is_empty() or not shared.is_empty():
		var carrying: bool = _open.get(CARRY, false)
		var heading := PanelKit.button("%s (%d)" % [CARRY, kept.size() + shared.size()], open_list.bind(CARRY, not carrying))
		heading.icon = load(UiTheme.UI + ("chevron.png" if carrying else "chevron_right.png"))   # open or folded
		heading.alignment = HORIZONTAL_ALIGNMENT_LEFT
		heading.custom_minimum_size.y = 36.0
		into.add_child(heading)
		if carrying:
			for rig_name in kept:
				var pick := PanelKit.button("      %s" % rig_name, func() -> void: pass)
				pick.button_down.connect(carry_rig.bind(rig_name))
				pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
				pick.custom_minimum_size.y = 32.0
				into.add_child(pick)
			for one in shared:
				var pick := PanelKit.button("      %s, by %s (mod)" % [one["name"], one["by"]], func() -> void: pass)
				pick.button_down.connect(carry_mod_rig.bind(one["file"], "%s, by %s" % [one["name"], one["by"]]))
				pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
				pick.custom_minimum_size.y = 32.0
				into.add_child(pick)
			into.add_child(PanelKit.text(Label.new(), "A saved rig rides on this one where you stand it, strapped down over its wheels: its whole weight is carried there. It is the rig as it is saved now; change the saved one and put it on again to carry the new one.", 13, PanelKit.DIM))
	_fill_towing(into, kept, shared)
	if not groups.is_empty():
		into.add_child(PanelKit.text(Label.new(), "These add their weight where you put them. The lamps shine on a drive (K switches them), the winch pulls (drag its hook with the mouse), and spares and tools mend what breaks; the rest do nothing else yet.", 13, PanelKit.DIM))


# The Wheels & tracks tab's track section: the part picked out (if one of the track's), the track's own
# settings, and its parts to put on.
func _fill_tracks(into: VBoxContainer) -> void:
	var model := garage.model
	if selected >= 0:
		var def := model.catalog.part(model.parts[selected]["part"])
		var weight := 0.0
		for piece in model.fitted():
			if piece["of"] == selected:
				weight += piece["def"]["mass"]
		into.add_child(PanelKit.text(Label.new(), "%s, %d kg" % [def["name"], roundi(weight)], 17, PanelKit.INK))
		if garage.check.parts[selected] != "":
			into.add_child(PanelKit.text(Label.new(), "Not held on: it %s." % garage.check.parts[selected], 15, PanelKit.AMBER))
		if def.get("about", "") != "":
			into.add_child(PanelKit.text(Label.new(), def["about"], 13, PanelKit.DIM))
		var art: Dictionary = def.get("sprite", {})
		if art.has("file") and Finish.has(PartArt.ART + String(art["file"]).get_basename()):
			PaintRows.add(into, garage, "Paint", model.parts[selected]["paint"], "As it came", model.parts[selected]["wear"], _set_paint, _set_wear)
		var row := PanelKit.row()
		into.add_child(row)
		row.add_child(PanelKit.button("Turn it round (F)", turn_round))
		row.add_child(PanelKit.button("Take it off (Delete)", delete))
		into.add_child(HSeparator.new())
	TrackRows.add(into, garage)
	var lists := HSeparator.new()
	lists.set_meta("stays", true)   # the list keeps its place on the screen while parts are taken from it
	into.add_child(lists)
	into.add_child(PanelKit.line("Track parts to put on", 15, PanelKit.INK))
	for id in model.catalog.placeable():
		var def := model.catalog.part(id)
		if not def.has("track"):
			continue
		var pick := PanelKit.button("   %s   %d kg" % [def["name"], roundi(_weight(id))], func() -> void: pass)
		pick.button_down.connect(pick_up.bind(id))
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.custom_minimum_size.y = 32.0
		pick.disabled = id == _carrying
		into.add_child(pick)
	into.add_child(PanelKit.text(Label.new(), "A track needs a drive sprocket at one end of the frame and an idler at the other, with wheels hung between them (click under the frame to hang them) and return rollers to carry the top run. Shift puts down another of the same. Click a track part on the rig to drag it.", 13, PanelKit.DIM))


# The trailer towed, if any, and the list to choose one from: the ready-made trailers and the rigs put by.
func _fill_towing(into: VBoxContainer, kept: PackedStringArray, shared: Array[Dictionary] = []) -> void:
	var model := garage.model
	var hitch := RigHitch.of(model)
	var towed := RigHitch.towed(model)
	if towed != null:
		var kg := RigHitch.weight(towed)
		into.add_child(PanelKit.text(Label.new(), "Towing: %s, %d kg" % [towed.name, roundi(kg)], 15, PanelKit.INK))
		if hitch.is_empty():
			into.add_child(PanelKit.text(Label.new(), "It stays in the yard: %s" % _no_hitch(model), 13, PanelKit.AMBER))
		elif kg > hitch["tow_kg"]:
			into.add_child(PanelKit.text(Label.new(), "That is more than the %s is made to tow (%d kg): it may tear off." % [String(hitch["name"]).to_lower(), roundi(hitch["tow_kg"])], 13, PanelKit.AMBER))
		var choices := PanelKit.row()
		into.add_child(choices)
		choices.add_child(PanelKit.button("Build this trailer", func() -> void: garage.build_trailer.call_deferred()))
		choices.add_child(PanelKit.button("Leave it in the yard", tow_rig.bind({}, "")))
	into.add_child(PanelKit.button("Build a new trailer", func() -> void: garage.build_trailer.call_deferred(true)))
	var ready := RigHitch.ready_made()
	var open: bool = _open.get(TOW, false)
	var heading := PanelKit.button("%s (%d)" % [TOW, ready.size() + kept.size() + shared.size()], open_list.bind(TOW, not open))
	heading.icon = load(UiTheme.UI + ("chevron.png" if open else "chevron_right.png"))   # open or folded
	heading.alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.custom_minimum_size.y = 36.0
	into.add_child(heading)
	if not open:
		return
	for one in ready:
		var pick := PanelKit.button("      %s   %d kg" % [one["name"], roundi(_towed_kg(one["data"]))], tow_rig.bind(one["data"], one["name"]))
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.custom_minimum_size.y = 32.0
		into.add_child(pick)
	for rig_name in kept:
		var pick := PanelKit.button("      %s (saved rig)" % rig_name, func() -> void: tow_rig(garage.shelf.take(rig_name), rig_name))
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.custom_minimum_size.y = 32.0
		into.add_child(pick)
	for one in shared:
		var called := "%s, by %s" % [one["name"], one["by"]]
		var pick := PanelKit.button("      %s (mod)" % called, func() -> void: tow_rig(Mods.take_rig(one["file"], garage.model.catalog), called))
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.custom_minimum_size.y = 32.0
		into.add_child(pick)
	into.add_child(PanelKit.text(Label.new(), "It hangs on the hitch (a tow ball, swivel hitch or pintle hook from Tow hitches, put on the back of the frame) and rolls behind on a drive. A hitch on the back of a trailer pulls the next one: \"Build this trailer\" and give it a hitch, then choose what it tows. A saved rig is towed on its own wheels, out of gear, hanging by the front of its frame (or its coupling). C on a drive lets the last one off its hitch, or hitches one again when the ball is backed up to it.", 13, PanelKit.DIM))


func _towed_kg(data: Dictionary) -> float:
	var rig := RigModel.new(garage.model.catalog)
	rig.read(data)
	return RigHitch.weight(rig)


# Why the rig has no hitch to tow by, and what to do.
func _no_hitch(model: RigModel) -> String:
	if RigHitch.any_hitch(model):
		return "The hitch is not on the frame (ringed in red): drag it onto a tube at the back of the rig."
	return "Put a tow hitch on the back of the rig's frame first: the tow ball, swivel hitch or pintle hook, under Tow hitches."


## Tow a rig (a rig file's contents) behind this one, or none ({}).
func tow_rig(data: Variant, rig_name: String) -> void:
	var model := garage.model
	var plain := RigHitch.readable(data, model.catalog) if data is Dictionary and not data.is_empty() else {}
	if data == null or data is Dictionary and not data.is_empty() and plain.is_empty():
		garage.say("%s is not a rig that can be towed." % rig_name)
		return
	if not plain.is_empty() and RigHitch.of(model).is_empty():
		garage.say(_no_hitch(model))
		return
	if not plain.is_empty() and garage._fronts.size() + 1 + RigHitch.files_of(plain).size() > RigHitch.MOST_TOWED:
		garage.say("That would be more than %d trailers in a row: the most one rig pulls." % RigHitch.MOST_TOWED)
		return
	garage.remember()
	model.trailer = plain
	garage.changed()
	garage.view.look_at_rig(model, Garage.EDGE + Garage.PANEL_WIDTH + Garage.EDGE)
	garage.refresh_panel_in_place.call_deferred()
	garage.say("Towing %s on the %s." % [rig_name, String(RigHitch.of(model)["name"]).to_lower()] if not plain.is_empty() else "The trailer is left in the yard.")


## Take a rig from the shelf onto the mouse, to stand it on this rig and carry it there.
func carry_rig(rig_name: String) -> void:
	_carry(garage.shelf.take(rig_name), rig_name)


## Take a rig from a mod onto the mouse, to carry it (checked again first: Mods.take_rig).
func carry_mod_rig(file: String, called: String) -> void:
	_carry(Mods.take_rig(file, garage.model.catalog), called)


func _carry(data: Variant, rig_name: String) -> void:
	var id := CarriedRig.stock(garage.model.catalog, data) if data is Dictionary else ""
	if id == "":
		garage.say("%s is not a rig that can be carried." % rig_name)
		return
	pick_up(id)
	if _carrying == id:
		garage.say("%s, %d kg: click where it is to stand, and it is strapped down there. F turns it end for end." % [rig_name, roundi(_weight(id))])


## Open a heading's list of parts, or close it. It stays that way until this is called again.
func open_list(group: String, open: bool) -> void:
	_open[group] = open
	garage.refresh_panel_in_place.call_deferred()  # not now: the heading that was pressed is in that panel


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
		return
	var on: Array = model.parts[fitted]["upgrades"]
	into.add_child(PanelKit.line("Upgrades on it", 14, PanelKit.DIM))
	var grid := GridContainer.new()
	grid.columns = 1
	for id in EngineBuild.choices(def, model.catalog):
		var upgrade := model.catalog.entry("engine_upgrades", id)
		var tick := PanelKit.button(String(upgrade["name"]), fit_upgrade.bind(id, not on.has(id)))
		tick.icon = load(UiTheme.UI + ("tick_on.png" if on.has(id) else "tick_off.png"))
		tick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tick.tooltip_text = upgrade.get("about", "")
		tick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tick.add_theme_font_size_override("font_size", 14)
		tick.custom_minimum_size.y = 30.0
		grid.add_child(tick)
	into.add_child(grid)
	if not on.is_empty():
		for piece in model.fitted():
			if piece["of"] == fitted and piece["def"].has("engine"):
				var most := PartsCatalog.engine_peaks(piece["def"]["engine"])
				into.add_child(PanelKit.text(Label.new(), "As built: %d hp at %s rpm, %d N m at %s, redline %s." % [roundi(most["hp"]), _thousands(most["hp_rpm"]),
						roundi(most["nm"]), _thousands(most["nm_rpm"]), _thousands(piece["def"]["engine"]["redline_rpm"])], 13, PanelKit.INK))


func _set_paint(colour: String) -> void:
	garage.model.parts[selected]["paint"] = colour
	garage.changed()


func _set_wear(wear: float) -> void:
	garage.model.parts[selected]["wear"] = wear
	garage.changed()


## Put an upgrade on the rig's engine, or take it off.
func fit_upgrade(id: String, fit: bool) -> void:
	var fitted := _engine_on_rig()
	if fitted < 0:
		return
	var on: Array = garage.model.parts[fitted]["upgrades"]
	var catalog := garage.model.catalog
	if on.has(id) == fit or not catalog.has("engine_upgrades", id) or not EngineBuild.fits(catalog.part(garage.model.parts[fitted]["part"]), catalog.entry("engine_upgrades", id)):
		return
	garage.remember()
	if fit:
		on.append(id)
	else:
		on.erase(id)
	selected = fitted
	garage.changed()
	garage.say(garage.model.catalog.entry("engine_upgrades", id).get("about", "") if fit else "Taken off.")
	garage.refresh_panel.call_deferred()  # not now: the box that was ticked is in that panel


static func _thousands(number: float) -> String:
	var digits := str(roundi(number))
	return digits if digits.length() < 4 else digits.left(-3) + "," + digits.right(3)


func _choose_engine(id: String) -> void:
	var fitted := _engine_on_rig()
	_engine = id
	if fitted >= 0 and garage.model.parts[fitted]["part"] != id:
		garage.remember()
		var kept := []
		for upgrade: String in garage.model.parts[fitted]["upgrades"]:  # what was on the old engine stays if it fits the new one
			if EngineBuild.fits(garage.model.catalog.part(id), garage.model.catalog.entry("engine_upgrades", upgrade)):
				kept.append(upgrade)
		garage.model.parts[fitted]["part"] = id
		garage.model.parts[fitted]["upgrades"] = kept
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
	if not garage.load.is_empty() and not tracks:   # the pieces of the load are ringed, to be told from the rig's own parts
		var named := false
		for piece in model.fitted():
			if piece["def"].get("freight", false) and piece["of"] != selected:
				var held: bool = garage.check.parts[piece["of"]] == ""
				marks.box(RigModel.rect_of(piece), GarageMarks.GOOD if held else GarageMarks.BAD)
				if not named or not held:
					marks.label(RigModel.rect_of(piece).position, "your load: drag it" if held else "held by nothing here", GarageMarks.GOOD if held else GarageMarks.BAD, Vector2(0.0, 22.0))
					named = named or held
	if selected >= 0 and selected < model.parts.size():
		var colour := GarageMarks.GOOD if garage.check.parts[selected] == "" else GarageMarks.BAD
		for piece in model.fitted():
			if piece["of"] == selected:
				marks.box(RigModel.rect_of(piece), colour)
		if _is_idler(selected):   # its arm's two points, to be dragged where they belong
			var arm := RigTrack.idler_arm(RigTrack.of(model))
			marks.line(arm["pivot"], arm["hub"], GarageMarks.WARN)
			marks.line(arm["bracket"], arm["pushes"], GarageMarks.WARN)
			marks.ring(arm["pivot"], 8.0, GarageMarks.WARN)
			marks.ring(arm["bracket"], 8.0, GarageMarks.WARN)
			marks.label(arm["pivot"], "the arm's pivot: drag it", GarageMarks.WARN)
			marks.label(arm["bracket"], "the adjuster's mount: drag it", GarageMarks.WARN, Vector2(12.0, 18.0))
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


# True for a placed part that is a piece of the load the rig has been given to carry.
func _is_load(index: int) -> bool:
	return garage.model.catalog.part(garage.model.parts[index]["part"]).get("freight", false)


func _put_down() -> void:
	_carrying = ""
	garage.view.carry([])


# The placed part under a point (the one drawn on top if there are several), or -1.
func _part_at(at: Vector2) -> int:
	var fitted := garage.model.fitted()
	for k in range(fitted.size() - 1, -1, -1):
		if garage.model.catalog.part(garage.model.parts[fitted[k]["of"]]["part"]).has("track") != tracks:
			continue   # the track's parts are moved in the Wheels & tracks tab, the rest here
		if RigModel.rect_of(fitted[k]).grow(garage.reach() * 0.5).has_point(at):
			return fitted[k]["of"]
	return -1


# Is this part the idler of a whole track (one with an arm to show)?
func _is_idler(index: int) -> bool:
	var def := garage.model.catalog.part(garage.model.parts[index]["part"])
	return def.has("track") and def["track"]["role"] == "idler" and not RigTrack.of(garage.model).is_empty()


# With the idler picked: which of its arm's points is under the mouse ("pivot", "adjuster" or "").
func _arm_handle_at(at: Vector2) -> String:
	if selected < 0 or selected >= garage.model.parts.size() or not _is_idler(selected):
		return ""
	var handles := RigTrack.arm_handles(RigTrack.of(garage.model))
	for name: String in ["pivot", "adjuster"]:
		if at.distance_to(handles[name]) <= garage.reach() * 0.6:
			return name
	return ""
