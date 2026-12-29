extends SceneTree
## The same places, angles and enemies on every run, to compare the light of the kingdom.
## Usage: godot --path . --fixed-fps 60 --windowed --resolution 1920x1080 -s res://tools/atmosphere_shots.gd -- <tag> [--plain] [--quality=0..3] [--only=trail,camp] [--fight] [--bare]
## --fight: a live fight in the throne hall instead, with skills, warnings and the king.
## Pictures: build/atmosfera/<tag>/<view>.png

## Name, place of the hero, where the camera looks, its pitch and how many enemies wait there.
const VIEWS: Array[Array] = [
	["trail", Vector3(1.6, 0.1, 25.0), Vector3(-0.1, 0.0, -1.0), -0.52, 3],
	["trail_low", Vector3(0.5, 0.1, 36.0), Vector3(0.05, 0.0, -1.0), -0.20, 0],
	["camp", Vector3(1.5, 0.1, 8.0), Vector3(-0.15, 0.0, -1.0), -0.30, 0],
	["forest", Vector3(32.0, 0.1, 2.0), Vector3(1.0, 0.0, -0.3), -0.35, 4],
	["forest_moon", Vector3(46.0, 0.1, 6.0), Vector3(-0.64, 0.0, -0.76), -0.14, 0],
	["cemetery", Vector3(38.0, 3.1, -37.0), Vector3(0.0, 0.0, -1.0), -0.30, 4],
	["bridge", Vector3(20.5, 3.1, -44.0), Vector3(-1.0, 0.0, 0.0), -0.24, 1],
	["court", Vector3(-1.0, 3.1, -40.0), Vector3(-0.5, 0.0, -1.0), -0.35, 4],
	["curtain", Vector3(1.6, 0.1, 22.0), Vector3(-0.1, 0.0, -1.0), -0.45, 0],
	["fire_44", Vector3(0.5, 0.1, 44.0), Vector3(0.0, 0.0, -1.0), -0.24, 0],
	["fire_36", Vector3(0.5, 0.1, 36.0), Vector3(0.0, 0.0, -1.0), -0.24, 0],
	["fire_28", Vector3(0.5, 0.1, 28.0), Vector3(0.0, 0.0, -1.0), -0.24, 0],
	["fire_20", Vector3(0.5, 0.1, 20.0), Vector3(0.0, 0.0, -1.0), -0.24, 0],
	["fire_12", Vector3(0.5, 0.1, 12.0), Vector3(0.0, 0.0, -1.0), -0.24, 0],
	["throne", Vector3(-30.0, 0.1, 0.0), Vector3(-1.0, 0.0, 0.0), -0.26, 3],
	["camp_north", Vector3(1.0, 0.1, -3.6), Vector3(0.0, 0.0, -1.0), -0.16, 0],
	["ruins_west", Vector3(-10.0, 3.1, -44.0), Vector3(-1.0, 0.0, 0.1), -0.18, 0],
	["ruins_north", Vector3(-5.0, 3.1, -46.0), Vector3(0.0, 0.0, -1.0), -0.18, 0],
	["mausoleum", Vector3(38.0, 3.1, -47.0), Vector3(0.0, 0.0, -1.0), -0.16, 0],
	["hall_in", Vector3(-17.0, 0.1, 0.0), Vector3(-1.0, 0.0, 0.0), -0.18, 0],
	["hall_side", Vector3(-38.0, 0.1, -9.0), Vector3(-0.5, 0.0, -1.0), -0.16, 0],
	["treasure", Vector3(-49.5, 0.1, 9.0), Vector3(-1.0, 0.0, 0.1), -0.20, 0],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(400.0).timeout.connect(quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var tag: String = words[0]
	var only: PackedStringArray = []
	for word: String in words:
		if word.begins_with("--only="):
			only = word.get_slice("=", 1).split(",")
		elif word.begins_with("--quality="):
			root.get_node("Settings").set("graphics_quality", int(word.get_slice("=", 1)))
	var folder: String = "res://build/atmosfera/%s" % tag
	DirAccess.make_dir_recursive_absolute(folder)
	var session: Node = root.get_node("Session")
	session.get("store").folder = "user://shots_saves"
	session.set("is_saving", false)
	seed(7)
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.set("starts_in_menu", false)
	root.add_child(main)
	# The mouse belongs to whoever is using the computer.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: Node3D = main.get("player")
	var arena: Node = main.get("arena")
	arena.set("spawns_waves", false)
	main.get("hud").hide()
	main.get("camera_rig").set("mouse_sensitivity", 0.0)
	# So does the controller, that reaches every window.
	for action: StringName in InputMap.get_actions():
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
	await _wait(30)
	if words.has("--fight"):
		await _fight(main, folder)
		print("SHOTS_DONE %s" % tag)
		quit()
		return
	if words.has("--bare"):
		# without the props of tools/place_props.gd
		(arena.get_node("World/Props") as Node3D).hide()
	for view: Array in VIEWS:
		if not only.is_empty() and not only.has(view[0]):
			continue
		for enemy: Node in get_nodes_in_group(&"enemies"):
			enemy.queue_free()
		player.get("health").call("setup", 100000)
		player.global_position = view[1]
		player.call("reset_physics_interpolation")
		var ahead: Vector3 = (view[2] as Vector3).normalized()
		player.get("visual").rotation.y = atan2(-ahead.x, -ahead.z)
		seed(7)
		# the way to the camp closed by its mist, as in a real match
		arena.set("_wait_ticks", 100000)
		arena.set("spawns_waves", view[0] == "curtain")
		await _wait(170)
		for i: int in view[4]:
			arena.call("spawn_enemy", (view[1] as Vector3) + ahead.rotated(Vector3.UP, (i - (int(view[4]) - 1) * 0.5) * 0.55) * (3.4 + i % 2))
		await _wait(50)
		for enemy: Node in get_nodes_in_group(&"enemies"):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
		if paused:
			main.get("screens").call("close_all")
		main.get("hud").hide()
		player.global_position = view[1]
		player.call("reset_physics_interpolation")
		var rig: Node = main.get_node("CameraRig")
		rig.call("look_to", ahead)
		rig.set("_pitch", view[3])
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await _wait(70)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [folder, view[0]])
	print("SHOTS_DONE %s" % tag)
	quit()


func _fight(main: Node, folder: String) -> void:
	var player: Node3D = main.get("player")
	var arena: Node = main.get("arena")
	player.get("health").call("setup", 1000000)
	player.global_position = Vector3(-34.0, 0.1, 0.0)
	player.call("reset_physics_interpolation")
	main.get_node("CameraRig").call("look_to", Vector3.LEFT)
	main.get_node("CameraRig").set("_pitch", -0.35)
	await _wait(120)
	for i: int in 5:
		arena.call("spawn_enemy", Vector3(-39.0, 0.1, i * 1.8 - 3.6))
	for title: String in ["ember", "overseer", "king"]:
		var enemy: Node3D = (load("res://scenes/enemies/%s.tscn" % title) as PackedScene).instantiate()
		enemy.call("setup", player, arena.get("director"), arena.get("effects"), 20.0, 1.0)
		enemy.position = Vector3(-43.0, 0.1, {"ember": -5.0, "overseer": 4.0, "king": 0.0}[title])
		arena.add_child(enemy)
	var moves: Array[StringName] = [&"attack", &"spin", &"skill_2", &"skill_3", &"skill_4"]
	for i: int in 15:
		var move: StringName = moves[i % moves.size()]
		if InputMap.has_action(move):
			Input.action_press(move)
		await _wait(16)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/fight_%02d.png" % [folder, i])
		if InputMap.has_action(move):
			Input.action_release(move)
		await _wait(24)


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame
