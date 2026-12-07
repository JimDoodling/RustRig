class_name PanelKit
## The few things every panel on screen is put together from, so they all look alike.

const INK := Color(0.93, 0.9, 0.84)
const DIM := Color(0.93, 0.9, 0.84, 0.6)
const AMBER := Color(1.0, 0.72, 0.2)
const BOX := preload("res://scenes/panel_box.tres")
const TICK := 18   # pixels across a tick box

static var _ticks: Array[ImageTexture] = []


static func text(label: Label, words: String, font_size: int, colour: Color) -> Label:
	label.text = words
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## A label that stays on one line, for a row.
static func line(words: String, font_size: int, colour: Color) -> Label:
	var made := text(Label.new(), words, font_size, colour)
	made.autowrap_mode = TextServer.AUTOWRAP_OFF
	return made


static func button(words: String, pressed: Callable) -> Button:
	var made := Button.new()
	made.text = words
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size.y = 44.0
	made.pressed.connect(pressed)
	return made


## A tick box whose empty square shows on a dark panel (the engine's own is all but black).
static func tick_box(box: CheckBox, words: String, on: bool) -> CheckBox:
	box.text = words
	box.button_pressed = on
	box.focus_mode = Control.FOCUS_NONE
	if _ticks.is_empty():
		for ticked: bool in [false, true]:
			var image := Image.create(TICK, TICK, false, Image.FORMAT_RGBA8)
			image.fill_rect(Rect2i(1, 1, TICK - 2, TICK - 2), DIM)
			image.fill_rect(Rect2i(3, 3, TICK - 6, TICK - 6), Color(0.0, 0.0, 0.0, 0.35))
			if ticked:
				image.fill_rect(Rect2i(5, 5, TICK - 10, TICK - 10), AMBER)
			_ticks.append(ImageTexture.create_from_image(image))
	for icon: String in ["unchecked", "unchecked_disabled"]:
		box.add_theme_icon_override(icon, _ticks[0])
	for icon: String in ["checked", "checked_disabled"]:
		box.add_theme_icon_override(icon, _ticks[1])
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
