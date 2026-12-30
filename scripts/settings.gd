extends Node
## Autoload. Knows the last device used, for prompts and aiming, and the options of this computer.

signal device_changed
signal graphics_changed
signal volume_changed

## Decibels to sound twice as loud. With it, 50 sounds like half of 100.
const TWICE_DB: float = 10.0
const ZOOM_NEAR: float = -2.5
const ZOOM_FAR: float = 2.0

var using_controller: bool = false
## Menus change at once, without fades.
var reduced_motion: bool = false
## 0 low, 1 medium, 2 high, 3 ultra: how many pictures, sparks and lights at once.
var effects_quality: int = 2
## 0 low, 1 medium, 2 high, 3 ultra: mist, shadows of the fires and indirect light (Atmosphere).
var graphics_quality: int = 2
var effects_power: float = 1.0
## The test hall turns them off to show only the movement.
var shows_effects: bool = true
## Share of the shake of the camera. Zero stands still.
var shake: float = 1.0
## Metres that the player adds to the distance of the camera.
var zoom: float = -0.5
## Of the whole game, from 0 to 100. Music, blows and ambience keep their places in the mix.
var volume: int = 40:
	set(value):
		volume = clampi(value, 0, 100)
		_apply_volume()
		volume_changed.emit()
var file: String = "user://options.cfg"

var _zoom_rest: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var saved: ConfigFile = ConfigFile.new()
	if saved.load(file) == OK:
		effects_quality = clampi(int(saved.get_value("video", "effects", effects_quality)), 0, 3)
		graphics_quality = clampi(int(saved.get_value("video", "graphics", graphics_quality)), 0, 3)
		shake = clampf(float(saved.get_value("video", "shake", shake)), 0.0, 1.0)
		zoom = clampf(float(saved.get_value("video", "zoom", zoom)), ZOOM_NEAR, ZOOM_FAR)
		volume = int(saved.get_value("audio", "volume", volume))
	_apply_volume()


func save() -> void:
	var saved: ConfigFile = ConfigFile.new()
	saved.set_value("video", "effects", effects_quality)
	saved.set_value("video", "graphics", graphics_quality)
	saved.set_value("video", "shake", shake)
	saved.set_value("video", "zoom", zoom)
	saved.set_value("audio", "volume", volume)
	saved.save(file)


## Goes to the disk only when the wheel rests, not at each notch.
func change_zoom(amount: float) -> void:
	zoom = clampf(zoom + amount, ZOOM_NEAR, ZOOM_FAR)
	if _zoom_rest == null:
		_zoom_rest = Timer.new()
		_zoom_rest.one_shot = true
		_zoom_rest.timeout.connect(save)
		add_child(_zoom_rest)
	_zoom_rest.start(1.0)


func _apply_volume() -> void:
	AudioServer.set_bus_mute(0, volume == 0)
	if volume > 0:
		AudioServer.set_bus_volume_db(0, TWICE_DB * log(volume / 100.0) / log(2.0))


## Share of the sparks and of the dust.
func amount(full: int) -> int:
	return maxi(roundi(full * ([0.4, 0.7, 1.0, 1.3] as Array[float])[effects_quality]), 1)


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
			return "LT" if (event as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_LEFT else "RT"
		if not using_controller and event is InputEventKey:
			var code: Key = (event as InputEventKey).physical_keycode
			return tr(&"KEY_SPACE") if code == KEY_SPACE else ("Esc" if code == KEY_ESCAPE else OS.get_keycode_string(code))
		if not using_controller and event is InputEventMouseButton:
			return tr(&"MOUSE_LEFT" if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT else &"MOUSE_RIGHT")
	return "?"


## Like prompt, without the mouse: the skill slot draws the mouse itself.
func key_or_button(action: StringName) -> String:
	if not using_controller:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				return OS.get_keycode_string((event as InputEventKey).physical_keycode)
	return prompt(action)


## Text with the actions between braces, such as {potion}, showing the button of each one.
func with_prompts(text: String) -> String:
	var names: Dictionary[String, String] = {}
	for action: StringName in InputMap.get_actions():
		if text.contains("{%s}" % action):
			names[String(action)] = key_or_button(action)
	return text.format(names)


const PAD_NAMES: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_BACK: "View",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_DPAD_UP: "▲", JOY_BUTTON_DPAD_DOWN: "▼",
	JOY_BUTTON_DPAD_LEFT: "◀", JOY_BUTTON_DPAD_RIGHT: "▶",
}
