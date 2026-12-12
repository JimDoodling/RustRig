class_name Garage
extends Control
## The garage screen: the rig standing as drawn, the tools that change it, and what it weighs and what is
## wrong with it. It owns the undo list and keeps the rig saved; the tools do the changing, and RigCheck
## says what is held.

signal done
signal test_drive_requested
signal menu_wanted   # Esc with nothing in hand: the game's menu

const PICTURE_WIDEST := 1024   # pixels across the picture kept with a shared rig
const PANEL_WIDTH := 430.0
const EDGE := 20.0
const PICK_PIXELS := 12.0   # how near the mouse has to be to something to mean it
const UNDO_STEPS := 200
const SAVE_AFTER := 1.5     # seconds after the last change
const LEVEL_BAR := 0.08   # m a towbar may run up or down from the ball before the garage says so (makers say about 3 inches)
const MOST_PROBLEMS := 7    # lines of trouble shown at once
const REPAIRS := 5          # the place of the workshop's counter in the row of tools
const CRAWLER := "res://data/rigs/crawler.json"   # the ready-made rig on crawler tracks

var model: RigModel      # the rig on the floor: the player's rig, or a trailer in the row it tows while that is being built
var tower: RigModel      # the player's rig (main's), which tows the trailers built on the floor
var load := PackedStringArray()   # the pieces of a load the rig has been given to carry (Haulage.pieces): they are on the rig while the garage is open, to be put where the driver wants them, and cannot be taken off here
var charge := Callable()   # called with what the workshop mended (RigHarm.needs): takes the money, gives [dollars, the bill in words]
var price := Callable()    # called with the same: gives that bill and takes nothing
var purse := Callable()    # gives the money the player has, dollars
var check: RigCheck
var view := GarageView.new()
var marks := GarageMarks.new(view)
var in_hand: GarageTool  # the tool in use
var save_path := ""      # the file the rig is kept in
var shelf: RigShelf      # the rigs put by, to come back to
var mods: Mods           # what other people have made, and what has been shared from here
var mods_folder := ""    # where a shared rig is written, and the first place mods are looked for ("" = no sharing)
var mod_folders := PackedStringArray()   # everywhere mods are looked for
var maker_file := ""     # where the name the player shares under is kept
var game_build := ""     # which build of the game this is, noted in what is shared

var _tools: Array[GarageTool] = []
var _starting_rig := ""
var _undo: Array[Dictionary] = []
var _went_out := {}      # the rig as it left for a test drive (RigModel.to_data)
var _save_in := -1.0
var bar := ScreenBar.new()   # the strip along the top: menu, undo, start again, back to the map, test drive, panels
var _tools_box := FloatingPanel.new()   # the tools and the tool in hand's own rows
var _rig_box := FloatingPanel.new()     # the rig's paint and numbers, and what is wrong with it
var _shelf_box := FloatingPanel.new()   # rigs saved by name, rigs from mods, sharing
var _tool_buttons: Array[Button] = []
var _hint := Label.new()
var _tool_panel := VBoxContainer.new()
var _frame_rust: HSlider
var _tool_scroll := ScrollContainer.new()   # the tool's panel scrolls when the side panel would run off the screen
var _stays_at := NAN       # where the top of the tool's lists was in the scrolled panel's window (refresh_panel_in_place),
var _stays_for := 0        # and the frames it is still to be put back there
var _laid_out := false     # the tool's panel has been laid out since it was last filled: its rows' places are true
var _paint := ColorPickerButton.new()
var _numbers := Label.new()
var _problems := Label.new()
var _notice := Label.new()
var _test_drive: Button
var _undo_button: Button
var _rig_name := LineEdit.new()
var _kept: OptionButton       # the rigs on the shelf, under a first line that is none of them
var _throwing_out := ""       # the kept rig "Delete" has been pressed once for
var _shared: OptionButton     # the rigs that came in mods, under a first line that is none of them
var _shared_rigs: Array[Dictionary] = []   # what that list shows, in its order (Mods.rigs)
var _maker := LineEdit.new()  # the name the player shares under
var _fronts: Array[RigModel] = []   # while a trailer is built: the rigs in front of it, the player's rig first
var _front_undos: Array = []         # their undo lists, put by while the trailer behind is built
var _back_button: Button
var _trailer_bar := HBoxContainer.new()   # shown while the trailer is on the floor
var _trailer_says := Label.new()


## rig: the player's rig, changed in place. rig_file: where it is kept. starting_rig: the rig file that
## "start again" goes back to. rigs_folder: where the rigs the player saves by name are kept.
## sharing: { folder (the player's mods folder), folders (everywhere mods are looked for), maker_file,
## build }; left empty, the garage neither shares rigs nor offers anyone else's.
func setup(rig: RigModel, rig_file: String, starting_rig: String, rigs_folder: String, sharing := {}) -> void:
	model = rig
	tower = rig
	save_path = rig_file
	shelf = RigShelf.new(rigs_folder)
	mods_folder = sharing.get("folder", "")
	mod_folders = sharing.get("folders", PackedStringArray([mods_folder]) if mods_folder != "" else PackedStringArray())
	maker_file = sharing.get("maker_file", "")
	game_build = sharing.get("build", "")
	mods = Mods.read(mod_folders, rig.catalog)
	_starting_rig = starting_rig
	_tools = [FrameTool.new(self), WheelTool.new(self), PartTool.new(self), ShaftTool.new(self), PanelTool.new(self), RepairTool.new(self)]
	_build()
	view.pressed.connect(func(at: Vector2) -> void: in_hand.press(at))
	view.dragged.connect(func(at: Vector2) -> void: in_hand.drag(at))
	view.released.connect(func(at: Vector2) -> void: in_hand.release(at))
	view.hovered.connect(func(at: Vector2) -> void: in_hand.hover(at))
	view.cancelled.connect(func() -> void: in_hand.cancel())
	marks.painter = _draw_marks
	changed(false)
	take_up(0)


## True while a trailer the player's rig tows is on the floor being built, in place of the rig.
func building_trailer() -> bool:
	return model != tower


## The rig the one on the floor hangs on: the player's rig, or the trailer in front of it. The rig itself on
## the floor while no trailer is.
func front() -> RigModel:
	return _fronts.back() if not _fronts.is_empty() else model


## Put the trailer the rig on the floor tows on the floor to build (the player's rig's own, or the next in the
## row behind the trailer being built), or (new, or towing none) a bare trailer frame. Every change to it is
## the trailer that rig tows. back_one() brings the one in front of it back, back_to_rig() the player's rig.
func build_trailer(new := false) -> void:
	if _fronts.size() >= RigHitch.MOST_TOWED:
		say("That is %d trailers in a row: the most one rig pulls." % RigHitch.MOST_TOWED)
		return
	in_hand.cancel()
	var data: Variant = model.trailer if not new and not model.trailer.is_empty() else JsonFile.read(RigHitch.NEW_TRAILER)
	if not data is Dictionary:
		return
	remember()   # Ctrl+Z on the rig in front, once it is back, brings back the trailer it towed before
	_fronts.append(model)
	_front_undos.append(_undo.duplicate())
	_undo.clear()
	_undo_button.disabled = true
	var trailer := RigModel.new(tower.catalog)
	trailer.read(data)
	model = trailer
	_on_the_floor()
	_write_up()
	changed()
	(_tools[2] as PartTool)._open["Trailer parts"] = true   # the coupling, jockey wheel and brakes to hand
	take_up(0 if not bent() else REPAIRS)
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	if _fronts.size() == 1:
		say("The trailer is on the floor. Build it like a rig: it needs no engine. Its coupling, jockey wheel and brakes are under Trailer parts; the coupling is where it hangs on the ball. A tow hitch on its back pulls another trailer. \"Back to %s\" when it is done." % front().name)
	else:
		say("Trailer %d in the row is on the floor, hanging on %s. \"Back to %s\" when it is done." % [_fronts.size(), front().name, front().name])


# The name, paint and bar for the rig now on the floor.
func _on_the_floor() -> void:
	_rig_name.text = model.name
	_frame_rust.set_value_no_signal(model.rust)
	_paint.color = model.paint
	_trailer_bar.visible = building_trailer()
	if building_trailer():
		var row := PackedStringArray()
		for rig in _fronts.slice(1):
			row.append(rig.name)
		_trailer_says.text = "Building the trailer for %s." % tower.name if _fronts.size() == 1 else "Building trailer %d in the row behind %s (behind %s)." % [_fronts.size(), tower.name, ", ".join(row)]
		_back_button.text = "Back to %s" % front().name


# The trailer on the floor goes into the rig in front of it, and that one into the one in front, up to the
# player's rig. Half built (not yet a rig the game can read), the last one that was is kept.
func _write_up() -> void:
	if not building_trailer():
		return
	var kept := _trailer_data()
	if kept.is_empty() and not model.tubes.is_empty():
		return
	var row: Array[Dictionary] = [kept]   # what each rig in front tows, from the one nearest the floor up
	for j in range(_fronts.size() - 1, 0, -1):
		var whole := _fronts[j].as_built()
		whole.trailer = row.back()
		row.append(RigHitch.readable(whole.to_data(true), tower.catalog))
	if row.back().is_empty() and not kept.is_empty():   # (more than the most in a row: the row stays as it was)
		return
	for j in row.size():
		_fronts[_fronts.size() - 1 - j].trailer = row[j]


## A rig carried (a placed part, CarriedRig) put down on the rig on the floor where it touches none of its
## tubes but stands on a trailer in the row behind it: it goes onto that trailer, strapped down there. True if
## it did. Call with the change remembered (undo brings it back where it was).
func onto_trailer(index: int) -> bool:
	if index < 0 or index >= model.parts.size():
		return false
	var placed := model.parts[index]
	if not CarriedRig.is_one(model.catalog.part(placed["part"])):
		return false
	var row := RigHitch.train(model)
	var files := RigHitch.files(model)
	var poses := RigHitch.train_poses(model, view._floor)   # where each trailer stands, in the rig's frame
	for k in row.size():
		var pose := poses[k]
		var whole := RigModel.new(model.catalog)
		whole.read(files[k])
		var on := whole.add_part(placed["part"], (placed["at"] - Vector2(pose[0], pose[1])).rotated(-pose[2]), placed["flip"])
		if RigCheck.new(whole).parts[on] != "":
			continue
		var before := model.trailer.duplicate(true)
		RigHitch.put_in_row(model, k, whole.to_data(true))
		if model.trailer.is_empty() or RigHitch.files(model).size() != files.size():
			model.trailer = before
			continue
		model.remove_part(index)
		return true
	return false


## Bring the rig in front of the trailer on the floor back, towing the trailer as it was built.
func back_one() -> void:
	if not building_trailer():
		return
	in_hand.cancel()
	_write_up()
	var built := model
	model = _fronts.pop_back()
	_undo = _front_undos.pop_back()
	_undo_button.disabled = _undo.is_empty()
	_on_the_floor()
	changed()
	take_up(2)
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	var hangs_on := "the rig" if not building_trailer() else model.name
	if model.trailer.is_empty():
		say("That trailer is not one %s can tow: it is left in the yard." % hangs_on)
	elif RigHitch.of(model).is_empty():
		say("The trailer is built. Put a tow hitch on the back of %s's frame to pull it (Tow hitches)." % model.name)
	else:
		say("%s tows %s." % [model.name, String(model.trailer.get("name", built.name))])


## Bring the player's rig back onto the floor, towing the trailers as they were built.
func back_to_rig() -> void:
	while building_trailer():
		back_one()


# The trailer on the floor as the rig in front keeps it: the rig as built, its load left off, any trailer it
# tows in turn kept.
func _trailer_data() -> Dictionary:
	return RigHitch.readable(model.as_built().to_data(true), model.catalog)


## Call when the garage comes on screen.
func open() -> void:
	back_to_rig()
	_notice.text = ""
	if mods_folder != "":
		look_for_mods()   # what has been put in the mods folder since the garage was last open
		if maker_file != "" and FileAccess.file_exists(maker_file):   # the name may have been typed on the map's mods screen since
			var kept_maker: Variant = JsonFile.read(maker_file)
			if kept_maker is Dictionary and kept_maker.get("maker") is String:
				_maker.text = kept_maker["maker"]
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	changed(false)
	if model.is_damaged():   # nothing is mended unasked: the workshop's counter comes up with what there is to do
		take_up(REPAIRS)
		_notice.text = "The rig has come in with damage. Choose what the workshop puts right, or have all of it done."
	elif in_hand == _tools[REPAIRS]:
		take_up(0)
	if not load.is_empty():   # a load on the rig: the parts tool moves it
		var damage_said := "The rig has come in with damage: see Repairs." if model.is_damaged() else ""
		take_up(2)
		_notice.text = damage_said
		_notice.text = ("%s  Your load is on the rig (%d kg). Drag each piece where you want it to ride: it must touch the frame, or something held on it." % [_notice.text,
				roundi(Loading.carried(model)["kg"])]).strip_edges()


## Call as the rig leaves for a test drive.
func out_for_a_drive() -> void:
	back_to_rig()
	_went_out = model.to_data()


## Call when a test drive ends and the rig rolls back in. What the proving ground did to it is put right
## free: it is again the rig that went out, with whatever damage it went out with.
func back_from_a_drive() -> void:
	var mended := RigHarm.mending(model)
	if not _went_out.is_empty() and model.is_damaged() and model.to_data() != _went_out:
		model.read(_went_out)
		if model.is_damaged():
			_notice.text = "The workshop has put right what the test drive did, free. What the rig came in with is still to do."
		else:
			_notice.text = ("The workshop has straightened the frame and touched up the scrapes.  " + mended).strip_edges()
		_save_in = 0.0
	_went_out = {}
	changed(false)
	refresh_panel()


## True while the frame is bent. It can stay bent as long as the driver likes, and parts, wheels, shafts
## and panels be changed on it (RigModel.settle); only its tubes are not reworked until it is straightened,
## so the frame tool is not handed over.
func bent() -> bool:
	return not model.straight.is_empty()


## What the workshop asks for one of its jobs (RigHarm.workshop_jobs: what, at), or for all of them (""),
## dollars; -1 where nobody is charging.
func price_of(what: String, at := -1) -> int:
	if not price.is_valid():
		return -1
	return price.call(_needs_of(what, at))[0]


## Have the workshop do one of its jobs (what, at), or all of them (""), and pay for it. It cannot be undone.
func repair(what: String, at := -1) -> void:
	var needs := _needs_of(what, at)
	var said := ""
	if what == "":
		var done := PackedStringArray()
		if bent():
			done.append("straightened the frame")
		if not model.scars.is_empty():
			done.append("touched up the scrapes")
		said = ("" if done.is_empty() else "The workshop has %s.  " % " and ".join(done)) + RigHarm.mending(model)
		if not model.put_right():
			return
	else:
		for job in RigHarm.workshop_jobs(model):
			if job["what"] == what and job["at"] == at:
				said = "Done: %s." % String(job["words"]).get_slice(" (", 0).to_lower()
		if not RigHarm.workshop(model, what, at):
			return
	_undo.clear()   # (or Ctrl+Z would bring the damage back and keep the money)
	_undo_button.disabled = true
	if charge.is_valid():
		var bill: Array = charge.call(needs)
		if bill[0] > 0:
			said += "  The bill: $%d (%s)." % [bill[0], bill[1]]
	changed(false)
	_save_in = 0.0
	if not model.is_damaged() and not load.is_empty():
		take_up(2)
	else:
		refresh_panel()
	_notice.text = said.strip_edges()


# What one of the workshop's jobs is of the whole of what the rig needs (RigHarm.needs); "" is the whole.
func _needs_of(what: String, at: int) -> Dictionary:
	if what == "":
		return RigHarm.needs(model)
	for job in RigHarm.workshop_jobs(model):
		if job["what"] == what and job["at"] == at:
			return { what: job["count"] }
	return {}


## Pick up one of the tools, by its place in the row.
func take_up(index: int) -> void:
	if bent() and index == 0:
		index = REPAIRS
	if in_hand != null:
		in_hand.cancel()
	in_hand = _tools[index]
	for i in _tool_buttons.size():
		_tool_buttons[i].set_pressed_no_signal(i == index)
	_hint.text = in_hand.hint()
	_notice.text = ""
	refresh_panel()
	redraw()


## Call before changing the rig, so the change can be undone.
func remember() -> void:
	_undo.append(model.to_data())
	if _undo.size() > UNDO_STEPS:
		_undo.pop_front()
	_undo_button.disabled = false


## Call after changing the rig.
func changed(save_it := true) -> void:
	if building_trailer():
		_write_up()   # (half built, it may not yet be a rig at all: the last that was is kept)
	elif Loading.pieces_on(model) != load:   # another rig was put on the floor, or the floor cleared: the load goes back on, where the loaders would put it
		Loading.take_off(model)
		Loading.put_on(model, load)
	check = RigCheck.new(model)
	view.show_rig(model)
	_show_numbers()
	if in_hand == _tools[0] and bent():   # (Ctrl+Z can bring a bent rig back onto the floor)
		take_up(REPAIRS)
	redraw()
	if save_it:
		_save_in = SAVE_AFTER


func undo() -> void:
	if _undo.is_empty():
		return
	in_hand.cancel()
	model.read(_undo.pop_back())
	_undo_button.disabled = _undo.is_empty()
	changed()
	refresh_panel()


## Write the rig to its file now, if it has changed since it was last written.
func save() -> void:
	if _save_in >= 0.0:
		_save_in = -1.0
		tower.save_file(save_path)


func refresh_panel() -> void:
	_laid_out = false
	_stays_for = 0
	for child in _tool_panel.get_children():
		_tool_panel.remove_child(child)
		child.queue_free()
	in_hand.fill_panel(_tool_panel)
	if _rig_name.text != model.name:
		_rig_name.text = model.name
	_paint.color = model.paint
	PaintRows.show_rust(_frame_rust, model.rust)


## Fill the tool's panel again with its lists left where they are on the screen. A tool marks the top of its
## lists with the meta "stays"; when what stands above that grows or goes (the part just put down is shown
## there), the panel is scrolled by as much, so the list the player is picking from does not jump away.
func refresh_panel_in_place() -> void:
	if _laid_out:   # (filled twice in one frame, the first filling is not laid out yet and says nothing of where its lists are)
		var top := _stays()
		_stays_at = top.position.y - _tool_scroll.scroll_vertical if top != null else NAN
	refresh_panel()
	_stays_for = 0 if is_nan(_stays_at) else 3   # frames after it is laid out again: see _process


func _stays() -> Control:
	for child in _tool_panel.get_children():
		if child.has_meta("stays") and not child.is_queued_for_deletion():
			return child
	return null


func _keep_in_place() -> void:
	var top := _stays()
	if top != null and not is_nan(_stays_at):
		_tool_scroll.scroll_vertical = maxi(roundi(top.position.y - _stays_at), 0)


func _panel_laid_out() -> void:
	_laid_out = true
	if _stays_for > 0:
		_keep_in_place()


# The tool's rows fill the tools panel, however the player has sized it; it scrolls when they are taller.
func _fit_tool_panel() -> void:
	pass


func redraw() -> void:
	marks.queue_redraw()


## A line to the player about what just happened.
func say(text: String) -> void:
	_notice.text = text


## How near the mouse has to be to something to mean it, in metres at the zoom of the moment.
func reach() -> float:
	return PICK_PIXELS / view.pixels_per_metre


func _process(delta: float) -> void:
	if _stays_for > 0 and _laid_out:
		_stays_for -= 1
		_keep_in_place()
	if _save_in >= 0.0 and is_visible_in_tree():
		_save_in -= delta
		if _save_in < 0.0:
			_save_in = 0.0
			save()


# Pixels the panels cover at the left and the right of the floor, where they stand at the sides.
func _clear_left() -> float:
	var most := EDGE
	for box: FloatingPanel in [_tools_box]:
		if box.visible and box.position.x < 300.0:
			most = maxf(most, box.position.x + box.size.x + EDGE)
	return most


func _clear_right() -> float:
	var most := EDGE
	var wide := get_viewport_rect().size.x
	for box: FloatingPanel in [_rig_box, _shelf_box]:
		if box.visible and box.position.x + box.size.x > wide - 300.0:
			most = maxf(most, wide - box.position.x + EDGE)
	return most


# True where a panel or the top bar is under the point, not the floor.
func _over_panels(at: Vector2) -> bool:
	if bar.get_global_rect().has_point(at):
		return true
	for child in get_children():
		if child is FloatingPanel and child.visible and child.get_global_rect().has_point(at):
			return true
	return false


# The view only hears the mouse while it is over the rig. A tool that has something on the mouse needs it
# all the way from the panel: where it is, and where the button comes up.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not event is InputEventMouse:
		return
	var over_rig := not _over_panels(event.position)
	if over_rig and event is InputEventMouseButton and event.pressed:
		_rig_name.release_focus()   # or the keys would go on typing the rig's name
	var at := view.to_metres(event.position - view.global_position)
	if event is InputEventMouseMotion and not over_rig:
		in_hand.hover(at)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		in_hand.mouse_up(at, over_rig)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.pressed:
		return
	var used := true
	match event.physical_keycode:
		KEY_DELETE, KEY_BACKSPACE:
			in_hand.delete()
		KEY_Z:
			if event.ctrl_pressed:
				undo()
			else:
				used = false
		KEY_ESCAPE:
			if event.echo:
				pass
			elif in_hand.busy():
				in_hand.cancel()
			else:
				menu_wanted.emit()
		_:
			used = not event.echo and in_hand.key(event.physical_keycode)
	if used:
		get_viewport().set_input_as_handled()


func _leave(to: Signal) -> void:
	in_hand.cancel()
	back_to_rig()
	save()
	to.emit()


func _start_again() -> void:
	var data: Variant = JsonFile.read(_starting_rig if not building_trailer() else RigHitch.NEW_TRAILER)
	if data == null:
		return
	remember()
	model.read(data)
	changed()
	refresh_panel()
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	say("Back to the rig as it came." if not building_trailer() else "Back to a bare trailer.")


# The ready-made crawler on its tracks, to drive or build from.
func _start_crawler() -> void:
	var data: Variant = JsonFile.read(CRAWLER)
	if data == null:
		return
	remember()
	model.read(data)
	changed()
	refresh_panel()
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	say("A crawler on steel tracks. Its track, wheels and track parts are in the Wheels & tracks tab.")


# The rig on the floor takes the name typed for it.
func _name_typed(typed: String) -> void:
	model.name = typed.strip_edges() if typed.strip_edges() != "" else "My rig"
	_write_up()
	_save_in = SAVE_AFTER


## Put the rig on the floor by under its name, in place of any rig kept under that name.
func keep_rig() -> void:
	_rig_name.release_focus()
	var replaced := shelf.has(model.name)
	if not shelf.keep(model.as_built()):   # what is put by is the rig as built: its damage stays with the one on the floor
		say("Could not save the rig in %s." % shelf.folder)
		return
	_list_kept(model.name)
	say("Saved over the old \"%s\"." % model.name if replaced else "Saved as \"%s\". Change the name to save another." % model.name)


## Bring a kept rig onto the floor in place of the one there. Undo brings that one back.
func take_rig(rig_name: String) -> void:
	var data: Variant = shelf.take(rig_name)
	if data == null:
		_list_kept("")
		return
	in_hand.cancel()
	remember()
	model.read(data)
	model.put_right()   # a rig put by bent comes off the shelf straight
	changed()
	refresh_panel()
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	_list_kept(rig_name)
	say("\"%s\" is on the floor. Ctrl+Z brings back the rig that was." % rig_name)


## Throw away the kept rig chosen in the list: asked twice, since it cannot be undone.
func drop_rig() -> void:
	var chosen := _kept.get_item_text(_kept.selected) if _kept.selected > 0 else ""
	if chosen == "":
		say("Choose a saved rig in the list first.")
	elif _throwing_out != chosen:
		_throwing_out = chosen
		say("Press Delete again to throw away the saved \"%s\". The rig on the floor stays." % chosen)
	else:
		shelf.drop(chosen)
		_list_kept("")
		say("The saved \"%s\" is gone." % chosen)


# Fill the list of kept rigs, with `chosen` showing if it is one of them.
func _list_kept(chosen: String) -> void:
	_throwing_out = ""
	var names := shelf.names()
	_kept.clear()
	_kept.add_item("Load a saved rig (%d)" % names.size() if not names.is_empty() else "No rigs saved yet")
	for rig_name in names:
		_kept.add_item(rig_name)
	_kept.select(maxi(names.find(chosen), -1) + 1)


## Make a mod of the rig on the floor, in the player's mods folder, for them to hand on.
func share_rig() -> void:
	_maker.release_focus()
	_rig_name.release_focus()
	if mods_folder == "":
		return
	var done := Mods.share_rig(model, _maker.text, mods_folder, _picture(), game_build)
	if done["ok"] and maker_file != "":
		var file := FileAccess.open(maker_file, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({ "maker": _maker.text.strip_edges() }))
	say(done["said"])
	look_for_mods()


## Copy the rig on the floor as a rig code (RigCode) for the player to paste wherever they like.
func copy_code() -> void:
	var code := RigCode.make(model.as_built().to_data(true))
	DisplayServer.clipboard_set(code)
	say("The rig code for \"%s\" is copied (%d letters). Paste it anywhere; whoever gets it presses Paste rig code in their garage." % [model.name, code.length()])


## Build the rig from a rig code the player copied, in place of the one on the floor. Undo brings that one back.
func paste_code(pasted: String = "") -> void:
	var got := RigCode.read(pasted if pasted != "" else DisplayServer.clipboard_get(), model.catalog)
	if not got["ok"]:
		say(got["said"])
		return
	in_hand.cancel()
	remember()
	model.read(got["data"])
	changed()
	refresh_panel()
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	var missing := "" if got["left_off"] == 0 else " %d of its parts are not in this game and were left off." % got["left_off"]
	say("%s%s Ctrl+Z brings back the rig that was." % [got["said"], missing])


## Bring a rig that came in a mod onto the floor in place of the one there. Undo brings that one back.
## `index` is its place in the list of them.
func take_shared(index: int) -> void:
	if index < 0 or index >= _shared_rigs.size():
		return
	var rig := _shared_rigs[index]
	var data: Variant = Mods.take_rig(rig["file"], model.catalog)
	if data == null:
		say("\"%s\" is no longer in the mods folder, or its file is no longer one the game can read." % rig["name"])
		look_for_mods()
		return
	in_hand.cancel()
	remember()
	model.read(data)
	changed()
	refresh_panel()
	view.look_at_rig(model, _clear_left(), _clear_right(), ScreenBar.HEIGHT)
	_shared.select(index + 1)
	var missing := "" if rig["left_off"] == 0 else " %d of its parts are not in this game and were left off." % rig["left_off"]
	say("\"%s\" by %s is on the floor.%s Ctrl+Z brings back the rig that was." % [rig["name"], rig["by"], missing])


## Look through the mods folders again: what has been put there since shows in the list.
func look_for_mods() -> void:
	mods = Mods.read(mod_folders, model.catalog)
	_shared_rigs = mods.rigs()
	if _shared == null:
		return
	_shared.clear()
	_shared.add_item("Load a rig from a mod (%d)" % _shared_rigs.size() if not _shared_rigs.is_empty() else "No rigs from mods yet")
	for rig in _shared_rigs:
		_shared.add_item("%s, by %s" % [rig["name"], rig["by"]])
	_shared.select(0)


# Show the mods folder in the computer's own file browser, made first if it is not there yet.
func _open_mods_folder() -> void:
	DirAccess.make_dir_recursive_absolute(mods_folder)
	OS.shell_open(ProjectSettings.globalize_path(mods_folder))
	look_for_mods()
	var turned_away := "" if mods.refused.is_empty() else " %d turned away: %s: %s." % [mods.refused.size(), mods.refused[0]["what"].get_file(), mods.refused[0]["why"]]
	say("Mods go in %s, each in a folder of its own. %d found.%s" % [ProjectSettings.globalize_path(mods_folder), mods.found.size(), turned_away])


# A picture of the rig on the floor as the garage shows it, for a shared rig's page; null where there is
# no screen to take it from.
func _picture() -> Image:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return null
	var shown := get_viewport().get_texture().get_image()
	if shown == null or shown.is_empty():
		return null
	var floor_from := int(_tools_box.global_position.x + _tools_box.size.x + EDGE) if _tools_box.visible and _tools_box.position.x < 200.0 else 0   # the floor is what lies right of the tools
	if floor_from > 0 and shown.get_width() - floor_from > 200:
		shown = shown.get_region(Rect2i(floor_from, 0, shown.get_width() - floor_from, shown.get_height()))
	if shown.get_width() > PICTURE_WIDEST:   # a small file: a mod's page takes a picture of under 1 MB
		shown.resize(PICTURE_WIDEST, roundi(shown.get_height() * float(PICTURE_WIDEST) / shown.get_width()), Image.INTERPOLATE_LANCZOS)
	return shown


func _clear() -> void:
	remember()
	model.read({ "name": model.name, "paint": model.paint.to_html(false), "width": model.width, "drag_area": model.drag_area, "tube_stock": model.tube_stock })
	changed()
	refresh_panel()
	say("An empty floor. Ctrl+Z brings the rig back.")


func _paint_changed(colour: Color) -> void:
	model.paint = colour
	changed()


func _rust_changed(wear: float) -> void:
	model.rust = wear
	changed()


func _show_numbers() -> void:
	_test_drive.disabled = tower.tubes.is_empty() if building_trailer() else not check.can_drive()
	var jobs := RigHarm.workshop_jobs(model).size()
	_tool_buttons[0].disabled = bent()
	_tool_buttons[0].tooltip_text = "The frame's tubes can be changed once it is straightened (Repairs)." if bent() else ""
	_tool_buttons[REPAIRS].text = _tools[REPAIRS].title() if jobs == 0 else "%s (%d)" % [_tools[REPAIRS].title(), jobs]
	var held := check.held_copy()
	var weights := RigWeights.new(held, RigDriveline.new(held))
	var lines := PackedStringArray()
	if held.tubes.is_empty():
		lines.append("Nothing built yet.")
	else:
		lines.append("Weighs %d kg." % roundi(weights.mass) if weights.freight <= 0.0 else "Weighs %d kg with its load of %d kg on." % [roundi(weights.mass), roundi(weights.freight)])
		var names := held.station_names()
		var shares := PackedStringArray()
		for i in held.stations.size():
			shares.append("%s %d%%" % [names[i].to_lower(), roundi(weights.share(i) * 100.0)])
		if shares.size() > 1 and not building_trailer():   # (a trailer's weight is shared with the ball: see _trailer_numbers)
			lines.append("On the wheels: %s." % ", ".join(shares))
		var fuel := Haulage.tanks_on(held)
		if building_trailer():
			_trailer_numbers(held, weights, lines)
		elif fuel["litres"] > 0.0:
			lines.append("Fuel: its tanks hold %d litres%s." % [roundi(fuel["litres"]), "" if fuel["cans"] == 0 else ", and %d more in cans" % roundi(fuel["cans"] * fuel["can_litres"])])
		else:
			lines.append("No fuel tank: on a route it runs from one small can. Tanks are under Fuel and water.")
	var towed := RigHitch.towed(model)
	if towed != null:
		var row := RigHitch.train(model)
		if row.size() > 1:
			var names := PackedStringArray()
			var kg := 0.0
			for link in row:
				names.append((link["rig"] as RigModel).name)
				kg += RigHitch.weight(link["rig"])
			lines.append("Tows %d in a row: %s, %d kg in all." % [row.size(), ", then ".join(names), roundi(kg)])
		else:
			lines.append("Tows %s, %d kg%s." % [towed.name, roundi(RigHitch.weight(towed)), "" if not RigHitch.of(model).is_empty() else ", once it has a hitch to hang on"])
		for link in row:
			if RigHitch.needs_towbar(link["rig"]):
				lines.append("%s has no towbar: hung straight on the ball it lifts or bears down on it. \"Build this trailer\" and pin a towbar to its nose." % (link["rig"] as RigModel).name)
	_numbers.text = "\n".join(lines)
	var problems := check.problems()
	if building_trailer():
		problems = _trailer_problems(problems)
	if problems.size() > MOST_PROBLEMS:
		var more := problems.size() - MOST_PROBLEMS + 1
		problems.resize(MOST_PROBLEMS - 1)
		problems.append("...and %d more." % more)
	_problems.text = "\n".join(problems)
	_problems.visible = not problems.is_empty()


# What a trailer puts on the ball and whether the rig's hitch is made for it.
func _trailer_numbers(held: RigModel, weights: RigWeights, lines: PackedStringArray) -> void:
	if held.stations.is_empty():
		return
	var ball := RigHitch.on_ball(held)
	var share := ball / weights.mass if weights.mass > 0.0 else 0.0
	var bar := RigHitch.towbar(held)
	if not bar.is_empty():
		lines.append("On a %s (%.1f m): its own wheels carry it, the ball bears about %d kg." % [String(bar["name"]).to_lower(), bar["long"], roundi(ball)])
		var rise := RigHitch.bar_rise(front(), RigHitch.of(front()), held)
		if absf(rise) > LEVEL_BAR:
			lines.append("The bar runs %d cm %s from the ball to the pin: within %d cm of level is best, or the pull %s the tail of %s." % [roundi(absf(rise) * 100.0), "up" if rise > 0.0 else "down",
					roundi(LEVEL_BAR * 100.0), "lifts" if rise > 0.0 else "drags down", front().name])
		if weights.mass > bar["tow_kg"]:
			lines.append("Heavier than the towbar is made for (%d kg): it may tear off." % roundi(bar["tow_kg"]))
	elif ball < 0.0:
		lines.append("It lifts the ball by %d kg: too much weight behind the axle." % roundi(-ball))
	else:
		lines.append("On the ball: %d kg (%d%%)%s" % [roundi(ball), roundi(share * 100.0),
				". Light: about a tenth of its weight is best." if share < 0.05 else (". Heavy on the ball." if share > 0.2 else ".")])
	var hitch := RigHitch.of(front())
	if hitch.is_empty():
		lines.append("%s has no tow hitch yet." % front().name)
	elif weights.mass > hitch["tow_kg"]:
		lines.append("More than the %s is made to tow (%d kg): it may tear off." % [String(hitch["name"]).to_lower(), roundi(hitch["tow_kg"])])
	else:
		lines.append("The %s tows up to %d kg." % [String(hitch["name"]).to_lower(), roundi(hitch["tow_kg"])])
	lines.append("Brakes with the rig's pedal." if RigHitch.carries(held, "trailer_brakes") else "No brakes of its own: it pushes the rig when it stops.")


# A trailer needs no engine; it does want something to hang on the ball by.
func _trailer_problems(problems: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for line in problems:
		if not line.begins_with("No engine"):
			out.append(line)
	var held := check.held_copy()
	if RigHitch.needs_towbar(held):
		out.append("No towbar: a vehicle towed on its own wheels hung straight on the ball by its frame lifts or bears down on it. Pin a towbar (Trailer parts) to its nose.")
	elif not model.tubes.is_empty() and not RigHitch.has_coupling(held):
		out.append("No coupling: it hangs by the front of its frame. The trailer coupling is under Trailer parts.")
	elif RigHitch.any_towbar(model) and RigHitch.towbar(held).is_empty():
		out.append("The towbar is not on the frame (ringed in red): drag it onto a tube at the nose.")
	return out


# What is not held is ringed in red whatever tool is in hand; the tool in hand draws its own marks on top.
func _draw_marks(pen: GarageMarks) -> void:
	for piece in model.fitted():
		if check.parts[piece["of"]] != "":
			pen.box(RigModel.rect_of(piece), GarageMarks.BAD)
	for i in model.stations.size():
		if check.stations[i] != "":
			pen.circle(model.stations[i]["hub"], model.tyre_of(i)["radius"], GarageMarks.BAD)
	for i in model.panels.size():
		if check.panels[i] != "":
			var outline: PackedVector2Array = model.panels[i]["points"].duplicate()
			outline.append(outline[0])
			pen.path(outline, GarageMarks.BAD)
	if not model.tubes.is_empty():
		var held := check.held_copy()
		var centre := RigWeights.new(held, RigDriveline.new(held)).centre
		pen.ring(centre, 9.0, GarageMarks.INK, 1.5)
		pen.line(centre - Vector2(0.06, 0.0), centre + Vector2(0.06, 0.0), GarageMarks.INK, 1.5)
		pen.line(centre - Vector2(0.0, 0.06), centre + Vector2(0.0, 0.06), GarageMarks.INK, 1.5)
	in_hand.draw(pen)


func _build() -> void:
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(marks)

	# The tools: down the left, as tall as the screen
	_tools_box.id = "garage_tools"
	_tools_box.title = "Tools"
	_tools_box.starts_size = Vector2(520.0, 2000.0)   # wide enough for the tool tabs on one row
	_tools_box.starts_at = Vector2(0.0, 0.0)
	_tools_box.smallest = Vector2(380.0, 260.0)
	_tools_box.scrolls = false
	_tools_box.can_close = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_tools_box.add_child(column)
	column.add_child(_trailer_bar)
	_trailer_bar.visible = false
	_trailer_says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trailer_bar.add_child(PanelKit.text(_trailer_says, "", 16, PanelKit.AMBER))
	_back_button = PanelKit.button("Back to the rig", back_one)
	_trailer_bar.add_child(_back_button)
	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", 3)
	tools.add_theme_constant_override("v_separation", 3)
	column.add_child(tools)
	for i in _tools.size():
		var pick := PanelKit.button(("%d  " % (i + 1)) + _tools[i].title(), take_up.bind(i), "Tab")
		pick.toggle_mode = true
		pick.tooltip_text = "%s (key %d)" % [_tools[i].title(), i + 1]
		if i == REPAIRS:   # the workshop's counter is not a building tool: it stands apart
			var apart := Control.new()
			apart.custom_minimum_size.x = 10.0
			tools.add_child(apart)
		tools.add_child(pick)
		_tool_buttons.append(pick)
	column.add_child(PanelKit.text(_hint, "", 14, PanelKit.DIM))
	_hint.visible = _hints_shown()
	_tool_panel.add_theme_constant_override("separation", 6)
	_tool_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tool_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tool_scroll.custom_minimum_size.y = 120.0
	_tool_scroll.add_child(_tool_panel)
	column.add_child(_tool_scroll)
	_tool_panel.sort_children.connect(_panel_laid_out)
	add_child(_tools_box)

	# The rig: its frame's paint, the numbers, what is wrong. Top right.
	_rig_box.id = "garage_rig"
	_rig_box.title = "The rig"
	_rig_box.starts_size = Vector2(400.0, 0.0)
	_rig_box.starts_at = Vector2(1.0, 0.0)
	_rig_box.smallest = Vector2(300.0, 120.0)
	var about := VBoxContainer.new()
	about.add_theme_constant_override("separation", 6)
	_rig_box.add_child(about)
	about.add_child(PanelKit.text(_notice, "", 16, PanelKit.AMBER))
	about.add_child(PanelKit.text(_numbers, "", 17, PanelKit.INK))
	about.add_child(PanelKit.text(_problems, "", 15, PanelKit.AMBER))
	about.add_child(HSeparator.new())
	var paint_row := PanelKit.row()
	about.add_child(paint_row)
	paint_row.add_child(PanelKit.line("Frame paint", 15, PanelKit.INK))
	_paint.custom_minimum_size = Vector2(120.0, 34.0)
	_paint.focus_mode = Control.FOCUS_NONE
	_paint.edit_alpha = false
	_paint.pressed.connect(remember)
	_paint.color_changed.connect(_paint_changed)
	paint_row.add_child(_paint)
	_frame_rust = PaintRows.rust(about, self, model.rust, _rust_changed, 44.0)
	var legend := PanelKit.hint("The ringed cross is where the weight is centred. Wheel: zoom. Right-drag: move the view.")
	legend.visible = _hints_shown()
	about.add_child(legend)
	add_child(_rig_box)

	# Rigs kept by name, and sharing. Under the rig's panel.
	_shelf_box.id = "garage_shelf"
	_shelf_box.title = "Saved rigs and sharing"
	_shelf_box.starts_size = Vector2(400.0, 0.0)
	_shelf_box.starts_at = Vector2(1.0, 1.0)   # under the rig box, at the bottom right
	_shelf_box.smallest = Vector2(300.0, 100.0)
	var shelf_rows := VBoxContainer.new()
	shelf_rows.add_theme_constant_override("separation", 8)
	_shelf_box.add_child(shelf_rows)
	var named := PanelKit.row()
	shelf_rows.add_child(named)
	_rig_name.text = model.name
	_rig_name.placeholder_text = "The rig's name"
	_rig_name.max_length = 40
	_rig_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rig_name.custom_minimum_size.y = 36.0
	_rig_name.text_changed.connect(_name_typed)
	_rig_name.text_submitted.connect(func(_typed: String) -> void: keep_rig())
	named.add_child(_rig_name)
	named.add_child(PanelKit.button("Save rig", keep_rig))
	var kept := PanelKit.row()
	shelf_rows.add_child(kept)
	_kept = PanelKit.chooser(PackedStringArray(), -1, func(index: int) -> void:
		if index > 0:
			take_rig(_kept.get_item_text(index)))
	kept.add_child(_kept)
	kept.add_child(PanelKit.danger("Delete", drop_rig))
	_list_kept("")
	if mods_folder != "":
		shelf_rows.add_child(HSeparator.new())
		var shared := PanelKit.row()
		shelf_rows.add_child(shared)
		_shared = PanelKit.chooser(PackedStringArray(), -1, func(index: int) -> void: take_shared(index - 1))
		shared.add_child(_shared)
		shared.add_child(PanelKit.button("Mods folder", _open_mods_folder))
		var sharing := PanelKit.row()
		shelf_rows.add_child(sharing)
		var kept_maker: Variant = JsonFile.read(maker_file) if maker_file != "" and FileAccess.file_exists(maker_file) else null
		_maker.text = String(kept_maker.get("maker", "")) if kept_maker is Dictionary and kept_maker.get("maker") is String else ""
		_maker.placeholder_text = "Made by: your name"
		_maker.max_length = 40
		_maker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_maker.custom_minimum_size.y = 36.0
		_maker.text_submitted.connect(func(_typed: String) -> void: share_rig())
		sharing.add_child(_maker)
		sharing.add_child(PanelKit.button("Share rig", share_rig))
		var codes := PanelKit.row()
		shelf_rows.add_child(codes)
		var copy := PanelKit.button("Copy rig code", copy_code)
		copy.tooltip_text = "Copy this rig as one line of text, to paste in a chat or a forum"
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		codes.add_child(copy)
		var paste := PanelKit.button("Paste rig code", paste_code)
		paste.tooltip_text = "Build the rig from a rig code you have copied (starts with %s)" % RigCode.PREFIX
		paste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		codes.add_child(paste)
		look_for_mods()
	add_child(_shelf_box)

	# The top bar: undo and starting again in the middle, leaving on the right
	add_child(bar)
	_undo_button = PanelKit.button("Undo", undo)
	_undo_button.tooltip_text = "Undo (Ctrl+Z)"
	_undo_button.disabled = true
	bar.middle.add_child(_undo_button)
	var fresh := MenuButton.new()
	fresh.text = "Start again"
	fresh.flat = false
	fresh.focus_mode = Control.FOCUS_NONE
	fresh.tooltip_text = "A fresh rig on the floor (Undo brings this one back)"
	fresh.get_popup().add_item("The long-travel buggy", 0)
	fresh.get_popup().add_item("A crawler on tracks", 1)
	fresh.get_popup().add_separator()
	fresh.get_popup().add_item("An empty floor", 2)
	fresh.get_popup().id_pressed.connect(func(picked: int) -> void:
		if picked == 0:
			_start_again()
		elif picked == 1:
			_start_crawler()
		else:
			_clear())
	bar.middle.add_child(fresh)
	bar.right.add_child(PanelKit.button("Back to the map", _leave.bind(done)))
	_test_drive = PanelKit.primary("Test drive", _leave.bind(test_drive_requested))
	_test_drive.custom_minimum_size = Vector2(170.0, 38.0)
	bar.right.add_child(_test_drive)
	bar.right.move_child(bar.right.get_child(0), bar.right.get_child_count() - 1)   # Panels last
	bar.set_title("The garage")
	if _save_in >= 0.0:
		_save_in = -1.0
		tower.save_file(save_path)


## The top bar's menu, the player's widgets and where the panels were left, once the game has them.
func bar_setup(menu: GameMenu, widgets: CustomWidgets, places: PanelPlaces) -> void:
	bar.setup("garage", "The garage", menu, widgets, places, ui_elements, self)
	for box: FloatingPanel in [_tools_box, _rig_box, _shelf_box]:
		box.setup(places)


## The pieces of the garage a widget of the player's can hold.
func ui_elements() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for i in _tools.size():
		list.append(UiElements.element("tool_%d" % i, "Tool: %s" % _tools[i].title(), "Garage tools", func() -> Control: return UiElements.action(_tools[i].title(), take_up.bind(i), "Tab")))
	list.append(UiElements.element("test_drive", "Test drive", "Garage", func() -> Control: return UiElements.action("Test drive", _leave.bind(test_drive_requested), "Primary")))
	list.append(UiElements.element("to_map", "Back to the map", "Garage", func() -> Control: return UiElements.action("Back to the map", _leave.bind(done))))
	list.append(UiElements.element("undo", "Undo", "Garage", func() -> Control: return UiElements.action("Undo", undo)))
	list.append(UiElements.element("save_rig", "Save rig", "Garage", func() -> Control: return UiElements.action("Save rig", keep_rig)))
	list.append(UiElements.element("weight", "Weight", "The rig", func() -> Control: return UiElements.readout("Weighs", func() -> String:
		return _numbers.text.get_slice("\n", 0).trim_prefix("Weighs ").trim_suffix("."))))
	list.append(UiElements.element("numbers", "The rig's numbers", "The rig", func() -> Control:
		var copy := PanelKit.text(Label.new(), _numbers.text, 16, PanelKit.INK)
		var timer := Timer.new()
		timer.wait_time = 0.3
		timer.autostart = true
		timer.timeout.connect(func() -> void: copy.text = _numbers.text)
		copy.add_child(timer)
		return copy))
	list.append(UiElements.element("problems", "What is wrong with it", "The rig", func() -> Control:
		var copy := PanelKit.text(Label.new(), _problems.text, 15, PanelKit.AMBER)
		var timer := Timer.new()
		timer.wait_time = 0.3
		timer.autostart = true
		timer.timeout.connect(func() -> void: copy.text = _problems.text)
		copy.add_child(timer)
		return copy))
	return list


func _hints_shown() -> bool:
	var settings: GameSettings = GameSettings._shared
	return settings == null or bool(settings.get_value("hints"))


