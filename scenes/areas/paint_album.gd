class_name PaintAlbum
extends RefCounted
## Every way of painting of who fights, of what they wear and of their blows (the .gdshader files), shown once behind the curtain of the title, and the bodies of all classes.
## The card makes its program for each one here. Before it, whatever no place had shown in its rehearsal was made in the middle of the match.
## They stay in the memory until the game closes: one that leaves would have to be made again.

const FOLDERS: Array[String] = ["res://scenes/", "res://assets/"]
## The test rooms, and the scenery: each place shows its own when it is unveiled (Rehearsal).
const LEFT_OUT: Array[String] = ["res://scenes/lab/", "res://scenes/areas/"]
## Shapes in each picture.
const STEP: int = 8
const AWAY: float = 3.0
const SIZE: float = 0.02

static var _shaders: Array[Shader] = []
static var _is_open: bool = false


## told: called with what is done, from 0 to 1.
static func open(arena: Arena, told: Callable) -> void:
	var tree: SceneTree = arena.get_tree()
	var eye: Camera3D = arena.get_viewport().get_camera_3d()
	if _is_open or eye == null or DisplayServer.get_name() == "headless":
		return
	_is_open = true
	var files: PackedStringArray = []
	for folder: String in FOLDERS:
		_find(folder, files)
	for file: String in files:
		ResourceLoader.load_threaded_request(file, "Shader")
	var page: Node3D = Node3D.new()
	arena.add_child(page)
	page.global_transform = Transform3D(eye.global_basis, eye.global_position - eye.global_basis.z * AWAY)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * SIZE
	var grains: MultiMesh = MultiMesh.new()
	# as the particles are
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.use_colors = true
	grains.use_custom_data = true
	grains.mesh = quad
	grains.instance_count = 1
	grains.set_instance_transform(0, Transform3D.IDENTITY)
	for i: int in files.size():
		var shader: Shader = ResourceLoader.load_threaded_get(files[i]) as Shader
		if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
			continue
		_shaders.append(shader)
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = shader
		var one: MeshInstance3D = MeshInstance3D.new()
		one.mesh = quad
		var many: MultiMeshInstance3D = MultiMeshInstance3D.new()
		many.multimesh = grains
		for shape: GeometryInstance3D in [one, many] as Array[GeometryInstance3D]:
			shape.material_override = paint
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# some of them move the shape to another place
			shape.extra_cull_margin = 100.0
			page.add_child(shape)
		if i % STEP == STEP - 1:
			told.call(0.7 * i / files.size())
			await tree.process_frame
	await _bodies(arena, page, told)
	for i: int in 3:
		await tree.process_frame
	page.queue_free()


## The choice of class and the photo of the group show all of them.
static func _bodies(arena: Arena, page: Node3D, told: Callable) -> void:
	for i: int in Session.CLASSES.size():
		var friend: PhotoFriend = PhotoFriend.make(Session.CLASSES[i], 0)
		page.add_child(friend)
		friend.position = Vector3(0.0, -1.0, 0.0)
		for frame: int in 2:
			await arena.get_tree().process_frame
		friend.queue_free()
		told.call(0.7 + 0.3 * (i + 1) / Session.CLASSES.size())


static func _find(folder: String, files: PackedStringArray) -> void:
	if folder in LEFT_OUT:
		return
	for entry: String in ResourceLoader.list_directory(folder):
		if entry.ends_with("/"):
			_find(folder + entry, files)
		elif entry.ends_with(".gdshader"):
			files.append(folder + entry)
