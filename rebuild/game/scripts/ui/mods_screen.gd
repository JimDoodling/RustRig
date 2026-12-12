class_name ModsScreen
extends PanelContainer
## Mods and sharing, over the whole map screen: the name the player shares under, their settings shared as
## a mod, someone else's settings taken up (and their own put back), and the list of the mods the game has
## found with whatever it turned away and why. Rigs are shared in the garage and obstacles in the obstacle
## panel (F3), where they are made; what comes of them is listed here with the rest. Esc or Close puts it away.
## The list is the mod manager: every mod in load order (top wins a clash), each with its switch, arrows to
## move it, its version, maker, size, the build it was made with, and an "outdated" flag with the reasons
## when something in it no longer passes in this game. Mod zips dropped in the mods folder are unpacked
## each time it is looked through, and any mod can be zipped to hand on as one file.

## The player asked for a mod's settings: { file name: contents } (cleaned), and the mod's name.
signal settings_requested(files: Dictionary, from: String)
## The player asked for their own settings back, as they were before the first mod's were taken up.
signal own_settings_requested

const WIDE := 900.0

## Called for the player's own settings files: { file name: where it is kept }.
var own_settings := func() -> Dictionary: return {}
## Called to ask whether there are settings of the player's own put by to go back to.
var has_own_put_by := func() -> bool: return false

var mods: Mods
var _maker := LineEdit.new()
var _title := LineEdit.new()
var _from: OptionButton
var _sets: Array[Dictionary] = []   # what `_from` lists (Mods.settings)
var _back: Button
var _notice := Label.new()
var _list := VBoxContainer.new()


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP   # nothing under it is clicked through it
	var box := UiTheme.panel_box()
	add_theme_stylebox_override("panel", box)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var whole := VBoxContainer.new()
	whole.add_theme_constant_override("separation", 8)
	add_child(whole)
	var top := PanelKit.row()
	var title := PanelKit.line("Mods and sharing", 24, PanelKit.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(PanelKit.button("Close", put_away))
	whole.add_child(top)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	whole.add_child(scroll)
	var middle := CenterContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(middle)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDE
	column.add_theme_constant_override("separation", 10)
	middle.add_child(column)

	column.add_child(PanelKit.text(Label.new(), "A mod is a folder in the mods folder beside the game. It holds rigs, obstacles, settings or parts: numbers and pictures only, nothing that runs, and each file is checked before it is used. To hand one on, press its Zip and send the zip; to use someone's, drop their folder or zip in.", 14, PanelKit.DIM))
	var who := PanelKit.row()
	column.add_child(who)
	who.add_child(PanelKit.line("Made by", 15, PanelKit.INK))
	_plain_box(_maker, "Your name, on everything you share")
	_maker.text_changed.connect(func(typed: String) -> void: Mods.keep_maker(typed))
	who.add_child(_maker)
	who.add_child(PanelKit.button("Mods folder", _open_folder))
	who.add_child(PanelKit.button("Look again", func() -> void:
		look()
		say("%d mod%s found." % [mods.found.size(), "" if mods.found.size() == 1 else "s"])))

	column.add_child(HSeparator.new())
	column.add_child(PanelKit.line("Settings", 18, PanelKit.INK))
	column.add_child(PanelKit.text(Label.new(), "Your settings are how you have tuned the soils, the damage, the land behind the road, and each map's scale and water.", 13, PanelKit.DIM))
	var share := PanelKit.row()
	column.add_child(share)
	share.add_child(PanelKit.line("Share mine as", 15, PanelKit.INK))
	_plain_box(_title, "A name for them")
	_title.text = "My settings"
	_title.text_submitted.connect(func(_typed: String) -> void: share_settings())
	share.add_child(_title)
	share.add_child(PanelKit.button("Share settings", share_settings))
	var take := PanelKit.row()
	column.add_child(take)
	_from = PanelKit.chooser(PackedStringArray(), -1, func(_index: int) -> void: pass)
	take.add_child(_from)
	take.add_child(PanelKit.button("Use these settings", use_chosen))
	_back = PanelKit.button("Put my own back", func() -> void: own_settings_requested.emit())
	take.add_child(_back)
	column.add_child(PanelKit.text(_notice, "", 15, PanelKit.AMBER))

	column.add_child(HSeparator.new())
	var head := PanelKit.row()
	column.add_child(head)
	var found_title := PanelKit.line("Mods, in load order", 18, PanelKit.INK)
	found_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(found_title)
	head.add_child(PanelKit.button("All on", turn_all.bind(true)))
	head.add_child(PanelKit.button("All off", turn_all.bind(false)))
	column.add_child(PanelKit.text(Label.new(), "Higher in the list wins: where two mods have a rig or an obstacle of the same name, the higher one's is used. To take in a mod someone sent as a zip, drop the zip in the mods folder and press Look again.", 13, PanelKit.DIM))
	_list.add_theme_constant_override("separation", 6)
	column.add_child(_list)


## Bring it up, with the mods as they are in the folders now.
func bring_up() -> void:
	_maker.text = Mods.maker()
	_notice.text = ""
	look()
	visible = true


func put_away() -> void:
	visible = false


func say(text: String) -> void:
	_notice.text = text


## Look through the mods folders again and list what is there.
func look() -> void:
	var zips := Mods.take_in_zips(Mods.home.get("folder", "")) if Mods.home.get("folder", "") != "" else { "taken": [], "refused": [] }
	mods = Mods.look()
	mods.refused.append_array(zips["refused"])
	if not zips["taken"].is_empty():
		say("Taken in from zips: %s." % ", ".join(PackedStringArray(zips["taken"])))
	Obstacles.shared().use_collections(mods)   # a collection of obstacles in a mod turned off is no longer laid
	_sets = mods.settings()
	_from.clear()
	_from.add_item("Settings from a mod (%d)" % _sets.size() if not _sets.is_empty() else "No settings from mods yet")
	for one in _sets:
		_from.add_item("%s, by %s: %s" % [one["name"], one["by"], SettingsFile.words(one["files"].keys())])
	_from.select(0)
	_back.disabled = not has_own_put_by.call()
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	if mods.listed.is_empty():
		_list.add_child(PanelKit.text(Label.new(), "None yet. Share a rig in the garage, an obstacle in the obstacle panel (F3 on a drive), or your settings here, and it shows in this list.", 14, PanelKit.DIM))
	for at in mods.listed.size():
		_list.add_child(_mod_row(mods.listed[at], at))
	if not mods.off.is_empty() or not mods.parts().is_empty():
		_list.add_child(PanelKit.text(Label.new(), "A mod turned off is left alone until it is turned on again. Parts a mod adds stay in the garage until the game is started again, so a rig built with them keeps them.", 13, PanelKit.DIM))
	if not mods.refused.is_empty():
		_list.add_child(PanelKit.line("Turned away", 16, PanelKit.AMBER))
	for row in mods.refused:
		_list.add_child(PanelKit.text(Label.new(), "%s: %s" % [row["what"].trim_prefix(Mods.home.get("folder", "")).trim_prefix("/"), row["why"]], 13, PanelKit.DIM))


# One mod's rows in the list: switch, arrows, what it is, and what is wrong with it here if anything.
func _mod_row(one: Dictionary, at: int) -> Control:
	var on := mods.found.has(one)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	var row := PanelKit.row()
	rows.add_child(row)
	var tick := PanelKit.button("On" if on else "Off", turn.bind(one["id"], not on))
	tick.icon = load(UiTheme.UI + ("tick_on.png" if on else "tick_off.png"))
	tick.tooltip_text = "Turn this mod off: nothing in it is used until it is turned on again." if on else "Turn this mod on again."
	tick.custom_minimum_size.x = 90.0
	row.add_child(tick)
	var up := PanelKit.button("Up", move.bind(one["id"], -1))
	up.tooltip_text = "Higher in the load order: it wins over the ones below"
	up.disabled = at == 0
	row.add_child(up)
	var down := PanelKit.button("Down", move.bind(one["id"], 1))
	down.tooltip_text = "Lower in the load order"
	down.disabled = at == mods.listed.size() - 1
	row.add_child(down)
	var status := Mods.status(one) if on else ""
	var words := PanelKit.text(Label.new(), "%d. %s, by %s (version %s, %s): %s" % [at + 1, one["name"], one["author"], one["version"], Mods.size_words(one.get("bytes", 0)),
			(Mods.holds(one) + (", used on the road" if Obstacles.shared().collections_on.has(one["id"]) and not one["obstacles"].is_empty() else "")) if on else "turned off"],
			15, (PanelKit.AMBER if status != "" else PanelKit.INK) if on else PanelKit.DIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.tooltip_text = "%s\nIn %s\n%s" % [one.get("about", ""), ProjectSettings.globalize_path(one["folder"]), _made_for(one)]
	words.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(words)
	var zip := PanelKit.button("Zip", zip_mod.bind(one))
	zip.tooltip_text = "Make one file of this mod to send to someone"
	row.add_child(zip)
	var notes := PackedStringArray()
	notes.append(_made_for(one))
	if status != "":
		notes.append(status)
	if not one.get("covered", []).is_empty():
		notes.append("Covered by a mod higher in the list: " + ", ".join(PackedStringArray(one["covered"])))
	rows.add_child(PanelKit.text(Label.new(), "      " + "\n      ".join(notes), 13, PanelKit.AMBER if status != "" else PanelKit.DIM))
	return rows


# The build and format a mod was made with, in words.
func _made_for(one: Dictionary) -> String:
	var build: String = one.get("game", "")
	var words := "Made with build %s" % build if build != "" else "Made with an unstamped build"
	if build != "" and build == Mods.home.get("build", ""):
		words = "Made with this build"
	return words + "."


## Move one mod up (-1) or down (+1) in the load order, and list the mods again.
func move(id: String, by: int) -> void:
	Mods.move(id, by, PackedStringArray(mods.listed.map(func(one: Dictionary) -> String: return one["id"])))
	look.call_deferred()
	say("%s moved %s." % [mods.mod(id).get("name", id), "up" if by < 0 else "down"])


## Turn every mod on or off.
func turn_all(on: bool) -> void:
	Mods.turn_all(PackedStringArray(mods.listed.map(func(one: Dictionary) -> String: return one["id"])), on)
	look.call_deferred()
	say("Every mod is %s." % ("on" if on else "off: nothing in them is used"))


## Make a zip of one mod, to hand on.
func zip_mod(one: Dictionary) -> void:
	say(Mods.zip_mod(one, Mods.home.get("folder", ""))["said"])


## After a big update (Mods.formats_changed), offer to turn every mod off before they are used.
func ask_after_update() -> void:
	look()
	if mods.found.is_empty():
		return
	var asking := ConfirmationDialog.new()
	asking.title = "The game was updated"
	asking.dialog_text = "This update changed how the game reads mods. Your %d mod%s may not work as they did. Turn them all off for now? You can turn each back on, under Mods and sharing on the map." % [mods.found.size(), "" if mods.found.size() == 1 else "s"]
	asking.ok_button_text = "Turn all mods off"
	asking.cancel_button_text = "Keep them on"
	asking.confirmed.connect(func() -> void:
		turn_all(false)
		asking.queue_free())
	asking.canceled.connect(asking.queue_free)
	get_parent().add_child(asking)
	asking.popup_centered()


## Turn one mod on or off, and list the mods again.
func turn(id: String, on: bool) -> void:
	Mods.turn(id, on)
	look.call_deferred()   # not now: the button that was pressed is in the list
	say("%s is %s." % [mods.mod(id).get("name", id), "on" if on else "off: nothing in it is used"])


## Make a mod of the player's own settings, under the name typed.
func share_settings() -> void:
	_title.release_focus()
	_maker.release_focus()
	var done := Mods.share_settings(own_settings.call(), _title.text, _maker.text, Mods.home.get("folder", ""), Mods.home.get("build", ""))
	look()
	say(done["said"])


## Ask for the settings chosen in the list.
func use_chosen() -> void:
	if _from.selected < 1 or _from.selected > _sets.size():
		say("Choose settings in the list first.")
		return
	var one := _sets[_from.selected - 1]
	settings_requested.emit(one["files"], "%s, by %s" % [one["name"], one["by"]])
	_back.disabled = not has_own_put_by.call()


func _open_folder() -> void:
	var folder: String = Mods.home.get("folder", "")
	DirAccess.make_dir_recursive_absolute(folder)
	OS.shell_open(ProjectSettings.globalize_path(folder))
	say("Mods go in %s, each in a folder of its own." % ProjectSettings.globalize_path(folder))


func _plain_box(box: LineEdit, hint: String) -> void:
	box.placeholder_text = hint
	box.max_length = 40
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size.y = 36.0


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.pressed and event.physical_keycode == KEY_ESCAPE:
		put_away()
		get_viewport().set_input_as_handled()
