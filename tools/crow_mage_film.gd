extends Node
## The Mago dos Corvos in the small arena, with the light of the game: idle, walk, run and the three spells.
## Usage: tools/film.sh --write-movie build/crow_mage.avi -- crow_mage_film        Pictures only: tools/film.sh -- crow_mage_film pictures

const WALK: float = 1.45
const RUN: float = 4.6

var _main: Main
var _mage: CrowMageLook
var _camera: Camera3D
## From the front of the mage, to his left; how far, how high it looks.
var _angle: float = 0.5
var _far: float = 4.4
var _speed: float = 0.0
var _pictures: bool = false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	_pictures = "pictures" in OS.get_cmdline_user_args()
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	var kingdom: Node = _main.get_node("World/Arena")
	var room: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	kingdom.get_parent().remove_child(kingdom)
	kingdom.free()
	room.name = "Arena"
	_main.get_node("World").add_child(room)
	room.spawns_waves = false
	_main.starts_in_menu = false
	add_child(_main)
	_mage = CrowMageLook.new()
	_main.get_node("World").add_child(_mage)
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_main.add_child(_camera)
	await get_tree().create_timer(0.5).timeout
	for layer: Node in _main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).hide()
	var home: Vector3 = _main.player.global_position
	_main.player.hide()
	_main.player.global_position = home + Vector3(12, 0, 12)
	_mage.global_position = home
	print("MAGE clips ", _mage.clips.get_animation_list())
	_camera.make_current()
	await _stay(2.6, &"idle", 0.5, 0.5 + 0.5)
	await _go(3.2, &"walk", WALK, 1.0, 1.9)
	_mage.rotation.y += PI
	await _go(2.4, &"run", RUN, 0.9, 0.6)
	_mage.rotation.y += PI
	await _go(1.6, &"run", RUN, 2.6, 3.0)
	_mage.global_position = home
	await _spell(&"raise", 0.75, 0.55)
	await _spell(&"slam", 1.75, 0.7)
	await _spell(&"burst", 2.0, 0.35)
	await _stay(1.6, &"idle", 0.35, 0.1)
	get_tree().quit()


func _stay(seconds: float, clip: StringName, from: float, to: float) -> void:
	_mage.play(clip, 0.3)
	await _run_for(seconds, from, to)


func _go(seconds: float, clip: StringName, speed: float, from: float, to: float) -> void:
	_speed = speed
	_mage.play(clip, 0.25)
	await _run_for(seconds, from, to)
	_speed = 0.0


## hit: when the ember flares, in seconds.
func _spell(clip: StringName, hit: float, angle: float) -> void:
	_mage.play(&"idle", 0.3)
	await _run_for(0.7, angle, angle)
	_mage.play(clip, 0.2)
	get_tree().create_timer(hit).timeout.connect(_mage.flare.bind(9.0))
	await _run_for(_mage.clips.get_animation(clip).length, angle, angle - 0.2)


func _run_for(seconds: float, from: float, to: float) -> void:
	var ticks: int = roundi(seconds * 60.0)
	for i: int in ticks:
		_angle = lerpf(from, to, float(i) / ticks)
		await get_tree().process_frame
		if _pictures and i % 24 == 12:
			await RenderingServer.frame_post_draw
			_taken += 1
			get_viewport().get_texture().get_image().save_png("res://build/captures/crow_mage_%02d.png" % _taken)


var _taken: int = 0


func _process(delta: float) -> void:
	if _mage == null or not _camera.current:
		return
	var ahead: Vector3 = -_mage.global_basis.z
	_mage.global_position += ahead * _speed * delta
	var feet: Vector3 = _mage.global_position
	_camera.global_position = feet + ahead.rotated(Vector3.UP, _angle) * _far + Vector3.UP * 1.5
	_camera.look_at(feet + Vector3.UP * 1.2)
	_camera.reset_physics_interpolation()
