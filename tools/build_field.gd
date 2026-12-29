extends SceneTree
## Builds the open field in front of the castle: ground, collision, images for the grass, rocks, pines, castle and light.
## Order: art/sky/field_sky.py (Blender), then this. The grass itself is made by Field while the game runs.
## Usage: godot --path . --windowed --position 6000,200 --resolution 320x180 -s res://tools/build_field.gd   (without --headless: there the groves would be saved empty)

const OUT: String = "res://assets/map/field/"
const MESHES: String = "res://assets/map/meshes/"
const TEXTURES: String = "res://assets/textures/map/"
const SHADERS: String = "res://scenes/areas/shaders/"
const CAMERA_LAYER: int = 64
## Half of the side of the ground that can be walked, metres between its samples, and how many squares each piece has.
const HALF: int = 512
const STEP: int = 2
const COUNT: int = 513
const CHUNK: int = 64
## The hills beyond it.
const FAR_STEP: int = 32
const FAR_HALF: int = 4096
## The road: from the hero of the title to the gate of the castle.
const ROAD: Array[Vector2] = [Vector2(-10, 26), Vector2(-2, 9), Vector2(1, 0), Vector2(8, -22), Vector2(30, -58), Vector2(34, -98), Vector2(12, -140), Vector2(14, -186), Vector2(58, -226), Vector2(112, -240), Vector2(150, -266), Vector2(140, -298), Vector2(166, -322), Vector2(196, -344), Vector2(205, -374)]
## Where the flowers of the title are: x, z and how wide.
const TITLE_FLOWERS: Array[Vector3] = [Vector3(2.0, -0.3, 0.8), Vector3(1.5, 1.8, 0.6), Vector3(-1.75, -0.1, 0.55), Vector3(-1.3, -4.6, 0.9), Vector3(-0.7, -2.2, 0.6), Vector3(3.9, -3.2, 0.9)]
## Where the journey teaches or fights: no tree there.
const KEPT: Array[Vector2] = [Vector2(16.6, -28.4), Vector2(28.5, -55.5), Vector2(37.6, -86.0), Vector2(25.5, -114.0), Vector2(17.0, -152.0), Vector2(14.0, -181.0), Vector2(36.5, -201.0), Vector2(108.0, -235.6), Vector2(147.0, -274.0)]
const CASTLE: Vector2 = Vector2(212.0, -402.0)
const CASTLE_HIGH: float = 22.0
## The hero of the title looks over the valley.
const START_HIGH: float = 5.0
## Direction of the light, from the sun of the picture: degrees from north to the east, and above the horizon.
const SUN_AROUND: float = 112.0
const SUN_UP: float = 33.0
## Where the sun is in the panorama, in turns.
const SUN_IN_PICTURE: float = 0.896
## The picture is turned a little more than its sun asks: it brings the lit clouds to the title.
const SKY_EXTRA: float = 14.0

var _rolls: FastNoiseLite = _noise(11, 0.0046, 2)
var _bumps: FastNoiseLite = _noise(23, 0.035, 2)
var _ridges: FastNoiseLite = _noise(37, 0.0011, 3)
var _heights: PackedFloat32Array = []
var _road_at: PackedVector2Array = []
var _world: Node3D
var _materials: Dictionary = {}
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()


static func _noise(number: int, often: float, octaves: int) -> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = number
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = often
	noise.fractal_octaves = octaves
	return noise


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_chance.seed = 5
	DirAccess.make_dir_recursive_absolute(OUT)
	_world = Node3D.new()
	_world.name = "Field"
	_world.set_script(load("res://scenes/areas/field.gd"))
	root.add_child(_world)
	_draw_road()
	_measure()
	_paint_masks()
	_ground()
	_far_hills()
	_castle()
	_pines()
	_broad_trees()
	_rocks()
	_cart()
	_waystone()
	_mist()
	_light()
	_own(_world)
	var packed: PackedScene = PackedScene.new()
	packed.pack(_world)
	print("FIELD_DONE %d, %d nodes" % [ResourceSaver.save(packed, "res://scenes/areas/field.tscn"), _world.find_children("*", "", true, false).size()])
	quit()


func _own(node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = _world
		if child.scene_file_path == "":
			_own(child)


func _folder(title: String) -> Node3D:
	var node: Node3D = Node3D.new()
	node.name = title
	_world.add_child(node)
	return node


func _draw_road() -> void:
	for i: int in ROAD.size() - 1:
		var before: Vector2 = ROAD[maxi(i - 1, 0)]
		var after: Vector2 = ROAD[mini(i + 2, ROAD.size() - 1)]
		var steps: int = ceili(ROAD[i].distance_to(ROAD[i + 1]) / 0.6)
		for k: int in steps:
			_road_at.append(ROAD[i].cubic_interpolate(ROAD[i + 1], before, after, float(k) / steps))


## The lay of the land, without the road.
func _raw(p: Vector2) -> float:
	var from_start: float = p.length()
	var high: float = _rolls.get_noise_2dv(p) * 9.0 + _bumps.get_noise_2dv(p) * 0.35
	# low ground to the west, where the mist stays
	high -= 9.0 * smoothstep(-20.0, -190.0, p.x) * smoothstep(40.0, -120.0, p.y)
	high = lerpf(START_HIGH - 0.016 * from_start * smoothstep(4.0, 40.0, from_start), high, smoothstep(30.0, 260.0, from_start))
	var from_castle: float = p.distance_to(CASTLE)
	var hill: float = 1.0 - smoothstep(34.0, 175.0, from_castle)
	high = lerpf(high, CASTLE_HIGH, hill)
	# mountains around everything, higher to the north
	var away: float = from_start
	if away > 480.0:
		var ridge: float = pow(1.0 - absf(_ridges.get_noise_2dv(p)), 1.8)
		var north: float = 0.6 + 0.4 * smoothstep(0.35, -0.65, p.y / away)
		high += smoothstep(900.0, 3000.0, away) * (30.0 + 235.0 * ridge) * north
		high += smoothstep(480.0, 1000.0, away) * (_rolls.get_noise_2dv(p * 0.5 + Vector2(900, 0)) * 34.0 + 8.0)
	return high


func _measure() -> void:
	_heights.resize(COUNT * COUNT)
	for z: int in COUNT:
		for x: int in COUNT:
			_heights[z * COUNT + x] = _raw(Vector2(x * STEP - HALF, z * STEP - HALF))
	# the road is level from side to side, and a little lower than the field
	var share: PackedFloat32Array = []
	share.resize(COUNT * COUNT)
	var flat: PackedFloat32Array = _heights.duplicate()
	for p: Vector2 in _road_at:
		var middle: float = _raw(p) - 0.10
		for z: int in range(floori((p.y - 7.0 + HALF) / STEP), ceili((p.y + 7.0 + HALF) / STEP) + 1):
			for x: int in range(floori((p.x - 7.0 + HALF) / STEP), ceili((p.x + 7.0 + HALF) / STEP) + 1):
				var near: float = 1.0 - smoothstep(2.2, 7.0, p.distance_to(Vector2(x * STEP - HALF, z * STEP - HALF)))
				if near > share[z * COUNT + x]:
					share[z * COUNT + x] = near
					flat[z * COUNT + x] = middle
	for i: int in _heights.size():
		_heights[i] = lerpf(_heights[i], flat[i], share[i])
	var image: Image = Image.create_from_data(COUNT, COUNT, false, Image.FORMAT_RF, _heights.to_byte_array())
	ResourceSaver.save(ImageTexture.create_from_image(image), OUT + "height.res", ResourceSaver.FLAG_COMPRESS)


func _high(p: Vector2) -> float:
	var x: float = clampf((p.x + HALF) / STEP, 0.0, COUNT - 1.001)
	var z: float = clampf((p.y + HALF) / STEP, 0.0, COUNT - 1.001)
	var i: int = int(z) * COUNT + int(x)
	return lerpf(lerpf(_heights[i], _heights[i + 1], fposmod(x, 1.0)), lerpf(_heights[i + COUNT], _heights[i + COUNT + 1], fposmod(x, 1.0)), fposmod(z, 1.0))


func _slope(p: Vector2, reach: float = 2.0) -> Vector3:
	return Vector3(_high(p - Vector2(reach, 0)) - _high(p + Vector2(reach, 0)), reach * 2.0, _high(p - Vector2(0, reach)) - _high(p + Vector2(0, reach))).normalized()


## One dot for each metre. r: worn by feet, g: beside the road, b: how tall the grass is, a: flowers.
func _paint_masks() -> void:
	var size: int = HALF * 2
	var near: PackedFloat32Array = []
	near.resize(size * size)
	near.fill(99.0)
	for p: Vector2 in _road_at:
		for z: int in range(maxi(floori(p.y + HALF) - 9, 0), mini(floori(p.y + HALF) + 10, size)):
			for x: int in range(maxi(floori(p.x + HALF) - 9, 0), mini(floori(p.x + HALF) + 10, size)):
				near[z * size + x] = minf(near[z * size + x], p.distance_to(Vector2(x - HALF + 0.5, z - HALF + 0.5)))
	var tall: FastNoiseLite = _noise(51, 0.03, 3)
	var bloom: FastNoiseLite = _noise(77, 0.055, 2)
	var data: PackedByteArray = []
	data.resize(size * size * 4)
	for z: int in size:
		for x: int in size:
			var p: Vector2 = Vector2(x - HALF + 0.5, z - HALF + 0.5)
			var i: int = z * size + x
			# near the start it is only a trail in the grass
			var trail: float = smoothstep(14.0, 62.0, p.length())
			var worn: float = (1.0 - smoothstep(0.7, 2.4, near[i])) * lerpf(0.34, 1.0, trail)
			# the ground where the hero stands, and the yard of the castle
			worn = maxf(worn, (1.0 - smoothstep(0.5, 2.5, (Vector2(p.x * 0.75, p.y) + Vector2(0.05, 0.1)).length() * 1.85)) * 0.95)
			worn = maxf(worn, (1.0 - smoothstep(30.0, 50.0, p.distance_to(CASTLE))) * 0.7)
			var beside: float = 1.0 - smoothstep(1.5, 7.0, near[i])
			var high: float = 0.62 + tall.get_noise_2dv(p) * 0.75
			high *= 1.0 - 0.72 * (1.0 - smoothstep(1.6, 4.6, near[i])) * lerpf(0.45, 1.0, trail)
			# around the hero of the title: tall, but not in front of him
			high = lerpf(0.88, high, smoothstep(9.0, 26.0, p.length()))
			high *= smoothstep(0.8, 3.4, Vector2(p.x, p.y if p.y < 0.0 else p.y * 0.45).length())
			# inside the walls and in the passage the grass is short and thin
			var in_castle: Vector2 = (p - CASTLE).rotated(deg_to_rad(-14.0))
			var walled: float = maxf(absf(in_castle.x) / 23.5, absf(in_castle.y) / 17.5)
			high *= maxf(smoothstep(0.98, 1.05, walled), 0.10) * lerpf(0.05, 1.0, maxf(smoothstep(2.6, 4.2, absf(in_castle.x)), smoothstep(20.0, 25.0, in_castle.y)))
			var flowers: float = smoothstep(0.24, 0.55, bloom.get_noise_2dv(p)) * (1.0 - worn) * 0.75
			# and in bunches along both sides of the road
			flowers = maxf(flowers, smoothstep(-0.02, 0.34, tall.get_noise_2dv(p * 1.7 + Vector2(300, 0))) * smoothstep(1.7, 2.8, near[i]) * (1.0 - smoothstep(4.5, 8.5, near[i])) * 0.7)
			flowers *= smoothstep(7.0, 14.0, p.length())
			for spot: Vector3 in TITLE_FLOWERS:
				flowers = maxf(flowers, 1.0 - smoothstep(spot.z * 0.4, spot.z, p.distance_to(Vector2(spot.x, spot.y))))
			# nobody planted anything where the carts turn
			flowers *= smoothstep(17.0, 24.0, maxf(absf(in_castle.x), absf(in_castle.y - 26.0)))
			data[i * 4] = int(clampf(worn, 0.0, 1.0) * 255.0)
			data[i * 4 + 1] = int(clampf(beside, 0.0, 1.0) * 255.0)
			data[i * 4 + 2] = int(clampf(high, 0.0, 1.0) * 255.0)
			data[i * 4 + 3] = int(clampf(flowers, 0.0, 1.0) * 255.0)
	var image: Image = Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	ResourceSaver.save(ImageTexture.create_from_image(image), OUT + "mask.res", ResourceSaver.FLAG_COMPRESS)


func _shader(title: String, file: String, values: Dictionary, pictures: Dictionary) -> ShaderMaterial:
	if _materials.has(title):
		return _materials[title]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SHADERS + file + ".gdshader")
	material.set_shader_parameter(&"height_map", load(OUT + "height.res"))
	material.set_shader_parameter(&"mask_map", load(OUT + "mask.res"))
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	for key: String in pictures:
		material.set_shader_parameter(key, pictures[key] if pictures[key] is Texture2D else load(pictures[key]))
	ResourceSaver.save(material, OUT + title + ".tres")
	material.take_over_path(OUT + title + ".tres")
	_materials[title] = material
	return material


func _ground_material() -> ShaderMaterial:
	return _shader("field_ground", "field_ground", {}, {
		"soil_a": TEXTURES + "forest_leaves_03_a.png", "soil_b": TEXTURES + "forest_leaves_03_b.png",
		"road_a": TEXTURES + "brown_mud_02_a.png", "road_b": TEXTURES + "brown_mud_02_b.png"})


func _ground() -> void:
	var folder: Node3D = _folder("Ground")
	var chunks: int = (COUNT - 1) / CHUNK
	for cz: int in chunks:
		for cx: int in chunks:
			var tool: SurfaceTool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for z: int in CHUNK + 1:
				for x: int in CHUNK + 1:
					var ix: int = cx * CHUNK + x
					var iz: int = cz * CHUNK + z
					var p: Vector2 = Vector2(ix * STEP - HALF, iz * STEP - HALF)
					tool.set_normal(_slope(p))
					# the rim goes down, to close the gap to the big squares of the hills
					var rim: bool = ix == 0 or iz == 0 or ix == COUNT - 1 or iz == COUNT - 1
					tool.add_vertex(Vector3(p.x, _heights[iz * COUNT + ix] - (5.0 if rim else 0.0), p.y))
			_weave(tool, CHUNK + 1, func(_x: int, _z: int) -> bool: return true)
			tool.set_material(_ground_material())
			_stand(folder, _saved(tool.commit(), "ground_%d_%d" % [cx, cz]), "Chunk_%d_%d" % [cx, cz])
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Floor"
	body.collision_layer = 1 | CAMERA_LAYER
	body.collision_mask = 0
	var shape: HeightMapShape3D = HeightMapShape3D.new()
	shape.map_width = COUNT
	shape.map_depth = COUNT
	var flat: PackedFloat32Array = _heights.duplicate()
	for i: int in flat.size():
		flat[i] /= STEP
	shape.map_data = flat
	ResourceSaver.save(shape, OUT + "floor.res", ResourceSaver.FLAG_COMPRESS)
	var solid: CollisionShape3D = CollisionShape3D.new()
	solid.shape = load(OUT + "floor.res")
	solid.scale = Vector3.ONE * STEP
	body.add_child(solid)
	_world.add_child(body)


func _weave(tool: SurfaceTool, side: int, wants: Callable) -> void:
	for z: int in side - 1:
		for x: int in side - 1:
			if not wants.call(x, z):
				continue
			var i: int = z * side + x
			for corner: int in [i, i + 1, i + side, i + 1, i + side + 1, i + side]:
				tool.add_index(corner)


func _far_hills() -> void:
	var side: int = FAR_HALF * 2 / FAR_STEP + 1
	var high: Callable = func(p: Vector2) -> float:
		return _high(p) if maxf(absf(p.x), absf(p.y)) < HALF else _raw(p)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in side:
		for x: int in side:
			var p: Vector2 = Vector2(x * FAR_STEP - FAR_HALF, z * FAR_STEP - FAR_HALF)
			var reach: float = FAR_STEP * 0.5
			tool.set_normal(Vector3(high.call(p - Vector2(reach, 0)) - high.call(p + Vector2(reach, 0)), reach * 2.0, high.call(p - Vector2(0, reach)) - high.call(p + Vector2(0, reach))).normalized())
			tool.add_vertex(Vector3(p.x, high.call(p), p.y))
	var hole: Rect2i = Rect2i((FAR_HALF - HALF) / FAR_STEP, (FAR_HALF - HALF) / FAR_STEP, HALF * 2 / FAR_STEP, HALF * 2 / FAR_STEP)
	_weave(tool, side, func(x: int, z: int) -> bool: return not hole.has_point(Vector2i(x, z)))
	tool.set_material(_ground_material())
	_stand(_world, _saved(tool.commit(), "far"), "FarHills").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _saved(mesh: Mesh, title: String) -> Mesh:
	ResourceSaver.save(mesh, OUT + title + ".res", ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(OUT + title + ".res")
	return mesh


func _stand(parent: Node, mesh: Mesh, title: String) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	parent.add_child(node)
	return node


## The daylight version of the material of a piece of the kingdom, with the same images.
func _by_day(old: Material, values: Dictionary) -> Material:
	var night: ShaderMaterial = old as ShaderMaterial
	if night == null:
		return old
	var title: String = "day_" + night.resource_path.get_file().get_basename().left(40)
	if night.shader.resource_path.ends_with("leaf.gdshader"):
		return _shader(title, "field_leaf", values, {"color_map": night.get_shader_parameter(&"color_map")})
	if night.shader.resource_path.ends_with("stone.gdshader") or night.shader.resource_path.contains("bark"):
		return night
	var pictures: Dictionary = {}
	for key: String in ["color_map", "normal_map", "orm_map", "stone_a", "stone_b"]:
		if night.get_shader_parameter(key) != null:
			pictures[key] = night.get_shader_parameter(key)
	return _shader(title, "field_thing", values, pictures)


## The castle: a gatehouse with two towers, a wall around the yard and a grey keep with one tall square tower. One work for who is near and a plain one for the hills.
func _castle() -> void:
	var folder: Node3D = _folder("Castle")
	folder.position = Vector3(CASTLE.x, CASTLE_HIGH, CASTLE.y)
	# the gate looks to where the road comes from
	folder.rotation_degrees.y = -14.0
	var stone: ShaderMaterial = _shader("field_castle", "field_castle", {}, {"wall_a": OUT + "castle_wall_a.png", "wall_b": OUT + "castle_wall_b.png",
		"cut_a": OUT + "castle_cut_a.png", "cut_b": OUT + "castle_cut_b.png", "rain_map": OUT + "castle_rain.png"})
	var hollow: StandardMaterial3D = StandardMaterial3D.new()
	hollow.albedo_color = Color(0.012, 0.013, 0.016)
	hollow.roughness = 1.0
	hollow.metallic_specular = 0.1
	hollow.cull_mode = BaseMaterial3D.CULL_DISABLED
	for fine: bool in [true, false]:
		var pieces: Dictionary[String, CastleMason] = {}
		for title: String in ["Gatehouse", "Yard", "Keep"]:
			pieces[title] = CastleMason.new(fine)
		_gatehouse(pieces["Gatehouse"])
		_yard(pieces["Yard"])
		_keep(pieces["Keep"])
		for title: String in pieces:
			var mesh: ArrayMesh = pieces[title].finish(stone, hollow)
			var count: int = 0
			for s: int in mesh.get_surface_count():
				count += mesh.surface_get_array_len(s) / 3
			print("CASTLE %s fine %s: %d triangles" % [title, fine, count])
			var node: MeshInstance3D = _stand(folder, _saved(mesh, "castle_" + title.to_lower() + ("" if fine else "_far")), title + ("" if fine else "Far"))
			if fine:
				node.visibility_range_end = 150.0
			else:
				node.visibility_range_begin = 150.0
				if title != "Gatehouse":
					var body: StaticBody3D = StaticBody3D.new()
					body.name = title + "Walls"
					body.collision_layer = 1 | CAMERA_LAYER
					body.collision_mask = 0
					var solid: CollisionShape3D = CollisionShape3D.new()
					solid.shape = mesh.create_trimesh_shape()
					body.add_child(solid)
					folder.add_child(body)
	_gate_body(folder)
	_doors(folder)
	# fire at both sides of the gate: the only thing that is still bright when the sky closes
	for side: float in [-1.0, 1.0]:
		var fire: Node3D = (load("res://scenes/props/brazier.tscn") as PackedScene).instantiate()
		fire.name = "Fire" + ("Left" if side < 0.0 else "Right")
		folder.add_child(fire)
		fire.position = Vector3(side * 4.9, 0.0, 24.6)
		fire.scale = Vector3.ONE * 1.35
		var light: OmniLight3D = fire.get_node(^"Fire")
		light.light_energy = 5.0
		light.omni_range = 15.0
		light.distance_fade_begin = 90.0
		_world.set_editable_instance(fire, true)
	var pole: MeshInstance3D = _stand(folder, CylinderMesh.new(), "Pole")
	(pole.mesh as CylinderMesh).height = 6.0
	(pole.mesh as CylinderMesh).top_radius = 0.05
	(pole.mesh as CylinderMesh).bottom_radius = 0.1
	pole.position = Vector3(-2.4, 28.0, -5.4)


const FOOT: float = -3.5
## The passage of the gate: half of its width, where the arch starts and its top.
const PASSAGE: Vector3 = Vector3(2.1, 3.7, 5.9)


func _gatehouse(work: CastleMason) -> void:
	var front: float = 19.4
	var gate: Dictionary = {"x": 2.9, "half": PASSAGE.x, "foot": FOOT, "spring": PASSAGE.y, "apex": PASSAGE.z, "deep": 5.6, "back": false, "frame": 0.5}
	var over: Array[Dictionary] = [gate]
	work.wall(Vector3(-2.9, 0, front), Vector3.RIGHT, 5.8, FOOT, 10.4, over)
	# a second ring of stones, and two narrow windows over the arch
	var ring: Dictionary = gate.duplicate()
	ring.half = 2.55
	ring.spring = 3.7
	ring.apex = 6.55
	ring.foot = 0.0
	ring.frame = 0.34
	work.frame(Vector3(0, 0, front - 0.06), Vector3.RIGHT, ring)
	work.course(Vector3(-2.9, 0, front), Vector3.RIGHT, 5.8, 7.4, Vector2(0.12, 0.2))
	work.battlements(Vector3(-2.7, 0, front), Vector3.RIGHT, 5.4, 10.4, 0.5, 0.25)
	work.lid(Vector3(-2.9, 10.56, front + 0.5), Vector3.RIGHT, 5.8, 6.1)
	var back: Array[Dictionary] = [gate.duplicate()]
	back[0].deep = 0.05
	work.wall(Vector3(2.9, 0, front - 5.6), Vector3.LEFT, 5.8, FOOT, 10.4, back)
	for side: float in [-1.0, 1.0]:
		var south: Array[Dictionary] = [CastleMason.slit(2.8, 3.4), CastleMason.window(2.8, 0.42, 8.3, 2.3)]
		var other: Array[Dictionary] = [CastleMason.slit(3.3, 4.0), CastleMason.slit(3.3, 8.6)]
		# only one opening for each stretch of a wall: the slits are pieces of the stones
		work.tower(Vector3(side * 5.6, 0, 18.2), 5.6, 6.6, FOOT, 12.6, 0.52, 0.16, [[south[1]], [other[0]] if side > 0.0 else [], [], [other[0]] if side < 0.0 else []])
		var at: Vector3 = Vector3(side * 5.6, 0, 21.5)
		work.blind_slit(at, Vector3.RIGHT, 3.4)


func _yard(work: CastleMason) -> void:
	var corners: Array[Vector3] = [Vector3(-20.5, 0, 15.5), Vector3(20.5, 0, 15.5), Vector3(20.5, 0, -14.5), Vector3(-20.5, 0, -14.5)]
	work.curtain(Vector3(-20.5, 0, 16.6), Vector3(-7.0, 0, 18.2), FOOT, 7.2, 1.7, 0.30, 3)
	work.curtain(Vector3(7.0, 0, 18.2), Vector3(20.5, 0, 16.6), FOOT, 7.2, 1.7, 0.22, 3)
	work.curtain(Vector3(21.6, 0, 15.5), Vector3(21.6, 0, -14.5), FOOT, 7.0, 1.7, 0.35, 4)
	work.curtain(Vector3(20.5, 0, -15.6), Vector3(-20.5, 0, -15.6), FOOT, 7.0, 1.7, 0.35, 4)
	work.curtain(Vector3(-21.6, 0, -14.5), Vector3(-21.6, 0, 15.5), FOOT, 7.0, 1.7, 0.30, 4)
	for i: int in 4:
		var hole: Array[Dictionary] = [CastleMason.slit(2.5, 5.6)]
		work.tower(corners[i], 5.0, 5.0, FOOT, [10.6, 9.4, 10.2, 11.2][i], 0.45, [0.18, 0.55, 0.3, 0.2][i], [hole.duplicate(true), hole.duplicate(true), hole.duplicate(true), hole.duplicate(true)])


func _keep(work: CastleMason) -> void:
	# the hall
	var windows: Array[Dictionary] = []
	for i: int in 6:
		windows.append(CastleMason.window(2.35 + i * 3.06, 0.62, 3.0, 5.6))
	var side: Array[Dictionary] = [CastleMason.window(5.0, 0.62, 4.0, 4.6)]
	work.tower(Vector3(0, 0, -4.1), 20.0, 10.0, FOOT, 11.2, 0.4, 0.15, [windows, side, [], side.duplicate(true)])
	for i: int in 5:
		work.buttress(Vector3(-6.12 + i * 3.06, 0, 0.9), Vector3.RIGHT, FOOT, 9.0)
	# the tall tower, a lesser one and the corners
	work.tower(Vector3(-2.4, 0, -5.4), 6.6, 6.6, 8.0, 24.6, 0.55, 0.10, [[CastleMason.window(2.0, 0.5, 15.8, 4.6), CastleMason.window(4.6, 0.5, 15.8, 4.6)], [CastleMason.window(3.3, 0.5, 16.2, 4.0)], [], [CastleMason.window(3.3, 0.5, 16.2, 4.0)]], 2.7)
	work.tower(Vector3(5.8, 0, -6.0), 4.7, 4.7, 8.0, 17.0, 0.42, 0.2, [[CastleMason.window(2.35, 0.42, 12.4, 3.0)], [CastleMason.slit(2.35, 12.8)], [], []], 1.9)
	for at: Vector3 in [Vector3(-10.4, 0, 0.6), Vector3(10.4, 0, 0.6), Vector3(-10.4, 0, -8.8), Vector3(10.4, 0, -8.8)]:
		work.tower(at, 3.4, 3.4, FOOT, 13.4 if at.x < 0.0 else 14.6, 0.36, 0.2, [[CastleMason.slit(1.7, 8.8)], [CastleMason.slit(1.7, 6.0)], [], [CastleMason.slit(1.7, 6.0)]], 1.4)


## Boxes for the gatehouse: its passage stays open, and the doors close it.
func _gate_body(folder: Node3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "GateWalls"
	body.collision_layer = 1 | CAMERA_LAYER
	body.collision_mask = 0
	folder.add_child(body)
	for data: Array in [[Vector3(-5.35, 5, 18.2), Vector3(6.5, 20, 7.2)], [Vector3(5.35, 5, 18.2), Vector3(6.5, 20, 7.2)], [Vector3(0, 10.0, 16.6), Vector3(6, 8.4, 5.6)]]:
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = data[1]
		shape.shape = box
		shape.position = data[0]
		body.add_child(shape)


## The two leaves of the gate, each turning on its hinge, and the iron that hangs over them.
func _doors(folder: Node3D) -> void:
	var file: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://art/castle/door.glb")
	file.append_from_buffer(bytes, "", state)
	var scene: Node = file.generate_scene(state)
	var wood: ShaderMaterial = _shader("castle_door", "field_thing", {"tint": Vector3(0.95, 0.88, 0.80), "saturation": 0.75}, {
		"color_map": OUT + "castle_door_diff.png", "normal_map": OUT + "castle_door_nor_gl.png", "orm_map": OUT + "castle_door_arm.png"})
	for side: String in ["left", "right"]:
		var found: MeshInstance3D = scene.find_child("*" + side + "*", true, false)
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, found.mesh.surface_get_arrays(0))
		mesh.surface_set_material(0, wood)
		var hinge: AnimatableBody3D = AnimatableBody3D.new()
		hinge.name = "Door" + side.capitalize()
		hinge.collision_layer = 1 | CAMERA_LAYER
		hinge.collision_mask = 0
		hinge.sync_to_physics = false
		folder.add_child(hinge)
		var way: float = -1.0 if side == "left" else 1.0
		hinge.position = Vector3(way * 2.12, 0.0, 17.2)
		var box: AABB = mesh.get_aabb()
		var size: Vector3 = Vector3(2.12 / box.size.x, 6.0 / box.size.y, 2.0)
		var leaf: MeshInstance3D = _stand(hinge, _saved(mesh, "castle_door_" + side), "Leaf")
		leaf.scale = size
		leaf.position = Vector3(-(box.position.x if way < 0.0 else box.end.x) * size.x, -box.position.y * size.y, 0.0)
		var shape: CollisionShape3D = CollisionShape3D.new()
		var solid: BoxShape3D = BoxShape3D.new()
		solid.size = Vector3(2.12, 6.0, 0.3)
		shape.shape = solid
		shape.position = Vector3(-way * 1.06, 3.0, 0.0)
		hinge.add_child(shape)
	scene.free()
	var bars: SurfaceTool = SurfaceTool.new()
	bars.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 9:
		_block(bars, Vector3(-2.0 + i * 0.5, 0.35, 0), Vector3(0.09, 6.0, 0.09), 1.0)
		_block(bars, Vector3(-2.0 + i * 0.5, 0.35, 0), Vector3(0.09, -0.35, 0.09), 0.05)
	for i: int in 9:
		_block(bars, Vector3(0, 0.7 + i * 0.62, 0.02), Vector3(4.2, 0.10, 0.06), 1.0)
	bars.generate_normals()
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = Color(0.075, 0.066, 0.060)
	iron.metallic = 0.55
	iron.roughness = 0.72
	bars.set_material(iron)
	_stand(folder, _saved(bars.commit(), "castle_bars"), "Portcullis").position = Vector3(0, 4.3, 18.6)


## A block of worked stone standing on a place. above: share of its width at the top.
func _block(tool: SurfaceTool, at: Vector3, size: Vector3, above: float, turn: float = 0.0) -> void:
	var points: Array[Vector3] = []
	for k: int in 8:
		var share: float = above if k >= 4 else 1.0
		var x: float = (-0.5 if k % 4 in [0, 3] else 0.5) * size.x * share
		var z: float = (-0.5 if k % 4 < 2 else 0.5) * size.z * share
		points.append(at + Vector3(x, size.y if k >= 4 else 0.0, z).rotated(Vector3.UP, turn))
	for side: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7]]:
		for c: int in [0, 2, 1, 0, 3, 2]:
			tool.set_smooth_group(-1)
			tool.set_uv(Vector2([0, 1, 1, 0][c], [1, 1, 0, 0][c]))
			tool.add_vertex(points[side[c]])


## Groves of pines on the sides of the valley, never on the road nor between the lens of the title and the castle.
func _pines() -> void:
	var groves: Array[Array] = [[Vector2(-105, -215), 22.0, 16], [Vector2(-175, -190), 36.0, 30], [Vector2(-40, -232), 34.0, 34], [Vector2(-160, -255), 60.0, 70], [Vector2(-88, -330), 60.0, 80], [Vector2(40, -330), 34.0, 34], [Vector2(96, -390), 40.0, 44], [Vector2(-250, -180), 70.0, 90], [Vector2(330, -330), 50.0, 60], [Vector2(300, -200), 46.0, 50], [Vector2(180, -160), 26.0, 18], [Vector2(-190, -40), 50.0, 50], [Vector2(-120, 110), 60.0, 70], [Vector2(90, 120), 50.0, 50], [Vector2(230, 20), 60.0, 60], [Vector2(20, -450), 70.0, 90], [Vector2(-300, -400), 90.0, 130], [Vector2(400, -100), 70.0, 90], [Vector2(-380, 40), 80.0, 100], [Vector2(150, -400), 20.0, 14], [Vector2(262, -372), 16.0, 12]]
	var kinds: Array[String] = ["conifer_a", "conifer_b", "conifer_c"]
	var folder: Node3D = _folder("Pines")
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Trunks"
	body.collision_mask = 0
	folder.add_child(body)
	for g: int in groves.size():
		var spots: Array[Array] = [[], [], []]
		for i: int in groves[g][2]:
			var p: Vector2 = groves[g][0] + Vector2.from_angle(_chance.randf() * TAU) * sqrt(_chance.randf()) * float(groves[g][1])
			var from_road: float = INF
			for k: int in range(0, _road_at.size(), 6):
				from_road = minf(from_road, _road_at[k].distance_to(p))
			if from_road < 9.0 or p.distance_to(CASTLE) < 50.0:
				continue
			var size: float = _chance.randf_range(0.45, 0.95)
			spots[_chance.randi() % 3].append(Transform3D(Basis(Vector3.UP, _chance.randf() * TAU).scaled(Vector3(size, size * _chance.randf_range(0.9, 1.2), size)), Vector3(p.x, _high(p) - 0.15, p.y)))
			var trunk: CollisionShape3D = CollisionShape3D.new()
			var pole: CylinderShape3D = CylinderShape3D.new()
			pole.radius = 0.28 * size
			pole.height = 5.0
			trunk.shape = pole
			trunk.position = Vector3(p.x, _high(p) + 2.0, p.y)
			body.add_child(trunk)
		for k: int in 3:
			if spots[k].is_empty():
				continue
			var mesh: Mesh = load(MESHES + kinds[k] + ".res").duplicate()
			for s: int in mesh.get_surface_count():
				mesh.surface_set_material(s, _by_day(mesh.surface_get_material(s), {"tint": Vector3(0.80, 0.92, 0.72), "wind": 0.10}))
			_saved(mesh, "day_" + kinds[k])
			var many: MultiMesh = MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = load(OUT + "day_" + kinds[k] + ".res")
			many.instance_count = spots[k].size()
			for i: int in spots[k].size():
				many.set_instance_transform(i, spots[k][i])
			var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
			node.name = "Grove_%d_%s" % [g, kinds[k].right(1)]
			node.multimesh = many
			folder.add_child(node)


## Trees with leaves, near the road all the way and alone here and there: never in the picture of the title, nor where somebody fights.
func _broad_trees() -> void:
	var folder: Node3D = _folder("Trees")
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Trunks"
	body.collision_layer = 1 | CAMERA_LAYER
	body.collision_mask = 0
	folder.add_child(body)
	var kinds: Array[Array] = []
	for data: Array in [["dead_tree_a", 0.80, 250], ["dead_tree_b", 0.95, 210], ["dead_tree_c", 0.66, 300]]:
		kinds.append([_leafy(data[0], data[2]), data[1]])
	var spots: PackedVector2Array = []
	var side: float = 1.0
	var gone: float = 0.0
	var next: float = 20.0
	for i: int in range(1, _road_at.size()):
		gone += _road_at[i].distance_to(_road_at[i - 1])
		if gone < next:
			continue
		next = gone + _chance.randf_range(10.0, 19.0)
		side = -side if _chance.randf() < 0.75 else side
		var way: Vector2 = (_road_at[i] - _road_at[i - 1]).normalized().orthogonal() * side
		for k: int in 1 + int(_chance.randf() < 0.35):
			spots.append(_road_at[i] + way * (_chance.randf_range(6.5, 12.0) + k * 6.0) + Vector2(_chance.randf_range(-2, 2), _chance.randf_range(-2, 2)))
	for i: int in 70:
		spots.append(Vector2(_chance.randf_range(-160, 280), _chance.randf_range(-380, 90)))
	var taken: PackedVector2Array = []
	for p: Vector2 in spots:
		if not _has_room(p, taken):
			continue
		taken.append(p)
		var kind: Array = kinds[_chance.randi() % kinds.size()]
		var size: float = float(kind[1]) * _chance.randf_range(0.85, 1.2)
		var node: Node3D = Node3D.new()
		node.name = "Tree%d" % taken.size()
		folder.add_child(node)
		node.position = Vector3(p.x, _high(p) - 0.12, p.y)
		node.rotation.y = _chance.randf() * TAU
		node.scale = Vector3.ONE * size
		_stand(node, kind[0][0], "Wood")
		_stand(node, kind[0][1], "Leaves")
		var trunk: CollisionShape3D = CollisionShape3D.new()
		var pole: CylinderShape3D = CylinderShape3D.new()
		pole.radius = 0.36 * size
		pole.height = 4.0
		trunk.shape = pole
		trunk.position = Vector3(p.x, _high(p) + 1.8, p.y)
		body.add_child(trunk)
	print("TREES ", taken.size())


func _has_room(p: Vector2, taken: PackedVector2Array) -> bool:
	if _near_road(p) < 5.5 or p.distance_to(CASTLE) < 60.0 or (p.distance_to(CASTLE) < 150.0 and _near_road(p) > 14.0) or p.length() < 16.0:
		return false
	# the lens of the title looks to the north, and the castle stays clear from the first steps
	if p.y < 0.0 and p.y > -105.0 and absf(p.x) < -p.y * 0.80 + 4.0:
		return false
	if absf(p.x + p.y * CASTLE.x / -CASTLE.y) < 9.0 and p.y < 0.0:
		return false
	for place: Vector2 in KEPT:
		if p.distance_to(place) < 9.0:
			return false
	for other: Vector2 in taken:
		if p.distance_to(other) < 5.5:
			return false
	return true


## A crown on one of the bare trees: twigs of leaves at the ends of its branches. The normals come out of the crown, so that the light turns around it.
func _leafy(kind: String, twigs: int) -> Array[Mesh]:
	var bare: Mesh = load(MESHES + kind + ".res")
	var box: AABB = bare.get_aabb()
	var arrays: Array = bare.surface_get_arrays(0)
	var wood: ImporterMesh = ImporterMesh.new()
	wood.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _shader("field_bark", "field_thing", {"tint": Vector3(0.34, 0.29, 0.23), "saturation": 0.8, "stone_scale": 0.55, "moss": 0.25}, {
		"stone_a": TEXTURES + "bark_willow_02_a.png", "stone_b": TEXTURES + "bark_willow_02_b.png"}))
	wood.generate_lods(25.0, 60.0, [])
	var dots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var heart: Vector3 = Vector3.ZERO
	var tops: PackedVector3Array = []
	for dot: Vector3 in dots:
		if dot.y > box.position.y + box.size.y * 0.36 and Vector2(dot.x, dot.z).length() > box.size.x * 0.10:
			tops.append(dot)
			heart += dot
	heart = heart / tops.size() - Vector3.UP * box.size.y * 0.10
	var chosen: PackedVector3Array = []
	var room: float = 0.85
	for attempt: int in 12000:
		if chosen.size() >= twigs:
			break
		var dot: Vector3 = tops[_chance.randi() % tops.size()]
		var is_free: bool = true
		for other: Vector3 in chosen:
			if dot.distance_squared_to(other) < room * room:
				is_free = false
				break
		if is_free:
			chosen.append(dot)
		elif attempt % 400 == 399:
			room *= 0.93
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for dot: Vector3 in chosen:
		var out: Vector3 = (dot - heart).normalized()
		for k: int in 3:
			var up: Vector3 = (out + Vector3(_chance.randf_range(-0.8, 0.8), _chance.randf_range(-0.35, 0.75), _chance.randf_range(-0.8, 0.8))).normalized()
			var across: Vector3 = up.cross(Vector3(_chance.randf_range(-1, 1), _chance.randf_range(-1, 1), _chance.randf_range(-1, 1))).normalized()
			var size: float = _chance.randf_range(1.35, 2.05)
			var foot: Vector3 = dot - up * size * 0.22
			var corners: Array[Vector3] = [foot - across * size * 0.5, foot + across * size * 0.5, foot + across * size * 0.5 + up * size, foot - across * size * 0.5 + up * size]
			for c: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal((corners[c] - heart).normalized())
				tool.set_uv(Vector2([0, 1, 1, 0][c], [1, 1, 0, 0][c]))
				tool.add_vertex(corners[c])
	tool.set_material(_shader("field_crown", "field_leaf", {"tint": Vector3(0.78, 0.92, 0.50), "wind": 0.13, "flutter": 0.05, "cut": 0.45}, {"color_map": OUT + "leaf_card.png"}))
	return [_saved(wood.get_mesh(), "tree_" + kind.right(1) + "_wood"), _saved(tool.commit(), "tree_" + kind.right(1) + "_crown")]


## The two rocks of the title, and others over the field.
func _rocks() -> void:
	var folder: Node3D = _folder("Rocks")
	var kinds: Array[String] = ["rock_moss_set_01_a", "rock_moss_set_01_b", "rock_moss_set_01_c", "rock_moss_set_01_d", "rock_moss_set_02_a", "rock_moss_set_02_b", "rock_moss_set_02_c", "rock_moss_set_02_d"]
	for kind: String in kinds:
		print("ROCK ", kind, " ", (load(MESHES + kind + ".res") as Mesh).get_aabb().size)
	_rock(folder, "rock_moss_set_01_a", Vector2(-2.45, -2.3), 1.25, 25.0)
	_rock(folder, "rock_moss_set_01_c", Vector2(-1.35, -2.5), 0.56, 80.0)
	for i: int in 170:
		var p: Vector2 = Vector2(_chance.randf_range(-330, 400), _chance.randf_range(-470, 120))
		if p.length() < 14.0 or p.distance_to(Vector2(28.5, -55.5)) < 8.0 or p.distance_to(CASTLE) < 55.0 or _near_road(p) < 4.0:
			continue
		_rock(folder, kinds[_chance.randi() % kinds.size()], p, _chance.randf_range(0.7, 2.8), _chance.randf() * 360.0)


func _near_road(p: Vector2) -> float:
	var best: float = INF
	for k: int in range(0, _road_at.size(), 4):
		best = minf(best, _road_at[k].distance_to(p))
	return best


## size: metres of its longest side.
func _rock(folder: Node3D, kind: String, p: Vector2, size: float, turn: float) -> void:
	var mesh: Mesh = load(MESHES + kind + ".res")
	var box: AABB = mesh.get_aabb()
	var node: MeshInstance3D = _stand(folder, mesh, "Rock_%d" % folder.get_child_count())
	var share: float = size / maxf(box.size.x, box.size.z)
	node.basis = Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * share)
	node.position = Vector3(p.x, _high(p) - box.position.y * share - box.size.y * share * 0.12, p.y)
	node.set_surface_override_material(0, _by_day(mesh.surface_get_material(0), {"tint": Vector3(2.5, 2.45, 2.35), "saturation": 0.35, "moss": 0.25}))
	if size > 1.2:
		var body: StaticBody3D = StaticBody3D.new()
		body.collision_layer = 1 | CAMERA_LAYER
		body.collision_mask = 0
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = mesh.create_convex_shape(true, true)
		shape.scale = Vector3.ONE * share
		body.add_child(shape)
		body.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), node.position)
		folder.add_child(body)


## The cart that broke on the road: it lies on the side where the wheel came off, with the wheel on the ground beside it.
func _cart() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# bed: boards with gaps, one of them gone
	for i: int in 7:
		if i != 4:
			_board(tool, Vector3(-0.60 + i * 0.20, 0.72, 0.0), Vector3(0.185, 0.045, 2.5 - 0.12 * (i % 3)), Basis())
	for z: float in [-0.95, 0.0, 0.95]:
		_board(tool, Vector3(0, 0.66, z), Vector3(1.34, 0.08, 0.10), Basis())
	# sides, front and the shafts for the horse
	for side: float in [-1.0, 1.0]:
		for k: int in 3:
			if side > 0.0 and k == 2:
				continue
			_board(tool, Vector3(side * 0.70, 0.86 + k * 0.17, 0.02 * k), Vector3(0.035, 0.150, 2.46), Basis(Vector3.BACK, -side * 0.10))
		for z: float in [-1.12, -0.38, 0.38, 1.12]:
			_board(tool, Vector3(side * 0.745, 0.98, z), Vector3(0.055, 0.66, 0.065), Basis(Vector3.BACK, -side * 0.10))
		_board(tool, Vector3(side * 0.48, 0.60, -2.05), Vector3(0.075, 0.085, 2.1), Basis(Vector3.RIGHT, -0.10 + side * 0.03))
	for k: int in 3:
		_board(tool, Vector3(0, 0.86 + k * 0.17, -1.20), Vector3(1.36, 0.150, 0.035), Basis())
	_board(tool, Vector3(0, 0.50, 0.15), Vector3(1.72, 0.10, 0.10), Basis())
	_wheel(tool, Transform3D(Basis(), Vector3(-0.86, 0.50, 0.15)))
	var folder: Node3D = _folder("Cart")
	var place: Vector2 = Vector2(28.5, -55.5)
	var tilt: Basis = Basis(Vector3.UP, 0.62) * Basis(Vector3.BACK, -0.27) * Basis(Vector3.RIGHT, 0.05)
	folder.position = Vector3(place.x, _high(place) - 0.13, place.y)
	var wood: ShaderMaterial = _shader("field_wood", "field_thing", {"tint": Vector3(0.36, 0.27, 0.19), "stone_scale": 0.62, "moss": 0.10}, {"stone_a": TEXTURES + "medieval_wood_a.png", "stone_b": TEXTURES + "medieval_wood_b.png"})
	tool.generate_normals()
	tool.generate_tangents()
	tool.set_material(wood)
	var body: MeshInstance3D = _stand(folder, _saved(tool.commit(), "cart"), "Body")
	body.basis = tilt
	var loose: SurfaceTool = SurfaceTool.new()
	loose.begin(Mesh.PRIMITIVE_TRIANGLES)
	_wheel(loose, Transform3D())
	loose.generate_normals()
	loose.generate_tangents()
	loose.set_material(wood)
	var wheel: MeshInstance3D = _stand(folder, _saved(loose.commit(), "cart_wheel"), "Wheel")
	var spot: Vector2 = Vector2(1.55, -0.95)
	wheel.transform = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 1.38), Vector3(spot.x, _high(place + spot) - folder.position.y + 0.10, spot.y))
	var solid: StaticBody3D = StaticBody3D.new()
	solid.collision_layer = 1 | CAMERA_LAYER
	solid.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.6, 1.3, 2.6)
	shape.shape = box
	shape.position.y = 0.65
	solid.add_child(shape)
	solid.basis = Basis(Vector3.UP, 0.62)
	folder.add_child(solid)


func _board(tool: SurfaceTool, middle: Vector3, size: Vector3, turn: Basis) -> void:
	for face: Array in [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.BACK], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]:
		var out: Vector3 = face[0]
		var up: Vector3 = face[1]
		var side: Vector3 = up.cross(out)
		var corners: Array[Vector3] = [out - side - up, out - side + up, out + side + up, out + side - up]
		for c: int in [0, 1, 2, 0, 2, 3]:
			tool.set_smooth_group(-1)
			tool.set_uv(Vector2([0, 0, 1, 1][c], [1, 0, 0, 1][c]))
			tool.add_vertex(middle + turn * (corners[c] * size * 0.5))


## A wheel of 1 m whose axle is X: rim in twelve pieces, eight spokes and the hub.
func _wheel(tool: SurfaceTool, at: Transform3D) -> void:
	for i: int in 14:
		var turn: Basis = Basis(Vector3.RIGHT, TAU * i / 14.0)
		_board(tool, at * (turn * Vector3(0, 0.455, 0)), Vector3(0.075, 0.085, 0.222), at.basis * turn)
	for i: int in 8:
		var turn: Basis = Basis(Vector3.RIGHT, TAU * i / 8.0)
		_board(tool, at * (turn * Vector3(0, 0.24, 0)), Vector3(0.045, 0.40, 0.050), at.basis * turn)
	for i: int in 3:
		_board(tool, at.origin, Vector3(0.24, 0.17, 0.17), at.basis * Basis(Vector3.RIGHT, i * PI / 6.0))


## A standing stone of the old guard, worn and a little crooked, with a flat face for the rune. The journey puts it in its places.
func _waystone() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rough: FastNoiseLite = FastNoiseLite.new()
	rough.seed = 7
	rough.frequency = 1.6
	var around: int = 40
	var levels: int = 34
	var dots: PackedVector3Array = []
	for j: int in levels + 1:
		var t: float = float(j) / levels
		var top: float = smoothstep(0.80, 1.0, t)
		var wide: float = lerpf(0.56, 0.44, t) * sqrt(maxf(1.0 - top * top, 0.0))
		var deep: float = lerpf(0.25, 0.20, t) * sqrt(maxf(1.0 - top * top * 0.92, 0.0))
		for i: int in around:
			var a: float = TAU * i / around
			var c: float = cos(a)
			var s: float = sin(a)
			# a box with round corners
			var x: float = signf(c) * pow(absf(c), 0.42) * wide
			var z: float = signf(s) * pow(absf(s), 0.42) * deep
			var p: Vector3 = Vector3(x, t * 2.15 - 0.15, z)
			var bump: float = rough.get_noise_3d(p.x * 1.4, p.y, p.z * 1.4 + 5.0) * 0.16 + rough.get_noise_3d(p.x * 5.0, p.y * 5.0, p.z * 5.0) * 0.045
			# the face of the rune stays flat
			var face: float = smoothstep(0.10, 0.16, z) * smoothstep(0.42, 0.26, absf(x)) * smoothstep(0.7, 0.9, p.y) * smoothstep(1.85, 1.65, p.y)
			p.x += c * bump * (1.0 - face)
			p.z = lerpf(p.z + s * bump, 0.195, face)
			p.y += top * rough.get_noise_2d(x * 3.0, 9.0) * 0.22
			dots.append(p)
	for j: int in levels:
		for i: int in around:
			var n: int = (i + 1) % around
			for k: int in [j * around + i, (j + 1) * around + i, (j + 1) * around + n, j * around + i, (j + 1) * around + n, j * around + n]:
				tool.set_smooth_group(0)
				tool.set_uv(Vector2(dots[k].x, dots[k].y))
				tool.add_vertex(dots[k])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	tool.set_material(_shader("field_waystone", "field_thing", {"tint": Vector3(0.40, 0.40, 0.39), "saturation": 0.6, "stone_scale": 0.42, "moss": 0.55}, {
		"stone_a": TEXTURES + "grey_stone_path_a.png", "stone_b": TEXTURES + "grey_stone_path_b.png"}))
	_saved(tool.commit(), "waystone")
	# the chest of the kingdom, by day
	_by_day((load(MESHES + "gothic_chest.res") as Mesh).surface_get_material(0), {"tint": Vector3(1.9, 1.75, 1.5), "saturation": 0.9, "moss": 0.0})


## Sheets of mist in the low ground and in front of the mountains: x, height over the ground, z, width, height, how thick.
func _mist() -> void:
	var folder: Node3D = _folder("Mist")
	for data: Array in [[-120, 6, -300, 300, 26, 0.85], [-230, 6, -380, 380, 32, 0.93], [-40, 5, -430, 320, 26, 0.78], [90, 5, -470, 300, 26, 0.70], [-300, 8, -520, 460, 44, 0.95], [-60, 9, -640, 560, 50, 0.93], [260, 10, -680, 560, 50, 0.78], [-420, 12, -840, 760, 80, 0.93], [100, 14, -950, 900, 90, 0.85], [520, 12, -820, 700, 70, 0.70]]:
		var sheet: QuadMesh = QuadMesh.new()
		sheet.material = _shader("field_mist_%d" % roundi(data[5] * 100), "field_mist", {"thick": data[5]}, {})
		var node: MeshInstance3D = _stand(folder, sheet, "Sheet%d" % folder.get_child_count())
		var p: Vector2 = Vector2(data[0], data[2])
		node.position = Vector3(p.x, (_high(p) if absf(p.y) < HALF else _raw(p)) + data[1], p.y)
		node.scale = Vector3(data[3], data[4], 1.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 400.0


func _light() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	var around: float = deg_to_rad(SUN_AROUND)
	var up: float = deg_to_rad(SUN_UP)
	var to_sun: Vector3 = Vector3(sin(around) * cos(up), sin(up), -cos(around) * cos(up))
	sun.basis = Basis.looking_at(-to_sun)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 3.7
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 170.0
	sun.directional_shadow_split_1 = 0.05
	sun.directional_shadow_split_2 = 0.16
	sun.directional_shadow_split_3 = 0.42
	sun.directional_shadow_blend_splits = true
	_world.add_child(sun)

	var painting: ShaderMaterial = ShaderMaterial.new()
	painting.shader = load(SHADERS + "field_sky.gdshader")
	painting.set_shader_parameter(&"panorama", load(OUT + "field_sky.png"))
	painting.set_shader_parameter(&"turn", SUN_IN_PICTURE - (SUN_AROUND - SKY_EXTRA) / 360.0)
	var sky: Sky = Sky.new()
	sky.sky_material = painting
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.ambient_light_energy = 0.85
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 1.05
	air.tonemap_white = 5.0
	air.ssao_enabled = true
	air.ssao_radius = 0.9
	air.ssao_intensity = 1.6
	air.glow_enabled = true
	air.glow_intensity = 0.35
	air.glow_hdr_threshold = 1.3
	# the blue of the distance, and mist that stays in the low places
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	air.fog_light_color = Color(0.50, 0.60, 0.74)
	air.fog_light_energy = 0.98
	air.fog_sun_scatter = 0.10
	air.fog_density = 0.00085
	air.fog_aerial_perspective = 0.35
	air.fog_sky_affect = 0.0
	air.fog_height = 1.0
	air.fog_height_density = 0.045
	# the air is lit too: shafts of sun through the crowns
	air.volumetric_fog_enabled = true
	air.volumetric_fog_density = 0.0032
	air.volumetric_fog_albedo = Color(1.0, 0.95, 0.86)
	air.volumetric_fog_anisotropy = 0.72
	air.volumetric_fog_length = 90.0
	air.volumetric_fog_ambient_inject = 0.0
	air.volumetric_fog_sky_affect = 0.0
	air.adjustment_enabled = true
	air.adjustment_contrast = 1.06
	air.adjustment_saturation = 1.10
	ResourceSaver.save(air, OUT + "field_air.tres")
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = load(OUT + "field_air.tres")
	_world.add_child(world)
