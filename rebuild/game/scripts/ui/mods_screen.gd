class_name ModsScreen
extends PanelContainer
## Mods and sharing, over the whole map screen: the name the player shares under, their settings shared as
## a mod, someone else's settings taken up (and their own put back), and the list of the mods the game has
## found with whatever it turned away and why. Rigs are shared in the garage and obstacles in the obstacle
## panel (F3), where they are made; what comes of them is listed here with the rest. Esc or Close puts it away.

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

	column.add_child(PanelKit.text(Label.new(), "A mod is a folder in the mods folder beside the game. It holds rigs, obstacles, settings or parts: numbers and pictures only, nothing that runs, and each file is checked before it is used. To hand one on, send its folder; to use someone's, put their folder in.", 14, PanelKit.DIM))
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
	column.add_child(PanelKit.line("Mods found", 18, PanelKit.INK))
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
	mods = Mods.look()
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
	if mods.found.is_empty() and mods.off.is_empty():
		_list.add_child(PanelKit.text(Label.new(), "None yet. Share a rig in the garage, an obstacle in the obstacle panel (F3 on a drive), or your settings here, and it shows in this list.", 14, PanelKit.DIM))
	var all: Array[Dictionary] = []
	all.append_array(mods.found)
	all.append_array(mods.off)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["name"].naturalnocasecmp_to(b["name"]) < 0)
	for one in all:
		var on := mods.found.has(one)
		var row := PanelKit.row()
		var tick := PanelKit.button("On" if on else "Off", turn.bind(one["id"], not on))
		tick.icon = load(UiTheme.UI + ("tick_on.png" if on else "tick_off.png"))
		tick.tooltip_text = "Turn this mod off: nothing in it is used until it is turned on again." if on else "Turn this mod on again."
		tick.custom_minimum_size.x = 90.0
		row.add_child(tick)
		var words := PanelKit.text(Label.new(), "%s, by %s (version %s): %s" % [one["name"], one["author"], one["version"], (Mods.holds(one) + (", used on the road" if Obstacles.shared().collections_on.has(one["id"]) and not one["obstacles"].is_empty() else "")) if on else "turned off"], 15, PanelKit.INK if on else PanelKit.DIM)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		_list.add_child(row)
	if not mods.off.is_empty() or not mods.parts().is_empty():
		_list.add_child(PanelKit.text(Label.new(), "A mod turned off is left alone until it is turned on again. Parts a mod adds stay in the garage until the game is started again, so a rig built with them keeps them.", 13, PanelKit.DIM))
	if not mods.refused.is_empty():
		_list.add_child(PanelKit.line("Turned away", 16, PanelKit.AMBER))
	for row in mods.refused:
		_list.add_child(PanelKit.text(Label.new(), "%s: %s" % [row["what"].trim_prefix(Mods.home.get("folder", "")).trim_prefix("/"), row["why"]], 13, PanelKit.DIM))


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
