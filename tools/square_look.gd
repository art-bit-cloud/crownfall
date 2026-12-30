extends "res://tools/square_film.gd"
## The square as it is played: the camera of the game at each place that matters, and a view from above.
## Usage: godot --path . --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tools/play.gd -- square_look <tag> [--square=cathedral]
## Pictures: build/captures/square_<tag>_<number>_<place>.jpg


func _run() -> void:
	_tag = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(1.0)
	_main._begin_new(Session.CLASSES[0], BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	await _wait(3.5)
	await _take("born")
	var square: Lobby = _main.square
	for id: StringName in [&"portal", &"merchant", &"board", &"forge", &"mirror"]:
		# Coming from the crown, a few steps before the place.
		var place: Vector3 = square.spot_point(id)
		var out: Vector3 = -square.spot_view(id)
		_main._put_hero(place - out * 2.5, out, false)
		await _wait(1.2)
		await _take(String(id))
	_main.hud.hide()
	_main._put_hero(square.spawn_point(), Vector3.FORWARD, false)
	var eye: Camera3D = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = 60.0
	_main.add_child(eye)
	eye.make_current()
	for view: Array in (square as LobbySketch).views if square is LobbySketch else _views():
		eye.look_at_from_position(square.to_global(view[1]), square.to_global(view[2]))
		# From so high the air would hide the whole drawing.
		square.air().fog_enabled = view[0] != "above"
		square.air().volumetric_fog_enabled = view[0] != "above"
		await _wait(0.6)
		await _take(view[0])
	get_tree().quit()


## Name, eye and what it looks at, in the space of the square.
func _views() -> Array:
	return [["above", Vector3(0.0, 40.0, 26.0), Vector3(0.0, 0.0, 1.0)], ["wide", Vector3(17.0, 9.0, 19.0), Vector3(-2.0, 2.0, -3.0)]]
