class_name GameMenu
extends CanvasLayer
## The game's own menu, over every screen: the title page the game opens on, the same page from Esc on any
## screen (the drive waits while it is up), and behind it Save game, Load game, Settings and Multiplayer.
## It does nothing of the game itself: what its buttons do is asked of `main` (see the calls below).

signal closed

const LAYER := 90
const WIDE := 560.0
const KEYS := [
	["Driving", [["D or Right", "go"], ["A or Left", "brake, then reverse"], ["Space", "handbrake"], ["1, 2, 3", "hold first or second gear, or drive"],
			["L", "low range (when stopped)"], ["F", "four wheel drive on and off"], ["K", "lamps on and off"], ["Backspace", "put the rig back on its wheels"]]],
	["Towing and winching", [["C", "let the trailer off the hitch, or hitch it again"], ["Mouse on the winch hook", "drag it to the ground and let go"],
			["I / O / U", "winch in, pay out, unhook"]]],
	["On foot", [["E", "get out and walk (when stopped), get back in"], ["A, D", "walk (Shift: jog)"], ["W or Space", "jump; W, S on ladders"],
			["R", "mend what is broken beside you, pour a jerry can"], ["Left mouse", "break the ground, drag loose dirt and throw it"], ["G", "fuel brought out (tank dry)"]]],
	["Screens and panels", [["Esc", "this menu"], ["M", "back to the map"], ["T", "surface tuning and damage panels"], ["F3", "obstacles"],
			["N / B", "mini map / top map"], ["H", "keys panel"], ["F1", "numbers"], ["F2", "report what looks wrong"], ["F11", "full screen"],
			["Mouse wheel", "zoom"], ["Drag a panel's bar", "move it; drag its edges to size it"]]],
	["Garage", [["Ctrl+Z", "undo"], ["Delete", "take off what is under the mouse"], ["F", "turn a part round"], ["Right-drag", "move the view"], ["Esc", "drop what is in hand, then this menu"]]],
]

var main: Node                   # the game: the menu asks it to change screens, save and load
var settings: GameSettings
var lobby: LanLobby
var slots: SaveSlots
var page := ""                   # title, settings, saves, multiplayer
var _shade := ColorRect.new()
var _card := PanelContainer.new()
var _column := VBoxContainer.new()
var _from_screen := false        # opened from a screen with Esc (Resume), rather than the title page at the start
var _tab := "Graphics"
var _notice := Label.new()
var _save_name: LineEdit   # the save page's name field, while it is up
var _lobby_box: VBoxContainer
var _paused_tree := false


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.09, 0.06, 0.04, 0.78)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	_card.add_theme_stylebox_override("panel", UiTheme.panel_box())
	add_child(_card)
	_column.add_theme_constant_override("separation", 10)
	_card.add_child(_column)
	visible = false
	get_viewport().size_changed.connect(_place_card)


## Open on a page. From a screen (Esc), the drive waits until the menu is put away.
func open(on_page := "title", from_screen := true) -> void:
	_from_screen = from_screen
	# opened as the game starts, nothing behind it shows through: the screen's panels wait under a solid shade
	_shade.color = Color(0.09, 0.06, 0.04, 0.78 if from_screen else 0.92)
	visible = true
	if from_screen and main != null and main.get("driving") != null and not get_tree().paused:
		get_tree().paused = true
		_paused_tree = true
	show_page(on_page)


func put_away() -> void:
	visible = false
	if _paused_tree:
		get_tree().paused = false
		_paused_tree = false
	if lobby != null:
		lobby.look_for_games(false)
	closed.emit()


func show_page(on_page: String) -> void:
	page = on_page
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_notice = PanelKit.text(Label.new(), "", 15, UiTheme.WARN)
	match page:
		"title":
			_title_page()
		"settings":
			_settings_page()
		"save":
			_save_page()
		"load", "saves":
			_load_page()
		"multiplayer":
			_multiplayer_page()
	_column.add_child(_notice)
	_place_card.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.pressed or event.echo or event.physical_keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	if page != "title":
		show_page("title")
	elif _from_screen:
		put_away()


func _place_card() -> void:
	var screen := get_viewport().get_visible_rect().size
	var wide := WIDE if page == "title" else minf(980.0, screen.x - 80.0)
	_card.custom_minimum_size = Vector2(wide, 0.0)
	_card.reset_size()
	_card.size.y = minf(_card.size.y, screen.y - 60.0)
	_card.position = Vector2((screen.x - _card.size.x) * 0.5, (screen.y - _card.size.y) * 0.5)


# --- The title page -------------------------------------------------------------------------------------

func _title_page() -> void:
	var logo := Label.new()
	logo.text = "RUSTRIG"
	logo.add_theme_font_override("font", UiTheme.FONT_LOGO)
	logo.add_theme_font_size_override("font_size", 76)
	logo.add_theme_color_override("font_color", UiTheme.OCHRE)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(logo)
	var line := PanelKit.hint("Drive a rig you built across real ground.")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(line)
	_column.add_child(HSeparator.new())
	var where: String = main.call("screen_name") if main != null and main.has_method("screen_name") else "map"
	if _from_screen:
		_column.add_child(_big(PanelKit.primary("Resume", put_away)))
	else:
		_column.add_child(_big(PanelKit.primary("Continue the trip" if main != null and main.call("trip_under_way") else "Plan a trip", put_away)))
	if where == "drive":
		_column.add_child(_big(PanelKit.button("Back to the map  (M)", _go.bind("back_to_map"))))
	elif where == "garage":
		_column.add_child(_big(PanelKit.button("Back to the map", _go.bind("close_garage"))))
	else:
		_column.add_child(_big(PanelKit.button("The garage: build your rig", _go.bind("open_garage"))))
		_column.add_child(_big(PanelKit.button("Proving ground", _go.bind("drive_track"))))
	_column.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for item: Array in [["Save game", show_page.bind("save")], ["Load game", show_page.bind("load")],
			["Settings", show_page.bind("settings")], ["Mods and sharing", _go.bind("open_mods")],
			["Multiplayer", show_page.bind("multiplayer")],
			["Credits and licences", _go.bind("open_credits")], ["Quit to desktop", _go.bind("quit")]]:
		var made := PanelKit.button(item[0], item[1], "Danger" if item[0].begins_with("Quit") else "")
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(made)
	_column.add_child(grid)
	_column.add_child(PanelKit.hint("Esc opens this menu on any screen." + ("  The drive waits while it is up." if where == "drive" else "")))


func _big(button: Button) -> Button:
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 50.0)
	button.add_theme_font_size_override("font_size", 20)
	return button


func _go(what: String) -> void:
	put_away()
	if main != null and main.has_method("menu_asks"):
		main.call("menu_asks", what)


# --- Settings -------------------------------------------------------------------------------------------

func _settings_page() -> void:
	_column.add_child(_header("Settings"))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	for name: String in ["Graphics", "Detail", "Sound", "Interface", "Keys"]:
		var tab := PanelKit.button(name, func() -> void:
			_tab = name
			show_page("settings"), "Tab")
		tab.toggle_mode = true
		tab.set_pressed_no_signal(name == _tab)
		tabs.add_child(tab)
	_column.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(460.0, get_viewport().get_visible_rect().size.y - 300.0)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	_column.add_child(scroll)
	match _tab:
		"Graphics":
			_graphics(rows)
		"Detail":
			_detail(rows)
		"Sound":
			_sound(rows)
		"Interface":
			_interface(rows)
		"Keys":
			_controls(rows)
	var foot := PanelKit.row()
	foot.add_child(PanelKit.button("Back", show_page.bind("title")))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	foot.add_child(PanelKit.danger("Reset to defaults", func() -> void:
		settings.reset()
		show_page("settings")))
	_column.add_child(foot)


## A Back button its own size, at the left under the page.
func _back() -> Button:
	var back := PanelKit.button("Back", show_page.bind("title"))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size.x = 140.0
	return back


func _header(words: String) -> Control:
	var row := PanelKit.row()
	var heading := PanelKit.heading(words.to_upper(), 30)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	row.add_child(UiIcon.button("close", "Back (Esc)", show_page.bind("title"), 34.0))
	return row


## A row: a name, what changes it, and a line saying what it does.
func _setting(rows: VBoxContainer, label: String, control: Control, help := "") -> void:
	var row := PanelKit.row()
	var name := PanelKit.line(label, 17, UiTheme.INK)
	name.custom_minimum_size.x = 220.0
	row.add_child(name)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	rows.add_child(row)
	if help != "":
		var hint := PanelKit.hint(help)
		hint.custom_minimum_size.x = 600.0
		var indent := MarginContainer.new()
		indent.add_theme_constant_override("margin_left", 228)
		indent.add_child(hint)
		rows.add_child(indent)


func _choice(key: String, shown: Array, values: Array) -> OptionButton:
	var at := values.find(settings.get_value(key))
	if at < 0:   # a number may come back from the file as a float
		for n in values.size():
			if str(values[n]) == str(settings.get_value(key)) or (values[n] is int and is_equal_approx(float(values[n]), float(settings.get_value(key)))):
				at = n
	return PanelKit.chooser(PackedStringArray(shown), at, func(index: int) -> void:
		settings.set_value(key, values[index])
		_refresh_preset_row())


func _slide(key: String, lowest: float, highest: float, step: float, words: Callable) -> Control:
	var row := PanelKit.row()
	var slider := PanelKit.slider(lowest, highest, step, float(settings.get_value(key)))
	var says := PanelKit.line(words.call(float(settings.get_value(key))), 16, UiTheme.OCHRE)
	says.custom_minimum_size.x = 80.0
	slider.value_changed.connect(func(to: float) -> void:
		says.text = words.call(to))
	slider.drag_ended.connect(func(_moved: bool) -> void:
		settings.set_value(key, slider.value)
		_refresh_preset_row())
	row.add_child(slider)
	row.add_child(says)
	return row


func _tick(key: String, words: String) -> CheckBox:
	var box := PanelKit.tick_box(CheckBox.new(), words, bool(settings.get_value(key)))
	box.toggled.connect(func(on: bool) -> void:
		settings.set_value(key, on)
		_refresh_preset_row())
	return box


const PRESET_SAYS := {
	"low": "Low: for an old computer or built-in graphics. Drawn at 60% and stretched, 30 frames a second, no fine ground detail, no plants and no land behind the road.",
	"medium": "Medium: for a modest graphics card. Drawn at 80%, 60 frames a second, half the ground detail, only the nearer plants.",
	"high": "High: the game as it is meant to look, sharp, with edges smoothed twice.",
	"ultra": "Ultra: High with edges smoothed four times, for a strong graphics card.",
}

var _preset_buttons := {}
var _preset_says: Label


func _refresh_preset_row() -> void:
	for preset: String in _preset_buttons:
		if is_instance_valid(_preset_buttons[preset]):
			_preset_buttons[preset].set_pressed_no_signal(settings.get_value("preset") == preset)
	if is_instance_valid(_preset_says):
		var chosen: String = settings.get_value("preset")
		_preset_says.text = ("Custom: set by hand below." if chosen == "custom" else String(PRESET_SAYS.get(chosen, ""))) \
				+ "  (* is suggested for this computer.)"


func _graphics(rows: VBoxContainer) -> void:
	var presets := PanelKit.row()
	_preset_buttons.clear()
	var suggested := GameSettings.suggested_preset()
	for preset: String in GameSettings.PRESET_NAMES:
		var made := PanelKit.button(preset.capitalize() + ("  *" if preset == suggested else ""), func() -> void:
			settings.use_preset(preset)
			show_page("settings"), "Tab")
		made.toggle_mode = true
		made.set_pressed_no_signal(settings.get_value("preset") == preset)
		_preset_buttons[preset] = made
		presets.add_child(made)
	_setting(rows, "Preset", presets)
	_preset_says = PanelKit.hint("")
	_preset_says.custom_minimum_size.x = 600.0
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 228)
	indent.add_child(_preset_says)
	rows.add_child(indent)
	_refresh_preset_row()
	_setting(rows, "Window", _choice("window", ["Full screen (borderless)", "In a window", "Full screen (exclusive)"], ["fullscreen", "windowed", "exclusive"]),
			"Exclusive full screen can be a little quicker on some computers. F11 swaps full screen and a window.")
	_setting(rows, "Wait for the screen (vsync)", _choice("vsync", ["On", "Off", "Adaptive"], ["on", "off", "adaptive"]),
			"On stops tearing. Off draws as fast as it can (and heats the graphics card).")
	var caps := ["No cap"]
	for cap: int in GameSettings.FPS_CAPS.slice(1):
		caps.append("%d a second" % cap)
	_setting(rows, "Frame rate cap", _choice("fps_cap", caps, GameSettings.FPS_CAPS), "A cap keeps a laptop cool and quiet.")
	var scales := []
	for share: float in GameSettings.RENDER_SCALES:
		scales.append("%d%%%s" % [roundi(share * 100.0), "  (sharpest)" if share >= 1.0 else ""])
	_setting(rows, "Render scale", _choice("render_scale", scales, GameSettings.RENDER_SCALES),
			"A share of the screen's pixels, stretched to fill it. Lower is much quicker on an old graphics card, and softer.")
	_setting(rows, "Smooth edges", _choice("msaa", ["Off", "2 times", "4 times", "8 times"], GameSettings.MSAA), "Smooths the edges of tubes and parts. Off is quickest.")


func _detail(rows: VBoxContainer) -> void:
	_setting(rows, "Ground detail", _slide("ground_detail", 0.0, 1.0, 0.1, func(to: float) -> String: return "off" if to <= 0.0 else "%d%%" % roundi(to * 100.0)),
			"The ripples, cracks, litter, grass and grit painted on the land. 0 draws quickest.")
	_setting(rows, "Plants, rocks and logs", _choice("plants", ["All", "Only the nearer ones", "None"], ["all", "near", "none"]),
			"What stands on the land behind the road. Takes effect at once on a drive.")
	_setting(rows, "The land behind the road", _tick("land_behind", "Drawn"),
			"The hills and valleys beside the route. The biggest cost on the graphics card; without it the sky shows behind the road.")
	rows.add_child(PanelKit.hint("The presets on the Graphics page set these too."))


func _sound(rows: VBoxContainer) -> void:
	var percent := func(to: float) -> String: return "off" if to <= 0.0 else "%d%%" % roundi(to * 100.0)
	_setting(rows, "Master volume", _slide("master", 0.0, 1.0, 0.05, percent))
	_setting(rows, "Engine", _slide("engine", 0.0, 1.0, 0.05, percent))
	_setting(rows, "Other sounds", _slide("effects", 0.0, 1.0, 0.05, percent), "Splashes, the winch, knocks and the like, as they come into the game.")
	_setting(rows, "In the background", _tick("mute_in_background", "Quiet while the game is not the window in front"))


func _interface(rows: VBoxContainer) -> void:
	_setting(rows, "Interface size", _slide("ui_size", 0.75, 1.5, 0.05, func(to: float) -> String: return "%d%%" % roundi(to * 100.0)),
			"Bigger for a big screen or across a room, smaller for more room on a laptop.")
	_setting(rows, "Camera height", _slide("camera_height", GameSettings.CAMERA_LOWEST, GameSettings.CAMERA_HIGHEST, 0.1, func(to: float) -> String: return "%.1f m" % to),
			"How far above the rig the drive's view is centred. Higher shows more sky and land behind; lower, more ground. Also on a drive: T, Land and day.")
	_setting(rows, "Lines of help", _tick("hints", "Shown under tools and panels"))
	_setting(rows, "When the game opens", _tick("title_at_start", "Show this menu first"))
	_setting(rows, "The world globe", _tick("globe", "All the maps joined on a turning globe"),
			"On the map screen: the Globe button, or roll the wheel out past a whole map. Off: the maps are only flat, one at a time.")
	_setting(rows, "The globe turns", _tick("globe_spins", "Slowly, by itself, when left alone"))
	var back := PanelKit.button("Every panel on every screen back where it began", func() -> void:
		if main != null and main.has_method("panels_put_back"):
			main.call("panels_put_back")
		_notice.text = "Every panel is back where it began.")
	_setting(rows, "Panels", back, "Each panel's bar has its own: the three dots, then Put back. Panels in the top bar of each screen lists them all, and makes new ones.")


func _controls(rows: VBoxContainer) -> void:
	for group: Array in KEYS:
		rows.add_child(PanelKit.heading(group[0], 20))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 24)
		grid.add_theme_constant_override("v_separation", 4)
		for pair: Array in group[1]:
			var key := PanelKit.line(pair[0], 16, UiTheme.OCHRE)
			key.custom_minimum_size.x = 260.0
			grid.add_child(key)
			grid.add_child(PanelKit.line(pair[1], 16, UiTheme.INK))
		rows.add_child(grid)


# --- Save, and Load ------------------------------------------------------------------------------------

func _save_page() -> void:
	_column.add_child(_header("Save game"))
	_column.add_child(PanelKit.hint("A save keeps the trip on every continent and where the rig is on the road, the rig, the haulage book and the diggings. Your saved rigs, tuning files and mods are always kept, and no save changes them."))
	var row := PanelKit.row()
	var named := LineEdit.new()   # made new each time the page is: a page put away frees what was on it
	named.placeholder_text = "Name this save"
	named.max_length = 40
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.text = main.call("save_suggestion") if main != null and main.has_method("save_suggestion") else ""
	row.add_child(named)
	_save_name = named
	var save := func() -> void:
		var said: String = main.call("save_game", named.text) if main != null else slots.save(named.text)
		show_page("save")
		_notice.text = said if said != "" else "Saved as \"%s\"." % named.text.strip_edges()
		if said == "":
			_notice.add_theme_color_override("font_color", UiTheme.GOOD)
	named.text_submitted.connect(func(_typed: String) -> void: save.call())
	var saves := slots.list() if slots != null else []
	var press := PanelKit.primary("Save", save)
	press.custom_minimum_size.x = 150.0
	var says_what := func(typed: String) -> void:   # the button says whether it saves over one that is there
		var over := saves.any(func(kept: Dictionary) -> bool: return kept["folder"] == SaveSlots.folder_name(typed))
		press.text = "Save over it" if over else "Save"
	named.text_changed.connect(says_what)
	says_what.call(named.text)
	row.add_child(press)
	_column.add_child(row)
	if not saves.is_empty():
		_column.add_child(PanelKit.hint("Click a save to take its name: Save then saves over it, or change the name to keep it as a new save."))
	_column.add_child(_save_list(saves, Callable(), func(kept: Dictionary) -> void:
		named.text = kept["name"]
		named.grab_focus()
		named.caret_column = named.text.length()
		says_what.call(named.text)))
	_column.add_child(_back())


func _load_page() -> void:
	_column.add_child(_header("Load game"))
	var saves := slots.list() if slots != null else []
	_column.add_child(PanelKit.hint("Loading puts the game back as it was saved, wherever you are now. The game as it stands is kept first, as \"Before loading\"." if not saves.is_empty() else "No saves yet. Save game, on this menu, makes one."))
	_column.add_child(_save_list(saves, func(kept: Dictionary) -> Control:
		var buttons := PanelKit.row()
		buttons.add_child(PanelKit.primary("Load", func() -> void:
			var said: String = main.call("load_save", kept["folder"]) if main != null else slots.take(kept["folder"])
			if said != "":
				_notice.text = said))
		var drop := PanelKit.danger("Delete", func() -> void: pass)
		drop.pressed.connect(func() -> void:
			if drop.text == "Delete":
				drop.text = "Sure?"
			else:
				slots.drop(kept["folder"])
				show_page("load"))
		buttons.add_child(drop)
		return buttons))
	_column.add_child(_back())


# The saves, newest first, each with what `buttons` makes for it, and clicked on when `picked` is given.
func _save_list(saves: Array, buttons: Callable, picked := Callable()) -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = minf(260.0, 60.0 * saves.size())
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	for kept: Dictionary in saves:
		var line := PanelKit.row()
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(PanelKit.line(kept["name"], 18, UiTheme.INK))
		words.add_child(PanelKit.hint("%s   %s" % [Time.get_datetime_string_from_unix_time(int(kept["saved_at"] + Time.get_time_zone_from_system()["bias"] * 60), true), kept["about"]]))
		if picked.is_valid():   # the whole line is a button
			var hit := Button.new()
			hit.name = "Pick"
			hit.theme_type_variation = "Flat"
			hit.focus_mode = Control.FOCUS_NONE
			hit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hit.tooltip_text = "Take this save's name"
			hit.pressed.connect(picked.bind(kept))
			var inset := MarginContainer.new()
			inset.add_theme_constant_override("margin_left", 10)
			inset.add_theme_constant_override("margin_top", 4)
			inset.add_theme_constant_override("margin_bottom", 4)
			inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for label in words.get_children():
				(label as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			words.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inset.add_child(words)
			hit.add_child(inset)
			hit.custom_minimum_size.y = 52.0
			line.add_child(hit)
		else:
			line.add_child(words)
		if buttons.is_valid():
			line.add_child(buttons.call(kept))
		list.add_child(line)
	return scroll


# --- Multiplayer ----------------------------------------------------------------------------------------

func _multiplayer_page() -> void:
	_column.add_child(_header("Multiplayer"))
	var note := HBoxContainer.new()
	note.add_theme_constant_override("separation", 10)
	var stripe := ColorRect.new()
	stripe.color = UiTheme.OCHRE
	stripe.custom_minimum_size.x = 4.0
	note.add_child(stripe)
	var note_words := PanelKit.text(Label.new(), "Lobby and chat only for now: driving together comes next.", 15, UiTheme.INK)
	note_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.add_child(note_words)
	_column.add_child(note)
	var name_row := PanelKit.row()
	var named := LineEdit.new()
	named.placeholder_text = "e.g. Dusty"
	named.text = String(settings.get_value("player_name"))
	named.max_length = 30
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.text_changed.connect(func(typed: String) -> void: settings.set_value("player_name", typed))
	var port := SpinBox.new()
	port.min_value = 1024
	port.max_value = 65535
	port.value = int(settings.get_value("port"))
	port.value_changed.connect(func(to: float) -> void: settings.set_value("port", int(to)))
	_setting_row(name_row, "Your name", named)
	_setting_row(name_row, "Port", port)
	_column.add_child(name_row)
	var buttons := PanelKit.row()
	buttons.add_child(PanelKit.primary("Host on my network", func() -> void: _lobby_says(_ready_lobby().host(false))))
	buttons.add_child(PanelKit.button("Run as a server", func() -> void: _lobby_says(_ready_lobby().host(true))))
	var address := LineEdit.new()
	address.placeholder_text = "Address to join, as 192.168.1.20 or name:port"
	address.text = String(settings.get_value("join_address"))
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address.text_changed.connect(func(typed: String) -> void: settings.set_value("join_address", typed))
	buttons.add_child(address)
	buttons.add_child(PanelKit.button("Join", func() -> void: _lobby_says(_ready_lobby().join(address.text))))
	_column.add_child(buttons)
	_lobby_box = VBoxContainer.new()
	_lobby_box.add_theme_constant_override("separation", 6)
	_column.add_child(_lobby_box)
	_ready_lobby().look_for_games(true)
	_fill_lobby()
	_column.add_child(_back())


func _setting_row(row: HBoxContainer, label: String, control: Control) -> void:
	row.add_child(PanelKit.line(label, 16, UiTheme.INK))
	row.add_child(control)


func _ready_lobby() -> LanLobby:
	if lobby == null:
		lobby = LanLobby.new()
		lobby.name = "Lobby"
		add_child(lobby)
	if not lobby.changed.is_connected(_fill_lobby):
		lobby.changed.connect(_fill_lobby)
		lobby.found_changed.connect(_fill_lobby)
	var named := String(settings.get_value("player_name")).strip_edges()
	lobby.player_name = named if named != "" else "Driver"
	lobby.port = int(settings.get_value("port"))
	return lobby


func _lobby_says(said: String) -> void:
	_notice.text = said


func _fill_lobby() -> void:
	if not is_instance_valid(_lobby_box) or page != "multiplayer":
		return
	for child in _lobby_box.get_children():
		child.queue_free()
	_lobby_box.add_child(PanelKit.heading("Games on your network", 20))
	if lobby.found.is_empty():
		_lobby_box.add_child(PanelKit.hint("None heard yet. A game hosted on another computer on this network shows here within a second or two."))
	for key: String in lobby.found:
		var game: Dictionary = lobby.found[key]
		var line := PanelKit.row()
		var words := PanelKit.line("%s   %d in it   %s" % [game["name"], game["players"], key], 16, UiTheme.INK)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		line.add_child(PanelKit.button("Join", func() -> void: _lobby_says(lobby.join(key))))
		_lobby_box.add_child(line)
	if lobby.in_a_game() or lobby.hosting:
		_lobby_box.add_child(HSeparator.new())
		var who := PackedStringArray()
		for id: int in lobby.players:
			who.append(String(lobby.players[id]) + (" (host)" if id == 1 else ""))
		_lobby_box.add_child(PanelKit.heading("In this game: " + (", ".join(who) if not who.is_empty() else "nobody yet"), 20))
		var talk := PanelKit.text(Label.new(), "\n".join(lobby.said.slice(maxi(0, lobby.said.size() - 6))), 15, UiTheme.DIM)
		_lobby_box.add_child(talk)
		var say_row := PanelKit.row()
		var line_in := LineEdit.new()
		line_in.placeholder_text = "Say something to everyone here"
		line_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line_in.text_submitted.connect(func(typed: String) -> void:
			lobby.say(typed)
			line_in.text = "")
		say_row.add_child(line_in)
		say_row.add_child(PanelKit.danger("Leave", lobby.leave))
		_lobby_box.add_child(say_row)
	elif not lobby.said.is_empty():
		_lobby_box.add_child(PanelKit.hint(lobby.said[lobby.said.size() - 1]))
