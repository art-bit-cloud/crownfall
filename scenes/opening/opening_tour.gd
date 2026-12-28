class_name OpeningTour
extends Node
## Plays the opening by itself, with real keys, to film it and to check it in the exported game too. It keeps its own saves and closes the
## game at the end. The state that the player gets is printed, so that two ways of coming there can be compared.
## Usage: Crownfall.exe -- --tour=film | skip:<second> | again | bench   [--pad]

const FOLDER: String = "user://tour_saves"

var _main: Main
var _times: PackedFloat32Array = []
var _is_timing: bool = false
var _pad: bool = false


static func _asked() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tour="):
			return arg.trim_prefix("--tour=")
	return ""


static func is_wanted() -> bool:
	return _asked() != ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main = get_parent() as Main
	_pad = OS.get_cmdline_user_args().has("--pad")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if _asked() != "again":
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	# Whoever is using the computer keeps the mouse and the keyboard, and does not move this hero.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_run.call_deferred()


func _process(delta: float) -> void:
	if _is_timing:
		_times.append(delta * 1000.0)


func _run() -> void:
	var asked: String = _asked()
	await _wait(1.6)
	if asked == "again":
		await _press(KEY_ENTER, JOY_BUTTON_A)
		await _until(func() -> bool: return _main.is_playing and not _main._curtain.visible)
		await _wait(1.0)
		_tell("again")
		get_tree().quit()
		return
	await _press(KEY_ENTER, JOY_BUTTON_A)
	await _wait(1.4)
	await _press(KEY_ENTER, JOY_BUTTON_A)
	await _wait(0.8)
	if not _pad:
		for letter: String in "Arthur":
			var event: InputEventKey = InputEventKey.new()
			event.unicode = letter.unicode_at(0)
			event.keycode = letter.to_upper().unicode_at(0) as Key
			event.pressed = true
			Input.parse_input_event(event)
			await _wait(0.12)
	await _wait(0.5)
	await _press(KEY_ENTER, JOY_BUTTON_A)
	await _until(func() -> bool: return _main.opening != null and _main.opening._is_running)
	print("TOUR begins at frame %d" % Engine.get_process_frames())
	if asked == "bench":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	_is_timing = true
	if asked.begins_with("skip:"):
		var moment: float = float(asked.trim_prefix("skip:"))
		await _until(func() -> bool: return _main.opening.clock >= moment, 90.0)
		_key(KEY_SPACE, JOY_BUTTON_A, true)
		await _until(func() -> bool: return _main.opening.is_done or _main.opening._is_leaving, 5.0)
		_key(KEY_SPACE, JOY_BUTTON_A, false)
	await _until(func() -> bool: return _main.is_playing, 90.0)
	_is_timing = false
	_times.sort()
	var count: int = _times.size()
	if count > 100:
		print("TOUR frames %d: median %.2f ms, p95 %.2f ms, p99 %.2f ms, worst %.2f ms" % [count, _times[count / 2], _times[int(count * 0.95)], _times[int(count * 0.99)], _times[-1]])
	await _wait(2.0)
	_tell(asked)
	if asked == "bench":
		get_tree().quit()
		return
	await _wait(1.5)
	await _walk_to(_main.field.dornak.to_global(Vector3(0.35, 0.0, 3.1)))
	print("TOUR near the smith: %s" % _main.field.is_near_smith())
	await _wait(0.8)
	await _press(KEY_E, _pad_button(&"interact"))
	await _until(func() -> bool: return not _main.player.has_controls, 3.0)
	for i: int in SmithTalk.LINES.size():
		var line: StringName = SmithTalk.LINES[i][0]
		await _until(func() -> bool: return _main.story.spoken() == String(line), 20.0)
		print("TOUR line %s" % tr(line))
		await _wait(SmithTalk.LINES[i][2] + 0.7 if asked == "film" else 0.8)
		await _press(KEY_E, _pad_button(&"interact"))
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving and not _main._curtain.visible, 40.0)
	await _wait(2.5 if asked == "film" else 1.0)
	print("TOUR square: in the square %s, controls %s, saved met %s, objective shown %s" % [_main.is_in_square, _main.player.has_controls, Session.store.read().get("met_dornak"), _main.hud._objective.visible])
	get_tree().quit()


func _tell(way: String) -> void:
	var player: Player = _main.player
	var eye: Camera3D = get_viewport().get_camera_3d()
	var here: Vector3 = _main.field.to_local(player.global_position) if _main.field != null else player.global_position
	print("TOUR state %s: %s" % [way, JSON.stringify({
		"hero": str(here.snapped(Vector3.ONE * 0.01)), "turn": snappedf(player.visual.rotation.y, 0.01), "armed": player.is_armed, "controls": player.has_controls, "clip": player.visual.current_clip(),
		"eye": str((eye.global_position - player.global_position).snapped(Vector3.ONE * 0.01)), "eye_turn": str(eye.global_rotation_degrees.snapped(Vector3.ONE * 0.1)), "fov": eye.fov, "is_game_eye": eye == _main.camera,
		"hud": _main.hud.visible, "hud_seen": snappedf(_main.hud.modulate.a, 0.1), "goal": tr(_main.hud.goal()), "goal_seen": _main.hud._objective.visible, "health": player.health.health,
		"song": _main.opening._score.playing if _main.opening != null else false, "main_song": _main.music.song, "smith": _main.field.dornak.state == Dornak.State.FORGING if _main.field != null else false,
		"black": _main.story.black, "bars": _main.story.bars, "name": Session.hero_name, "seen": Session.opening_seen, "met": Session.met_dornak, "saved_seen": Session.store.read().get("opening_seen"),
		"square": _main.is_in_square, "paused": get_tree().paused, "crows": _main.field.crows.filter(func(crow: Variant) -> bool: return is_instance_valid(crow) and (crow as Crow).visible).size() if _main.field != null else 0,
		"hand": str(player.visual.skeleton().get_bone_pose_scale(player.visual.skeleton().find_bone(&"hand_l")).snapped(Vector3.ONE * 0.01)), "bodies": player.visual.get_child_count(),
	})])


func _pad_button(action: StringName) -> JoyButton:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			return (event as InputEventJoypadButton).button_index
	return JOY_BUTTON_INVALID


func _key(key: Key, button: JoyButton, is_pressed: bool) -> void:
	if _pad:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_pressed
		event.pressure = 1.0 if is_pressed else 0.0
		Input.parse_input_event(event)
	else:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = is_pressed
		Input.parse_input_event(event)


func _press(key: Key, button: JoyButton) -> void:
	_key(key, button, true)
	await _wait(0.06)
	_key(key, button, false)
	await _wait(0.06)


func _wait(seconds: float) -> void:
	for i: int in ceili(seconds * 60.0):
		await get_tree().physics_frame


func _until(done: Callable, seconds: float = 30.0) -> void:
	for i: int in ceili(seconds * 60.0):
		if done.call():
			return
		await get_tree().physics_frame
	push_error("the tour got stuck")
	print("TOUR got stuck")


func _walk_to(goal: Vector3) -> void:
	for i: int in 900:
		var way: Vector3 = goal - _main.player.global_position
		way.y = 0.0
		if way.length() < 0.5:
			break
		_main.camera_rig._yaw = lerp_angle(_main.camera_rig._yaw, ViewMath.facing_yaw(way), 0.03)
		var side: Vector3 = way.normalized().rotated(Vector3.UP, -_main.camera_rig._yaw)
		_push(&"move_left", &"move_right", side.x)
		_push(&"move_forward", &"move_back", side.z)
		await get_tree().physics_frame
	for action: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(action)


func _push(less: StringName, more: StringName, value: float) -> void:
	Input.action_press(more, maxf(value, 0.0))
	Input.action_press(less, maxf(-value, 0.0))
