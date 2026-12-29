extends SceneTree
## Builds the world of the kingdom from art/map/out: ground, collision, pieces, lights and navigation.
## Order: make_ground.py, nature.py, pieces.py and place.py (Blender), then this.
## Usage: godot --headless --path . -s res://tools/build_map.gd

const RAW: String = "res://art/map/out/"
const OUT: String = "res://assets/map/"
const MODELS: String = "res://assets/models/map/"
const TEXTURES: String = "res://assets/textures/map/"
const SHADERS: String = "res://scenes/areas/shaders/"
const LOW: Vector2 = Vector2(-80.0, -94.0)
const NEAR_COUNT: int = 321
const FAR_COUNT: int = 101
const CHUNK: int = 40
const CAMERA_LAYER: int = 64
const WALL_HEIGHT: float = 4.0
const WALL_THICKNESS: float = 0.8

## Color of each piece: saturation, moss, metal. The others use the first line.
const LOOKS: Dictionary = {
	"": [0.42, 0.0, 0.0],
	"rock_moss_set_01": [0.30, 0.55, 0.0], "rock_moss_set_02": [0.30, 0.45, 0.0],
	"namaqualand_cliff_01": [0.12, 0.65, 0.0], "rock_face_01": [0.16, 0.6, 0.0], "rock_face_02": [0.16, 0.6, 0.0],
	"dead_tree_trunk_02": [0.35, 0.5, 0.0], "tree_stump_01": [0.35, 0.4, 0.0], "tree_stump_02": [0.35, 0.4, 0.0],
	"throne": [0.95, 0.0, 1.0], "gate": [0.95, 0.0, 0.0], "mausoleum": [0.7, 0.25, 0.0], "graves": [0.6, 0.15, 0.0],
	"colossus": [0.5, 0.2, 0.0], "arch": [0.5, 0.25, 0.0], "treasure_chest": [0.45, 0.0, 1.0], "kite_shield": [0.6, 0.0, 1.0],
	"gothic_statue": [0.2, 0.35, 0.0], "pillar": [0.55, 0.3, 0.0], "wall": [0.5, 0.3, 0.0], "statue": [0.6, 0.15, 0.0],
	"rubble": [0.5, 0.2, 0.0], "castle": [0.6, 0.0, 0.0], "brazier": [0.9, 0.0, 1.0], "candles": [0.9, 0.0, 0.0],
}
## How far each piece is drawn, in meters. The others are always drawn.
const REACH: Dictionary = {
	"fern_02": 38.0, "shrub_02": 48.0, "dry_branches_medium_01": 30.0, "wooden_stool_01": 40.0, "wooden_bucket_01": 35.0,
	"rusted_spade_01": 35.0, "kite_shield": 40.0, "candles": 45.0, "wooden_lantern_01": 50.0, "wooden_crate_01": 60.0,
	"wooden_crate_02": 60.0, "wine_barrel_01": 60.0, "treasure_chest": 60.0, "tree_stump_01": 60.0, "tree_stump_02": 60.0, "dead_tree_trunk": 50.0,
}
## Big things that push the camera instead of opening up in front of it.
const SOLID_LOOK: Array[String] = ["wall", "gate", "mausoleum", "castle", "namaqualand_cliff_01", "rock_face_01", "rock_face_02", "throne"]
const NO_SHADOW: Array[String] = ["fern_02", "dry_branches_medium_01", "rusted_spade_01", "wooden_bucket_01"]

var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var _world: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for folder: String in ["meshes", "materials", "ground"]:
		DirAccess.make_dir_recursive_absolute(OUT + folder)
	_world = Node3D.new()
	_world.name = "KingdomWorld"
	root.add_child(_world)
	_make_materials()
	_ground()
	_collision()
	_pieces()
	_grass()
	_abyss()
	await physics_frame
	await _navigation()
	_own(_world)
	var packed: PackedScene = PackedScene.new()
	packed.pack(_world)
	var result: Error = ResourceSaver.save(packed, OUT + "kingdom_world.scn", ResourceSaver.FLAG_COMPRESS)
	print("MAP_DONE %d, %d nodes" % [result, _world.find_children("*", "", true, false).size()])
	quit()


func _own(node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = _world
		_own(child)


func _folder(title: String, parent: Node = null) -> Node3D:
	var node: Node3D = Node3D.new()
	node.name = title
	(parent if parent != null else _world).add_child(node)
	return node


func _shader(title: String, shader: String, values: Dictionary) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SHADERS + shader + ".gdshader")
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	var path: String = OUT + "materials/" + title + ".tres"
	ResourceSaver.save(material, path)
	material.take_over_path(path)
	_materials[title] = material
	return material


func _image(title: String) -> Texture2D:
	return load(TEXTURES + title + ".png")


func _make_materials() -> void:
	var ground: Dictionary = {"masks": _image("ground_masks")}
	var layers: Dictionary = {"leaves": "forest_leaves_03", "mud": "mud_forest", "dirt": "brown_mud_02", "path": "grey_stone_path", "slab": "cobblestone_floor_07"}
	for layer: String in layers:
		for half: String in ["_a", "_b"]:
			ground[layer + half] = _image(layers[layer] + half)
	_shader("ground", "ground", ground)
	ground["is_far"] = true
	_shader("ground_far", "ground", ground)
	_shader("stone", "stone", {"map_a": _image("rock_wall_08_a"), "map_b": _image("rock_wall_08_b"), "moss": 0.45})
	_shader("bark", "stone", {"map_a": _image("bark_willow_02_a"), "map_b": _image("bark_willow_02_b"), "uses_uv": true, "moss": 0.35, "saturation": 0.35, "tint": Vector3(0.52, 0.56, 0.62)})
	_shader("wood", "stone", {"map_a": _image("medieval_wood_a"), "map_b": _image("medieval_wood_b"), "uses_uv": true, "moss": 0.0, "tint": Vector3(0.7, 0.66, 0.62)})
	_shader("needles", "leaf", {"color_map": _image("needles"), "wind": 0.05, "saturation": 0.8, "tint": Vector3(1.0, 1.1, 1.12)})
	_shader("cloth", "leaf", {"color_map": _image("banner"), "hangs": true, "wind": 0.16, "saturation": 1.0, "tint": Vector3(1.0, 1.0, 1.0), "glow_through": 0.2})
	_shader("grass", "grass", {})
	_shader("mist", "mist", {})
	_shader("abyss", "abyss", {})
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = Color(0.07, 0.072, 0.08)
	iron.metallic = 0.8
	iron.roughness = 0.55
	_plain("iron", iron)
	_shader("canvas", "canvas", {})


func _plain(title: String, material: Material) -> void:
	var path: String = OUT + "materials/" + title + ".tres"
	ResourceSaver.save(material, path)
	material.take_over_path(path)
	_materials[title] = material


## Mesh of a piece with the materials of the game, saved once.
func _mesh(piece: String, part: String) -> Array:
	var key: String = piece + ("_" + part if part != "" else "")
	if _meshes.has(key):
		return _meshes[key]
	# made by tools/build_props.gd, with its fire
	if piece == "brazier":
		_meshes[key] = [[load(OUT + "meshes/brazier.res"), Transform3D.IDENTITY, null], [load(OUT + "meshes/brazier1.res"), Transform3D.IDENTITY, null]]
		return _meshes[key]
	var is_new: bool = ResourceLoader.exists(MODELS + piece + ".glb")
	var scene: Node = (load((MODELS if is_new else "res://assets/models/") + piece + ".glb") as PackedScene).instantiate()
	var result: Array = []
	for found: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = found as MeshInstance3D
		if part != "" and instance.name != part:
			continue
		var mesh: ArrayMesh = instance.mesh.duplicate()
		for surface: int in mesh.get_surface_count():
			mesh.surface_set_material(surface, _dress(piece, mesh.surface_get_material(surface)))
		var path: String = OUT + "meshes/" + key + ("" if result.is_empty() else str(result.size())) + ".res"
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		mesh.take_over_path(path)
		result.append([mesh, _to_root(instance), null])
	if result.is_empty():
		push_error("no mesh for " + key)
	scene.free()
	_meshes[key] = result
	return result


func _to_root(node: Node3D) -> Transform3D:
	var total: Transform3D = node.transform
	var parent: Node = node.get_parent()
	while parent is Node3D:
		total = (parent as Node3D).transform * total
		parent = parent.get_parent()
	return total


func _dress(piece: String, source: Material) -> Material:
	if _materials.has(source.resource_name):
		return _materials[source.resource_name]
	var title: String = piece + "_" + source.resource_name.validate_filename().left(24)
	if _materials.has(title):
		return _materials[title]
	var old: BaseMaterial3D = source as BaseMaterial3D
	var look: Array = LOOKS.get(piece, LOOKS[""])
	if old.albedo_texture == null or old.emission_enabled:
		return old
	if old.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return _shader(title, "leaf", {"color_map": old.albedo_texture, "wind": 0.10, "saturation": 0.5,
				"tint": Vector3(0.40, 0.46, 0.37) if piece in ["fern_02", "shrub_02"] else Vector3(0.72, 0.80, 0.86)})
	return _shader(title, "prop", {"color_map": old.albedo_texture, "normal_map": old.normal_texture, "orm_map": old.roughness_texture,
			"saturation": look[0], "moss": look[1], "metal": look[2], "opens": piece not in SOLID_LOOK, "glow": 1.0 if piece == "wooden_lantern_01" else 0.0})


func _heights(file: String) -> PackedFloat32Array:
	return FileAccess.get_file_as_bytes(RAW + file).to_float32_array()


func _surface(heights: PackedFloat32Array, count: int, low: Vector2, step: float, from: Vector2i, size: Vector2i, skip: Rect2 = Rect2()) -> ArrayMesh:
	var at: Callable = func(i: int, j: int) -> float: return heights[clampi(j, 0, count - 1) * count + clampi(i, 0, count - 1)]
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var faces: PackedInt32Array = []
	for j: int in size.y + 1:
		for i: int in size.x + 1:
			var a: int = from.x + i
			var b: int = from.y + j
			points.append(Vector3(low.x + a * step, at.call(a, b), low.y + b * step))
			normals.append(Vector3(at.call(a - 1, b) - at.call(a + 1, b), 2.0 * step, at.call(a, b - 1) - at.call(a, b + 1)).normalized())
	var row: int = size.x + 1
	for j: int in size.y:
		for i: int in size.x:
			var k: int = j * row + i
			var middle: Vector3 = (points[k] + points[k + row + 1]) * 0.5
			if skip.has_point(Vector2(middle.x, middle.z)):
				continue
			faces.append_array([k, k + 1, k + row + 1, k, k + row + 1, k + row])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	var importer: ImporterMesh = ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(25.0, 60.0, [])
	return importer.get_mesh()


func _ground() -> void:
	var folder: Node3D = _folder("Ground")
	var near: PackedFloat32Array = _heights("near.f32")
	var chunks: int = (NEAR_COUNT - 1) / CHUNK
	for j: int in chunks:
		for i: int in chunks:
			var mesh: ArrayMesh = _surface(near, NEAR_COUNT, LOW, 0.5, Vector2i(i, j) * CHUNK, Vector2i(CHUNK, CHUNK))
			_ground_piece(folder, mesh, "chunk_%d_%d" % [i, j], "ground")
	var far: ArrayMesh = _surface(_heights("far.f32"), FAR_COUNT, Vector2(-200.0, -214.0), 4.0, Vector2i.ZERO, Vector2i(FAR_COUNT - 1, FAR_COUNT - 1), Rect2(LOW, Vector2(160.0, 160.0)).grow(-4.1))
	_ground_piece(folder, far, "far", "ground_far")


func _ground_piece(folder: Node3D, mesh: ArrayMesh, title: String, material: String) -> void:
	mesh.surface_set_material(0, _materials[material])
	var path: String = OUT + "ground/" + title + ".res"
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = title
	instance.mesh = mesh
	folder.add_child(instance)


func _body(title: String, layer: int, parent: Node) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = title
	body.collision_layer = layer
	body.collision_mask = 0
	parent.add_child(body)
	return body


func _collision() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + "collision.json"))
	var region: NavigationRegion3D = NavigationRegion3D.new()
	region.name = "Navigation"
	_world.add_child(region)
	var floor_faces: PackedVector3Array = []
	for face: Array in data["floor"]:
		for k: int in 3:
			floor_faces.append(Vector3(face[k * 3], face[k * 3 + 1], face[k * 3 + 2]))
	_mesh_shape(_body("Floor", 1, region), floor_faces)
	# Invisible walls along the border, thick to the outside: a crowd could push the hero through a thin one.
	# The camera goes over them.
	var border: StaticBody3D = _body("Border", 1, region)
	for line: Array in data["walls"]:
		var a: Vector3 = Vector3(line[0], 0.0, line[1])
		var b: Vector3 = Vector3(line[2], 0.0, line[3])
		var along: Vector3 = (b - a).normalized()
		var out: Vector3 = Vector3(along.z, 0.0, -along.x)
		var wall: BoxShape3D = BoxShape3D.new()
		wall.size = Vector3(a.distance_to(b) + 0.04, WALL_HEIGHT + 4.0, WALL_THICKNESS)
		var piece: CollisionShape3D = CollisionShape3D.new()
		piece.shape = wall
		piece.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), (a + b) * 0.5 + out * WALL_THICKNESS * 0.5 + Vector3.UP * (WALL_HEIGHT * 0.5 + 1.0))
		border.add_child(piece)
	var solids: Array = JSON.parse_string(FileAccess.get_file_as_string(RAW + "pieces.json"))["solids"]
	var near_things: StaticBody3D = _body("Solids", 1, region)
	var tall_things: StaticBody3D = _body("TallSolids", 1 | CAMERA_LAYER, region)
	for solid: Array in solids:
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(solid[3], solid[4], solid[5])
		shape.shape = box
		shape.position = Vector3(solid[0], solid[1] + solid[4] * 0.5, solid[2])
		shape.rotation_degrees.y = solid[6]
		(tall_things if int(solid[7]) == 1 else near_things).add_child(shape)
	# The relief itself, only for the camera.
	var heights: PackedFloat32Array = _heights("near.f32")
	var map: HeightMapShape3D = HeightMapShape3D.new()
	var count: int = (NEAR_COUNT - 1) / 2 + 1
	map.map_width = count
	map.map_depth = count
	var rough: PackedFloat32Array = []
	for j: int in count:
		for i: int in count:
			rough.append(heights[j * 2 * NEAR_COUNT + i * 2])
	map.map_data = rough
	var relief: CollisionShape3D = CollisionShape3D.new()
	relief.shape = map
	relief.position = Vector3(0.0, 0.0, LOW.y + 80.0)
	_body("Relief", CAMERA_LAYER, _world).add_child(relief)


func _mesh_shape(body: StaticBody3D, faces: PackedVector3Array) -> void:
	var mesh: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	mesh.set_faces(faces)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = mesh
	body.add_child(shape)


func _pieces() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + "pieces.json"))
	var folder: Node3D = _folder("Pieces")
	for entry: Array in data["pieces"]:
		var piece: String = entry[0]
		var spin: Basis = Basis.from_euler(Vector3(deg_to_rad(entry[7]), deg_to_rad(entry[5]), deg_to_rad(entry[8])))
		var place: Transform3D = Transform3D(spin.scaled(Vector3.ONE * float(entry[6])), Vector3(entry[2], entry[3], entry[4]))
		# The doors move: they stay apart, with a name.
		for part: Array in _mesh(piece, entry[1]):
			var instance: MeshInstance3D = _instance(folder, part, place, piece)
			if piece == "brazier" or piece == "stone_fire_pit":
				instance.add_to_group(&"fires", true)
		if piece == "gate":
			# The boxes of the towers leave the arch free: the camera also needs the real stone.
			var frame: Array = _mesh("gate", "frame")[0]
			var faces: PackedVector3Array = place * ((frame[1] as Transform3D) * (frame[0] as Mesh).get_faces())
			_mesh_shape(_body("GateStone", CAMERA_LAYER, _world), faces)
			var door: MeshInstance3D = _instance(_world, _mesh("gate", "door")[0], place, piece)
			door.name = "BossDoor" if float(entry[2]) < -6.0 else "StairsDoor"
	var lights: Node3D = _folder("Lights")
	for entry: Array in data["lights"]:
		var light: OmniLight3D = OmniLight3D.new()
		light.position = Vector3(entry[0], entry[1], entry[2])
		light.omni_range = entry[3]
		light.light_energy = entry[4]
		light.light_color = Color(1.0, 0.76, 0.48)
		light.omni_attenuation = 1.3
		light.distance_fade_enabled = true
		light.distance_fade_begin = 34.0
		light.distance_fade_length = 10.0
		light.light_volumetric_fog_energy = 1.4
		lights.add_child(light)
		if int(entry[5]) > 0:
			light.add_to_group(&"flicker", true)
		if int(entry[5]) == 2:
			light.name = "Bonfire"


func _instance(parent: Node, part: Array, place: Transform3D, piece: String) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = part[0]
	instance.transform = place * (part[1] as Transform3D)
	if part[2] != null:
		instance.material_override = part[2]
	if REACH.has(piece):
		instance.visibility_range_end = REACH[piece]
		instance.visibility_range_end_margin = 4.0
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if piece in NO_SHADOW:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


## Grass in blocks of 12 m, so that the ones out of sight cost nothing.
func _grass() -> void:
	var data: PackedFloat32Array = _heights("grass.f32")
	var blocks: Dictionary = {}
	for k: int in data.size() / 6:
		var x: float = data[k * 6]
		var z: float = data[k * 6 + 2]
		var key: Vector3i = Vector3i(floori(x / 12.0), floori(z / 12.0), int(data[k * 6 + 5]))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(k)
	var folder: Node3D = _folder("Grass")
	for key: Vector3i in blocks:
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _mesh("grass", ["a", "b", "c"][key.z])[0][0]
		var ids: Array = blocks[key]
		multi.instance_count = ids.size()
		# The whole buffer at once: without a screen Godot does not keep one transform at a time.
		var buffer: PackedFloat32Array = []
		var center: Vector3 = Vector3(key.x * 12.0 + 6.0, data[int(ids[0]) * 6 + 1], key.y * 12.0 + 6.0)
		for i: int in ids.size():
			var k: int = int(ids[i]) * 6
			var spin: Basis = Basis(Vector3.UP, data[k + 3]).scaled(Vector3.ONE * data[k + 4])
			var at: Vector3 = Vector3(data[k], data[k + 1], data[k + 2]) - center
			for row: int in 3:
				buffer.append_array([spin.x[row], spin.y[row], spin.z[row], at[row]])
		multi.buffer = buffer
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.multimesh = multi
		instance.custom_aabb = AABB(Vector3(-7.0, -4.0, -7.0), Vector3(14.0, 9.0, 14.0))
		instance.position = center
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.visibility_range_end = 46.0
		instance.visibility_range_end_margin = 6.0
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		folder.add_child(instance)


func _abyss() -> void:
	for level: int in 3:
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(44.0, 90.0)
		plane.material = _materials["abyss"]
		var fog: MeshInstance3D = MeshInstance3D.new()
		fog.name = "Abyss%d" % level
		fog.mesh = plane
		fog.position = Vector3(16.0, [-10.5, -7.5, -4.8][level], -50.0)
		fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(fog)


func _navigation() -> void:
	var region: NavigationRegion3D = _world.get_node("Navigation")
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.agent_height = 1.75
	mesh.agent_radius = 0.75
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 30.0
	mesh.region_min_size = 24.0
	region.navigation_mesh = mesh
	region.bake_navigation_mesh(false)
	await physics_frame
	# The tops of boxes are islands: nobody may be sent there.
	var points: PackedVector3Array = mesh.get_vertices()
	var highest: float = -INF
	for point: Vector3 in points:
		highest = maxf(highest, point.y)
	print("NAVIGATION %d points, %d polygons, highest %.2f" % [points.size(), mesh.get_polygon_count(), highest])
	ResourceSaver.save(mesh, OUT + "navigation.res")
	mesh.take_over_path(OUT + "navigation.res")
