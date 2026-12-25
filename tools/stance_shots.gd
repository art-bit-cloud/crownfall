extends SceneTree
## Saves pictures of the combat stance, the relaxed one and the way between them to build/captures.
## Usage: godot --path . --windowed --resolution 1600x900 -s res://tools/stance_shots.gd

var _main: Node
var _player: Node3D
var _camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(60.0).timeout.connect(quit)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(_main.get_node("World/Arena") as Node).set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	_player = _main.get("player")
	(_main.get("hud") as CanvasItem).hide()
	_player.global_position = Vector3(0, 0.05, -5)
	(_player.get("visual") as Node3D).rotation.y = PI
	_camera = Camera3D.new()
	_camera.fov = 34.0
	root.add_child(_camera)
	await _shot("combat_front", Vector3(-1.1, 1.5, 4.4), 60)
	# the angle of the photo of reference
	await _shot("combat_photo", Vector3(-0.35, 1.0, 5.0), 5)
	_camera.fov = 13.0
	await _shot("combat_hand", Vector3(-0.35, 1.0, 5.0), 2, Vector3(-0.35, 1.2, 0))
	await _shot("combat_hand_out", Vector3(-4.6, 1.2, 1.6), 2, Vector3(-0.3, 1.2, 0))
	_camera.fov = 34.0
	await _shot("combat_side", Vector3(4.4, 1.6, 0.6), 5)
	await _shot("combat_back", Vector3(1.6, 1.9, -4.2), 5)
	_press()
	for i: int in 5:
		await _shot("sheathe_%d" % i, Vector3(-1.1, 1.5, 4.4), 5)
	await _shot("relax_front", Vector3(-1.1, 1.5, 4.4), 90)
	await _shot("relax_back", Vector3(1.6, 1.9, -4.2), 5)
	await _shot("relax_side", Vector3(4.4, 1.6, 0.6), 5)
	await _steps("relax")
	_press()
	for i: int in 4:
		await _shot("draw_%d" % i, Vector3(-1.1, 1.5, 4.4), 5)
	await _steps("combat")
	quit()


## Walking and running to the camera, two moments of each.
func _steps(stance: String) -> void:
	_player.global_position = Vector3(0, 0.05, -7)
	for walks: bool in [true, false]:
		if walks:
			Input.action_press(&"walk")
		Input.action_press(&"move_back")
		for i: int in 2:
			await _shot("%s_%s_%d" % [stance, "walk" if walks else "run", i], Vector3(-1.1, 1.5, 4.4), 30 if i == 0 else (24 if walks else 11))
		Input.action_release(&"move_back")
		Input.action_release(&"walk")
	await _shot(stance + "_after", Vector3(-1.1, 1.5, 4.4), 40)


func _press() -> void:
	Input.action_press(&"stance")
	await physics_frame
	await physics_frame
	Input.action_release(&"stance")


func _shot(file: String, from: Vector3, ticks: int, aim: Vector3 = Vector3(0, 1.1, 0)) -> void:
	for i: int in ticks:
		await physics_frame
		if paused:
			_main.get("screens").call("close_all")
		_camera.make_current()
		_camera.look_at_from_position(_player.global_position + from, _player.global_position + aim)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/s_%s.png" % file)
