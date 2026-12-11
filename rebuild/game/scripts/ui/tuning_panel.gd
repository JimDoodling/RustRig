class_name TuningPanel
extends PanelContainer
## Sliders for how each surface behaves, how rough it lies and how far both vary from place to place,
## changed while driving. Every slider starts at the soil's measured value and shows it, so it is always
## clear what has been moved and by how much. Save writes the differences to a tuning file.

signal saved(path: String)
## The shape of the ground was retuned and the slider let go: the ground must be laid again to show it.
signal ground_shape_changed

const INK := Color(0.93, 0.9, 0.84)
const DIM := Color(0.93, 0.9, 0.84, 0.55)
const AMBER := Color(1.0, 0.72, 0.2)
const WIDTH := 480.0  # pixels: room for the longest row with its value moved, so the panel keeps its width

## key: the value's name in soils.json.  rock: whether solid rock has it too.  shape: it changes the lie of
## the ground, so the ground is laid again when it is let go.  from: what to call the value it starts at
## ("measured" if not said, "as laid" for a shape).
const SLIDERS: Array[Dictionary] = [
	{ "key": "firmness", "label": "Firmness", "hint": "how well it holds a tyre up", "min": 0.2, "max": 5.0, "step": 0.05, "unit": "x", "rock": false },
	{ "key": "friction_angle_deg", "label": "Grip from weight", "hint": "more load, more grip", "min": 0.0, "max": 45.0, "step": 0.5, "unit": " deg", "rock": false },
	{ "key": "cohesion_kpa", "label": "Stickiness", "hint": "grip it gives however light the load", "min": 0.0, "max": 100.0, "step": 0.25, "unit": " kPa", "rock": false },
	{ "key": "rubber_grip", "label": "Tyre grip on top", "hint": "rubber on the surface, before the lugs bite", "min": 0.05, "max": 1.3, "step": 0.01, "unit": "", "rock": true },
	{ "key": "tread_fill", "label": "Digging", "hint": "how fast a spinning tyre digs itself in", "min": 0.0, "max": 1.0, "step": 0.01, "unit": "", "rock": false },
	{ "key": "shear_modulus_mm", "label": "Give before it grips", "hint": "wheelspin needed to get full grip", "min": 2.0, "max": 60.0, "step": 0.5, "unit": " mm", "rock": false },
	{ "key": "repose_deg", "label": "How steep it stands", "hint": "banks steeper than this slump", "min": 10.0, "max": 85.0, "step": 1.0, "unit": " deg", "rock": false },
	{ "key": SoilTable.BUMPS, "label": "Bumps", "hint": "how tall the ripples and stones are", "min": 0.0, "max": 5.0, "step": 0.05, "unit": "x", "rock": true, "shape": true },
	{ "key": SoilTable.BUMP_SPACING, "label": "Bump spacing", "hint": "how far apart they lie", "min": 0.25, "max": 4.0, "step": 0.05, "unit": "x", "rock": true, "shape": true },
	{ "key": SoilTable.HUMPS, "label": "Humps", "hint": "rolls, dunes, ledges and washouts on a route", "min": 0.0, "max": 3.0, "step": 0.05, "unit": "x", "rock": true, "shape": true },
	# from place to place along the drive: the first works at once under the tyres, the other two lay the ground again
	{ "key": SoilTable.STRENGTH_VARIES, "label": "Grip and firmness vary", "hint": "soft and hard patches", "min": 0.0, "max": 100.0, "step": 1.0, "unit": " %", "rock": true, "from": "shipped" },
	{ "key": SoilTable.BUMPS_VARY, "label": "Bumps vary", "hint": "smooth stretches and rough ones", "min": 0.0, "max": 100.0, "step": 1.0, "unit": " %", "rock": true, "shape": true, "from": "shipped" },
	{ "key": SoilTable.PATCH_LENGTH, "label": "Varies over", "hint": "how long a patch or a stretch is", "min": 5.0, "max": 500.0, "step": 5.0, "unit": " m", "rock": true, "shape": true, "from": "shipped" },
]

var _soils: SoilTable
var _soil := 0
var _follow := true
var _tuning_path := ""
var _soil_buttons: Array[Button] = []
var _rows: Array[Dictionary] = []  # { spec, box, slider, value }
var _status := Label.new()
var _follow_box := CheckBox.new()
var _setting_up := false


## pack: the continent the drive is on ("" for a track): only the soils found there are offered.
func setup(soils: SoilTable, tuning_path: String, pack: String = "") -> void:
	_soils = soils
	_tuning_path = tuning_path
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	column.add_child(_text("Surface tuning", 20, INK))

	var picker := HBoxContainer.new()
	column.add_child(picker)
	var group := ButtonGroup.new()
	for soil in soils.ids.size():
		var button := Button.new()
		button.text = soils.names[soil]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_pick.bind(soil, true))
		button.visible = soils.is_tuned(soil) and soils.found_in(soil, pack)
		picker.add_child(button)
		_soil_buttons.append(button)
	PanelKit.tick_box(_follow_box, "Show whatever the rear wheels are on", true)
	_follow_box.toggled.connect(func(on: bool) -> void: _follow = on)
	column.add_child(_follow_box)

	for spec in SLIDERS:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		var value := _text("", 15, INK)
		box.add_child(_heading(spec, value))
		var slider := HSlider.new()
		slider.min_value = spec["min"]
		slider.max_value = spec["max"]
		slider.step = spec["step"]
		slider.focus_mode = Control.FOCUS_NONE  # the arrow keys are for driving
		slider.custom_minimum_size = Vector2(WIDTH, 20.0)
		slider.value_changed.connect(_moved.bind(_rows.size()))
		if spec.get("shape", false):
			slider.drag_ended.connect(_shape_let_go)
		box.add_child(slider)
		column.add_child(box)
		_rows.append({ "spec": spec, "box": box, "slider": slider, "value": value })

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	var reset := Button.new()
	reset.text = "Back to measured values"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void:
		var shaped := SoilTable.LIE.any(func(key: String) -> bool: return not is_equal_approx(_soils.value(_soil, key), _soils.book_value(_soil, key)))
		_soils.reset(_soil)
		_pick(_soil, false)
		if shaped:
			ground_shape_changed.emit())
	buttons.add_child(reset)
	var save := Button.new()
	save.text = "Save tuning"
	save.focus_mode = Control.FOCUS_NONE
	save.pressed.connect(_save)
	buttons.add_child(save)
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_pick(0, false)


## A slider under its name, hint and value, for any panel. spec is as a row of SLIDERS, with "value" (where
## it stands), "book" (where it stands as shipped) and, if wanted, "top": words to show in place of the
## value when the slider is at its top. moved is called with each new value while it is dragged, let_go
## once when it is released. The slider is the row's second child.
static func slider_row(spec: Dictionary, moved: Callable, let_go: Callable, width := 430.0) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var value := _text("", 15, INK)
	box.add_child(_heading(spec, value))
	var slider := HSlider.new()
	slider.min_value = spec["min"]
	slider.max_value = spec["max"]
	slider.step = spec["step"]
	slider.value = spec["value"]
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(width, 20.0)
	var show := func(now: float) -> void:
		var changed: bool = not spec.get("plain", false) and not is_equal_approx(now, spec["book"])   # (plain: a setting with no shipped value to differ from)
		value.text = spec["top"] if spec.has("top") and now >= spec["max"] else spec["words"].call(now) if spec.has("words") else "%s%s" % [_number(now), spec["unit"]]   # (words: a Callable that tells the value its own way)
		value.add_theme_color_override("font_color", AMBER if changed else INK)
	show.call(slider.value)
	slider.value_changed.connect(func(now: float) -> void:
		show.call(now)
		moved.call(now))
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			let_go.call())
	box.add_child(slider)
	return box


## Tell the panel which soil the rear wheels are on, so it can follow along.
func rig_is_on(soil: int) -> void:
	if visible and _follow and soil != _soil and _soils.is_tuned(soil):
		_pick(soil, false)


func _pick(soil: int, by_hand: bool) -> void:
	_soil = soil
	if by_hand:
		_follow = false
		_follow_box.set_pressed_no_signal(false)
	for k in _soil_buttons.size():
		_soil_buttons[k].set_pressed_no_signal(k == soil)
	_setting_up = true
	for row in _rows:
		var spec: Dictionary = row["spec"]
		row["box"].visible = spec["rock"] or not _soils.is_rock(soil)
		row["slider"].value = _soils.value(soil, spec["key"])
		_label(row)
	_setting_up = false


func _moved(to: float, index: int) -> void:
	if _setting_up:
		return
	_soils.set_value(_soil, _rows[index]["spec"]["key"], to)
	_label(_rows[index])
	_status.text = "Not saved yet"


func _shape_let_go(moved: bool) -> void:
	if moved:
		ground_shape_changed.emit()


func _label(row: Dictionary) -> void:
	var spec: Dictionary = row["spec"]
	var now := _soils.value(_soil, spec["key"])
	var book := _soils.book_value(_soil, spec["key"])
	var label: Label = row["value"]
	if is_equal_approx(now, book):
		label.text = "%s%s" % [_number(now), spec["unit"]]
		label.add_theme_color_override("font_color", INK)
	else:
		label.text = "%s%s  (%s %s)" % [_number(now), spec["unit"], spec.get("from", "as laid" if spec.get("shape", false) else "measured"), _number(book)]
		label.add_theme_color_override("font_color", AMBER)


func _save() -> void:
	if _soils.save_tuning(_tuning_path):
		_status.text = "Saved to %s" % _tuning_path
		saved.emit(_tuning_path)
	else:
		_status.text = "Could not write %s" % _tuning_path


# The line over a slider: its name, its hint and, at the right, its value. The hint gives way when the
# value needs the room (a moved slider says where it started as well), so a row is never wider than its slider.
static func _heading(spec: Dictionary, value: Label) -> HBoxContainer:
	var heading := HBoxContainer.new()
	heading.add_child(_text(spec["label"], 16, INK))
	var hint := _text("  " + spec["hint"], 13, DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.clip_text = true
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.add_child(hint)
	heading.add_child(value)
	return heading


static func _number(value: float) -> String:
	return ("%.2f" % value).trim_suffix("0").trim_suffix("0").trim_suffix(".")


static func _text(text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	return label
