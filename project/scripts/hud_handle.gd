class_name HudHandle
extends Control
## An invisible grab plate over one of the HUD's drawn panels (Hud.sections: the status list, RIG CARGO, the map
## strip): drag it to move that panel, drag its corner to scale it, double-click to put it back. The HUD then draws
## the panel at this plate's place and zoom (Hud._sect).

var hud: Hud = null
var sect := ""
var grip: PanelGrip

func _init(h: Hud, nm: String) -> void:
	hud = h
	sect = nm
	grip = PanelGrip.new("hud_" + nm, "zoom")
	h.handles[nm] = self

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(_dt: float) -> void:
	visible = hud != null and hud.is_visible_in_tree() and hud.sections.has(sect)
	if not visible:
		return
	var r: Rect2 = hud.sections[sect]
	grip.place(self, r.position, r.size)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not grip.drag_input(self, event):
		grip.start_move(self, event)
	accept_event()

func _draw() -> void:
	if grip.drag != "" or get_global_rect().has_point(get_global_mouse_position()):
		PanelGrip.draw_corner(self, size)
