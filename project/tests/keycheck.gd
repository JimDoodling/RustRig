extends SceneTree
## key rebinding and gamepad mapping (pure logic: nothing is saved to the player's settings file)
## Run: godot --headless --path project --script res://tests/keycheck.gd
const Keys = preload("res://scripts/keys.gd")
var fails := []

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _ev(k: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	return e

func _init():
	var k = Keys.new()
	_check(k.translate(_ev(KEY_D)).keycode == KEY_D, "unbound keys pass through")
	k.rebind(KEY_D, KEY_P)
	_check(k.translate(_ev(KEY_P)).keycode == KEY_D, "a rebound key arrives as its action's default (P -> drive right)")
	_check(k.translate(_ev(KEY_D)) == null, "the old key no longer drives")
	_check(k.key_name(KEY_D) == "P", "the bindings screen shows the new key")
	k.rebind(KEY_D, KEY_K)
	_check(k.translate(_ev(KEY_K)).keycode == KEY_D and k.key_for(KEY_K) == KEY_P, "taking another action's key swaps it onto the old one")
	k.reset()
	_check(k.translate(_ev(KEY_K)).keycode == KEY_K and k.bound.is_empty(), "reset restores the defaults")
	var pb := InputEventJoypadButton.new()
	pb.button_index = JOY_BUTTON_A
	pb.pressed = true
	_check(k.pad_event(pb).keycode == KEY_SPACE, "gamepad A brakes (Space)")
	pb.button_index = JOY_BUTTON_START
	_check(k.pad_event(pb).keycode == KEY_ESCAPE, "gamepad Start opens the menu")
	var ids := {}
	var dkeys := {}
	for a in k.ACTIONS:
		ids[a[0]] = true
		dkeys[a[2]] = true
	_check(ids.size() == k.ACTIONS.size() and dkeys.size() == k.ACTIONS.size(), "every action has its own id and default key")
	print("KEYCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	quit(1 if fails.size() > 0 else 0)
