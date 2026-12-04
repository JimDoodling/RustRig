extends SceneTree
## gamepad bindings: every action has a pad control that can be rebound (a taken one swaps), pad presses arrive as the
## action's key, Fire / Alt click the mouse, Menu is Esc; the Controls screen draws both columns. (Nothing is saved:
## settings.cfg is the player's.)
## Run: godot --headless --path project --script res://tests/padcheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("PADCHECK PASS  " if ok else "PADCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _pe(button: int):
	var j := InputEventJoypadButton.new()
	j.button_index = button
	j.pressed = true
	return main.keys.pad_event(j, main.get_viewport())
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		var K = main.keys
		K.reset()
		var e = _pe(JOY_BUTTON_A)
		_check(e is InputEventKey and e.keycode == KEY_SPACE, "A brakes / jumps (Space)")
		e = _pe(JOY_BUTTON_START)
		_check(e is InputEventKey and e.keycode == KEY_ESCAPE, "Start opens the menu (Esc)")
		_check(K.pad["fire"] == K.TRIG_R and K.pad["alt"] == K.TRIG_L, "RT fires, LT is the right click")
		# rebind: winch onto A; brake (which had A) swaps onto winch's old X
		K.rebind_pad("winch", JOY_BUTTON_A)
		_check(K.pad["winch"] == JOY_BUTTON_A and K.pad["brake"] == JOY_BUTTON_X, "rebinding a taken button swaps the two")
		e = _pe(JOY_BUTTON_A)
		_check(e is InputEventKey and e.keycode == KEY_T, "the rebound button now works the winch (T)")
		# any action can go on a pad control, even one with none by default
		K.rebind_pad("research", JOY_BUTTON_DPAD_UP)
		e = _pe(JOY_BUTTON_DPAD_UP)
		_check(e is InputEventKey and e.keycode == KEY_U, "an action with no default pad control can be given one")
		# Fire on a button clicks the left mouse button
		K.rebind_pad("fire", JOY_BUTTON_RIGHT_SHOULDER)
		e = _pe(JOY_BUTTON_RIGHT_SHOULDER)
		_check(e == null, "Fire on a button is fed in as a mouse click (handled by Godot's input)")
		_check(K.pad_name_of("fire") == "RB" and K.pad_name_of("alt") == "LT", "pad controls have readable names")
		K.rebind_pad("smoke", K.NONE)
		_check(K.pad_name_of("smoke") == "-", "a pad control can be cleared")
		K.reset()
		_check(K.pad["brake"] == JOY_BUTTON_A and K.pad["winch"] == JOY_BUTTON_X, "reset puts the default layout back")
		_check(K._pad_score("Xbox Series Controller", true) > K._pad_score("T16000M", true) and K._pad_score("T16000M", true) < K._pad_score("Unknown HID", false), "a gamepad wins over a flight stick or rudder pedals")
		# the Controls screen
		main.esc_menu.visible = true
		main.esc_menu.screen = "keys"
		main.esc_menu.queue_redraw()
	if f == 24:
		_check(main.esc_menu._buttons.any(func(b): return String(b[1]).begins_with("padbind:")) and main.esc_menu._buttons.any(func(b): return String(b[1]) == "pad_dz"), "the Controls screen shows the controller column and pad settings")
		print("PADCHECK OK" if fails.is_empty() else "PADCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
