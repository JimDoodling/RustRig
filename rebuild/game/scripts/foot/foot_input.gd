class_name FootInput
extends RefCounted
## The player's keys and pad when it is the person they are moving, not the rig.

const KEYS := {
	"foot_right": [KEY_D, KEY_RIGHT],
	"foot_left": [KEY_A, KEY_LEFT],
	"foot_jog": [KEY_SHIFT],
	"foot_jump": [KEY_W, KEY_UP, KEY_SPACE],
	"door": [KEY_E],
}
const PAD_BUTTONS := { "foot_jog": JOY_BUTTON_RIGHT_SHOULDER, "foot_jump": JOY_BUTTON_A, "door": JOY_BUTTON_B }
const PAD_AXES := { "foot_right": 1.0, "foot_left": -1.0 }  # the left stick, pushed this way


static func set_up() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue  # set up by an earlier drive
		InputMap.add_action(action, 0.25)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if PAD_BUTTONS.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD_BUTTONS[action]
			InputMap.action_add_event(action, button)
		if PAD_AXES.has(action):
			var axis := InputEventJoypadMotion.new()
			axis.axis = JOY_AXIS_LEFT_X
			axis.axis_value = PAD_AXES[action]
			InputMap.action_add_event(action, axis)


## The way the player wants to walk: -1 to 1.
static func wish() -> float:
	return Input.get_axis("foot_left", "foot_right")


static func jog() -> bool:
	return Input.is_action_pressed("foot_jog")


static func jump() -> bool:
	return Input.is_action_just_pressed("foot_jump")


## The key for getting out of the rig and back in.
static func door() -> bool:
	return Input.is_action_just_pressed("door")
