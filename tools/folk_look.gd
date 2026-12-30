extends "res://tools/square_film.gd"
## Pictures of the smith and of the trader of the Captive Sky at work and with the hero near, in the real game.
## Usage: godot --path . --windowed --resolution 1280x720 --fixed-fps 60 -s res://tools/play.gd -- folk_look <tag> --square=heaven
## With "film", the frames of the smith and then of the trader go to build/captures/folk/, 30 for each second.


func _run() -> void:
	get_window().unfocusable = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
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
	await _wait(0.5)
	var square: LobbyHeaven = _main.square
	var eye: Camera3D = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = 45.0
	_main.add_child(eye)
	_main.hud.hide()
	eye.make_current()
	var smith: LobbyFolk = square._smith
	var trader: LobbyFolk = square._trader
	if args.has("film"):
		DirAccess.make_dir_recursive_absolute("res://build/captures/folk")
		await _roll(eye, smith, Vector3(1.9, 1.75, 4.6), Vector3(0.1, 1.25, 0.0), 8.0, "smith")
		await _roll(eye, trader, Vector3(-1.1, 1.45, 3.1), Vector3(0.1, 1.0, 0.0), 9.0, "trader")
		get_tree().quit()
		return
	eye.look_at_from_position(smith.to_global(Vector3(2.4, 2.1, 6.4)), smith.to_global(Vector3(0.2, 1.7, 0.0)))
	for blow: float in [0.78, 1.03]:
		smith._moves.seek(blow - 0.05, true)
		await _wait(0.06)
		await _take("smith_%d" % roundi(blow * 100))
	eye.look_at_from_position(smith.to_global(Vector3(1.3, 1.5, 2.6)), smith.to_global(Vector3(0.0, 1.05, 0.2)))
	await _wait(0.1)
	await _take("smith_close")
	eye.look_at_from_position(trader.to_global(Vector3(-1.2, 1.5, 3.4)), trader.to_global(Vector3(0.4, 1.1, 0.0)))
	await _wait(0.1)
	await _take("trader")
	_main.hud.show()
	eye.clear_current()
	for id: StringName in [&"forge", &"merchant"] as Array[StringName]:
		var out: Vector3 = -square.spot_view(id)
		_main._put_hero(square.spot_point(id), out, false)
		await _wait(1.6)
		await _take(String(id))
	get_tree().quit()


func _roll(eye: Camera3D, who: LobbyFolk, from: Vector3, to: Vector3, seconds: float, title: String) -> void:
	for i: int in roundi(seconds * 30.0):
		var turned: float = lerpf(-0.12, 0.12, i / (seconds * 30.0))
		eye.look_at_from_position(who.to_global(from.rotated(Vector3.UP, turned)), who.to_global(to))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("res://build/captures/folk/%s_%04d.jpg" % [title, i], 0.9)
		await get_tree().process_frame
