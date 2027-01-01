extends SceneTree
## Writes the default controls (GDD section 4) into project.godot.
## Usage: godot --headless --path . -s res://tools/setup_input.gd

const DEADZONE: float = 0.2


func _init() -> void:
	_add(&"move_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add(&"move_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add(&"move_forward", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add(&"move_back", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add(&"walk", [_key(KEY_SHIFT)])
	_add(&"stance", [_key(KEY_X), _pad(JOY_BUTTON_LEFT_STICK)])
	_add(&"look_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_add(&"look_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_add(&"look_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_add(&"look_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_add(&"attack", [_mouse(MOUSE_BUTTON_LEFT), _pad(JOY_BUTTON_RIGHT_SHOULDER), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_add(&"spin", [_mouse(MOUSE_BUTTON_RIGHT), _key(KEY_Q)])
	_add(&"skill_2", [_key(KEY_E)])
	_add(&"skill_3", [_key(KEY_F)])
	_add(&"skill_4", [_key(KEY_R)])
	# On the controller each ability is a button of the front with the left trigger held. The keyboard has a key for each one.
	_add(&"use_skill", [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_add(&"pad_skill_1", [_pad(JOY_BUTTON_X)])
	_add(&"pad_skill_2", [_pad(JOY_BUTTON_Y)])
	_add(&"pad_skill_3", [_pad(JOY_BUTTON_B)])
	_add(&"pad_skill_4", [_pad(JOY_BUTTON_A)])
	_add(&"next_weapon", [_key(KEY_RIGHT), _pad(JOY_BUTTON_DPAD_RIGHT)])
	_add(&"next_amulet", [_key(KEY_LEFT), _pad(JOY_BUTTON_DPAD_LEFT)])
	_add(&"next_flask", [_key(KEY_DOWN), _pad(JOY_BUTTON_DPAD_DOWN)])
	# Held, the arrows to the sides are the zoom and the arrow down is the map.
	_add(&"pad_shift", [_pad(JOY_BUTTON_LEFT_SHOULDER)])
	_add(&"dodge", [_key(KEY_SPACE), _pad(JOY_BUTTON_B)])
	_add(&"potion", [_key(KEY_1), _pad(JOY_BUTTON_X)])
	_add(&"interact", [_key(KEY_G), _pad(JOY_BUTTON_Y)])
	_add(&"equip", [_key(KEY_V), _pad(JOY_BUTTON_A)])
	_add(&"choose_upgrade", [_key(KEY_T), _pad(JOY_BUTTON_DPAD_DOWN)])
	_add(&"map", [_key(KEY_M), _pad(JOY_BUTTON_DPAD_DOWN)])
	_add(&"inventory", [_key(KEY_TAB), _pad(JOY_BUTTON_BACK)])
	# the camera of the merchant
	_add(&"photo", [_key(KEY_P), _pad(JOY_BUTTON_DPAD_UP)])
	_add(&"pause", [_key(KEY_ESCAPE), _pad(JOY_BUTTON_START)])
	_add(&"lock", [_key(KEY_C), _mouse(MOUSE_BUTTON_MIDDLE), _pad(JOY_BUTTON_RIGHT_STICK)])
	_add(&"lock_left", [_mouse(MOUSE_BUTTON_WHEEL_UP)])
	_add(&"lock_right", [_mouse(MOUSE_BUTTON_WHEEL_DOWN)])
	_add(&"zoom_in", [_mouse(MOUSE_BUTTON_WHEEL_UP)])
	_add(&"zoom_out", [_mouse(MOUSE_BUTTON_WHEEL_DOWN)])
	_add(&"ui_accept", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _pad(JOY_BUTTON_A)])
	_add(&"ui_cancel", [_key(KEY_ESCAPE), _pad(JOY_BUTTON_B)])
	quit(ProjectSettings.save())


func _add(action: StringName, events: Array[InputEvent]) -> void:
	for event: InputEvent in events:
		event.device = -1
	ProjectSettings.set_setting("input/%s" % action, {"deadzone": DEADZONE, "events": events})


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	return event


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	return event


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	return event


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event
