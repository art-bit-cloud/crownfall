extends SceneTree
## The hero runs, turns, attacks, spins and dodges, to be recorded as a movie. With "-- fight" the pack takes part, with "-- stance" the hero puts the sword away and draws it.
## Usage: godot --path . --windowed --resolution 1280x720 --fixed-fps 60 --write-movie build/combat.avi -s res://tools/combat_motion.gd

# Untyped on purpose: autoloads do not exist yet when this script compiles.
var _main: Node
var _player: Node3D
var _camera: Camera3D
var _fight: bool = false
var _offset: Vector3 = Vector3(-3.4, 1.9, 2.6)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_fight = OS.get_cmdline_user_args().has("fight")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	_main.get("hud").hide()
	_player = _main.get("player")
	if _fight:
		await _ticks(100)
		for i: int in 4:
			await _hold(&"attack", 95)
			await _tap(&"spin")
			await _ticks(28)
		quit()
		return
	_player.set("global_position", Vector3(-7, 0.05, 3))
	_player.call("reset_physics_interpolation")
	_camera = Camera3D.new()
	_camera.fov = 42.0
	_main.add_child(_camera)
	_camera.make_current()
	await _ticks(40)
	if OS.get_cmdline_user_args().has("stance"):
		await _show_stances()
		quit()
		return
	await _hold(&"move_right", 75)
	await _ticks(35)
	await _hold(&"attack", 150)
	await _ticks(35)
	await _tap(&"spin")
	await _ticks(50)
	await _hold(&"move_left", 45)
	Input.action_press(&"move_left")
	await _tap(&"dodge")
	await _ticks(20)
	Input.action_release(&"move_left")
	await _ticks(30)
	quit()


func _show_stances() -> void:
	_offset = Vector3(1.2, 1.5, 4.6)
	(_player.get("visual") as Node3D).rotation.y = PI
	await _ticks(70)
	await _tap(&"stance")
	await _ticks(130)
	for i: int in 110:
		Input.action_press(&"walk")
		await _hold(&"move_right", 1)
	Input.action_release(&"walk")
	await _hold(&"move_right", 60)
	await _hold(&"move_back", 12)
	await _ticks(50)
	await _tap(&"stance")
	await _ticks(100)
	await _tap(&"stance")
	await _ticks(80)
	await _hold(&"attack", 100)
	await _ticks(70)


func _hold(action: StringName, amount: int) -> void:
	# pressed again on every tick: the engine lets go of all keys when the window loses the focus
	for i: int in amount:
		Input.action_press(action)
		await _ticks(1)
	Input.action_release(action)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _ticks(2)
	Input.action_release(action)


func _ticks(amount: int) -> void:
	for i: int in amount:
		await physics_frame
		# the game pauses by itself when the window loses the focus
		if paused:
			_main.get("pause_menu").call("set_paused", false)
		for enemy: Node in get_nodes_in_group(&"enemies"):
			if not _fight:
				enemy.queue_free()
		if _fight:
			_aim()
			continue
		var at: Vector3 = _player.global_position
		_camera.global_position = at + _offset
		_camera.look_at(at + Vector3(0, 1.0, 0))


func _aim() -> void:
	var best: Node3D = null
	for enemy: Node in get_nodes_in_group(&"enemies"):
		if best == null or (enemy as Node3D).position.distance_to(_player.position) < best.position.distance_to(_player.position):
			best = enemy
	if best != null:
		var mouse: InputEventMouseMotion = InputEventMouseMotion.new()
		mouse.position = root.get_final_transform() * root.get_camera_3d().unproject_position(best.global_position)
		Input.parse_input_event(mouse)
