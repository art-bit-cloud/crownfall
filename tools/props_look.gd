extends "res://tools/brazier_look.gd"
## The props of scenes/props standing in the court, in groups, and then many of them at once to measure the frames.
## Usage: godot --path . --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tools/play.gd -- props_look <tag>
## To measure: the same without --fixed-fps and with "bench" at the end.

## Name, places [prop, place from the middle, turn], eye and what it looks at, from the middle.
const MIDDLE: Vector3 = Vector3(3.0, 3.0, 24.5)
const GROUPS: Array[Array] = [
	["lights", [["candelabrum", Vector3(-1.5, 0, 0), 0.0], ["brazier", Vector3(0.3, 0, -0.4), 0.0], ["lantern_post", Vector3(1.9, 0, 0), 0.0]], Vector3(0.2, 1.9, 4.3), Vector3(0.2, 1.15, 0)],
	["wood", [["old_barrel", Vector3(-2.2, 0, 0), 0.0], ["old_crates", Vector3(-0.9, 0, -0.2), 0.0], ["gothic_chest", Vector3(0.55, 0, 0.2), -14.0], ["broken_crate", Vector3(2.1, 0, 0), 0.0], ["candelabrum", Vector3(1.15, 0, -1.3), 0.0]], Vector3(0.0, 1.8, 4.2), Vector3(0.0, 0.7, 0)],
	["stone", [["column_tall", Vector3(-3.4, 0, -0.6), 0.0], ["broken_knight", Vector3(-0.9, 0, 0), 0.0], ["column_broken", Vector3(1.4, 0, -0.8), 25.0], ["column_fallen", Vector3(3.9, 0, 0), -20.0], ["brazier", Vector3(0.6, 0, 1.6), 0.0]], Vector3(0.6, 2.3, 8.4), Vector3(0.4, 2.3, 0)],
	["banner", [["banner_stand", Vector3(-1.1, 0, 0), 0.0], ["banner_stand", Vector3(1.6, 0, 0), 0.0], ["brazier", Vector3(0.25, 0, 0.3), 0.0]], Vector3(0.2, 1.9, 5.6), Vector3(0.2, 1.75, 0)],
	["torch", [], Vector3(1.3, 1.9, 4.0), Vector3(0.0, 1.35, 0)],
]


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
	_main._begin_new(Session.CLASSES[0], BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	await _wait(3.0)
	_main.hud.hide()
	var eye: Camera3D = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = 50.0
	_main.add_child(eye)
	_main._put_hero(_main.square.to_global(MIDDLE + Vector3(0, 0, 14)), Vector3.FORWARD, false)
	eye.make_current()
	if OS.get_cmdline_user_args().has("bench"):
		await _measure(eye)
		get_tree().quit()
		return
	for group: Array in GROUPS:
		var stand: Node3D = Node3D.new()
		_main.square.add_child(stand)
		stand.position = MIDDLE
		for item: Array in group[1]:
			_stand(stand, item[0], item[1], item[2])
		if group[0] == "torch":
			var wall: MeshInstance3D = MeshInstance3D.new()
			wall.mesh = load("res://assets/map/court/court_wall_a.res")
			wall.position = Vector3(0, -0.2, -1.0)
			stand.add_child(wall)
			wall.create_trimesh_collision()
			await _wait(0.1)
			for x: float in [-1.15, 1.15]:
				# on the stone itself
				var from: Vector3 = stand.to_global(Vector3(x, 1.35, 3.0))
				var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.FORWARD * 5.0)
				var hit: Dictionary = stand.get_world_3d().direct_space_state.intersect_ray(ray)
				_stand(stand, "wall_torch", Vector3(x, 0.75, stand.to_local(hit["position"]).z), 0.0)
			_stand(stand, "old_barrel", Vector3(2.3, 0, 0.6), 0.0)
		eye.look_at_from_position(stand.to_global(group[2]), stand.to_global(group[3]))
		await _wait(0.9)
		await _take(group[0])
		stand.queue_free()
		await _wait(0.1)
	get_tree().quit()


func _stand(parent: Node3D, title: String, at: Vector3, turn: float) -> void:
	var prop: Node3D = (load("res://scenes/props/%s.tscn" % title) as PackedScene).instantiate()
	prop.position = at
	prop.rotation_degrees.y = turn
	parent.add_child(prop)


## The court as it is, and then with 60 more props in front of the lens.
func _measure(eye: Camera3D) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	eye.look_at_from_position(_main.square.to_global(MIDDLE + Vector3(0, 4.0, 10.0)), _main.square.to_global(MIDDLE + Vector3(0, 0, -8.0)))
	await _count("court")
	var names: Array[String] = ["brazier", "candelabrum", "lantern_post", "broken_knight", "column_tall", "column_broken", "column_fallen", "gothic_chest", "banner_stand", "old_barrel", "old_crates", "broken_crate"]
	for i: int in 60:
		_stand(_main.square, names[i % names.size()], MIDDLE + Vector3((i % 10) * 1.8 - 8.1, 0, 3.0 - (i / 10) * 2.2), 0.0)
	await _count("court and 60 props")


func _count(title: String) -> void:
	await _wait(2.0)
	var times: PackedFloat32Array = []
	var last: int = Time.get_ticks_usec()
	while times.size() < 1500:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	print("PROPS %s, quality %d, %s: median %.2f ms, p95 %.2f ms, %d draws, %d triangles" % [title, Settings.effects_quality, get_tree().root.size, times[750], times[1425],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
