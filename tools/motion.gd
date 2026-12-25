extends SceneTree
## Plays a short scene of the hero walking and running in the arena, to be recorded as a movie.
## Usage: godot --path . --windowed --resolution 1280x720 --fixed-fps 60 --write-movie build/motion.avi -s res://tools/motion.gd

# Untyped on purpose: autoloads do not exist yet when this script compiles.
var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	_main.get("hud").hide()
	var player: Node3D = _main.get("player")
	var rig: Node = _main.get("camera_rig")
	rig.call("set_mode", 0)
	# from the side, walking then running
	await _leg(player, rig, Vector3(-9, 0.05, 2), -90.0, -12.0, 4.5, &"walk", 210)
	await _leg(player, rig, Vector3(-13, 0.05, 2), -90.0, -12.0, 4.5, &"", 230)
	# from behind, towards the gate
	await _leg(player, rig, Vector3(2, 0.05, 12), 0.0, -16.0, 5.5, &"", 200)
	rig.call("set_mode", 1)
	await _leg(player, rig, Vector3(-9, 0.05, 0), 0.0, -16.0, 7.0, &"", 170)
	quit()


func _leg(player: Node3D, rig: Node, from: Vector3, yaw: float, pitch: float, distance: float, extra: StringName, ticks: int) -> void:
	player.set("global_position", from)
	player.call("reset_physics_interpolation")
	rig.set("third_distance", distance)
	rig.set("_free_pitch", deg_to_rad(pitch))
	# the side shots look across the arena while the hero crosses the picture
	rig.set("_free_yaw", 0.0)
	var move: StringName = &"move_right" if yaw != 0.0 or int(rig.get("mode")) == 1 else &"move_forward"
	Input.action_press(move)
	if extra != &"":
		Input.action_press(extra)
	for i: int in ticks:
		await physics_frame
		root.get_node("Session").set("paused", false)
		paused = false
		for enemy: Node in get_nodes_in_group(&"enemies"):
			enemy.queue_free()
	Input.action_release(move)
	if extra != &"":
		Input.action_release(extra)
