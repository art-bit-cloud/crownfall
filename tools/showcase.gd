extends SceneTree
## Saves pictures of the models to build/captures: showcase.png, showcase_items.png and showcase_close.png.
## Usage: godot --path . --windowed --resolution 1920x1080 -s res://tools/showcase.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var stage: Node3D = Node3D.new()
	root.add_child(stage)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = load("res://scenes/areas/arena_environment.tres")
	stage.add_child(world)
	for setup: Array in [[Vector3(-40, 150, 0), 1.6, true], [Vector3(-25, -40, 0), 1.2, false], [Vector3(-15, 60, 0), 0.5, false]]:
		var light: DirectionalLight3D = DirectionalLight3D.new()
		light.rotation_degrees = setup[0]
		light.light_energy = setup[1]
		light.shadow_enabled = setup[2]
		stage.add_child(light)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	(floor_mesh.mesh as PlaneMesh).size = Vector2(40, 40)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.21, 0.24)
	floor_mesh.material_override = material
	stage.add_child(floor_mesh)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 32.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.5, -7.6), Vector3(0.0, 1.12, 0.0))
	var swords: Array[String] = ["sword_balanced", "sword_light", "sword_broad", "sword_legendary"]
	for rarity: int in 4:
		_character(stage, "hero", Vector3(3.3 - 1.75 * rarity, 0, 0), 0.25, &"idle", 0.0, swords[rarity], rarity)
	_character(stage, "skeleton", Vector3(-3.6, 0, 0.1), -0.35, &"idle", 0.0, "", 0)
	var x: float = 2.2
	for rarity: int in 4:
		var sword: Node3D = _model(stage, swords[rarity], Vector3(x, 11.2, 0.0), rarity)
		sword.rotation_degrees = Vector3(90, 0, 90)
		sword.rotation = Vector3(PI / 2.0, PI / 2.0, 0.0)
		x -= 0.65
	_model(stage, "armor", Vector3(-0.75, 11.9, 0.0), 1)
	_model(stage, "amulet", Vector3(-1.5, 11.9, 0.0), 2)
	_model(stage, "coin", Vector3(-0.8, 11.3, 0.0))
	_model(stage, "orb", Vector3(-1.4, 11.3, 0.0))
	await _save("showcase")
	camera.look_at_from_position(Vector3(0.3, 11.8, -4.2), Vector3(0.3, 11.75, 0.0))
	await _save("showcase_items")
	camera.fov = 30.0
	camera.look_at_from_position(Vector3(-2.9, 1.6, -4.2), Vector3(-2.85, 1.15, 0.0))
	await _save("showcase_close")
	# one step cycle of each gait, seen from the side
	for row: int in 2:
		for i: int in 8:
			_character(stage, "hero", Vector3(6.3 - 1.8 * i, 0.0, 69.0 + row * 60.0), PI / 2.0, [&"walk", &"run"][row], [0.8, 0.5][row] * i / 8.0, "sword_balanced", 0)
	world.environment.volumetric_fog_enabled = false
	camera.fov = 32.0
	for row: int in 2:
		floor_mesh.position.z = 60.0 + row * 60.0
		camera.look_at_from_position(Vector3(0.0, 1.2, 55.0 + row * 60.0), Vector3(0.0, 1.0, 69.0 + row * 60.0))
		await _save(["motion_walk", "motion_run"][row])
	quit()


func _save(file: String) -> void:
	for i: int in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/%s.png" % file)


func _model(stage: Node3D, file: String, where: Vector3, rarity: int = 0) -> Node3D:
	var model: Node3D = (load("res://assets/models/%s.glb" % file) as PackedScene).instantiate()
	stage.add_child(model)
	model.position = where
	(load("res://scripts/rarity_glow.gd") as GDScript).call("paint", model, rarity)
	return model


func _character(stage: Node3D, file: String, where: Vector3, yaw: float, clip: StringName, time: float, weapon: String, rarity: int) -> void:
	var visual: Node3D = Node3D.new()
	visual.set_script(load("res://scenes/components/character_visual.gd"))
	visual.add_child((load("res://assets/models/%s.glb" % file) as PackedScene).instantiate())
	stage.add_child(visual)
	visual.position = where
	visual.rotation.y = yaw
	if weapon != "":
		visual.call("hold", load("res://assets/models/%s.glb" % weapon), rarity)
		visual.call("wear", rarity)
	var player: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0]
	player.play(clip)
	player.seek(time, true)
	player.pause()
