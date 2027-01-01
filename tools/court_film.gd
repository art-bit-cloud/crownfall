extends "res://tools/square_film.gd"
## The court from the birth to the portal, by the shops. With "bench" it measures the frames of the highest quality at five places.
## Usage: godot --path . --windowed --resolution 1920x1080 --write-movie build/x.avi --fixed-fps 60 -s res://tools/play.gd -- court_film <tag> --square=court [bench]


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	seed(7)
	Settings.effects_quality = 3
	Settings.graphics_quality = 3
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(1.0)
	_main._begin_new(Session.CLASSES[0])
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	if args.has("bench"):
		await _bench()
		get_tree().quit()
		return
	print("SQUARE begins at frame %d" % Engine.get_frames_drawn())
	await _wait(1.6)
	await _walk([Vector3(0.5, 0, 15.0), Vector3(-1.0, 0, 11.6), Vector3(-10.0, 0, 11.6), Vector3(-19.5, 0, 11.0)])
	await _look(Vector3(-28.0, 0.0, 11.0), 1.3)
	await _walk([Vector3(-21.0, 0, 5.0), Vector3(-24.6, 0, 3.0)])
	await _look(Vector3(-29.0, 0.0, 3.0), 1.2)
	await _walk([Vector3(-20.0, 0, 5.0), Vector3(-18.0, 0, 11.0), Vector3(-9.0, 0, 11.6), Vector3(3.0, 0, 10.5), Vector3(14.5, 0, 10.6)])
	await _look(Vector3(24.0, 0.0, 11.0), 1.2)
	await _walk([Vector3(14.8, 0, 3.4)])
	await _look(Vector3(24.0, 0.0, 3.0), 0.9)
	await _walk([Vector3(14.4, 0, -4.4)])
	await _look(Vector3(24.0, 0.0, -5.8), 1.0)
	await _walk([Vector3(9.0, 0, -5.0), Vector3(8.5, 4, -17.0), Vector3(8.5, 8, -29.6)])
	await _wait(1.8)
	print("SQUARE the film ends near %s" % _main._near)
	get_tree().quit()


func _look(place: Vector3, seconds: float) -> void:
	for i: int in roundi((seconds + 0.6) * 60.0):
		_turn_to(_main.square.to_global(place))
		await get_tree().physics_frame


func _bench() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for place: Array in [["birth", Vector3(3, 3, 26)], ["foot of the steps", Vector3(1, 0, 13)], ["forge", Vector3(-20, 0, 11)], ["merchant", Vector3(14, 0, 8)], ["portal", Vector3(8.5, 8, -29)]]:
		_main.player.global_position = _main.square.to_global((place[1] as Vector3) + Vector3.UP * 0.2)
		_main.player.reset_physics_interpolation()
		await _wait(1.0)
		var times: PackedFloat32Array = []
		var last: int = Time.get_ticks_usec()
		while times.size() < 3000:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			_main.camera_rig._yaw += TAU / 3000.0
		times.sort()
		print("SQUARE %s, quality %d/%d, %s: median %.2f ms, p99 %.2f ms, worst %.2f ms, %d draw calls, %.1f M triangles" % [place[0], Settings.graphics_quality, Settings.effects_quality, get_tree().root.size, times[1500], times[2970], times[-1], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0])
