class_name PaintRows
## The rows that paint a thing in the garage: its colour (or back to how it came) and how far it has gone
## to rust.


## Add the rows to a tool's panel. `colour` is the thing's paint as hex, or "" for how it came. `set_colour`
## is called with the new hex (or ""), `set_wear` with 0 to 1; each changes the rig and tells the garage.
static func add(into: Container, garage: Garage, label: String, colour: String, stock_words: String, wear: float, set_colour: Callable, set_wear: Callable) -> void:
	var row := PanelKit.row()
	into.add_child(row)
	var name := PanelKit.line(label, 15, PanelKit.INK)
	name.custom_minimum_size.x = 92.0
	row.add_child(name)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size = Vector2(110.0, 30.0)
	picker.focus_mode = Control.FOCUS_NONE
	picker.edit_alpha = false
	picker.color = Color(colour) if colour != "" else Color(0.5, 0.5, 0.5)
	row.add_child(picker)
	var stock := PanelKit.button(stock_words, func() -> void: pass)
	stock.custom_minimum_size.y = 30.0
	stock.disabled = colour == ""
	row.add_child(stock)
	picker.pressed.connect(garage.remember)
	picker.color_changed.connect(func(picked: Color) -> void:
		stock.disabled = false
		set_colour.call(picked.to_html(false)))
	stock.pressed.connect(func() -> void:
		garage.remember()
		stock.disabled = true
		set_colour.call(""))
	rust(into, garage, wear, set_wear, 92.0)


## Add only the rust row: a slider from none to rusted through. Returns the slider.
static func rust(into: Container, garage: Garage, wear: float, set_wear: Callable, label_width: float) -> HSlider:
	var row := PanelKit.row()
	into.add_child(row)
	var name := PanelKit.line("Rust", 15, PanelKit.INK)
	name.custom_minimum_size.x = label_width
	row.add_child(name)
	var slider := PanelKit.slider(0.0, 1.0, 0.05, wear)
	row.add_child(slider)
	var value := PanelKit.line(_words(wear), 15, PanelKit.AMBER)
	value.custom_minimum_size.x = 70.0
	row.add_child(value)
	slider.set_meta("says", value)
	slider.drag_started.connect(garage.remember)
	slider.value_changed.connect(func(now: float) -> void:
		value.text = _words(now)
		set_wear.call(now))
	return slider


## Move a rust slider to a value that was changed elsewhere (undo, a rig read in), without it calling back.
static func show_rust(slider: HSlider, wear: float) -> void:
	slider.set_value_no_signal(wear)
	(slider.get_meta("says") as Label).text = _words(wear)


static func _words(wear: float) -> String:
	return "none" if wear <= 0.0 else "%d%%" % roundi(wear * 100.0)
