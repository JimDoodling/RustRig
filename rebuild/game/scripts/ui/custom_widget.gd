class_name CustomWidget
extends FloatingPanel
## A widget the player made: a panel holding the pieces they picked (UiElements), in their order. It moves,
## sizes, folds and fades as every panel does, and "Change what it holds" in its bar's menu opens the
## WidgetMaker on it again. What it holds is kept in CustomWidgets; where it is, in PanelPlaces.

var spec := {}                     # { id, title, screen, elements: [element ids] }
var store: CustomWidgets
var offered: Callable              # gives the screen's elements (UiElements dictionaries) now
var _list := VBoxContainer.new()


static func make(widget_spec: Dictionary, widgets: CustomWidgets, elements: Callable) -> CustomWidget:
	var made := CustomWidget.new()
	made.spec = widget_spec
	made.store = widgets
	made.offered = elements
	made.id = widget_spec["id"]
	made.title = widget_spec["title"]
	made.starts_size = Vector2(300.0, 0.0)
	made.starts_at = Vector2(0.72, 0.0)   # top right, under the screen's bar, clear of the big panels at the sides
	made.smallest = Vector2(200.0, 80.0)
	made._list.add_theme_constant_override("separation", 8)
	made.add_child(made._list)
	return made


func _ready() -> void:
	super._ready()
	var edit := _more.find_child("Edit", true, false)
	if edit != null:
		edit.visible = true
	var drop := PanelKit.danger("Throw this widget away", func() -> void:
		_more.hide()
		store.drop(spec["id"])
		queue_free())
	_more.get_child(0).add_child(drop)
	edit_requested.connect(func() -> void: WidgetMaker.open_on(self))
	fill()


## Put in the pieces it holds, as they are now.
func fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var by_id := {}
	for element: Dictionary in offered.call():
		by_id[element["id"]] = element
	for element_id: String in spec["elements"]:
		if by_id.has(element_id):
			_list.add_child(by_id[element_id]["make"].call())
	if _list.get_child_count() == 0:
		_list.add_child(PanelKit.hint("Empty. The three dots in the bar, then Change what it holds."))
	_title.text = String(spec["title"]).to_upper()
	title = spec["title"]
	_grow_to_fit.call_deferred()


# What it holds changed: it grows to show all of it, even if the player had sized it smaller before.
func _grow_to_fit() -> void:
	if not is_inside_tree() or folded:
		return
	var needs := _fitting_height()
	if size.y < needs:
		size.y = needs
		_open_height = size.y
		_lay_out()
