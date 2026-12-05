class_name ForkCard
extends Control
## The junction card: coming up to a fork in the road (RoadMap.fork_ahead), two routes to pick from with the mouse.
## Pick nothing and you keep to the back trail when you reach it.

const W := 560.0
const H := 112.0
var main = null
var _k := -1
var _btns: Array = []   # [Rect2, route]
var grip := PanelGrip.new("fork_card", "zoom")   # drag an empty spot to move, the corner to scale it

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(W, H)
	visible = false

func _process(_dt: float) -> void:
	_k = main.road_map.fork_ahead() if main != null and main.get("road_map") != null else -1
	visible = _k >= 0 and not main.road_map.visible and not (main.esc_menu != null and main.esc_menu.visible)
	if visible:
		grip.place(self, Vector2(floorf((get_viewport_rect().size.x - W) * 0.5), 250.0), Vector2(W, H))
		queue_redraw()

func mouse_over() -> bool:
	return visible and get_global_rect().has_point(get_global_mouse_position())

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := false
		for b in _btns:
			if b[0].has_point(event.position):
				main.road_map.take_fork(_k, b[1])
				hit = true
		if not hit:
			grip.start_move(self, event)
		accept_event()

func _draw() -> void:
	_btns.clear()
	if _k < 0:
		return
	var font := get_theme_default_font()
	HudSkin.panel(self, Rect2(Vector2.ZERO, size), 9.0)
	var d: float = RoadMap.fork_x(_k) - main.ref_pos.x
	draw_string(font, Vector2(16, 28), "THE ROAD FORKS in %d m · %.1f km to where it meets again" % [int(maxf(0.0, d)), RoadMap.fork_len(_k) / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, W - 32, 15, RoadMap.AMBER)
	var i := 0
	for route in ["highway", "trail"]:
		var r := Rect2(14 + i * (W - 28) * 0.5 + (4 if i == 1 else 0), 40, (W - 28) * 0.5 - 4, 60)
		var hover: bool = r.has_point(get_local_mouse_position())
		HudSkin.button(self, r, hover)
		draw_string(font, r.position + Vector2(10, 20), RoadMap.ROUTES[route][0], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 14, RoadMap.AMBER if hover else RoadMap.TEXT)
		draw_multiline_string(font, r.position + Vector2(10, 37), RoadMap.ROUTES[route][1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 11, 2, RoadMap.DIM)
		_btns.append([r, route])
		i += 1
	PanelGrip.draw_corner(self, size)
