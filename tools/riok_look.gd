extends Node
## The Riok standing still in the Captive Sky, in front of who plays and in the light of the game. He is only a figure: no bones, moves or class yet.
## Usage: tools/film.sh -- riok_look     Pictures: build/captures/riok_<n>_<name>.png
## With "livre" the match stays open to walk around him: tools/jogar_riok.ps1

const FOLDER: String = "user://film_saves"
const RIOK: PackedScene = preload("res://assets/models/riok.glb")
## Name, eye and target from his feet; he looks south.
const VIEWS: Array[Array] = [
	["frente", Vector3(0.0, 1.5, 4.4), Vector3(0.0, 1.12, 0.0)],
	["lado", Vector3(3.3, 1.6, 2.9), Vector3(0.0, 1.12, 0.0)],
	["costas", Vector3(-1.6, 1.8, -4.1), Vector3(0.0, 1.12, 0.0)],
	["rosto", Vector3(0.55, 1.75, 1.7), Vector3(0.0, 1.62, 0.0)],
]

var _main: Main


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var is_free: bool = OS.get_cmdline_user_args().has("livre")
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(0.3)
	_main._begin_new(Session.CLASSES[0], BodyLook.new())
	for i: int in 1800:
		if _main.is_in_square and not _main._curtain.visible:
			break
		await get_tree().physics_frame
	if not _main.is_in_square:
		push_error("the square never opened")
		get_tree().quit(1)
		return
	var riok: Node3D = RIOK.instantiate()
	Ink.draw(riok)
	_main.square.add_child(riok)
	riok.global_position = _floor_under(_main.player.global_position + Vector3(1.3, 0.0, -3.6))
	if is_free:
		_give_body(riok)
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(3.0)
	await _save(get_tree().root, "0_jogo")
	_main.hud.hide()
	# The window is small; the pictures are not.
	var room: SubViewport = SubViewport.new()
	room.size = Vector2i(1600, 900)
	room.msaa_3d = Viewport.MSAA_4X
	room.world_3d = _main.player.get_world_3d()
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 36.0
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	room.add_child(eye)
	eye.make_current()
	for i: int in VIEWS.size():
		eye.look_at_from_position(riok.global_position + VIEWS[i][1], riok.global_position + VIEWS[i][2])
		await _wait(0.6)
		await _save(room, "%d_%s" % [i + 1, VIEWS[i][0]])
	# Side by side with the Warrior, for the size.
	_main._put_hero(riok.global_position + Vector3(-1.45, 0.1, 0.0), Vector3.BACK, false)
	eye.look_at_from_position(riok.global_position + Vector3(-0.7, 1.4, 5.2), riok.global_position + Vector3(-0.7, 1.12, 0.0))
	await _wait(1.5)
	await _save(room, "5_tamanho")
	get_tree().quit()


func _floor_under(place: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(place + Vector3.UP * 2.0, place + Vector3.DOWN * 4.0)
	ray.exclude = [_main.player.get_rid()]
	var hit: Dictionary = _main.player.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.get("position", place)


## So that nobody walks through him.
func _give_body(riok: Node3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var round_shape: CapsuleShape3D = CapsuleShape3D.new()
	round_shape.radius = 0.45
	round_shape.height = 1.9
	shape.shape = round_shape
	shape.position.y = 0.95
	body.add_child(shape)
	riok.add_child(body)


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await get_tree().physics_frame


func _save(from: Viewport, title: String) -> void:
	await RenderingServer.frame_post_draw
	from.get_texture().get_image().save_png("res://build/captures/riok_%s.png" % title)
