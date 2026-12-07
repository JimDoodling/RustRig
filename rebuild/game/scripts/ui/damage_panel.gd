class_name DamagePanel
extends PanelContainer
## The player's damage settings on a drive: damage on or off, and how much the frame, tyres, coilovers and
## shafts take before they give. Every change is saved at once to the damage tuning file.

signal changed

var sliders := {}   # each part's slider, by its key in DamageTuning
var on_box := CheckBox.new()

var _tuning: DamageTuning
var _path := ""


func setup(tuning: DamageTuning, path: String) -> void:
	_tuning = tuning
	_path = path
	add_theme_stylebox_override("panel", PanelKit.BOX)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	column.add_child(PanelKit.line("Damage", 20, PanelKit.INK))
	PanelKit.tick_box(on_box, "The rig can be damaged", tuning.on)
	on_box.toggled.connect(func(on: bool) -> void:
		_tuning.on = on
		_keep())
	column.add_child(on_box)
	column.add_child(PanelKit.line("Strength: 1x is as built, 2x takes twice as much, all the way up never gives", 13, PanelKit.DIM))
	for part in DamageTuning.PARTS:
		var key: String = part["key"]
		var row := TuningPanel.slider_row({ "label": part["label"], "hint": part["hint"], "min": DamageTuning.LEAST,
				"max": DamageTuning.MOST, "step": DamageTuning.STEP, "unit": "x", "top": "never gives", "value": tuning.strength[key], "book": 1.0 },
				func(to: float) -> void:
					_tuning.set_strength(key, to)
					changed.emit(),
				_keep, 400.0)
		sliders[key] = row.get_child(1)
		column.add_child(row)
	column.add_child(PanelKit.button("All back to as built", func() -> void:
		for key: String in sliders:
			sliders[key].value = 1.0
		on_box.button_pressed = true
		_keep()))


func _keep() -> void:
	changed.emit()
	_tuning.save(_path)
