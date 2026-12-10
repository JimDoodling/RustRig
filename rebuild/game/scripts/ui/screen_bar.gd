class_name ScreenBar
extends PanelContainer
## The strip along the top of every screen. On the left the menu and the screen's name, in the middle what
## the screen wants always in reach, on the right Panels: every panel on the screen to show or hide, the
## player's own widgets, a new widget, lock them all, put them all back.

const HEIGHT := 46.0

var screen := ""
var menu: GameMenu
var widgets: CustomWidgets
var places: PanelPlaces
var elements := Callable()   # the screen's own pieces for widgets (UiElements dictionaries); the game-wide ones are added
var holder: Node             # where the screen's panels are, and where new widgets go
var left := HBoxContainer.new()
var middle := HBoxContainer.new()
var right := HBoxContainer.new()
var _name := Label.new()
var _panels := MenuButton.new()
var _listed: Array[FloatingPanel] = []


func _ready() -> void:
	theme_type_variation = "Bar"
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = HEIGHT
	offset_bottom = HEIGHT
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for part: HBoxContainer in [left, middle, right]:
		part.add_theme_constant_override("separation", 6)
		part.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(part)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var menu_button := PanelKit.button("MENU", func() -> void:
		if menu != null:
			menu.open("title", true), "Flat")
	menu_button.tooltip_text = "The menu: settings, save and load, multiplayer, quit (Esc)"
	menu_button.add_theme_font_override("font", UiTheme.FONT_HEADING)
	menu_button.add_theme_font_size_override("font_size", 19)
	menu_button.icon = _drawn_icon("menu")
	menu_button.custom_minimum_size.y = 36.0
	left.add_child(menu_button)
	left.add_child(VSeparator.new())
	_name.theme_type_variation = "Heading"
	_name.add_theme_font_size_override("font_size", 22)
	_name.add_theme_color_override("font_color", UiTheme.OCHRE)
	left.add_child(_name)
	_panels.text = "PANELS"
	_panels.flat = false
	_panels.focus_mode = Control.FOCUS_NONE
	_panels.add_theme_font_override("font", UiTheme.FONT_HEADING)
	_panels.add_theme_font_size_override("font_size", 18)
	_panels.tooltip_text = "Show or hide each panel, make widgets of your own"
	_panels.custom_minimum_size.y = 36.0
	_panels.about_to_popup.connect(_list_panels)
	_panels.get_popup().id_pressed.connect(_picked)
	right.add_child(_panels)


func setup(screen_name: String, words: String, game_menu: GameMenu, own: CustomWidgets, panel_places: PanelPlaces, offered: Callable, panels_in: Node) -> void:
	screen = screen_name
	_name.text = words.to_upper()
	menu = game_menu
	widgets = own
	places = panel_places
	elements = offered
	holder = panels_in
	if widgets != null:
		for spec in widgets.on_screen(screen):
			_put_up(spec)


func set_title(words: String) -> void:
	_name.text = words.to_upper()


## Everything a widget on this screen can hold: the screen's own pieces, then the game-wide ones.
func all_elements() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if elements.is_valid():
		list.append_array(elements.call())
	if menu != null:
		list.append_array(UiElements.game_wide(menu))
	return list


## The screen's panels, in the order they are listed.
func panels() -> Array[FloatingPanel]:
	var found: Array[FloatingPanel] = []
	if holder == null:
		return found
	for child in holder.get_children():
		if child is FloatingPanel and not child.is_queued_for_deletion() and child.title != "":
			found.append(child)
	return found


func _list_panels() -> void:
	var popup := _panels.get_popup()
	popup.clear()
	_listed = panels()
	popup.add_separator("Show on this screen")
	for n in _listed.size():
		popup.add_check_item(_listed[n].title + ("  (yours)" if _listed[n] is CustomWidget else ""), n)
		popup.set_item_checked(popup.get_item_index(n), _listed[n].visible)
	popup.add_separator()
	popup.add_item("New widget of your own...", 1000)
	var all_locked := not _listed.is_empty()
	for panel in _listed:
		all_locked = all_locked and panel.locked
	popup.add_item("Unlock every panel" if all_locked else "Lock every panel in place", 1001)
	popup.add_item("Put every panel on this screen back", 1002)


func _picked(id: int) -> void:
	if id < _listed.size():
		_listed[id].turn(not _listed[id].visible)
	elif id == 1000:
		new_widget()
	elif id == 1001:
		var all_locked := true
		for panel in _listed:
			all_locked = all_locked and panel.locked
		for panel in _listed:
			panel.locked = not all_locked
			panel._keep()
	elif id == 1002:
		for panel in _listed:
			panel.put_back()


## Make a new widget on this screen and open it to be filled.
func new_widget() -> CustomWidget:
	if widgets == null:
		return null
	var spec := widgets.add(screen, "")
	var made := _put_up(spec)
	made.turn(true)
	WidgetMaker.open_on(made)
	return made


func _put_up(spec: Dictionary) -> CustomWidget:
	var made := CustomWidget.make(spec, widgets, all_elements)
	holder.add_child(made)
	if places != null:
		made.setup(places)
	return made


static func _drawn_icon(shape: String) -> Texture2D:
	var image := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	for n in 3:
		image.fill_rect(Rect2i(2, 4 + n * 5, 16, 2), UiTheme.INK)
	return ImageTexture.create_from_image(image)
