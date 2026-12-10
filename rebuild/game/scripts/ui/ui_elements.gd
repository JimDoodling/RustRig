class_name UiElements
## The pieces a player can put in a widget of their own: readouts (a name and a number that keeps itself up to
## date), buttons, tick boxes and sliders. Each screen offers its own list (`ui_elements()` on the garage,
## the drive and the map), and every screen offers the game-wide ones here (menu, settings, sound).
##
## An element is { id, name, group, make }: `make` is called with no arguments and gives a new Control,
## so the same element can sit in more than one widget.


static func element(id: String, name: String, group: String, make: Callable) -> Dictionary:
	return { "id": id, "name": name, "group": group, "make": make }


## A name and a value that is asked for again five times a second.
static func readout(name: String, value: Callable, big := false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := PanelKit.line(name, 15 if not big else 16, UiTheme.DIM)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var shown := Label.new()
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if big:
		shown.add_theme_font_override("font", UiTheme.FONT_BIG)
		shown.add_theme_font_size_override("font_size", 40)
	else:
		shown.add_theme_font_override("font", UiTheme.FONT_STRONG)
		shown.add_theme_font_size_override("font_size", 17)
	shown.add_theme_color_override("font_color", UiTheme.INK)
	row.add_child(shown)
	var timer := Timer.new()
	timer.wait_time = 0.2
	timer.autostart = true
	var refresh := func() -> void:
		var said: Variant = value.call()
		shown.text = str(said) if said != null else "-"
	timer.timeout.connect(refresh)
	row.add_child(timer)
	row.ready.connect(refresh)
	return row


static func action(name: String, pressed: Callable, kind := "") -> Control:
	var made := PanelKit.button(name, pressed, kind)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


static func toggle(name: String, now: Callable, turn: Callable) -> Control:
	var box := PanelKit.tick_box(CheckBox.new(), name, bool(now.call()))
	box.toggled.connect(func(on: bool) -> void: turn.call(on))
	var timer := Timer.new()   # set from elsewhere too (a key), so it looks again
	timer.wait_time = 0.3
	timer.autostart = true
	timer.timeout.connect(func() -> void: box.set_pressed_no_signal(bool(now.call())))
	box.add_child(timer)
	return box


static func slider(name: String, lowest: float, highest: float, step: float, now: Callable, moved: Callable, words: Callable) -> Control:
	var column := VBoxContainer.new()
	var top := HBoxContainer.new()
	var label := PanelKit.line(name, 15, UiTheme.DIM)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(label)
	var says := PanelKit.line(words.call(float(now.call())), 15, UiTheme.OCHRE)
	top.add_child(says)
	column.add_child(top)
	var bar := PanelKit.slider(lowest, highest, step, float(now.call()))
	bar.value_changed.connect(func(to: float) -> void:
		says.text = words.call(to)
		moved.call(to))
	column.add_child(bar)
	return column


## The ones every screen has: the menu, the settings that matter while playing.
static func game_wide(menu: GameMenu) -> Array[Dictionary]:
	var settings := menu.settings
	var percent := func(to: float) -> String: return "%d%%" % roundi(to * 100.0)
	var list: Array[Dictionary] = [
		element("menu", "Menu", "Game", func() -> Control: return action("Menu", menu.open.bind("title", true))),
		element("settings", "Settings", "Game", func() -> Control: return action("Settings", func() -> void:
			menu.open("settings", true))),
		element("saves", "Save game", "Game", func() -> Control: return action("Save game", func() -> void:
			menu.open("save", true))),
		element("load", "Load game", "Game", func() -> Control: return action("Load game", func() -> void:
			menu.open("load", true))),
		element("frame_rate", "Frames a second", "Game", func() -> Control: return readout("Frames a second", func() -> String: return "%d" % Engine.get_frames_per_second())),
		element("clock", "The time where you are", "Game", func() -> Control: return readout("The time here", func() -> String: return Time.get_time_string_from_system().left(5))),
	]
	if settings != null:
		list.append(element("volume", "Volume", "Settings", func() -> Control: return slider("Volume", 0.0, 1.0, 0.05,
				func() -> float: return settings.get_value("master"), func(to: float) -> void: settings.set_value("master", to), percent)))
		list.append(element("engine_volume", "Engine volume", "Settings", func() -> Control: return slider("Engine volume", 0.0, 1.0, 0.05,
				func() -> float: return settings.get_value("engine"), func(to: float) -> void: settings.set_value("engine", to), percent)))
		list.append(element("ground_detail", "Ground detail", "Settings", func() -> Control: return slider("Ground detail", 0.0, 1.0, 0.1,
				func() -> float: return settings.get_value("ground_detail"), func(to: float) -> void: settings.set_value("ground_detail", to), percent)))
		list.append(element("land_behind", "The land behind the road", "Settings", func() -> Control: return toggle("The land behind the road",
				func() -> bool: return settings.get_value("land_behind"), func(on: bool) -> void: settings.set_value("land_behind", on))))
		list.append(element("preset", "Graphics preset", "Settings", func() -> Control:
			var names := PackedStringArray(["Low", "Medium", "High", "Ultra"])
			var at := GameSettings.PRESET_NAMES.find(settings.get_value("preset"))
			return PanelKit.chooser(names, at, func(index: int) -> void: settings.use_preset(GameSettings.PRESET_NAMES[index]))))
	return list
