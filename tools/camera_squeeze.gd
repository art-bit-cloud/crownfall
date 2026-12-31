extends Node
## The camera pressed against walls and pillars, in the square and in the hunt, with the sword up, on the back and with wings.
## Usage: godot --path . --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tools/play.gd -- camera_squeeze <tag>
## Pictures: build/captures/squeeze_<tag>_<place>_<pose>.jpg.

const FOLDER: String = "user://film_saves"

var _main: Main
var _tag: String


func _ready() -> void:
	_run.call_deferred()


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
	_main._begin_new(Session.CLASSES[0])
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	await _wait(1.0)
	var square: Lobby = _main.square
	# The way out of the mirror, as the game does it.
	_main._open_mirror()
	await _wait(0.6)
	_main.body_screen._action.call(_main.body_screen._look.copy())
	for i: int in 5:
		await _take("mirror_%02d" % (i * 12))
		await _wait(0.2)
	await _poses("square_wall", square.to_global(Vector3(20.4, 0.2, 6.0)), Vector3.LEFT)
	# Between the crown and a pillar, with the pillar behind the camera.
	var at: Vector3 = Lobby._at(75.0, 15.0)
	await _poses("square_pillar", square.to_global(at * 0.875 + Vector3.UP * 0.2), -at.normalized())
	_main._go_to_ring()
	await _until(func() -> bool: return not _main.is_in_square and _main.is_playing and not _main._is_moving)
	_main.arena.spawns_waves = false
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await _wait(0.5)
	var found: Array[Dictionary] = []
	for from: Vector3 in [Vector3(-30.5, 2.6, 2.5), Vector3(-18.0, 2.6, 2.5), _main.player.global_position]:
		found.append_array(_hits(from))
	print("FOUND %d from %s" % [found.size(), _main.player.global_position])
	for i: int in mini(found.size(), 4):
		await _poses("hunt_%d" % i, found[i]["place"], found[i]["view"])
	get_tree().quit()


## The nearest walls and pillars around, each in another direction.
func _hits(from: Vector3) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i: int in 24:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.6, from + Vector3.UP * 1.6 + way * 40.0, CameraRig.CAMERA_LAYER)
		var hit: Dictionary = _main.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.3:
			continue
		var normal: Vector3 = ((hit["normal"] as Vector3) * Vector3(1, 0, 1)).normalized()
		if found.any(func(one: Dictionary) -> bool: return (one["view"] as Vector3).dot(normal) > 0.5):
			continue
		var place: Vector3 = hit["position"] + normal * 1.0
		place.y = from.y + 0.2
		found.append({"place": place, "view": normal})
		print("HIT %s %s %s" % [place, normal, hit["collider"]])
	return found


func _poses(title: String, place: Vector3, view: Vector3) -> void:
	for pose: String in ["back", "hand", "wings"]:
		var player: Player = _main.player
		player.respawn(place)
		player.set_armed(pose != "back")
		if pose == "wings":
			for pair: GearData in Session.GEAR.gear:
				if pair.id == &"wings_bone":
					player.visual.wear_wings(pair, &"warrior", false)
		player.visual.rotation.y = ViewMath.facing_yaw(view)
		_main.camera_rig.look_to(view, _main.camera_rig.start_pitch if not _main.is_in_square else Main.SQUARE_PITCH)
		await _wait(1.0)
		var eye: Camera3D = _main.camera
		print("SQUEEZE %s %s camera %.2f m" % [title, pose, eye.global_position.distance_to(player.global_position + Vector3.UP * 1.3)])
		await _take("%s_%s" % [title, pose])
	_main.player.visual.wear_wings(null, &"warrior", false)


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await get_tree().physics_frame


func _until(done: Callable) -> void:
	for i: int in 900:
		if done.call():
			return
		await get_tree().physics_frame
	push_error("stuck")


func _take(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg("res://build/captures/squeeze_%s_%s.jpg" % [_tag, title], 0.92)
