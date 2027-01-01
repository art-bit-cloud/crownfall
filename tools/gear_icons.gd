extends SceneTree
## Draws the icon of each equipment from its own model.
## Usage: godot --path . --windowed --resolution 320x320 -s res://tools/gear_icons.gd [-- word of the names]

const SIZE: int = 512


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for file: String in DirAccess.get_files_at("res://scenes/gear"):
		var words: PackedStringArray = OS.get_cmdline_user_args()
		if file.get_extension() == "tscn" and (words.is_empty() or words[0] in file):
			await _draw(file.get_basename())
	quit()


func _draw(id: String) -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i.ONE * SIZE
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var model: Node3D = (load("res://scenes/gear/%s.tscn" % id) as PackedScene).instantiate()
	var pivot: Node3D = Node3D.new()
	view.add_child(pivot)
	pivot.add_child(model)
	var left: Node3D = model.get_node_or_null(^"Left")
	if id.begins_with("wings"):
		pivot.rotation_degrees = Vector3(6.0, 14.0, 0.0)
	elif id == "mage_hat":
		pivot.rotation_degrees = Vector3(14.0, 200.0, 0.0)
	elif id.begins_with("mantle"):
		pivot.rotation_degrees = Vector3(12.0, 200.0, 0.0)
	elif id == "jester_mask":
		pivot.rotation_degrees = Vector3(4.0, 200.0, 0.0)
	elif id.ends_with("fists"):
		pivot.rotation_degrees = Vector3(0.0, 40.0, 0.0)
		(model.get_node(^"Right") as Node3D).position.x = 0.15
		(model.get_node(^"Left") as Node3D).position.x = -0.15
		pivot.basis = Basis(Vector3.BACK, PI) * pivot.basis
	else:
		# the side of the blade to the camera and the point to the corner
		pivot.basis = Basis(Vector3.BACK, 0.75) * Basis(Vector3.UP, 0.25) * Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
		if left != null:
			left.visible = false
	var box: AABB
	var first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		for corner: int in 8:
			var point: Vector3 = mesh.global_transform * mesh.get_aabb().get_endpoint(corner)
			box = AABB(point, Vector3.ZERO) if first else box.expand(point)
			first = false
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(box.size.x, box.size.y) * 1.04
	view.add_child(camera)
	camera.position = box.get_center() + Vector3.BACK * 5.0
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.95)
	world.environment.ambient_light_energy = 0.9
	view.add_child(world)
	for light: Array in [[Vector3(-35, -40, 0), Color(1.0, 0.92, 0.8), 2.6], [Vector3(-10, 130, 0), Color(0.6, 0.75, 1.0), 2.2]]:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2] * (0.5 if id == "jester_mask" else 1.0)
		view.add_child(sun)
	for i: int in 6:
		await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	var used: Rect2i = image.get_used_rect()
	var side: int = maxi(used.size.x, used.size.y) + 16
	var square: Image = Image.create(side, side, false, image.get_format())
	square.blit_rect(image, used, (Vector2i.ONE * side - used.size) / 2)
	square.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	square.save_png("res://assets/icons/gear/%s.png" % id)
	view.queue_free()
