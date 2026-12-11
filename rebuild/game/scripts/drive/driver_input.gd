class_name DriverInput
extends Node
## The driver's hands and feet: reads keys and pads and works the rig's controls.
## Forward and back pedals swap meaning when the rig is backing up, the way driving games do it:
## hold "back" at a standstill and the gearbox goes into reverse.

signal notice(text: String)
signal reset_requested

const STANDSTILL := 0.4        # m/s
const REVERSE_DELAY := 0.25    # s at a standstill before the box changes direction
const HOLD_BRAKE := 0.4       # share of full braking used to hold the rig when stopped
const RANGE_SHIFT_SPEED := 1.5 # m/s: the transfer case only changes range when nearly stopped

const KEYS := {
	"go": [KEY_D, KEY_RIGHT],
	"back": [KEY_A, KEY_LEFT],
	"handbrake": [KEY_SPACE],
	"hold_first": [KEY_1],
	"hold_second": [KEY_2],
	"drive": [KEY_3],
	"range": [KEY_L],
	"four_wheel": [KEY_F],
	"lights": [KEY_K],
	"reset": [KEY_BACKSPACE],
}
const PAD_BUTTONS := {
	"handbrake": JOY_BUTTON_A,
	"range": JOY_BUTTON_X,
	"four_wheel": JOY_BUTTON_Y,
	"lights": JOY_BUTTON_DPAD_RIGHT,
	"reset": JOY_BUTTON_BACK,
	"hold_first": JOY_BUTTON_DPAD_DOWN,
	"hold_second": JOY_BUTTON_DPAD_LEFT,
	"drive": JOY_BUTTON_DPAD_UP,
}
const TOUCHED: Array[String] = ["hold_first", "hold_second", "drive", "range", "four_wheel", "lights", "reset"]   # a press of any of these, too, takes the controls back from a helper program
const PAD_AXES := { "go": JOY_AXIS_TRIGGER_RIGHT, "back": JOY_AXIS_TRIGGER_LEFT }

var throttle := 0.0
var brake := 0.0
var handbrake := false
var forward_selector := RigSim.SELECT_DRIVE
var reversing := false
var low_range := false
var crawl_range := false       # the deepest range, in a transfer case that has one
var four_wheel_drive := true
var has_transfer_case := true  # false: one shaft straight from the gearbox, so no low range and no second axle to engage
var has_crawl_range := false   # true: the transfer case has a third range under low
var driven := PackedInt32Array([2, 1])  # how many axles are turned: with the front drive in, and with it out
var tracked := false  # the rig runs on a crawler track: its sprocket is what is driven
var lamps_on := false          # the light switch. It stays as it was left when the driver gets out
var has_lamps := false         # false: no lamp is bolted to the rig, so the switch does nothing
var winching_in := false       # the winch is winding in: set by whoever works it
var _still_for := 0.0


func _ready() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue  # set up by an earlier drive
		InputMap.add_action(action, 0.2)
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
			axis.axis = PAD_AXES[action]
			axis.axis_value = 1.0
			InputMap.action_add_event(action, axis)


func selector() -> int:
	return RigSim.SELECT_REVERSE if reversing else forward_selector


## Call once per physics tick with the rig's forward speed (m/s). With `remote`, a helper program may have
## the pedals (RemoteDrive): its feet are read for the player's, until the player touches a control.
func drive(sim: RigSim, speed: float, delta: float, remote: RemoteDrive = null) -> void:
	var go := Input.get_action_strength("go")
	var back := Input.get_action_strength("back")
	handbrake = Input.is_action_pressed("handbrake")
	var foot := 0.0   # the helper's foot on the brake
	if remote != null and remote.live:
		if go > 0.1 or back > 0.1 or handbrake or TOUCHED.any(func(action: String) -> bool: return Input.is_action_just_pressed(action)):
			remote.release()
			notice.emit("You have the controls")
		else:
			go = remote.go
			back = remote.back
			handbrake = remote.handbrake
			foot = remote.brake
			_as_asked(remote, speed)
			if remote.wants.get("reverse") == true:   # asked for reverse: its throttle drives backward, its back pedal goes forward
				var forward := go
				go = back
				back = forward

	# change direction: only from a standstill, with the other pedal held
	var wants_other_way := (back > 0.1 and go < 0.1) if not reversing else (go > 0.1 and back < 0.1)
	_still_for = _still_for + delta if absf(speed) < STANDSTILL and wants_other_way else 0.0
	if _still_for > REVERSE_DELAY:
		reversing = not reversing
		_still_for = 0.0
	throttle = back if reversing else go
	brake = go if reversing else back
	# An automatic creeps in gear. Stopped with both feet off, the driver rests a foot on the brake.
	if go < 0.05 and back < 0.05 and absf(speed) < STANDSTILL and not winching_in:   # and lifts it to let the winch pull
		brake = HOLD_BRAKE
	brake = maxf(brake, foot)

	if Input.is_action_just_pressed("hold_first"):
		_select(RigSim.SELECT_FIRST, "Holding 1st")
	if Input.is_action_just_pressed("hold_second"):
		_select(RigSim.SELECT_SECOND, "Holding 2nd")
	if Input.is_action_just_pressed("drive"):
		_select(RigSim.SELECT_DRIVE, "Drive")
	if Input.is_action_just_pressed("range"):
		change_range(speed)
	if Input.is_action_just_pressed("four_wheel"):
		if not has_transfer_case:
			notice.emit("Only one axle has a shaft to it")
		else:
			four_wheel_drive = not four_wheel_drive
			notice.emit(drive_words())
	if Input.is_action_just_pressed("lights"):
		if not has_lamps:
			notice.emit("No lamps on this rig: bolt some on in the garage")
		else:
			lamps_on = not lamps_on
			notice.emit("Lamps on" if lamps_on else "Lamps off")
	if Input.is_action_just_pressed("reset"):
		reset_requested.emit()

	sim.set_drive(throttle, brake, handbrake)
	sim.set_selector(selector())
	sim.set_low_range(low_range)
	sim.set_crawl_range(crawl_range)
	sim.set_four_wheel_drive(four_wheel_drive)


# Set the switches as the helper at the wheel asks for them.
func _as_asked(remote: RemoteDrive, speed: float) -> void:
	var asked := remote.wants
	if asked.has("lights") and has_lamps and lamps_on != asked["lights"]:
		lamps_on = asked["lights"]
		notice.emit("Lamps on" if lamps_on else "Lamps off")
	if asked.has("four_wheel") and has_transfer_case and four_wheel_drive != asked["four_wheel"]:
		four_wheel_drive = asked["four_wheel"]
		notice.emit(drive_words())
	if asked.has("reverse") and reversing != asked["reverse"] and absf(speed) < STANDSTILL:
		reversing = asked["reverse"]
		_still_for = 0.0
	if asked.has("selector") and forward_selector != RemoteDrive.SELECTORS[asked["selector"]]:
		forward_selector = RemoteDrive.SELECTORS[asked["selector"]]
	if asked.has("range") and has_transfer_case and absf(speed) <= RANGE_SHIFT_SPEED:
		var low: bool = asked["range"] != "high"
		var crawl: bool = asked["range"] == "crawl" and has_crawl_range
		if low != low_range or crawl != crawl_range:
			low_range = low
			crawl_range = crawl
			notice.emit("Crawl range" if crawl else "Low range" if low else "High range")
	if remote.reset_asked:
		remote.reset_asked = false
		reset_requested.emit()


## Nobody is in the seat: feet off, the gearbox in park and the handbrake on.
func park(sim: RigSim) -> void:
	throttle = 0.0
	brake = 1.0
	handbrake = true
	reversing = false
	_still_for = 0.0
	sim.set_drive(0.0, 1.0, true)
	sim.set_selector(RigSim.SELECT_NEUTRAL)


## Move the range lever one step: high, low, then crawl where the transfer case has it, and back to high.
func change_range(speed: float) -> void:
	if not has_transfer_case:
		notice.emit("No transfer case: no low range")
	elif absf(speed) > RANGE_SHIFT_SPEED:
		notice.emit("Stop to change range")
	elif low_range and has_crawl_range and not crawl_range:
		crawl_range = true
		notice.emit("Crawl range")
	else:
		low_range = not low_range
		crawl_range = false
		notice.emit("Low range" if low_range else "High range")


## How many wheels are driven as the levers stand: "6WD".
func drive_chip() -> String:
	if tracked:
		return "TRACKS"
	return "%dWD" % (2 * driven[0 if four_wheel_drive else 1])


## The same in words, for the driver: "Four wheel drive", "Front drive out: rear wheel drive".
func drive_words() -> String:
	const COUNTS := ["No", "Two", "Four", "Six", "Eight", "Ten", "Twelve"]
	if tracked:
		return "Track drive"
	var axles := driven[0 if four_wheel_drive else 1]
	var words := "%s wheel drive" % (COUNTS[axles] if axles < COUNTS.size() else str(2 * axles))
	if four_wheel_drive:
		return words
	return "Rear wheel drive" if axles == 1 else "Front drive out: %s" % words.to_lower()


func _select(choice: int, text: String) -> void:
	forward_selector = choice
	reversing = false
	notice.emit(text)
