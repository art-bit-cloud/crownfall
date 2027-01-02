extends SceneTree
## Builds the haunted wood at the back of the valley: its own relief, masks, ground, trees and collision, with the meshes of the open world.
## It never touches the world itself. With a window, or the places of the trees are lost: tools/small.sh -s res://tools/build_haunt.gd
## Writes assets/map/haunt/ and scenes/areas/haunt/haunted_wood.scn.

const OUT: String = "res://assets/map/haunt/"
const WORLD: String = "res://assets/map/world/"
const TEXTURES: String = "res://assets/textures/map/"
const SHADERS: String = "res://scenes/areas/shaders/"
const STEP: int = 2
const CELL: int = 48
## The mesh, how common it is, the radius of its trunk, and the sizes.
const TREES: Array[Array] = [
	["tree_dead", 0.50, 0.27, Vector2(0.75, 1.35)], ["prop_snag", 0.12, 0.36, Vector2(0.8, 1.25)],
	["tree_old_spruce", 0.18, 0.36, Vector2(0.7, 1.15)], ["tree_bent_pine", 0.12, 0.29, Vector2(0.7, 1.1)], ["tree_rock_pine", 0.08, 0.24, Vector2(0.6, 1.0)]]
## Under the trees: mesh, size, how far it is seen, how many times it is tried, and how far inside the open ground it may come.
const LOW: Array[Array] = [
	["low_dry_branches_medium_01_a", 1.7, 34.0, 900, -2.0], ["low_dry_branches_medium_01_b", 1.9, 34.0, 900, -2.0], ["low_roots", 1.1, 44.0, 500, 1.0],
	["prop_stump", 1.0, 70.0, 170, 1.5], ["low_fern", 1.2, 40.0, 1300, 1.0], ["low_dead_tree_trunk_02", 1.35, 80.0, 60, 2.5]]

var _plan: GDScript = load("res://scenes/areas/haunt/haunt_plan.gd")
var _land: Rect2i = Rect2i(_plan.LAND)
var _wide: int = _land.size.x / STEP + 1
var _long: int = _land.size.y / STEP + 1
var _heights: PackedFloat32Array = []
var _hills: FastNoiseLite = _noise(11, 0.017, 3)
var _bumps: FastNoiseLite = _noise(12, 0.07, 2)
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()
var _world: Node3D = Node3D.new()
var _solid: StaticBody3D = StaticBody3D.new()
var _ground: ShaderMaterial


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
	_chance.seed = 31
	DirAccess.make_dir_recursive_absolute(OUT)
	_world.name = "HauntedWood"
	_world.set_script(load("res://scenes/areas/haunt/haunted_wood.gd"))
	_measure()
	_paint()
	_solid.name = "Solid"
	_solid.collision_layer = 65
	_solid.collision_mask = 0
	_world.add_child(_solid)
	_lay_ground()
	var trees: PackedVector3Array = _forest()
	_undergrowth(trees)
	_own(_world)
	var packed: PackedScene = PackedScene.new()
	packed.pack(_world)
	print("HAUNT_DONE %d, %d nodes" % [ResourceSaver.save(packed, "res://scenes/areas/haunt/haunted_wood.scn", ResourceSaver.FLAG_COMPRESS), _world.find_children("*", "", true, false).size()])
	_world.free()
	quit()


func _own(node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = _world
		_own(child)


# --- the relief -----------------------------------------------------------------

func _measure() -> void:
	for z: int in _long:
		for x: int in _wide:
			var p: Vector2 = Vector2(_land.position + Vector2i(x, z) * STEP)
			var out: float = _plan.outside(p)
			# even where one fights, and banks that nobody climbs all around
			var rough: float = smoothstep(-9.0, 1.0, out)
			var bank: float = smoothstep(1.0, 21.0, out) * (17.0 + 7.0 * _hills.get_noise_2dv(p * 1.7))
			_heights.append(_hills.get_noise_2dv(p * 0.6) * 3.2 + _bumps.get_noise_2dv(p) * lerpf(0.10, 0.9, rough) + bank)
	var picture: Image = Image.create_from_data(_wide, _long, false, Image.FORMAT_RF, _heights.to_byte_array())
	_keep(picture, "height")


func _keep(picture: Image, title: String) -> void:
	var texture: ImageTexture = ImageTexture.create_from_image(picture)
	ResourceSaver.save(texture, OUT + title + ".res", ResourceSaver.FLAG_COMPRESS)
	texture.take_over_path(OUT + title + ".res")


func _high(p: Vector2) -> float:
	var at: Vector2 = ((p - Vector2(_land.position)) / STEP).clamp(Vector2.ZERO, Vector2(_wide, _long) - Vector2.ONE * 1.001)
	var i: int = int(at.y) * _wide + int(at.x)
	var part: Vector2 = at - at.floor()
	return lerpf(lerpf(_heights[i], _heights[i + 1], part.x), lerpf(_heights[i + _wide], _heights[i + _wide + 1], part.x), part.y)


func _slope(p: Vector2) -> Vector3:
	return Vector3(_high(p - Vector2(2, 0)) - _high(p + Vector2(2, 0)), 4.0, _high(p - Vector2(0, 2)) - _high(p + Vector2(0, 2))).normalized()


## One dot for each metre, as world_ground.gdshader and field_grass.gdshader read them.
func _paint() -> void:
	var mask: Image = Image.create(_land.size.x, _land.size.y, false, Image.FORMAT_RGBA8)
	var life: Image = Image.create(_land.size.x, _land.size.y, false, Image.FORMAT_RGBA8)
	var way: Image = Image.create(_land.size.x, _land.size.y, false, Image.FORMAT_RGBAH)
	for z: int in _land.size.y:
		for x: int in _land.size.x:
			var p: Vector2 = Vector2(_land.position) + Vector2(x + 0.5, z + 0.5)
			var out: float = _plan.outside(p)
			var road: Vector2 = _plan.to_trail(p)
			var ring: float = _plan.to_glade(p)
			var spots: float = _bumps.get_noise_2dv(p * 1.4)
			var worn: float = maxf(0.86 * (1.0 - smoothstep(1.3, 3.0, road.x)), 0.62 * (1.0 - smoothstep(0.25, 0.75, ring + spots * 0.3)))
			var tall: float = smoothstep(-7.0, -1.0, out) * (1.0 - smoothstep(2.0, 9.0, out))
			mask.set_pixel(x, z, Color(worn, smoothstep(4.0, 1.0, road.x), clampf(0.25 + tall * 0.6 + spots * 0.3, 0.0, 1.0), 0.0))
			life.set_pixel(x, z, Color(0.30 + 0.25 * spots, smoothstep(-5.0, 2.0, out), 0.0, clampf(0.27 + 0.18 * _hills.get_noise_2dv(p * 3.0), 0.0, 1.0)))
			way.set_pixel(x, z, Color(minf(road.x, 8.0), clampf(road.y, -8.0, 8.0), smoothstep(0.20, 0.55, _bumps.get_noise_2dv(p * 0.8 + Vector2(50, 9))) * (1.0 - smoothstep(-2.0, 2.0, out)), 0.55))
	_keep(mask, "mask")
	_keep(life, "life")
	_keep(way, "way")


func _lay_ground() -> void:
	_ground = ShaderMaterial.new()
	_ground.shader = load(SHADERS + "world_ground.gdshader")
	var pictures: Dictionary[String, String] = {
		"soil": "forest_leaves_03", "road": "brown_mud_02", "wood": "mud_forest", "rock": "cliff", "paving": "grey_stone_path", "mud": "mud", "grit": "grit"}
	for key: String in pictures:
		_ground.set_shader_parameter(key + "_a", load(TEXTURES + pictures[key] + "_a.png"))
		_ground.set_shader_parameter(key + "_b", load(TEXTURES + pictures[key] + "_b.png"))
	for map: String in ["height", "mask", "life", "way"]:
		_ground.set_shader_parameter(map + "_map", load(OUT + map + ".res"))
	var middle: Vector2 = Rect2(_land).get_center()
	_ground.set_shader_parameter(&"map_middle", middle)
	_ground.set_shader_parameter(&"map_size", Vector2(_land.size))
	_ground.set_shader_parameter(&"life_rect", Vector4(_land.position.x, _land.position.y, _land.size.x, _land.size.y))
	ResourceSaver.save(_ground, OUT + "ground.tres")
	_ground.take_over_path(OUT + "ground.tres")
	const SIDE: int = 32
	for cz: int in ceili((_long - 1) / float(SIDE)):
		for cx: int in (_wide - 1) / SIDE:
			var from: Vector2i = Vector2i(cx, cz) * SIDE
			var to: Vector2i = (from + Vector2i.ONE * SIDE).min(Vector2i(_wide - 1, _long - 1))
			var many: Vector2i = to - from
			var tool: SurfaceTool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for z: int in many.y + 1:
				for x: int in many.x + 1:
					var p: Vector2 = Vector2(_land.position + (from + Vector2i(x, z)) * STEP)
					tool.set_normal(_slope(p))
					tool.add_vertex(Vector3(p.x, _high(p), p.y))
			for z: int in many.y:
				for x: int in many.x:
					var i: int = z * (many.x + 1) + x
					for corner: int in [i, i + 1, i + many.x + 1, i + 1, i + many.x + 2, i + many.x + 1]:
						tool.add_index(corner)
			tool.set_material(_ground)
			var node: MeshInstance3D = MeshInstance3D.new()
			node.name = "Ground_%d_%d" % [cx, cz]
			node.mesh = tool.commit()
			_world.add_child(node)
	var shape: HeightMapShape3D = HeightMapShape3D.new()
	shape.map_width = _wide
	shape.map_depth = _long
	var flat: PackedFloat32Array = []
	for one: float in _heights:
		flat.append(one / STEP)
	shape.map_data = flat
	_solidify(shape, Transform3D(Basis.from_scale(Vector3.ONE * STEP), Vector3(middle.x, 0.0, middle.y)))


func _solidify(shape: Shape3D, at: Transform3D) -> void:
	var node: CollisionShape3D = CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_solid.add_child(node, true)


# --- what stands on it ------------------------------------------------------------

func _forest() -> PackedVector3Array:
	var taken: PackedVector3Array = []
	var beds: Dictionary[Vector3i, Array] = {}
	for i: int in 9000:
		var p: Vector2 = Vector2(_land.position) + Vector2(_chance.randf() * _land.size.x, _chance.randf() * _land.size.y)
		var out: float = _plan.outside(p)
		# none in the open, a thick wall of them at its edge, and fewer farther, where nobody goes
		if out < 1.2 or out > 46.0 or _chance.randf() > lerpf(1.0, 0.30, smoothstep(8.0, 34.0, out)):
			continue
		var dice: float = _chance.randf()
		var kind: int = 0
		while kind < TREES.size() - 1 and dice > TREES[kind][1]:
			dice -= TREES[kind][1]
			kind += 1
		# the edge is of dead ones
		if out < 5.0 and kind > 1:
			kind = 0
		var room: float = lerpf(2.3, 3.4, smoothstep(2.0, 30.0, out))
		if not Array(taken).all(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_squared_to(p) > room * room):
			continue
		taken.append(Vector3(p.x, p.y, room))
		var sizes: Vector2 = TREES[kind][3]
		var size: float = _chance.randf_range(sizes.x, sizes.y)
		var lean: Vector3 = Vector3(_chance.randfn(0.0, 0.07), 1.0, _chance.randfn(0.0, 0.07)).normalized()
		var stand: Basis = Basis(Quaternion(Vector3.UP, lean)) * Basis(Vector3.UP, _chance.randf() * TAU).scaled(Vector3.ONE * size)
		var bed: Vector3i = Vector3i(floori(p.x / CELL), floori(p.y / CELL), kind)
		if not beds.has(bed):
			beds[bed] = []
		beds[bed].append(Transform3D(stand, Vector3(p.x, _high(p) - 0.12, p.y)))
		if out < 15.0:
			var pole: CylinderShape3D = CylinderShape3D.new()
			pole.radius = float(TREES[kind][2]) * size
			pole.height = 5.0
			_solidify(pole, Transform3D(Basis(), Vector3(p.x, _high(p) + 2.0, p.y)))
	for bed: Vector3i in beds:
		_many(WORLD + TREES[bed.z][0] + ".res", beds[bed], "Trees_%d_%d_%d" % [bed.x, bed.y, bed.z], 0.0)
	print("HAUNT_TREES ", taken.size())
	return taken


func _undergrowth(trees: PackedVector3Array) -> void:
	var beds: Dictionary[Vector3i, Array] = {}
	for which: int in LOW.size():
		for i: int in int(LOW[which][3]):
			var p: Vector2 = Vector2(_land.position) + Vector2(_chance.randf() * _land.size.x, _chance.randf() * _land.size.y)
			var out: float = _plan.outside(p)
			if out < float(LOW[which][4]) or out > 16.0 or _plan.to_trail(p).x < 2.6:
				continue
			if which >= 3 and not Array(trees).all(func(tree: Vector3) -> bool: return Vector2(tree.x, tree.y).distance_squared_to(p) > 1.4):
				continue
			var size: float = float(LOW[which][1]) * _chance.randf_range(0.75, 1.25)
			var stand: Basis = Basis(Quaternion(Vector3.UP, _slope(p))) * Basis(Vector3.UP, _chance.randf() * TAU).scaled(Vector3.ONE * size)
			var bed: Vector3i = Vector3i(floori(p.x / CELL), floori(p.y / CELL), which)
			if not beds.has(bed):
				beds[bed] = []
			beds[bed].append(Transform3D(stand, Vector3(p.x, _high(p), p.y)))
	for bed: Vector3i in beds:
		_many(WORLD + LOW[bed.z][0] + ".res", beds[bed], "Low_%d_%d_%d" % [bed.x, bed.y, bed.z], LOW[bed.z][2])


func _many(mesh: String, places: Array, title: String, sight: float) -> void:
	var middle: Vector3 = Vector3.ZERO
	for place: Transform3D in places:
		middle += place.origin / places.size()
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = load(mesh)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, (places[i] as Transform3D).translated(-middle))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = many
	node.position = middle
	if sight > 0.0:
		node.visibility_range_end = sight
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(node)
