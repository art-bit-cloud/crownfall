extends SceneTree
## Makes ready the pieces of the open world that came from Meshy (art/meshy/world/*.glb): the picture of each one and the relief drawn from it.
## tools/build_world.gd takes the shapes from the same files, with mesh().
## Usage: godot --headless --path . -s res://tools/world_props.gd, and then --import

const FROM: String = "res://art/meshy/world/"
const TO: String = "res://assets/textures/map/"
## How long the biggest side is, in metres, and the most the relief of the picture stands out.
const SIZES: Dictionary[String, float] = {"log": 5.0, "stump": 2.1, "snag": 6.6, "rock": 1.0}
const BUMPS: Dictionary[String, float] = {"log": 9.0, "stump": 9.0, "snag": 9.0, "rock": 7.0}


func _initialize() -> void:
	for kind: String in SIZES:
		var picture: Image = _picture(kind)
		picture.save_png(TO + "prop_%s.png" % kind)
		var relief: Image = picture.duplicate()
		relief.convert(Image.FORMAT_RGBA8)
		relief.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
		relief.bump_map_to_normal_map(BUMPS[kind])
		relief.save_png(TO + "prop_%s_normal.png" % kind)
		var shape: ArrayMesh = mesh(kind)
		print("PROP ", kind, " ", picture.get_size(), " ", shape.get_aabb(), " ", shape.surface_get_array_index_len(0) / 3, " triangles")
	quit()


static func _open(kind: String) -> MeshInstance3D:
	var file: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	if file.append_from_file(FROM + kind + ".glb", state) != OK:
		push_error("no " + FROM + kind + ".glb")
	var room: Node = file.generate_scene(state)
	var found: MeshInstance3D = room if room is MeshInstance3D else room.find_children("*", "MeshInstance3D", true, false)[0]
	return found


static func _picture(kind: String) -> Image:
	var skin: BaseMaterial3D = _open(kind).mesh.surface_get_material(0)
	var image: Image = skin.albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGB8)
	return image


## In metres, standing on the ground, with simpler shapes for the distance. It has no material yet.
static func mesh(kind: String) -> ArrayMesh:
	var from: Array = _open(kind).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var box: AABB = AABB(points[0], Vector3.ZERO)
	for p: Vector3 in points:
		box = box.expand(p)
	var share: float = SIZES[kind] / box.get_longest_axis_size()
	var foot: Vector3 = Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i: int in points.size():
		points[i] = (points[i] - foot) * share
	from[Mesh.ARRAY_VERTEX] = points
	var tool: SurfaceTool = SurfaceTool.new()
	tool.create_from_arrays(from)
	tool.generate_tangents()
	var work: ImporterMesh = ImporterMesh.new()
	work.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	work.generate_lods(60.0, 25.0, [])
	return work.get_mesh()
