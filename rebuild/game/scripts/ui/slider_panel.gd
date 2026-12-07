class_name SliderPanel
extends PanelContainer
## A small panel of sliders under a title, for settings that are no soil's and no part's: on a drive, where
## the land behind begins and the time of day.

var _column := VBoxContainer.new()


func setup(title: String) -> void:
	add_theme_stylebox_override("panel", PanelKit.BOX)
	_column.add_theme_constant_override("separation", 6)
	add_child(_column)
	_column.add_child(PanelKit.line(title, 20, PanelKit.INK))


## spec is as a row of TuningPanel.SLIDERS, with "value" (where it stands) and "book" (where it stands as
## shipped). moved is called with each new value while it is dragged, let_go once when it is released.
func add_slider(spec: Dictionary, moved: Callable, let_go: Callable) -> HSlider:
	var row := TuningPanel.slider_row(spec, moved, let_go, 400.0)
	_column.add_child(row)
	return row.get_child(1)
