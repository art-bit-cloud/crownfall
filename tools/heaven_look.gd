extends "res://tools/square_film.gd"
## Quick pictures of the Captive Sky. Without names, all of them.
## Usage: godot --path . --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tools/play.gd -- heaven_look <tag> --square=heaven [born portal merchant ...]
## With "bench", it measures the time of the video card instead, turning at the birth and near the crown. It works with any square.


func _run() -> void:
	# whoever is using the computer keeps the mouse and the keyboard
	get_window().unfocusable = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	var wanted: Array = Array(args.slice(2)).filter(func(word: String) -> bool: return not word.begins_with("--"))
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.3)
	_main._begin_new(Session.CLASSES[0], BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(1.0)
	if wanted.has("bench"):
		await _measure()
		get_tree().quit()
		return
	if wanted.is_empty() or wanted.has("born"):
		await _wait(2.4)
		await _take("born")
	var square: LobbySketch = _main.square
	for id: StringName in [&"portal", &"merchant", &"board", &"forge", &"mirror"] as Array[StringName]:
		if not wanted.is_empty() and not wanted.has(String(id)):
			continue
		var out: Vector3 = -square.spot_view(id)
		_main._put_hero(square.spot_point(id) - out * 2.5, out, false)
		await _wait(0.5)
		await _take(String(id))
	var eye: Camera3D = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = 60.0
	_main.add_child(eye)
	for view: Array in square.views:
		if not wanted.is_empty() and not wanted.has(view[0]):
			continue
		_main.hud.hide()
		eye.make_current()
		eye.look_at_from_position(square.to_global(view[1]), square.to_global(view[2]))
		square.air().fog_enabled = view[0] != "above"
		await _wait(0.4)
		await _take(view[0])
	get_tree().quit()


func _measure() -> void:
	var screen: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	for level: int in [3, 2, 1] as Array[int]:
		Settings.graphics_quality = level
		Settings.graphics_changed.emit()
		await _wait(1.0)
		var card: PackedFloat32Array = []
		var game: PackedFloat32Array = []
		for i: int in 600:
			_main.camera_rig._yaw += TAU / 600.0
			await get_tree().process_frame
			card.append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
			game.append(RenderingServer.viewport_get_measured_render_time_cpu(screen) + RenderingServer.get_frame_setup_time_cpu())
		card.sort()
		game.sort()
		print("BENCH %s, graphics %d: card median %.2f ms, p95 %.2f ms; processor median %.2f ms; %d draw calls, %d k triangles" % [_tag, level, card[300], card[570], game[300], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
