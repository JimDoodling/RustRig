class_name PanelKit
## The few things every panel on screen is put together from, so they all look alike.

const INK := UiTheme.INK
const DIM := UiTheme.DIM
const AMBER := UiTheme.OCHRE
const BOX := preload("res://scenes/panel_box.tres")


static func text(label: Label, words: String, font_size: int, colour: Color) -> Label:
	label.text = words
	if font_size >= 22:   # a heading: the condensed face
		label.theme_type_variation = "Heading"
	label.add_theme_font_size_override("font_size", maxi(font_size, 14))   # nothing smaller than 14 is read easily
	label.add_theme_color_override("font_color", colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## A label that stays on one line, for a row.
static func line(words: String, font_size: int, colour: Color) -> Label:
	var made := text(Label.new(), words, font_size, colour)
	made.autowrap_mode = TextServer.AUTOWRAP_OFF
	return made


static func button(words: String, pressed: Callable, kind := "") -> Button:
	var made := Button.new()
	made.text = words
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size.y = 40.0
	made.theme_type_variation = kind
	made.pressed.connect(pressed)
	return made


## The one main action of a panel.
static func primary(words: String, pressed: Callable) -> Button:
	var made := button(words, pressed, "Primary")
	made.custom_minimum_size.y = 46.0
	made.add_theme_font_size_override("font_size", 19)
	return made


## A button that throws something away.
static func danger(words: String, pressed: Callable) -> Button:
	return button(words, pressed, "Danger")


## A panel's heading.
static func heading(words: String, font_size := 22) -> Label:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = "Heading"
	made.add_theme_font_size_override("font_size", font_size)
	return made


## A short line of help under something, in the quieter colour.
static func hint(words: String) -> Label:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = "Hint"
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made


## A tick box (the theme draws its square).
static func tick_box(box: CheckBox, words: String, on: bool) -> CheckBox:
	box.text = words
	box.button_pressed = on
	box.focus_mode = Control.FOCUS_NONE
	return box


static func row() -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", 8)
	return made


## A drop-down list of names that fills its row. `picked` is called with the place in the list of the one chosen.
static func chooser(names: PackedStringArray, chosen: int, picked: Callable) -> OptionButton:
	var made := OptionButton.new()
	for name in names:
		made.add_item(name)
	made.select(chosen)
	made.focus_mode = Control.FOCUS_NONE
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.custom_minimum_size.y = 36.0
	made.clip_text = true
	made.fit_to_longest_item = false
	made.item_selected.connect(picked)
	return made


## A slider that fills its row and never takes the keyboard. Set without a signal: the caller connects after.
static func slider(lowest: float, highest: float, step: float, value: float) -> HSlider:
	var made := HSlider.new()
	made.min_value = lowest
	made.max_value = highest
	made.step = step
	made.set_value_no_signal(value)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.focus_mode = Control.FOCUS_NONE
	return made
