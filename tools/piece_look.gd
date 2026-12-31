extends Node
## The warrior with the helm and the gloves of one set and the chest of another: every joint of the pieces in nine pictures.
## Usage: tools/film.sh -- piece_look [male | female] [clip]     Pictures: build/captures/pieces_<sex>_<clip>.png, helm and gloves by row, chest by column

const SIDE: Vector2i = Vector2i(480, 620)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var sex: StringName = StringName(words[1]) if words.size() > 1 else BodyLook.MALE
	var clip: StringName = StringName(words[2]) if words.size() > 2 else &"relax"
	var sheet: Image = Image.create(SIDE.x * 6, SIDE.y * 3, false, Image.FORMAT_RGBA8)
	for other: int in 3:
		for chest: int in 3:
			for turn: int in 2:
				var shot: Image = await _shot(sex, clip, other, chest, [0.45, 2.7][turn])
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, SIDE), Vector2i(chest * 2 + turn, other) * SIDE)
	sheet.save_png("res://build/captures/pieces_%s_%s.png" % [sex, clip])
	get_tree().quit()


func _shot(sex: StringName, clip: StringName, other: int, chest: int, turn: float) -> Image:
	var view: SubViewport = SubViewport.new()
	view.size = SIDE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.34, 0.37, 0.42)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.95)
	world.environment.ambient_light_energy = 1.1
	view.add_child(world)
	for light: Array in [[Vector3(-35, -40, 0), 2.6], [Vector3(-10, 130, 0), 1.8]]:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		view.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.35
	camera.position = Vector3(0.0, 1.32, 5.0)
	view.add_child(camera)
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = Session.CLASSES[0].model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	view.add_child(visual)
	visual.take_look(BodyLook.make(sex, BodyLook.HAIRS[0], true))
	visual.wear(0, ItemData.SET_LOOKS[chest], ItemData.SET_LOOKS[other], ItemData.SET_LOOKS[other])
	visual.play(clip)
	visual.rotation.y = PI + turn
	for i: int in 24:
		await get_tree().physics_frame
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	view.queue_free()
	return image
