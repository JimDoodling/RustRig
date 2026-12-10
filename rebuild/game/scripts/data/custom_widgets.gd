class_name CustomWidgets
extends RefCounted
## The widgets the player has made, on every screen: what each is called, which screen it is on, and the
## pieces it holds in order. Kept in user://widgets.json. Where each one is and how big is kept with the other
## panels (PanelPlaces), under its id.

const FILE := "user://widgets.json"
const FORMAT := 1

var path := FILE
var widgets: Array[Dictionary] = []   # { id, title, screen, elements: [ids] }


static func load_saved(file: String) -> CustomWidgets:
	var made := CustomWidgets.new()
	made.path = file
	if file != "" and FileAccess.file_exists(file):
		var data: Variant = JsonFile.read(file)
		if data is Dictionary and int(data.get("format", 0)) == FORMAT and data.get("widgets") is Array:
			for widget: Variant in data["widgets"]:
				if widget is Dictionary and widget.get("id") is String and widget.get("elements") is Array:
					made.widgets.append({ "id": widget["id"], "title": String(widget.get("title", "My widget")),
							"screen": String(widget.get("screen", "drive")), "elements": Array(widget["elements"]).filter(func(e: Variant) -> bool: return e is String) })
	return made


func on_screen(screen: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for widget in widgets:
		if widget["screen"] == screen:
			found.append(widget)
	return found


## A new, empty widget on a screen.
func add(screen: String, widget_title: String) -> Dictionary:
	var n := 1
	var taken := {}
	for widget in widgets:
		taken[widget["id"]] = true
	while taken.has("custom_%d" % n):
		n += 1
	var made := { "id": "custom_%d" % n, "title": widget_title if widget_title.strip_edges() != "" else "My widget %d" % n, "screen": screen, "elements": [] }
	widgets.append(made)
	save()
	return made


func drop(id: String) -> void:
	widgets = widgets.filter(func(w: Dictionary) -> bool: return w["id"] != id)
	save()


func save() -> void:
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return
	file.store_string(JSON.stringify({ "format": FORMAT, "widgets": widgets }, "\t"))
	file.close()
