class_name EscMenu
extends Control
## Esc menu: pauses the game (scene tree pause; this node keeps running) and offers Resume, Save, Load, Settings,
## Controls and Quit. Settings change straight away and are saved (GameSettings). Esc goes back a screen, then resumes.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const BW := 300.0             # button width
const BH := 38.0              # button height

var main = null
var VERSION: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
var screen := "main"          # title | main | settings | quit | new
var home := "main"            # the screen Back returns to: the title screen at launch, else the pause menu
var status := ""              # last save/load message
var _buttons: Array = []      # [Rect2, action]
var _hover := ""
var _waiting := -1            # key bindings: the default key of the action waiting for a new key
var _waiting_pad := ""        # pad bindings: the action waiting for a pad button or trigger
var _pad_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func is_open() -> bool:
	return visible

func open() -> void:
	screen = "main"
	status = ""
	position = Vector2.ZERO
	size = get_viewport_rect().size
	visible = true
	get_tree().paused = true
	queue_redraw()

## the title screen at launch: the world waits, paused, behind the logo
func open_title() -> void:
	open()
	screen = "title"
	home = "title"

func close() -> void:
	visible = false
	if home == "title":
		main.title_hud(true)
	home = "main"
	get_tree().paused = false

## Esc: back out of a sub-screen, else resume
func back() -> void:
	if screen == "title":
		return
	if screen != home:
		screen = home
		queue_redraw()
	else:
		close()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# waiting for a pad control: the next button binds (a trigger comes through keys.capture); Esc cancels
	if _waiting_pad != "":
		if event is InputEventJoypadButton and event.pressed:
			_pad_bound(event.button_index)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_waiting_pad = ""
			main.keys.capture = Callable()
			queue_redraw()
			get_viewport().set_input_as_handled()
			return
	if _waiting >= 0 and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode != KEY_ESCAPE:
			main.keys.rebind(_waiting, event.keycode)
			main.keys.save_file()
		_waiting = -1
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		back()
		get_viewport().set_input_as_handled()
	# gamepad: d-pad or stick moves between buttons, A presses, B or Start goes back
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: _pad_move(-1)
			JOY_BUTTON_DPAD_DOWN: _pad_move(1)
			JOY_BUTTON_A:
				if _hover != "":
					_act(_hover, 1)
			JOY_BUTTON_B, JOY_BUTTON_START: back()
		queue_redraw()
		get_viewport().set_input_as_handled()

func _pad_bound(code: int) -> void:
	main.keys.rebind_pad(_waiting_pad, code)
	main.keys.save_file()
	_waiting_pad = ""
	main.keys.capture = Callable()
	queue_redraw()

func _pad_move(d: int) -> void:
	if _buttons.is_empty():
		return
	var i := -1
	for k in _buttons.size():
		if _buttons[k][1] == _hover:
			i = k
	_hover = _buttons[(i + d + _buttons.size()) % _buttons.size()][1] if i >= 0 else _buttons[0][1]

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := ""
		for b in _buttons:
			if b[0].has_point(event.position):
				h = b[1]
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		for b in _buttons:
			if b[0].has_point(event.position):
				_act(b[1], -1 if event.button_index == MOUSE_BUTTON_RIGHT else 1)
				break
		queue_redraw()
	accept_event()

func _last_toast() -> String:
	return str(main.hud.toasts[-1][0]) if main.hud.toasts.size() > 0 else ""

func _act(action: String, dir: int) -> void:
	match action:
		"resume":
			close()
		"save":
			main.save_game()
			status = _last_toast()
		"load":
			if main.load_game():
				close()
			else:
				status = _last_toast()
		"settings":
			screen = "settings"
		"keys":
			screen = "keys"
		"panels_reset":
			PanelGrip.reset_all()   # every moved or resized panel back to its own place and size
			main.hud.toast("Panels back in their places")
		"keys_reset":
			main.keys.reset()
			main.keys.save_file()
		"settings_back":
			screen = "settings"
		"controls":
			close()
			main.help_open = true
		"quit":
			screen = "quit"
		"save_quit":
			main.save_game()
			if _last_toast() == "Game saved":
				get_tree().quit()
			else:
				status = _last_toast()
				screen = "main"
		"quit_now":
			if home == "title":
				main.save_game(true)
			get_tree().quit()
		"new_game":
			screen = "new"
		"new_confirm":
			main.new_game()
		"start":
			close()
		"about":
			screen = "about"
		"ng_plus":
			screen = "ngplus"
		"ng_confirm":
			main.new_game_plus()
		"title_new":
			if FileAccess.file_exists(main.save_path):
				screen = "new"
			else:
				close()
		"back":
			screen = home
		_:
			if action.begins_with("bind:"):
				_waiting = int(action.substr(5))
			elif action.begins_with("padbind:"):
				if dir < 0:
					main.keys.rebind_pad(action.substr(8), main.keys.NONE)   # right click clears it
					main.keys.save_file()
				else:
					_waiting_pad = action.substr(8)
					main.keys.capture = func(code): _pad_bound(code)
			elif action == "pad_dz":
				main.keys.deadzone = clampf(snappedf(main.keys.deadzone + 0.05 * dir, 0.05), 0.05, 0.5)
				main.keys.save_file()
			elif action == "pad_cur":
				main.keys.cursor_speed = clampf(main.keys.cursor_speed + 200.0 * dir, 300.0, 2500.0)
				main.keys.save_file()
			elif action == "pad_dev":
				main.keys.cycle_device(dir)
				main.keys.save_file()
			elif action == "pad_inv":
				main.keys.invert_y = not main.keys.invert_y
				main.keys.save_file()
			elif action.begins_with("set:"):
				var k := action.substr(4)
				main.settings.cycle(k, dir)
				main.settings.apply(main)
				main.settings.save_file()

func _process(_dt: float) -> void:
	if visible and get_tree().paused:
		main.keys.poll(_dt, get_viewport())   # the game is paused: the pad's cursor and triggers still work here
	if visible and main.keys.pad_id() >= 0:
		_pad_t -= _dt
		var y := Input.get_joy_axis(main.keys.pad_id(), JOY_AXIS_LEFT_Y)
		if absf(y) > 0.6 and _pad_t <= 0.0:
			_pad_t = 0.22
			_pad_move(1 if y > 0.0 else -1)
			queue_redraw()
	# a Control directly under a CanvasLayer gets no size from its anchors; cover the whole window
	if visible and size != get_viewport_rect().size:
		position = Vector2.ZERO
		size = get_viewport_rect().size
		queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var vs := size
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.55))
	_buttons = []
	var cx := vs.x / 2.0
	match screen:
		"title":
			draw_rect(Rect2(Vector2.ZERO, vs), Color(0.03, 0.02, 0.02, 0.45))
			var ty := vs.y * 0.24
			draw_string(font, Vector2(0, ty + 4), "RUSTRIG", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 96, Color(0, 0, 0, 0.6))
			draw_string(font, Vector2(0, ty), "RUSTRIG", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 96, AMBER)
			draw_rect(Rect2(cx - 260, ty + 18, 520, 4), Color(AMBER, 0.6))
			var saved: bool = FileAccess.file_exists(main.save_path) and main.road_log.counts.get("max_x", 0.0) > 1.0
			var y := ty + 96
			var items := [["Continue  (%d m east)" % int(main.road_log.counts.get("max_x", 0.0)) if saved else "Start", "start"], ["New game", "title_new"], ["Settings", "settings"], ["Controls", "keys"], ["About", "about"], ["Quit", "quit_now"]]
			if saved and main.road_log.finished:
				items.insert(1, ["New Game+  (level %d)" % (main.ng_level + 1), "ng_plus"])
			for b in items:
				_button(Rect2(cx - BW / 2, y, BW, BH), b[0], b[1])
				y += BH + 10
			draw_string(font, Vector2(0, vs.y - 24), "A/D drive · E get out · B build · H controls in game · Esc pause", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 13, DIM)
			draw_string(font, Vector2(vs.x - 220, vs.y - 24), "version " + VERSION, HORIZONTAL_ALIGNMENT_RIGHT, 200, 12, DIM)
		"main":
			var r := Rect2(cx - 190, vs.y / 2 - 278, 380, 536 + (48 if main.road_log.finished else 0))
			_panel(r)
			draw_string(font, Vector2(r.position.x, r.position.y + 46), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, AMBER)
			var y := r.position.y + 76
			var items := [["Resume", "resume"], ["Save game  (F5)", "save"], ["Load game  (F9)", "load"], ["Settings", "settings"], ["Controls  (H)", "controls"], ["About", "about"], ["New game", "new_game"], ["Quit", "quit"]]
			if main.road_log.finished:
				items.insert(5, ["New Game+  (level %d)" % (main.ng_level + 1), "ng_plus"])
			for b in items:
				_button(Rect2(cx - BW / 2, y, BW, BH), b[0], b[1])
				y += BH + 10
			if status != "":
				draw_string(font, Vector2(r.position.x, y + 18), status, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, TEXT)
			draw_string(font, Vector2(r.position.x, r.end.y - 14), "Esc resumes", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, DIM)
		"settings":
			var rows: Array = GameSettings.ORDER
			var r := Rect2(cx - 260, vs.y / 2 - 60 - rows.size() * 24, 520, 150 + rows.size() * 48)
			_panel(r)
			draw_string(font, Vector2(r.position.x, r.position.y + 40), "SETTINGS", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, AMBER)
			var y := r.position.y + 66
			for k in rows:
				draw_string(font, Vector2(r.position.x + 30, y + 25), GameSettings.DEFS[k].label, HORIZONTAL_ALIGNMENT_LEFT, 220, 15, TEXT)
				_button(Rect2(r.end.x - 30 - 220, y, 220, BH), "<   %s   >" % main.settings.option_text(k), "set:" + k)
				y += BH + 10
			_button(Rect2(cx - 245, y + 10, 160, BH), "Controls", "keys")
			_button(Rect2(cx - 80, y + 10, 160, BH), "Reset panels", "panels_reset")
			_button(Rect2(cx + 85, y + 10, 160, BH), "Back", "back")
			draw_string(font, Vector2(r.position.x, r.end.y - 14), "Click to change (right click goes back one) · saved automatically · Esc returns", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, DIM)
		"keys":
			# every action: its key and its pad control, each rebindable; then the pad's settings
			var K = main.keys
			var acts: Array = []
			for a in K.ACTIONS:
				acts.append([a[0], a[1], a[2]])
			for a in K.PAD_ONLY:
				acts.append([a[0], a[1], -1, {"mouse_l": "Left mouse", "mouse_r": "Right mouse", "esc": "Esc"}[a[2]]])
			var half := int(ceil(acts.size() / 2.0))
			var rh := 28.0
			var r := Rect2(cx - 470, vs.y / 2 - 120 - half * rh / 2.0, 940, 230 + half * rh)
			_panel(r)
			draw_string(font, Vector2(r.position.x, r.position.y + 34), "CONTROLS", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, AMBER)
			for c in 2:
				var hx := r.position.x + 30 + c * 460
				draw_string(font, Vector2(hx + 175, r.position.y + 54), "KEY", HORIZONTAL_ALIGNMENT_LEFT, 110, 11, DIM)
				draw_string(font, Vector2(hx + 300, r.position.y + 54), "CONTROLLER", HORIZONTAL_ALIGNMENT_LEFT, 120, 11, DIM)
			for i in acts.size():
				var a: Array = acts[i]
				var col := i / half
				var row := i % half
				var x0 := r.position.x + 30 + col * 460
				var y0 := r.position.y + 60 + row * rh
				draw_string(font, Vector2(x0, y0 + 18), a[1], HORIZONTAL_ALIGNMENT_LEFT, 170, 13, TEXT)
				if int(a[2]) >= 0:
					var lbl: String = "press a key..." if _waiting == a[2] else K.key_name(a[2])
					_button(Rect2(x0 + 172, y0, 118, rh - 5), lbl, "bind:%d" % a[2])
				else:
					draw_string(font, Vector2(x0 + 180, y0 + 18), String(a[3]), HORIZONTAL_ALIGNMENT_LEFT, 110, 13, DIM)
				var pl: String = "press on pad..." if _waiting_pad == a[0] else K.pad_name_of(a[0])
				_button(Rect2(x0 + 296, y0, 128, rh - 5), pl, "padbind:" + String(a[0]))
			var ys := r.position.y + 66 + half * rh
			_button(Rect2(r.position.x + 30, ys, 330, BH - 8), "<  %s  >" % K.pad_label(), "pad_dev")
			_button(Rect2(r.position.x + 370, ys, 170, BH - 8), "Deadzone  <  %.2f  >" % K.deadzone, "pad_dz")
			_button(Rect2(r.position.x + 550, ys, 190, BH - 8), "Cursor speed  <  %d  >" % int(K.cursor_speed), "pad_cur")
			_button(Rect2(r.position.x + 750, ys, 160, BH - 8), "Invert Y: %s" % ("on" if K.invert_y else "off"), "pad_inv")
			var yb := ys + BH + 4
			_button(Rect2(cx - 190, yb, 180, BH), "Reset to defaults", "keys_reset")
			_button(Rect2(cx + 10, yb, 180, BH), "Back", "back" if home == "title" else "settings_back")
			draw_string(font, Vector2(r.position.x, r.end.y - 12), "Click a key or controller box, then press the new key or pad button / trigger (Esc cancels, right click clears a pad control). Left stick: drive, walk, tilt, climb. Right stick: aim cursor", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, DIM)
		"quit":
			var r := Rect2(cx - 220, vs.y / 2 - 120, 440, 240)
			_panel(r)
			draw_string(font, Vector2(r.position.x, r.position.y + 44), "Quit RustRig?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, AMBER)
			draw_string(font, Vector2(r.position.x, r.position.y + 72), "Anything since your last save is lost unless you save now.", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, TEXT)
			var y := r.position.y + 92
			for b in [["Save and quit", "save_quit"], ["Quit without saving", "quit_now"], ["Cancel", "back"]]:
				_button(Rect2(cx - BW / 2, y, BW, BH), b[0], b[1])
				y += BH + 8
		"about":
			var ra := Rect2(cx - 340, vs.y / 2 - 230, 680, 460)
			_panel(ra)
			draw_string(font, Vector2(ra.position.x, ra.position.y + 50), "RUSTRIG", HORIZONTAL_ALIGNMENT_CENTER, ra.size.x, 34, AMBER)
			draw_string(font, Vector2(ra.position.x, ra.position.y + 76), "version " + VERSION, HORIZONTAL_ALIGNMENT_CENTER, ra.size.x, 13, DIM)
			var lines := [
				"Design, code, art, sound and music: made for RustRig.",
				"Engine, brake and door sounds are recordings from a royalty-free sound library; the other effects and the music are synthesized by the game itself.",
				"",
				"Built with open-source software:",
				"Godot Engine 4.4 · MIT licence · godotengine.org",
				"Box2D 3 physics by Erin Catto · MIT licence",
				"godot-cpp GDExtension bindings · MIT licence",
				"",
				"Saves and settings are kept in:",
				OS.get_user_data_dir().replace("\\", "/"),
			]
			var yy := ra.position.y + 110
			for ln in lines:
				draw_string(font, Vector2(ra.position.x, yy), ln, HORIZONTAL_ALIGNMENT_CENTER, ra.size.x, 14, TEXT)
				yy += 22
			_button(Rect2(cx - 90, ra.end.y - 54, 180, BH), "Back", "back")
		"ngplus":
			var r3 := Rect2(cx - 250, vs.y / 2 - 110, 500, 220)
			_panel(r3)
			draw_string(font, Vector2(r3.position.x, r3.position.y + 44), "Start New Game+ %d?" % (main.ng_level + 1), HORIZONTAL_ALIGNMENT_CENTER, r3.size.x, 22, AMBER)
			draw_string(font, Vector2(r3.position.x, r3.position.y + 72), "A new world. You keep your research and your rig; cargo and camp start over.", HORIZONTAL_ALIGNMENT_CENTER, r3.size.x, 13, TEXT)
			draw_string(font, Vector2(r3.position.x, r3.position.y + 92), "Raiders, drones, outposts and warlords get tougher. Your current save is replaced.", HORIZONTAL_ALIGNMENT_CENTER, r3.size.x, 13, TEXT)
			var y3 := r3.position.y + 112
			for b in [["Start New Game+", "ng_confirm"], ["Cancel", "back"]]:
				_button(Rect2(cx - BW / 2, y3, BW, BH), b[0], b[1])
				y3 += BH + 8
		"new":
			var r2 := Rect2(cx - 220, vs.y / 2 - 100, 440, 200)
			_panel(r2)
			draw_string(font, Vector2(r2.position.x, r2.position.y + 44), "Start a new game?", HORIZONTAL_ALIGNMENT_CENTER, r2.size.x, 22, AMBER)
			draw_string(font, Vector2(r2.position.x, r2.position.y + 72), "This deletes your save. It can't be undone.", HORIZONTAL_ALIGNMENT_CENTER, r2.size.x, 13, TEXT)
			var y2 := r2.position.y + 92
			for b in [["Delete save and start over", "new_confirm"], ["Cancel", "back"]]:
				_button(Rect2(cx - BW / 2, y2, BW, BH), b[0], b[1])
				y2 += BH + 8

func _panel(r: Rect2) -> void:
	draw_rect(r, Color(0.06, 0.05, 0.04, 0.94))
	draw_rect(r, Color(AMBER, 0.6), false, 1.0)

func _button(r: Rect2, label: String, action: String) -> void:
	var font := ThemeDB.fallback_font
	var on := action == _hover
	draw_rect(r, Color(AMBER, 0.22) if on else Color(1, 1, 1, 0.05))
	draw_rect(r, Color(AMBER, 0.95) if on else Color(AMBER, 0.35), false, 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + r.size.y / 2.0 + 5.0), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, AMBER if on else TEXT)
	_buttons.append([r, action])
