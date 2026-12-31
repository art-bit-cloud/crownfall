extends Node
## The Riok alive: who plays wears his body and his moves, in the Captive Sky. He is no class yet, so the blows, the abilities and their
## effects are lent by the Lutador, only to try him.
## Usage: tools/film.sh [--write-movie build/riok.avi] -- riok_play     Pictures: build/captures/riok_move_<n>_<name>.png
## With "livre" the match is of who plays: tools/jogar_riok.ps1

const FOLDER: String = "user://film_saves"
const BODY: String = "res://assets/models/riok.glb"

var _main: Main
var _eye: Camera3D
var _angle: float = 0.35
var _far: float = 4.6
var _shot: int = 0


func _ready() -> void:
	process_physics_priority = 100
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(20)
	_main._begin_new(Session.find_class("fighter"), BodyLook.new())
	for i: int in 1800:
		if _main.is_in_square and not _main._curtain.visible:
			break
		await get_tree().physics_frame
	if not _main.is_in_square:
		push_error("the square never opened")
		get_tree().quit(1)
		return
	var riok: HeroClass = Session.find_class("fighter").duplicate() as HeroClass
	riok.model_path = BODY
	# His own hands, without the gauntlets.
	riok.looks = [] as Array[GearData]
	var player: Player = _main.player
	player.become(riok)
	player.input.is_peaceful = false
	if OS.get_cmdline_user_args().has("livre"):
		return
	_main.hud.hide()
	# The fire of the Lutador would hide the arms.
	Settings.shows_effects = false
	_eye = Camera3D.new()
	_eye.fov = 40.0
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_main.add_child(_eye)
	_eye.make_current()
	var home: Vector3 = player.global_position
	player.set_armed(false)
	_main._put_hero(home, Vector3.BACK, false)
	await _wait(70)
	await _picture("calmo")
	await _wait(80)
	player.set_armed(true)
	await _wait(60)
	await _picture("guarda")
	_angle = 0.9
	await _go(110, 60, "andar", true)
	_main._put_hero(home + Vector3(4.0, 0.0, -14.0), Vector3.BACK, true)
	_angle = 0.8
	_far = 5.4
	await _wait(40)
	await _go(110, 60, "correr", false)
	_angle = 0.55
	_far = 4.6
	_main._put_hero(home, Vector3.BACK, true)
	_look(PI)
	await _wait(50)
	for i: int in 4:
		await _press(&"attack")
		await _wait(12 if i < 3 else 18)
		await _picture("golpe_%d" % (i + 1))
		await _wait(9 if i < 3 else 70)
	_look(PI)
	await _press(&"dodge")
	await _wait(12)
	await _picture("esquiva")
	await _wait(60)
	player.visual.play(&"hurt", 36)
	await _wait(8)
	await _picture("dor")
	await _wait(60)
	player.health.damage(1000000)
	await _wait(75)
	await _picture("queda")
	get_tree().quit()


func _physics_process(_delta: float) -> void:
	if _eye == null:
		return
	var feet: Vector3 = _main.player.global_position
	_eye.global_position = _eye.global_position.lerp(feet + Vector3(sin(_angle), 0.0, cos(_angle)) * _far + Vector3.UP * 1.7, 0.12)
	_eye.look_at(feet + Vector3.UP * 1.1)


## Runs or walks towards the south, where the lens stands at first.
func _go(ticks: int, at: int, title: String, walks: bool) -> void:
	_look(PI)
	if walks:
		Input.action_press(&"walk")
	Input.action_press(&"move_forward")
	await _wait(at)
	await _picture(title)
	await _wait(ticks - at)
	Input.action_release(&"move_forward")
	Input.action_release(&"walk")
	await _wait(45)



func _press(action: StringName) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)


func _look(yaw: float) -> void:
	_main.camera_rig._yaw = yaw


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _picture(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("res://build/captures/riok_move_%02d_%s.png" % [_shot, title])
	_shot += 1
