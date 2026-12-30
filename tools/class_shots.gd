extends SceneTree
## Pictures of the choice of class and of the blows of one class in the real map. The saves go to a folder of their own.
## Usage: godot --path . --windowed --resolution 1280x720 -s res://tools/class_shots.gd -- 1

const FOLDER: String = "user://shots_saves"

var _main: Node
var _name: String


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(150.0).timeout.connect(quit)
	var index: int = int(OS.get_cmdline_user_args()[0])
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	var session: Node = root.get_node("Session")
	session.get("store").folder = FOLDER
	var hero: Resource = session.get("CLASSES")[index]
	_name = hero.get("id")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	root.add_child(_main)
	await _wait(120)
	_main.call("_ask_new_game")
	await _wait(50)
	(_main.get("class_screen").get("_options")[index] as Control).grab_focus()
	await _wait(60)
	await _save("menu")
	_main.get("arena").set("spawns_waves", false)
	_main.call("_begin_new", hero)
	await _wait(140)
	var player: Node3D = _main.get("player")
	player.get("health").call("setup", 1000000)
	await _save("idle")
	var facing: Vector3 = player.call("get_facing")
	for side: float in [-0.9, 0.0, 0.9]:
		var enemy: Node3D = _main.get("arena").call("spawn_enemy", player.global_position + facing * 3.0 + facing.cross(Vector3.UP) * side, load("res://scenes/enemies/thief.tscn"))
		enemy.get("health").call("setup", int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 100000)
	await _wait(50)
	# from the side, so that the blow is seen
	_main.get("camera_rig").call("look_to", facing.rotated(Vector3.UP, 1.1))
	Input.action_press(&"attack")
	var shots: int = 0
	for tick: int in 260:
		await physics_frame
		if tick == 200:
			Input.action_release(&"attack")
			Input.action_press(&"spin")
		var attack: Resource = player.get("_attack")
		if player.get("state") == 1 and attack != null and player.get("_state_ticks") == int(player.get("_startup")) + 2 and shots < 14:
			await _save("%02d_%s" % [shots, attack.get("animation")])
			shots += 1
	Input.action_release(&"spin")
	Input.action_press(&"move_forward")
	await _wait(40)
	await _save("run")
	quit()


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _save(what: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/k_%s_%s.png" % [_name, what])
