extends TestCase

const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_forward", &"move_back",
	&"attack", &"spin", &"dash", &"dodge", &"potion", &"interact", &"equip",
	&"choose_upgrade", &"inventory", &"pause", &"camera_toggle",
]


func _open_main() -> Main:
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(main.get_node("CameraRig") as CameraRig).mode = CameraRig.Mode.THIRD_PERSON
	(main.get_node("World/Arena") as Arena).spawns_waves = false
	tree.root.add_child(main)
	await wait_ticks(20)
	return main


func _close(main: Main) -> void:
	tree.paused = false
	main.queue_free()
	await tree.process_frame


## Sends a real key, so the input map is tested too.
func _key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stick(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_every_action_has_keyboard_or_mouse_and_controller() -> void:
	for action: StringName in ACTIONS:
		var on_desk: bool = false
		var on_pad: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			on_desk = on_desk or event is InputEventKey or event is InputEventMouseButton
			on_pad = on_pad or event is InputEventJoypadButton or event is InputEventJoypadMotion
		check(on_desk and on_pad, "%s needs both devices" % action)


func test_keyboard_moves_at_six_meters_per_second() -> void:
	var main: Main = await _open_main()
	check(main.player.is_on_floor(), "player stands on the floor")
	_key(KEY_W, true)
	await wait_ticks(15)
	var start: Vector3 = main.player.global_position
	await wait_ticks(60)
	_key(KEY_W, false)
	var moved: Vector3 = main.player.global_position - start
	check_near(-moved.z, 6.0, 0.15, "meters in one second")
	check_near(moved.x, 0.0, 0.05, "no sideways drift")
	await wait_ticks(15)
	check_near(main.player.velocity.length(), 0.0, 0.01, "stops after release")
	await _close(main)


func test_controller_moves_and_faces_direction() -> void:
	var main: Main = await _open_main()
	_stick(JOY_AXIS_LEFT_X, 1.0)
	await wait_ticks(30)
	_stick(JOY_AXIS_LEFT_X, 0.0)
	check(main.player.global_position.x > 2.0, "left stick moves right")
	check(main.player.get_facing().dot(Vector3.RIGHT) > 0.99, "faces the movement")
	await _close(main)


func test_right_stick_turns_only_the_free_camera() -> void:
	var main: Main = await _open_main()
	_stick(JOY_AXIS_RIGHT_X, 1.0)
	await wait_ticks(20)
	var free_yaw: float = main.camera_rig.get_view_yaw()
	check(free_yaw < -0.1, "third person turns")
	main.camera_rig.set_mode(CameraRig.Mode.TOP_DOWN)
	await wait_ticks(20)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	check_near(main.camera_rig.get_view_yaw(), 0.0, 0.0001, "top view stays fixed")
	main.camera_rig.set_mode(CameraRig.Mode.THIRD_PERSON)
	check_near(main.camera_rig.get_view_yaw(), free_yaw, 0.0001, "free angle is kept")
	await _close(main)


func test_camera_toggle_by_key_and_controller() -> void:
	var main: Main = await _open_main()
	var camera: Camera3D = main.camera_rig.get_node("Camera3D")
	var low: float = camera.global_position.y
	_key(KEY_C, true)
	_key(KEY_C, false)
	await wait_ticks(5)
	check(main.camera_rig.mode == CameraRig.Mode.TOP_DOWN, "C switches to the top view")
	check(camera.global_position.y > low + 3.0, "top view is higher")
	_button(JOY_BUTTON_RIGHT_STICK, true)
	_button(JOY_BUTTON_RIGHT_STICK, false)
	await wait_ticks(5)
	check(main.camera_rig.mode == CameraRig.Mode.THIRD_PERSON, "R3 switches back")
	await _close(main)


func test_walls_and_enemies_block() -> void:
	var main: Main = await _open_main()
	main.player.global_position = Vector3(0.0, 0.05, 14.5)
	_key(KEY_S, true)
	await wait_ticks(60)
	_key(KEY_S, false)
	check(main.player.global_position.z < 16.2, "wall stops the player")
	main.player.global_position = Vector3(0.0, 0.05, 0.0)
	var enemy: Enemy = main.arena.spawn_enemy(Vector3(0.0, 0.05, -2.0))
	enemy.set_physics_process(false)
	_key(KEY_W, true)
	await wait_ticks(20)
	_key(KEY_W, false)
	check(main.player.global_position.z > -1.3, "enemy stops the player")
	await _close(main)


func test_camera_does_not_cross_walls() -> void:
	var main: Main = await _open_main()
	main.player.global_position = Vector3(0.0, 0.05, -15.5)
	main.player.reset_physics_interpolation()
	main.camera_rig._free_yaw = PI
	await wait_ticks(10)
	var camera: Camera3D = main.camera_rig.get_node("Camera3D")
	check(camera.global_position.z > -16.5, "camera stays inside the wall")
	await _close(main)


func test_pause_stops_and_resumes() -> void:
	var main: Main = await _open_main()
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await tree.process_frame
	check(tree.paused and main.pause_menu.visible, "Esc pauses")
	var start: Vector3 = main.player.global_position
	_key(KEY_W, true)
	await wait_ticks(20)
	_key(KEY_W, false)
	check(main.player.global_position.is_equal_approx(start), "player stands still while paused")
	_button(JOY_BUTTON_START, true)
	_button(JOY_BUTTON_START, false)
	await tree.process_frame
	check(not tree.paused and not main.pause_menu.visible, "Menu resumes")
	await _close(main)


func test_controller_uses_the_pause_menu() -> void:
	var main: Main = await _open_main()
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B]:
		main.pause_menu.set_paused(true)
		await tree.process_frame
		_button(button, true)
		await tree.process_frame
		_button(button, false)
		await tree.process_frame
		check(not tree.paused, "button %d resumes" % button)
	await _close(main)


func test_losing_focus_pauses() -> void:
	var main: Main = await _open_main()
	main.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(tree.paused and main.pause_menu.visible, "focus out pauses")
	main.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(tree.paused, "a second focus out does not resume")
	await _close(main)


func test_mouse_turns_the_free_camera() -> void:
	var main: Main = await _open_main()
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.screen_relative = Vector2(100.0, 50.0)
	event.relative = event.screen_relative
	var pitch: float = main.camera_rig.rotation.x
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame
	await tree.process_frame
	check_near(main.camera_rig.get_view_yaw(), -0.3, 0.01, "yaw follows the mouse")
	check_near(main.camera_rig.rotation.x - pitch, -0.15, 0.01, "pitch follows the mouse")
	await _close(main)


func test_camera_switch_is_immediate() -> void:
	var main: Main = await _open_main()
	var camera: Camera3D = main.camera_rig.get_node("Camera3D")
	main.camera_rig.set_mode(CameraRig.Mode.TOP_DOWN)
	check_near(camera.position.z, main.camera_rig.top_distance, 0.001, "top distance in the same frame")
	main.camera_rig.set_mode(CameraRig.Mode.THIRD_PERSON)
	check_near(camera.position.z, 7.0, 0.01, "free distance in the same frame")
	await _close(main)


func test_text_is_portuguese() -> void:
	check(TranslationServer.translate(&"CONTINUE") == &"Continuar", "pt_BR text is loaded")


func test_mouse_aims_from_above() -> void:
	var main: Main = await _open_main()
	main.camera_rig.set_mode(CameraRig.Mode.TOP_DOWN)
	await wait_ticks(5)
	for wanted: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var event: InputEventMouseMotion = InputEventMouseMotion.new()
		event.position = main.get_viewport().get_final_transform() * main.camera.unproject_position(main.player.global_position + wanted * 3.0)
		event.global_position = event.position
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_ticks(3)
		check(main.player.aim_direction.dot(wanted) > 0.99, "mouse toward %s, aimed %s" % [wanted, main.player.aim_direction])
	await _close(main)
