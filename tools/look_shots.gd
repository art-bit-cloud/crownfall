extends SceneTree
## The same views of the map with the finish of the picture, or without it.
## Usage: godot --path . --windowed --resolution 1280x720 -s res://tools/look_shots.gd -- <tag> [--plain]

const VIEWS: Array[Array] = [
	["camp", Vector3(0.0, 0.1, 9.5), Vector3(0.0, 0.0, -1.0), -0.08],
	["cemetery", Vector3(38.0, 3.1, -35.0), Vector3(0.0, 0.0, -1.0), -0.10],
	["forest", Vector3(30.0, 0.1, 3.0), Vector3(1.0, 0.0, -0.2), -0.25],
	["court", Vector3(-1.0, 3.1, -40.0), Vector3(-0.5, 0.0, -1.0), -0.12],
	["throne", Vector3(-27.0, 0.1, 0.0), Vector3(-1.0, 0.0, 0.0), -0.12],
	["trail", Vector3(0.5, 0.1, 33.0), Vector3(0.0, 0.0, -1.0), -0.30],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(100.0).timeout.connect(quit)
	var tag: String = OS.get_cmdline_user_args()[0]
	var session: Node = root.get_node("Session")
	session.get("store").folder = "user://shots_saves"
	for file: String in DirAccess.get_files_at("user://shots_saves"):
		DirAccess.remove_absolute("user://shots_saves/" + file)
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(60)
	main.call("_begin")
	await _wait(30)
	var player: Node3D = main.get("player")
	var arena: Node = main.get("arena")
	arena.set("spawns_waves", false)
	player.get("health").call("setup", 100000)
	for view: Array in VIEWS:
		player.global_position = view[1]
		player.call("reset_physics_interpolation")
		var rig: Node = main.get_node("CameraRig")
		rig.call("look_to", view[2])
		rig.set("_pitch", view[3])
		if view[0] == "court" or view[0] == "trail":
			for i: int in 3:
				arena.call("spawn_enemy", (view[1] as Vector3) + (view[2] as Vector3).normalized() * 3.0 + Vector3(i * 1.4 - 1.4, 0.0, 0.0))
		await _wait(190 if view[0] != "trail" else 70)
		if view[0] == "trail":
			Input.action_press(&"attack")
			await _wait(14)
		root.get_texture().get_image().save_png("res://build/captures/look_%s_%s.png" % [view[0], tag])
		Input.action_release(&"attack")
	# Everything whose color means something: the four rarities, the gold and the wings.
	player.global_position = Vector3(0.0, 0.1, 9.5)
	player.call("reset_physics_interpolation")
	main.get_node("CameraRig").call("look_to", Vector3(0.0, 0.0, 1.0))
	session.call("wear_wings", session.get("GEAR").get("gear").filter(func(gear: Resource) -> bool: return String(gear.get("id")) == "wings_crystal")[0])
	var items: Array = session.get("CATALOG").get("items")
	await _wait(120)
	for i: int in 4:
		arena.call("drop", 2, Vector3(i * 1.8 - 2.7, 0.1, 16.0), 0, load("res://scripts/item_instance.gd").new(items[i % items.size()], i, 1))
	await _wait(24)
	root.get_texture().get_image().save_png("res://build/captures/look_loot_%s.png" % tag)
	quit()


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame
