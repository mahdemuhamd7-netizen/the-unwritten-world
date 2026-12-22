extends Node
## One input vocabulary for touch, keyboard and gamepads. Touch controls press these same actions,
## so gameplay code only ever reads Input actions.

const DEADZONE := 0.3


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_add("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_add("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add("jump", [KEY_SPACE, KEY_Z], [JOY_BUTTON_A], [])
	_add("attack", [KEY_J, KEY_X], [JOY_BUTTON_X], [])
	_add("read", [KEY_K, KEY_SHIFT], [JOY_BUTTON_RIGHT_SHOULDER], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_add("cycle_type", [KEY_L, KEY_TAB], [JOY_BUTTON_Y], [])
	_add("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], [])
	_add("map", [KEY_M], [JOY_BUTTON_BACK], [])
	_add("inventory", [KEY_I], [JOY_BUTTON_LEFT_STICK], [])
	_add("tool", [KEY_Q, KEY_C], [JOY_BUTTON_LEFT_SHOULDER], [])
	_add("tool_next", [KEY_E, KEY_V], [JOY_BUTTON_RIGHT_STICK], [])
	_add("aim_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_add("aim_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_add("aim_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_add("aim_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])


func _add(action: String, keys: Array, buttons: Array, axes: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = a[0]
		jm.axis_value = a[1]
		InputMap.action_add_event(action, jm)


## Touch: the eye button toggles reading (tap once to read, drag seam to seam with one finger,
## tap again to stop). Holding two fingers at once was too hard to discover on a phone.
var read_latched := false
var guide_read := false   ## LinkGuide asks the eye button to pulse


func has_gamepad() -> bool:
	return not Input.get_connected_joypads().is_empty()


func aim_vector() -> Vector2:
	return Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")


## Short phone vibration for hits, hard landings and pickups. Respects the "vibration" setting.
func buzz(ms: int) -> void:
	if OS.has_feature("mobile") and bool(SettingsManager.get_value("vibration", true)):
		Input.vibrate_handheld(ms)
