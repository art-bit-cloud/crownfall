extends Node
## Autoload. Knows the last device used, for prompts and aiming. Options arrive in M9.

signal device_changed

var using_controller: bool = false
## Menus change at once, without fades.
var reduced_motion: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	var controller: bool = using_controller
	if event is InputEventJoypadButton:
		controller = true
	elif event is InputEventJoypadMotion:
		controller = controller or absf((event as InputEventJoypadMotion).axis_value) > 0.5
	elif event is InputEventKey or event is InputEventMouse:
		controller = false
	if controller != using_controller:
		using_controller = controller
		device_changed.emit()


## Short label of the button for an action on the device in use.
func prompt(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if using_controller and event is InputEventJoypadButton:
			return PAD_NAMES.get((event as InputEventJoypadButton).button_index, "?")
		if using_controller and event is InputEventJoypadMotion:
			return "RT"
		if not using_controller and event is InputEventKey:
			var code: Key = (event as InputEventKey).physical_keycode
			return tr(&"KEY_SPACE") if code == KEY_SPACE else ("Esc" if code == KEY_ESCAPE else OS.get_keycode_string(code))
		if not using_controller and event is InputEventMouseButton:
			return tr(&"MOUSE_LEFT" if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT else &"MOUSE_RIGHT")
	return "?"


const PAD_NAMES: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_BACK: "View",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_DPAD_UP: "▲", JOY_BUTTON_DPAD_DOWN: "▼",
}
