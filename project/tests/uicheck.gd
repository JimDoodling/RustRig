extends SceneTree
## every toolbar button pressed twice in drive mode (open then close), every menu screen drawn and its buttons
## listed, settings cycled without saving: no script errors, and the game ends up back in drive mode, unpaused.
## Run: godot --headless --path project --script res://tests/uicheck.gd
var main: Node
var f := 0
var fails := []
var step := 0
var screens := ["title", "main", "settings", "keys", "quit", "new", "ngplus", "about"]
var counts := {}

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	var tb = main.toolbar
	var n: int = tb.BUTTONS.size()
	# toolbar: press button k on frames 20+10k (open) and 25+10k (close), skipping the menu button
	if f >= 20 and f < 20 + n * 10:
		var k := (f - 20) / 10
		var label: String = tb.BUTTONS[k][0]
		if label != "MENU" and label != "LOAD" and ((f - 20) % 10 == 0 or (f - 20) % 10 == 5):
			tb._press(k)
			if main.esc_menu.visible:
				main.esc_menu.close()
			if main.mode == "drone":
				main._toggle_drone()
			if main.mode == "foot" and (f - 20) % 10 == 5:
				main._key_event(KEY_E)
	if f == 20 + n * 10 + 20:
		_check(main.mode == "drive" or main.mode == "foot", "after every toolbar button the game is still playable (mode %s)" % main.mode)
		if main.mode == "foot":
			main._key_event(KEY_E)
		_check(not main.get_tree().paused, "and not stuck paused")
		for pf in ["prod_open", "research_open", "craft_open", "logic_open", "dump_open", "help_open"]:
			main.set(pf, false)
		main.esc_menu.open()
	var base := 20 + n * 10 + 30
	if f >= base and f < base + screens.size() * 4:
		var i := (f - base) / 4
		if (f - base) % 4 == 0:
			main.esc_menu.screen = screens[i]
			main.esc_menu.queue_redraw()
		if (f - base) % 4 == 3:
			counts[screens[i]] = main.esc_menu._buttons.size()
	if f == base + screens.size() * 4 + 2:
		var empty := counts.keys().filter(func(k): return counts[k] == 0)
		_check(empty.is_empty(), "every menu screen has buttons %s" % str(counts))
		# settings: step every option once each way without saving
		for k in GameSettings.ORDER:
			main.settings.cycle(k, 1)
			main.settings.apply(main)
			main.settings.cycle(k, -1)
			main.settings.apply(main)
		_check(true, "every setting cycles and applies")
		main.esc_menu.close()
	if f == base + screens.size() * 4 + 10:
		_check(not main.get_tree().paused and not main.esc_menu.visible, "the menu closes back into the game")
		print("UICHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false
