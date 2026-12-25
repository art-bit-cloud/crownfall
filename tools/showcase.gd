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
	camera.look_at_from_position(Vector3(0.0, 1.9, -9.0), Vector3(0.0, 1.0, 0.0))
	var swords: Array[String] = ["sword_balanced", "sword_light", "sword_broad", "sword_legendary"]
	for rarity: int in 4:
		_character(stage, "hero", Vector3(3.3 - 1.75 * rarity, 0, 0), 0.25, &"idle", 0.0, swords[rarity], rarity)
	_character(stage, "skeleton", Vector3(-3.6, 0, 0.1), -0.35, &"idle", 0.0, "", 0)
	var x: float = 3.1
	for rarity: int in 4:
		var sword: Node3D = _model(stage, swords[rarity], Vector3(x, 0.25, -2.3), rarity)
		sword.rotation_degrees = Vector3(0, 90, 0)
		x -= 1.3
	_model(stage, "armor", Vector3(-1.75, 0.27, -2.3), 1)
	_model(stage, "amulet", Vector3(-2.4, 0.36, -2.3), 2)
	_model(stage, "coin", Vector3(-2.8, 0.16, -2.3))
	_model(stage, "orb", Vector3(-3.1, 0.16, -2.3))
	for i: int in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/showcase.png")
	quit()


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
