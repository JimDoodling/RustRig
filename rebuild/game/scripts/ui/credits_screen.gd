class_name CreditsScreen
extends PanelContainer
## The credits and the licences that go with the game, over the whole map screen: whose map data, sounds
## and software the game is made from (data/credits.json, which make_credits.py makes from CREDITS.md), and
## the engine's own list of the third-party work built into it. Esc or Close puts it away.

const FILE := "res://data/credits.json"
const WIDE := 1100.0   # pixels across the text at the most: lines much longer are hard to read

var _built := false
var _column := VBoxContainer.new()
var licences := VBoxContainer.new()   # the licence texts, folded away until asked for
var licences_button: Button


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
	var title := PanelKit.line("Credits and licences", 24, PanelKit.INK)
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
	_column.custom_minimum_size.x = WIDE
	_column.add_theme_constant_override("separation", 10)
	middle.add_child(_column)


## Bring it up. The game's own credits come first; the licence texts the engine and the libraries need
## shipped with the game wait, folded, under "Third-party licences" (there is a great deal of them).
func bring_up() -> void:
	if not _built:
		_built = true
		var shown := words()
		_column.add_child(PanelKit.text(Label.new(), shown["credits"], 16, PanelKit.INK))
		var fold := PanelKit.row()
		fold.add_child(PanelKit.line("Third-party licences", 20, PanelKit.INK))
		var says := PanelKit.hint("The licence texts that must go with the game: the engine, its libraries and the fonts.")
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fold.add_child(says)
		licences_button = PanelKit.button("Show", func() -> void: show_licences(not licences.visible))
		fold.add_child(licences_button)
		_column.add_child(fold)
		licences.visible = false
		licences.add_theme_constant_override("separation", 10)
		_column.add_child(licences)
	visible = true


## Unfold the licence texts, or fold them away again. They are laid out the first time they are shown.
func show_licences(on: bool) -> void:
	if on and licences.get_child_count() == 0:
		licences.add_child(PanelKit.text(Label.new(), words()["licences"], 13, PanelKit.DIM))
		licences.add_child(PanelKit.line("Third-party work built into the Godot Engine", 18, PanelKit.INK))
		licences.add_child(PanelKit.text(Label.new(), engine_notices(), 13, PanelKit.DIM))
	licences.visible = on
	licences_button.text = "Hide" if on else "Show"


func put_away() -> void:
	visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.pressed and event.physical_keycode == KEY_ESCAPE:
		put_away()
		get_viewport().set_input_as_handled()


## What the game's own credits file holds: { credits, licences }, each a text.
static func words() -> Dictionary:
	var data: Variant = JsonFile.read(FILE)
	if data is Dictionary and data.get("credits") is String and data.get("licences") is String:
		return data
	push_error("%s: the credits are missing" % FILE)
	return { "credits": "", "licences": "" }


## The engine's own account of the third-party work built into it: whose each part is and under which
## licence, and then each of those licences in full.
static func engine_notices() -> String:
	var lines := PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		lines.append(component["name"])
		for part: Dictionary in component["parts"]:
			for owner: String in part["copyright"]:
				lines.append("    (c) " + owner)
			lines.append("    Licence: " + part["license"])
		lines.append("")
	var texts := Engine.get_license_info()
	var names := texts.keys()
	names.sort()
	for name: String in names:
		lines.append(name)
		lines.append("-".repeat(name.length()))
		lines.append(texts[name])
		lines.append("")
	return "\n".join(lines)
