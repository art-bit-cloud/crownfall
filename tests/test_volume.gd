extends TestCase
## The control of the sound in the menu of the pause; the one of the title is in test_title. It writes to a file of its own, never to the options of the player.

const FILE: String = "user://test_options.cfg"

var _file: String
var _volume: int


func _begin() -> void:
	_file = Settings.file
	_volume = Settings.volume
	Settings.file = FILE
	Settings.volume = 40


func _end() -> void:
	Settings.volume = _volume
	Settings.file = _file
	DirAccess.remove_absolute(FILE)


func _saved() -> int:
	var saved: ConfigFile = ConfigFile.new()
	saved.load(FILE)
	return int(saved.get_value("audio", "volume", -1))


func _tap(event: InputEvent, release: InputEvent) -> void:
	for one: InputEvent in [event, release]:
		Input.parse_input_event(one)
		Input.flush_buffered_events()
		await tree.process_frame
		await tree.process_frame


func _tap_key(code: Key) -> void:
	var events: Array[InputEventKey] = [InputEventKey.new(), InputEventKey.new()]
	for i: int in 2:
		events[i].keycode = code
		events[i].physical_keycode = code
		events[i].pressed = i == 0
	await _tap(events[0], events[1])


func _tap_pad(button: JoyButton) -> void:
	var events: Array[InputEventJoypadButton] = [InputEventJoypadButton.new(), InputEventJoypadButton.new()]
	for i: int in 2:
		events[i].button_index = button
		events[i].pressed = i == 0
	await _tap(events[0], events[1])


func _tilt(value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame
	await tree.process_frame


func _mouse(option: VolumeOption, x: float, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = Vector2(x, option.size.y * 0.5)
	option._gui_input(event)


func test_who_never_chose_starts_at_forty() -> void:
	_begin()
	# The options of who already played, from before the control.
	var old: ConfigFile = ConfigFile.new()
	old.set_value("video", "effects", 3)
	old.save(FILE)
	var fresh: Node = (load("res://scripts/settings.gd") as GDScript).new()
	fresh.file = FILE
	tree.root.add_child(fresh)
	check(fresh.volume == 40, "starts at %d" % fresh.volume)
	check(fresh.effects_quality == 3, "the other options stay")
	fresh.volume = 75
	fresh.save()
	fresh.free()
	var again: Node = (load("res://scripts/settings.gd") as GDScript).new()
	again.file = FILE
	tree.root.add_child(again)
	check(again.volume == 75, "the choice is kept for the next time")
	again.free()
	_end()


func test_zero_is_silence_and_a_hundred_is_the_mix_as_it_is() -> void:
	_begin()
	Settings.volume = 0
	check(AudioServer.is_bus_mute(0), "zero is silent")
	var last: float = -1000.0
	for volume: int in [1, 10, 20, 40, 60, 80, 100]:
		Settings.volume = volume
		check(not AudioServer.is_bus_mute(0) and AudioServer.get_bus_volume_db(0) > last, "%d is louder than the one before" % volume)
		last = AudioServer.get_bus_volume_db(0)
	check_near(last, 0.0, 0.001, "a hundred changes nothing")
	Settings.volume = 50
	check_near(AudioServer.get_bus_volume_db(0), -10.0, 0.1, "half sounds like half")
	for bus: StringName in [&"Music", &"SFX", &"UI", &"Ambience"]:
		check_near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus)), 0.0, 0.001, "%s keeps its place in the mix" % bus)
	_end()


func test_keys_controller_and_mouse_change_it_in_the_pause() -> void:
	_begin()
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(5)
	for screen: GameScreen in [main.pause_menu] as Array[GameScreen]:
		main.screens.open(screen)
		await tree.process_frame
		var option: VolumeOption = screen.find_children("*", "VolumeOption", true, false)[0]
		Settings.volume = 40
		option.grab_focus()
		await _tap_key(KEY_RIGHT)
		check(Settings.volume == 45, "%s: right key gives %d" % [screen.name, Settings.volume])
		await _tap_key(KEY_LEFT)
		await _tap_key(KEY_LEFT)
		check(Settings.volume == 35, "%s: left key gives %d" % [screen.name, Settings.volume])
		await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
		check(Settings.volume == 40, "%s: the pad gives %d" % [screen.name, Settings.volume])
		await _tilt(1.0)
		await _tilt(0.0)
		check(Settings.volume == 45, "%s: the stick gives %d" % [screen.name, Settings.volume])
		check(option.has_focus() and _saved() == 45, "%s: the focus stays and it is saved" % screen.name)
		var width: float = option.size.x - VolumeOption.TRACK_LEFT - VolumeOption.TRACK_RIGHT
		_mouse(option, VolumeOption.TRACK_LEFT + width * 0.7, true)
		check(Settings.volume == 70, "%s: a click gives %d" % [screen.name, Settings.volume])
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = Vector2(-50.0, 10.0)
		option._gui_input(motion)
		check(Settings.volume == 0, "%s: dragged to the end gives %d" % [screen.name, Settings.volume])
		_mouse(option, 0.0, false)
		await tree.process_frame
		await tree.process_frame
		check(_saved() == 0, "%s: saved when the mouse lets go" % screen.name)
		_mouse(option, 40.0, true)
		_mouse(option, 40.0, false)
		check(Settings.volume == 0, "%s: a click on the name changes nothing" % screen.name)
		main.screens.close_all()
	tree.paused = false
	main.queue_free()
	await tree.process_frame
	_end()
