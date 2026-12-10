class_name WidgetMaker
extends PanelContainer
## Where a player fills a widget of their own: its name, the pieces this screen offers (grouped, each with an
## Add button) and the pieces in the widget, in order, to move up, down or take out. Every change shows in
## the widget at once and is kept.

var widget: CustomWidget
var _name := LineEdit.new()
var _offered := VBoxContainer.new()
var _held := VBoxContainer.new()


static func open_on(on: CustomWidget) -> WidgetMaker:
	for other in on.get_parent().get_children():
		if other is WidgetMaker:
			other.queue_free()
	var made := WidgetMaker.new()
	made.widget = on
	on.get_parent().add_child(made)
	return made


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.panel_box())
	custom_minimum_size = Vector2(820.0, 560.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var top := PanelKit.row()
	var heading := PanelKit.heading("YOUR WIDGET", 26)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	top.add_child(UiIcon.button("close", "Done", _done, 32.0))
	column.add_child(top)
	var named := PanelKit.row()
	named.add_child(PanelKit.line("Name", 16, UiTheme.INK))
	_name.text = widget.spec["title"]
	_name.max_length = 40
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_changed.connect(func(typed: String) -> void:
		widget.spec["title"] = typed if typed.strip_edges() != "" else "My widget"
		widget.store.save()
		widget.fill())
	named.add_child(_name)
	column.add_child(named)
	column.add_child(PanelKit.hint("Add any of the pieces on the left. They show in the widget at once; move them up and down on the right. Make as many widgets as you like from Panels in the top bar."))
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 16)
	sides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(sides)
	for pair: Array in [["PIECES YOU CAN ADD", _offered], ["IN THIS WIDGET", _held]]:
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_child(PanelKit.heading(pair[0], 18))
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size.y = 360.0
		pair[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair[1].add_theme_constant_override("separation", 4)
		scroll.add_child(pair[1])
		side.add_child(scroll)
		sides.add_child(side)
	var foot := PanelKit.row()
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	foot.add_child(PanelKit.primary("Done", _done))
	column.add_child(foot)
	_fill()
	_centre.call_deferred()
	get_viewport().size_changed.connect(_centre)


func _centre() -> void:
	reset_size()
	position = (get_viewport_rect().size - size) * 0.5


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_done()


func _done() -> void:
	queue_free()


func _fill() -> void:
	for list: VBoxContainer in [_offered, _held]:
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()
	var by_id := {}
	var group := ""
	for element: Dictionary in widget.offered.call():
		by_id[element["id"]] = element
		if element["group"] != group:
			group = element["group"]
			_offered.add_child(PanelKit.line(group.to_upper(), 14, UiTheme.OCHRE))
		var row := PanelKit.row()
		var words := PanelKit.line(element["name"], 16, UiTheme.INK)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var held: bool = element["id"] in widget.spec["elements"]
		var add := PanelKit.button("Added" if held else "Add", _add.bind(element["id"]))
		add.disabled = held
		add.custom_minimum_size = Vector2(80.0, 34.0)
		row.add_child(add)
		_offered.add_child(row)
	var elements: Array = widget.spec["elements"]
	if elements.is_empty():
		_held.add_child(PanelKit.hint("Nothing yet."))
	for n in elements.size():
		var row := PanelKit.row()
		var words := PanelKit.line(by_id[elements[n]]["name"] if by_id.has(elements[n]) else "%s (not on this screen)" % elements[n], 16, UiTheme.INK)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var up := UiIcon.button("up", "Up", _move.bind(n, -1), 30.0)
		up.disabled = n == 0   # the first cannot go up, the last cannot go down: shown faint
		up.modulate.a = 0.3 if up.disabled else 1.0
		row.add_child(up)
		var down := UiIcon.button("down", "Down", _move.bind(n, 1), 30.0)
		down.disabled = n == elements.size() - 1
		down.modulate.a = 0.3 if down.disabled else 1.0
		row.add_child(down)
		row.add_child(UiIcon.button("close", "Take it out", _take_out.bind(n), 30.0))
		_held.add_child(row)


func _add(element_id: String) -> void:
	widget.spec["elements"].append(element_id)
	_changed()


func _move(at: int, by: int) -> void:
	var elements: Array = widget.spec["elements"]
	var to := at + by
	if to < 0 or to >= elements.size():
		return
	var moved: String = elements[at]
	elements[at] = elements[to]
	elements[to] = moved
	_changed()


func _take_out(at: int) -> void:
	widget.spec["elements"].remove_at(at)
	_changed()


func _changed() -> void:
	widget.store.save()
	widget.fill()
	widget._fit_to_held.call_deferred()
	_fill()
