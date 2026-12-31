extends "res://tools/square_film.gd"
## The braziers of the court always from the same places, to compare one version with another.
## Usage: godot --path . --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tools/play.gd -- brazier_look <tag>
## Pictures: build/captures/square_<tag>_<number>_<view>.jpg

## Name, eye and what it looks at, in the space of the square.
const VIEWS: Array[Array] = [
	["near", Vector3(7.7, 5.1, 20.6), Vector3(10.6, 4.35, 23.0)],
	["play", Vector3(4.6, 6.4, 27.6), Vector3(10.2, 4.0, 22.6)],
	["pair", Vector3(3.0, 6.2, 33.0), Vector3(3.0, 4.6, 20.0)],
	["angels", Vector3(8.5, 3.0, 5.0), Vector3(8.5, 3.4, -8.0)],
	["stairs", Vector3(3.0, 5.6, -6.0), Vector3(0.0, 6.4, -20.0)],
]


var _corners: Array[Array] = VIEWS
var _hides_props: bool = false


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
	await _wait(3.0)
	_main.hud.hide()
	if _hides_props:
		(_main.square.get_node("Props") as Node3D).hide()
	var eye: Camera3D = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = 55.0
	_main.add_child(eye)
	eye.make_current()
	for view: Array in _corners:
		eye.look_at_from_position(_main.square.to_global(view[1]), _main.square.to_global(view[2]))
		await _wait(0.7)
		await _take(view[0])
	get_tree().quit()
