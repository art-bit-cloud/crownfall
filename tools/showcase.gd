extends SceneTree
## Saves a picture of every model to build/captures/showcase.png.
## Usage: godot --path . --windowed --resolution 1920x1080 -s res://tools/showcase.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var stage: Node3D = Node3D.new()
	root.add_child(stage)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.13, 0.14, 0.17)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.68, 0.85)
	world.environment.ambient_light_energy = 0.55
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment.glow_enabled = true
	stage.add_child(world)
	for setup: Array in [[Vector3(-40, 150, 0), 1.3, true], [Vector3(-20, -30, 0), 0.5, false]]:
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
	camera.look_at_from_position(Vector3(0.0, 1.7, -9.0), Vector3(0.0, 1.0, 0.0))
	_character(stage, "hero", Vector3(2.7, 0, 0), 0.35, &"idle", 0.0, "sword_balanced")
	_character(stage, "hero", Vector3(1.2, 0, 0.3), 2.6, &"attack_1", 0.13, "sword_legendary")
	_character(stage, "skeleton", Vector3(-0.4, 0, 0), 0.2, &"idle", 0.0, "")
	_character(stage, "skeleton", Vector3(-1.9, 0, 0.2), -0.5, &"attack", 0.5, "")
	var x: float = 2.6
	for item: String in ["sword_light", "sword_balanced", "sword_broad", "sword_legendary"]:
		var sword: Node3D = _model(stage, item, Vector3(x, 0.15, -2.2))
		sword.rotation_degrees = Vector3(12, 100, 0)
		x -= 0.95
	_model(stage, "armor", Vector3(-1.35, 0.25, -2.2))
	_model(stage, "amulet", Vector3(-1.95, 0.28, -2.2))
	_model(stage, "coin", Vector3(-2.4, 0.16, -2.2))
	_model(stage, "orb", Vector3(-2.75, 0.16, -2.2))
	for i: int in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/showcase.png")
	quit()


func _model(stage: Node3D, file: String, where: Vector3) -> Node3D:
	var model: Node3D = (load("res://assets/models/%s.glb" % file) as PackedScene).instantiate()
	stage.add_child(model)
	model.position = where
	return model


func _character(stage: Node3D, file: String, where: Vector3, yaw: float, clip: StringName, time: float, weapon: String) -> void:
	var visual: Node3D = Node3D.new()
	visual.set_script(load("res://scenes/components/character_visual.gd"))
	visual.add_child((load("res://assets/models/%s.glb" % file) as PackedScene).instantiate())
	stage.add_child(visual)
	visual.position = where
	visual.rotation.y = yaw
	if weapon != "":
		visual.call("hold", load("res://assets/models/%s.glb" % weapon))
	var player: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0]
	player.play(clip)
	player.seek(time, true)
	player.pause()
