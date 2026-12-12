class_name ObstaclePanel
extends PanelContainer
## The player's obstacle editor on a drive (F3): pick one of their obstacles or start a new one, draw its
## shape as the drive sees it from the side, and set its rules: how long and how tall, how often it turns
## up and how big, on which surfaces and in which continents, and what it is made of. Every change is kept
## at once in the obstacles file, and the ground is laid again when the mouse lets go.

signal changed            # the obstacles are other than they were: the ground wants laying again
signal go_to(x: float)    # the player asks to be set down at x

const WIDTH := 430.0
const SOLID := 0.93
const AHEAD := 9.0        # one put down by hand begins this far ahead of the rig, or as soon after as it fits,
const AHEAD_TRIES := 12   # looked for this many times,
const AHEAD_STEP := 4.0   # this much further on each time
const BEFORE := 9.0       # "take me to the next one" sets the rig down this far short of it
const NEXT_WITHIN := 20000.0   # the next one is looked for this far ahead
const NEAR := 150.0       # "the ones I put near here": within this of the rig
const TOOLS: Array[String] = ["Draw", "Smooth", "Flatten"]
const SLIDERS: Array[Dictionary] = [
	{ "key": "length", "label": "Long", "hint": "from end to end, at size 1", "min": 1.0, "max": 60.0, "step": 0.5, "unit": " m" },
	{ "key": "tall", "label": "Tall and deep", "hint": "the top and the bottom of the drawing", "min": 0.1, "max": 4.0, "step": 0.05, "unit": " m" },
	{ "key": "every_m", "label": "One about every", "hint": "of ground it may lie on", "min": 20.0, "max": 20000.0, "step": 10.0, "unit": " m" },
	{ "key": "least", "label": "Smallest", "hint": "times the size drawn", "min": 0.25, "max": 3.0, "step": 0.05, "unit": "x" },
	{ "key": "most", "label": "Biggest", "hint": "each one is somewhere between", "min": 0.25, "max": 3.0, "step": 0.05, "unit": "x" },
]
const ALL_SLIDERS: Array[Dictionary] = [
	{ "key": "often", "label": "How often", "hint": "2x: twice as many of every one in use", "min": 0.25, "max": 4.0, "step": 0.05, "unit": "x" },
	{ "key": "severe", "label": "How severe", "hint": "how tall and deep they all stand", "min": 0.0, "max": 3.0, "step": 0.05, "unit": "x" },
	{ "key": "stretch", "label": "Stretched or squeezed", "hint": "how long they all lie: under 1x is steeper", "min": 0.4, "max": 3.0, "step": 0.05, "unit": "x" },
]
## The rocks and logs every country lays by its own recipe (Rubble), as a whole. Jim, 2026-12-11: "give me
## the ability to change how the rocks and logs render, size, frequency, etc."
const RUBBLE_SLIDERS: Array[Dictionary] = [
	{ "key": "amount", "label": "Rocks", "hint": "times as many as the country's own; 0 for none", "min": 0.0, "max": 4.0, "step": 0.05, "unit": "x" },
	{ "key": "logs", "label": "Fallen logs and roots", "hint": "times as many; 0 for none", "min": 0.0, "max": 4.0, "step": 0.05, "unit": "x" },
	{ "key": "size", "label": "Size", "hint": "times as big as each country grows them", "min": 0.4, "max": 2.5, "step": 0.05, "unit": "x" },
	{ "key": "tall", "label": "How far they stand out", "hint": "1x: what a stock rig can crawl over; more buries less of each", "min": 0.5, "max": 3.0, "step": 0.05, "unit": "x" },
]
const SOIL_SLIDER := { "key": "soil_m", "label": "Let in this deep", "hint": "a mound is made of it all through", "min": 0.0, "max": 2.0, "step": 0.05, "unit": " m" }

var collections := VBoxContainer.new()   # which obstacles are used on the road: the player's own and each collection
var collection_name := LineEdit.new()
var from_mods: OptionButton   # the obstacles that came in mods, under a first line that is none of them
var _from_mods: Array[Dictionary] = []   # what that list shows (Mods.obstacles)
var canvas := ObstacleCanvas.new()
var kind := {}            # the one being drawn
var kinds_box: OptionButton
var name_box := LineEdit.new()
var on_box := CheckBox.new()
var flips_box := CheckBox.new()
var water_box := CheckBox.new()
var scatter_box := CheckBox.new()
var sliders := {}         # each slider by its key
var where_boxes := {}     # the tick box of each surface and continent, by "on <id>" and "in <id>"
var soil_box: OptionButton
var says := PanelKit.text(Label.new(), "", 13, PanelKit.AMBER)

var _all: Obstacles
var _soils: SoilTable
var _ground: GroundSource
var _rig_x: Callable
var _soil_ids := PackedStringArray([""])
var _tool_buttons: Array[Button] = []
var _readout := PanelKit.text(Label.new(), "", 13, PanelKit.DIM)
var _delete: Button
var _setting_up := false


func setup(all: Obstacles, soils: SoilTable, ground: GroundSource, rig_x: Callable) -> void:
	_all = all
	_soils = soils
	_ground = ground
	_rig_x = rig_x
	var box := UiTheme.panel_box()
	add_theme_stylebox_override("panel", box)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	scroll.custom_minimum_size.y = 200.0   # never squeezed to nothing, whatever holds it
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.custom_minimum_size.x = WIDTH
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	var room := Control.new()   # the bar a floating panel shows along its top lies over this
	room.custom_minimum_size.y = FloatingPanel.BAR_HEIGHT - 8.0
	column.add_child(room)
	column.add_child(PanelKit.text(Label.new(), "Draw a shape of ground and say where it turns up. F3 puts this away.", 13, PanelKit.DIM))

	column.add_child(PanelKit.line("All obstacles together", 16, PanelKit.INK))
	for spec in ALL_SLIDERS:
		var key: String = spec["key"]
		var whole := spec.duplicate()
		whole["value"] = all.get(key)
		whole["book"] = 1.0
		var row := TuningPanel.slider_row(whole, func(to: float) -> void: _all.set(key, to), func() -> void: _keep(true), WIDTH)
		sliders[key] = row.get_child(1)
		column.add_child(row)
	column.add_child(PanelKit.line("Rocks and logs (made new on every drive)", 16, PanelKit.INK))
	for spec in RUBBLE_SLIDERS:
		var key: String = spec["key"]
		var whole := spec.duplicate()
		whole["value"] = Rubble.shared().get(key)
		whole["book"] = 1.0
		var row := TuningPanel.slider_row(whole, func(to: float) -> void: Rubble.shared().set(key, to), func() -> void: _keep(true), WIDTH)
		sliders["rubble " + key] = row.get_child(1)
		column.add_child(row)
	column.add_child(PanelKit.line("Used on the road", 16, PanelKit.INK))
	column.add_child(collections)
	if Mods.home.get("folder", "") != "":
		var share := PanelKit.row()
		collection_name.placeholder_text = "a name for your collection"
		collection_name.max_length = 40
		collection_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		collection_name.process_mode = Node.PROCESS_MODE_ALWAYS
		collection_name.editing_toggled.connect(func(typing: bool) -> void:
			get_tree().paused = typing
			if not typing:
				collection_name.release_focus())
		visibility_changed.connect(func() -> void:
			if not is_visible_in_tree() and collection_name.is_editing():
				collection_name.unedit())
		share.add_child(collection_name)
		share.add_child(_small_button("Share as a collection", share_collection))
		column.add_child(share)
	list_collections()
	column.add_child(PanelKit.line("One obstacle", 16, PanelKit.INK))

	var pick := PanelKit.row()
	kinds_box = PanelKit.chooser(PackedStringArray(), -1, func(at: int) -> void: show_kind(_all.kinds[at]))
	pick.add_child(kinds_box)
	pick.add_child(_small_button("New", new_kind))
	pick.add_child(_small_button("Copy", func() -> void:
		if not kind.is_empty():
			show_kind(_all.copy_of(kind, _free_name(kind["name"])))
			_keep(true)))
	_delete = _small_button("Delete", _delete_pressed)
	pick.add_child(_delete)
	column.add_child(pick)
	if Mods.home.get("folder", "") != "":   # sharing: this one out as a mod, and other people's in
		var sharing := PanelKit.row()
		from_mods = PanelKit.chooser(PackedStringArray(), -1, func(at: int) -> void: take_from_mod(at - 1))
		sharing.add_child(from_mods)
		sharing.add_child(_small_button("Share this one", share_kind))
		column.add_child(sharing)
		visibility_changed.connect(func() -> void:
			if is_visible_in_tree():
				look_for_mods())
		look_for_mods()

	var naming := PanelKit.row()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.max_length = 40
	name_box.placeholder_text = "its name"
	name_box.tooltip_text = "The game waits while you type a name. Enter when done."
	name_box.process_mode = Node.PROCESS_MODE_ALWAYS   # typed in while the game waits
	name_box.editing_toggled.connect(func(typing: bool) -> void:   # (Enter and Esc both end the typing)
		get_tree().paused = typing
		if not typing:
			name_box.release_focus()
			_all.save())
	name_box.text_changed.connect(_named)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree() and name_box.is_editing():
			name_box.unedit())
	naming.add_child(name_box)
	PanelKit.tick_box(on_box, "In use", false)
	on_box.toggled.connect(func(on: bool) -> void:
		if not _setting_up and not kind.is_empty():
			kind["on"] = on
			_list_kinds()
			_keep(true))
	naming.add_child(on_box)
	column.add_child(naming)

	var tools := PanelKit.row()
	for n in TOOLS.size():
		var button := _small_button(TOOLS[n], func() -> void: _take_tool(n))
		button.toggle_mode = true
		_tool_buttons.append(button)
		tools.add_child(button)
	tools.add_child(_small_button("Undo", func() -> void:
		if canvas.undo():
			_keep(true)))
	column.add_child(tools)
	_take_tool(ObstacleCanvas.DRAW)
	canvas.custom_minimum_size = Vector2(WIDTH, 180.0)
	canvas.drawn.connect(func() -> void: _keep(true))
	column.add_child(canvas)
	var whole := PanelKit.row()
	whole.add_child(_small_button("End for end", func() -> void: _reshape(func(shape: PackedFloat32Array, n: int) -> float: return shape[Obstacles.SAMPLES - n])))
	whole.add_child(_small_button("Upside down", func() -> void: _reshape(func(shape: PackedFloat32Array, n: int) -> float: return -shape[n])))
	whole.add_child(_small_button("Flat", func() -> void: _reshape(func(_shape: PackedFloat32Array, _n: int) -> float: return 0.0)))
	column.add_child(whole)
	column.add_child(_readout)
	var hand := PanelKit.row()
	hand.add_child(_small_button("Put one ahead of the rig", put_ahead))
	hand.add_child(_small_button("Take me to the next one", _to_the_next))
	column.add_child(hand)
	says.custom_minimum_size.x = WIDTH
	column.add_child(says)

	for spec in SLIDERS:
		column.add_child(_slider(spec))
	PanelKit.tick_box(flips_box, "May lie either way round", true)
	flips_box.toggled.connect(func(on: bool) -> void:
		if not _setting_up and not kind.is_empty():
			kind["flips"] = on
			_keep(true))
	column.add_child(flips_box)
	PanelKit.tick_box(water_box, "Its hollow fills with water", false)
	water_box.toggled.connect(func(on: bool) -> void:
		if not _setting_up and not kind.is_empty():
			kind["holds_water"] = on
			_keep(true))
	column.add_child(water_box)
	PanelKit.tick_box(scatter_box, "Only where I put it, never by chance", false)
	scatter_box.toggled.connect(func(on: bool) -> void:
		if not _setting_up and not kind.is_empty():
			kind["scatter"] = not on
			_keep(true))
	column.add_child(scatter_box)

	column.add_child(PanelKit.line("Where it can show up", 16, PanelKit.INK))
	var on_flow := HFlowContainer.new()
	for surface: Array in all.surfaces + [[Obstacles.TRACK, "Proving ground"]]:
		on_flow.add_child(_where_box("on", "not_on", surface[0], surface[1]))
	column.add_child(on_flow)
	if all.packs.size() > 1:
		var in_flow := HFlowContainer.new()
		for pack in all.packs:
			in_flow.add_child(_where_box("in", "not_in", pack, pack.capitalize()))
		column.add_child(in_flow)

	var made := PanelKit.row()
	made.add_child(PanelKit.line("Made of", 16, PanelKit.INK))
	var soil_names := PackedStringArray(["The ground's own soil"])
	for soil in soils.ids.size():
		if soils.is_tuned(soil):
			_soil_ids.append(soils.ids[soil])
			soil_names.append(soils.names[soil])
	soil_box = PanelKit.chooser(soil_names, 0, func(at: int) -> void:
		if not kind.is_empty():
			kind["soil"] = _soil_ids[at]
			_show_soil()
			_keep(true))
	made.add_child(soil_box)
	column.add_child(made)
	column.add_child(_slider(SOIL_SLIDER))

	column.add_child(_small_button("Take away the ones I put near here", _take_away_near))
	canvas.resized.connect(_read_out)
	_list_kinds()


# (A slider tells of a value set from here only once it is on the screen, so the first obstacle is shown now.)
func _ready() -> void:
	if kind.is_empty() and not _all.kinds.is_empty():
		show_kind(_all.kinds[0])


## Turn the panel to one of the player's obstacles.
func show_kind(of: Dictionary) -> void:
	kind = of
	_setting_up = true
	_list_kinds()
	name_box.text = kind["name"]
	on_box.set_pressed_no_signal(kind["on"])
	flips_box.set_pressed_no_signal(kind["flips"])
	water_box.set_pressed_no_signal(kind.get("holds_water", false))
	scatter_box.set_pressed_no_signal(not kind.get("scatter", true))
	sliders["length"].value = kind["length"]
	sliders["tall"].value = kind["tall"]
	sliders["every_m"].value = kind["every_m"]
	sliders["least"].value = kind["size"][0]
	sliders["most"].value = kind["size"][1]
	sliders["soil_m"].value = kind["soil_m"]
	for key: String in where_boxes:
		var box: CheckBox = where_boxes[key]
		box.set_pressed_no_signal(box.get_meta("id") not in kind[box.get_meta("list")])
	soil_box.select(maxi(_soil_ids.find(kind["soil"]), 0))
	_setting_up = false
	_delete.text = "Delete"
	canvas.show_kind(kind)
	_show_soil()
	_read_out()


## Turn the panel to the obstacle the rig is at, one lying in the ground (as GroundSource.obstacles_between
## tells of it), and say which it is.
func show_lying(one: Dictionary) -> void:
	show_kind(one["kind"])
	says.text = "The rig is at this one: %s, %s the size drawn%s." % [kind["name"], TuningPanel._number(one["size"]) + "x", ", put down by hand" if one["placed"] else ""]
	if kind.has("from"):
		says.text += " It is from the collection %s by %s: a change to it lasts until the game is closed. Copy makes one of your own." % [kind["from"], kind["by"]]


## Start a new obstacle: a low mound to draw over, not yet in use.
func new_kind() -> void:
	show_kind(_all.add(_free_name("Obstacle")))
	_keep(false)


## Put one of the kind in hand down ahead of the rig, where it first fits. False if it fits nowhere near.
func put_ahead() -> bool:
	if kind.is_empty():
		return false
	var size: float = 0.5 * (kind["size"][0] + kind["size"][1])
	var long: float = kind["length"] * size * _all.stretch
	var x: float = _rig_x.call()
	for n in AHEAD_TRIES:
		var from := x + AHEAD + n * AHEAD_STEP
		if _ground.obstacle_fits(from, from + long) != "":
			_all.put(kind, _ground.place_of(from + 0.5 * long), size)
			_keep(true)
			says.text = "Put down %d m ahead of the rig. It stays at that place on the map." % roundi(from - x)
			return true
	says.text = "It does not fit on the ground just ahead (water, or two surfaces meeting). Drive on a little and try again."
	return false


func _to_the_next() -> void:
	if kind.is_empty():
		return
	var x: float = _rig_x.call()
	for one in _ground.obstacles_between(x + BEFORE + 1.0, x + NEXT_WITHIN):
		if is_same(one["kind"], kind) and one["from"] > x + BEFORE + 1.0:
			says.text = "This one is %s the size drawn, %d m on from where the rig stood." % [TuningPanel._number(one["size"]) + "x", roundi(one["from"] - x)]
			go_to.emit(one["from"] - BEFORE)
			return
	says.text = "None of these lies within %d km ahead%s." % [roundi(NEXT_WITHIN / 1000.0), "" if kind["on"] else ": it is not in use"]


func _take_away_near() -> void:
	var x: float = _rig_x.call()
	var taken := 0
	for one in _ground.obstacles_between(x - NEAR, x + NEAR):
		if one["placed"]:
			_all.placed.erase(one["of"])
			taken += 1
	if taken > 0:
		_keep(true)
	says.text = "Took away %d." % taken if taken > 0 else "None put down by hand lies within %d m of the rig." % roundi(NEAR)


# Keep the file, and have the ground laid again if its shape may have changed.
## Make a mod of the obstacle shown, in the player's mods folder, for them to hand on.
func share_kind() -> void:
	if kind.is_empty():
		return
	var done := Mods.share_obstacles([kind], kind["name"], Mods.maker(), Mods.home["folder"], Mods.home.get("build", ""))
	says.text = done["said"] if done["ok"] or Mods.maker() != "" else "Type your name first: \"Made by\" in the garage, or on the map under Mods and sharing."
	look_for_mods()


## Take the obstacle at `index` in the list of those from mods into the player's own, in use, and show it.
func take_from_mod(index: int) -> void:
	if index < 0 or index >= _from_mods.size():
		return
	var one := _from_mods[index]
	show_kind(_all.take_in(one["kind"]))
	_list_kinds()
	_keep(true)
	says.text = "\"%s\" by %s is now one of yours, in use. Change it as you like." % [kind["name"], one["by"]]
	from_mods.select(0)


## The tick boxes of what is used on the road: the player's own obstacles, and each collection (a mod
## holding obstacles) as the mods are now.
func list_collections(mods: Mods = null) -> void:
	if mods == null:
		mods = Mods.look() if Mods.home.get("folder", "") != "" else Mods.new()
	_all.use_collections(mods)
	for old in collections.get_children():
		collections.remove_child(old)
		old.queue_free()
	var mine := _all.kinds.filter(func(one: Dictionary) -> bool: return one["on"]).size()
	collections.add_child(_tick("My own obstacles (%d in use)" % mine, _all.mine_on, func(on: bool) -> void:
		_all.mine_on = on
		_keep(true)
		list_collections.call_deferred()))
	for one in mods.found:
		if one["obstacles"].is_empty():
			continue
		var id: String = one["id"]
		collections.add_child(_tick("%s, by %s (%d)" % [one["name"], one["author"], one["obstacles"].size()], _all.collections_on.has(id), func(on: bool) -> void:
			_all.use_collection(id, on, Mods.look())
			changed.emit()
			says.text = "%s: %s." % [one["name"], "its obstacles turn up on the road with the others ticked here" if on else "no longer used"]))
	if collections.get_child_count() == 1 and Mods.home.get("folder", "") != "":
		collections.add_child(PanelKit.text(Label.new(), "A collection is a mod of obstacles. Share yours below, or put someone's in the mods folder, and tick the ones to mix on the road.", 12, PanelKit.DIM))


## Make a mod of all the player's obstacles that are in use, as one collection under the name typed.
func share_collection() -> void:
	var mine: Array = _all.kinds.filter(func(one: Dictionary) -> bool: return one["on"])
	if mine.is_empty():
		says.text = "None of your obstacles is in use: tick In use on the ones to share."
		return
	var title := collection_name.text.strip_edges()
	if title == "":
		says.text = "Give your collection a name first."
		return
	var done := Mods.share_obstacles(mine, title, Mods.maker(), Mods.home["folder"], Mods.home.get("build", ""))
	says.text = (done["said"] + " It holds %d obstacles." % mine.size()) if done["ok"] else (done["said"] if Mods.maker() != "" else "Type your name first: \"Made by\" in the garage, or on the map under Mods and sharing.")
	look_for_mods()


func _tick(words: String, on: bool, toggled: Callable) -> CheckBox:
	var box := CheckBox.new()
	PanelKit.tick_box(box, words, on)
	box.toggled.connect(toggled)
	return box


## Look through the mods folders again: the obstacles in them fill the list.
func look_for_mods() -> void:
	if from_mods == null:
		return
	var mods := Mods.look()
	list_collections(mods)
	_from_mods = mods.obstacles()
	from_mods.clear()
	from_mods.add_item("Add one from a mod (%d)" % _from_mods.size() if not _from_mods.is_empty() else "No obstacles from mods yet")
	for one in _from_mods:
		from_mods.add_item("%s, by %s" % [one["name"], one["by"]])
	from_mods.select(0)


func _keep(relay: bool) -> void:
	_all.touch()
	says.text = ""
	_read_out()
	if relay:
		changed.emit()


func _named(to: String) -> void:
	if not kind.is_empty() and to.strip_edges() != "":
		kind["name"] = to.strip_edges()
		_list_kinds()


func _delete_pressed() -> void:
	if kind.is_empty():
		return
	if _delete.text == "Delete":
		_delete.text = "Sure?"   # asked once more: a drawing is not got back
		return
	_all.remove(kind)
	kind = {}
	canvas.show_kind({})
	_list_kinds()
	if not _all.kinds.is_empty():
		show_kind(_all.kinds[0])
	_keep(true)


func _reshape(by: Callable) -> void:
	if not kind.is_empty():
		canvas.reshape(by)
		_keep(true)


func _take_tool(tool: int) -> void:
	canvas.tool = tool
	for n in _tool_buttons.size():
		_tool_buttons[n].set_pressed_no_signal(n == tool)


func _list_kinds() -> void:
	kinds_box.clear()
	for one in _all.kinds:
		kinds_box.add_item(one["name"] if one["on"] else "%s  (not in use)" % one["name"])
	kinds_box.select(_all.kinds.find(kind))


func _show_soil() -> void:
	var soil := _soils.ids.find(kind["soil"]) if not kind.is_empty() else -1
	canvas.earth = _soils.bared_colours()[soil] if soil >= 0 else ObstacleCanvas.EARTH
	sliders["soil_m"].editable = soil >= 0
	canvas.queue_redraw()


func _read_out() -> void:
	if kind.is_empty():
		_readout.text = "No obstacle yet: press New."
		return
	_readout.text = "Steepest slope %d degrees. Drawn %s times taller than it is long. The ring is a tyre 1 m across." % [
			roundi(Obstacles.steepest_deg(kind)), TuningPanel._number(snappedf(canvas.stretch(), 0.1))]


func _slider(spec: Dictionary) -> VBoxContainer:
	var key: String = spec["key"]
	var whole := spec.duplicate()
	whole["value"] = spec["min"]
	whole["book"] = spec["min"]
	whole["plain"] = true
	var row := TuningPanel.slider_row(whole, func(to: float) -> void: _slid(key, to), func() -> void: _keep(true), WIDTH)
	sliders[key] = row.get_child(1)
	if key == "every_m":
		(sliders[key] as Range).exp_edit = true   # from tens of metres to kilometres: fine at the near end
	return row


func _slid(key: String, to: float) -> void:
	if _setting_up or kind.is_empty():
		return
	match key:
		"least":
			kind["size"][0] = to
			if sliders["most"].value < to:
				sliders["most"].value = to
		"most":
			kind["size"][1] = to
			if sliders["least"].value > to:
				sliders["least"].value = to
		_:
			kind[key] = to
	canvas.queue_redraw()
	_read_out()


# A tick box for one place an obstacle can show up: ticked unless the kind's `list` names it.
func _where_box(prefix: String, list: String, id: String, words: String) -> CheckBox:
	var box := PanelKit.tick_box(CheckBox.new(), words, true)
	box.set_meta("id", id)
	box.set_meta("list", list)
	box.toggled.connect(func(on: bool) -> void:
		if _setting_up or kind.is_empty():
			return
		kind[list].erase(id)
		if not on:
			kind[list].append(id)
		_keep(true))
	where_boxes["%s %s" % [prefix, id]] = box
	return box


func _free_name(wanted: String) -> String:
	var base := wanted.rstrip("0123456789").strip_edges()
	var n := 1
	var taken := func(name: String) -> bool:
		return _all.kinds.any(func(one: Dictionary) -> bool: return one["name"] == name)
	while taken.call("%s %d" % [base, n]):
		n += 1
	return "%s %d" % [base, n]


static func _small_button(words: String, pressed: Callable) -> Button:
	var made := PanelKit.button(words, pressed)
	made.custom_minimum_size.y = 34.0
	return made
