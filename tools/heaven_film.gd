extends "res://tools/square_film.gd"
## A walk in the Captive Sky, as it is played: birth, around the crown, the merchant, the gate and the hunt.
## Usage: godot --path . --windowed --resolution 1920x1080 --write-movie build/x.avi --fixed-fps 60 -s res://tools/play.gd -- heaven_film <tag> --film --square=heaven


func _run() -> void:
	get_window().unfocusable = true
	_tag = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	seed(7)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	_main.main_menu.hide()
	_main._begin_new(Session.CLASSES[0], BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(2.6)
	await _walk([Vector3(1.0, 0, 9.6), Vector3(-6.6, 0, 7.0), Vector3(-9.4, 0, 1.0)])
	await _look_at(Vector3(0.0, 0.0, 0.0), 1.6)
	await _walk([Vector3(-9.6, 0, -4.0), Vector3(-4.0, 0, -9.4), Vector3(4.4, 0, -10.0), Vector3(8.6, 0, -13.6)])
	await _look_at(Vector3(10.8, 0.0, -17.3), 2.6)
	await _take("gate")
	await _press(&"interact")
	await _until(func() -> bool: return not _main.is_in_square and _main.is_playing and not _main._is_moving)
	await _wait(2.0)
	get_tree().quit()


func _look_at(where: Vector3, seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		_turn_to(_main.square.to_global(where))
		await get_tree().physics_frame
