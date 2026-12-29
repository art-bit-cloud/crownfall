class_name Field
extends Node3D
## The open field in front of the castle: what the title shows, and where a new match begins.
## The ground, the pines and the light are built by tools/build_field.gd. Here the grass is laid around the camera, and birds fly.

## Far from the kingdom and from the square, which stay loaded.
const AWAY: Vector3 = Vector3(2400.0, 0.0, 0.0)
const FIELD: String = "res://assets/map/field/"
const GRASS: Shader = preload("res://scenes/areas/shaders/field_grass.gdshader")
const HALF: float = 512.0
const STEP: float = 2.0
const COUNT: int = 513
## The kinds of grass: side of its squares in metres, tufts in each one, where it begins, is full, begins to end and ends, its mesh and
## how tall it is. The far ones have fewer and wider blades.
const KINDS: Array[Dictionary] = [
	{"side": 6.0, "count": 2600, "reach": Vector4(-2.0, -1.0, 15.0, 22.0), "blades": 6, "joints": 3, "wide": 0.0085, "spread": 0.10, "tall": 0.52, "kind": 0},
	{"side": 14.0, "count": 3000, "reach": Vector4(13.0, 19.0, 52.0, 66.0), "blades": 5, "joints": 2, "wide": 0.021, "spread": 0.24, "tall": 0.50, "kind": 0, "soft": 0.35},
	{"side": 36.0, "count": 3000, "reach": Vector4(48.0, 62.0, 170.0, 215.0), "blades": 4, "joints": 1, "wide": 0.085, "spread": 0.60, "tall": 0.52, "kind": 0, "soft": 0.9},
	{"side": 10.0, "count": 420, "reach": Vector4(0.6, 1.2, 40.0, 56.0), "blades": 3, "joints": 4, "wide": 0.0044, "spread": 0.09, "tall": 0.98, "kind": 1},
	{"side": 10.0, "count": 620, "reach": Vector4(0.6, 1.2, 24.0, 32.0), "blades": 4, "joints": 1, "wide": 0.0036, "spread": 0.13, "tall": 0.62, "kind": 2},
]

var _air: Environment
var _heights: Image
var _masks: Image
var _hero: Node3D
var _beds: Array[Bed] = []


## The squares of one kind of grass.
class Bed:
	var side: float
	var end: float
	var around: int
	var nodes: Array[MultiMeshInstance3D] = []
	var middle: Vector2i = Vector2i(999999, 0)


func _ready() -> void:
	_heights = (load(FIELD + "height.res") as Texture2D).get_image()
	_masks = (load(FIELD + "mask.res") as Texture2D).get_image()
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 3
	for data: Dictionary in KINDS:
		_beds.append(_make_bed(data, chance))


## Takes its place in a world that already has air: from here on the air is only lent.
func settle() -> void:
	position = AWAY
	var world: WorldEnvironment = $WorldEnvironment
	_air = world.environment
	remove_child(world)
	world.queue_free()
	_tell_place()


func air() -> Environment:
	return _air


func wake(hero: Node3D) -> void:
	_hero = hero
	show()
	process_mode = Node.PROCESS_MODE_INHERIT
	_light_hero(false)
	# thousands of thin blades need more samples than the rest of the game
	get_viewport().msaa_3d = ([Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X] as Array[Viewport.MSAA])[Settings.graphics_quality]


func sleep() -> void:
	hide()
	_light_hero(true)
	_hero = null
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED


## By day the hero carries no lamp.
func _light_hero(lit: bool) -> void:
	var lamp: Node3D = _hero.get_node_or_null(^"Glow") if _hero != null else null
	if lamp != null:
		lamp.visible = lit


## Height of the ground, by the place in the field.
func height(x: float, z: float) -> float:
	var at: Vector2 = (Vector2(x, z) + Vector2.ONE * HALF) / STEP
	at = at.clampf(0.0, COUNT - 1.001)
	var i: Vector2i = Vector2i(at)
	var part: Vector2 = at - Vector2(i)
	return lerpf(lerpf(_heights.get_pixel(i.x, i.y).r, _heights.get_pixel(i.x + 1, i.y).r, part.x),
			lerpf(_heights.get_pixel(i.x, i.y + 1).r, _heights.get_pixel(i.x + 1, i.y + 1).r, part.x), part.y)


## A place of the field in the world, on the ground.
func ground_point(x: float, z: float) -> Vector3:
	return to_global(Vector3(x, height(x, z), z))


## What the feet touch, by the place in the world.
func surface_at(where: Vector3) -> StringName:
	var at: Vector2i = Vector2i(Vector2(where.x - global_position.x, where.z - global_position.z) + Vector2.ONE * HALF).clampi(0, int(HALF) * 2 - 1)
	return &"dirt" if _masks.get_pixelv(at).r > 0.4 else &"grass"


## The colours are drawn by the place in the field, so each material has to know where it is.
func _tell_place() -> void:
	var told: Dictionary[Material, bool] = {}
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		var found: Array[Material] = []
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
			for i: int in mesh.get_surface_count():
				found.append((node as MeshInstance3D).get_active_material(i))
		elif node is MultiMeshInstance3D:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
			for i: int in mesh.get_surface_count():
				found.append(mesh.surface_get_material(i))
		for material: Material in found:
			if material is ShaderMaterial and not told.has(material):
				told[material] = true
				(material as ShaderMaterial).set_shader_parameter(&"field_at", position)


func _process(_delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	if _hero != null:
		RenderingServer.global_shader_parameter_set(&"hero_place", _hero.get_global_transform_interpolated().origin + Vector3.UP)
	var from: Vector3 = to_local(eye.global_position)
	for bed: Bed in _beds:
		_lay(bed, Vector2(from.x, from.z))


## Moves the squares that were left behind to the front. Only when the camera changes of square.
func _lay(bed: Bed, eye: Vector2) -> void:
	var middle: Vector2i = Vector2i((eye / bed.side).floor())
	if middle == bed.middle:
		return
	bed.middle = middle
	var wide: int = bed.around * 2 + 1
	for z: int in wide:
		for x: int in wide:
			var cell: Vector2i = middle + Vector2i(x - bed.around, z - bed.around)
			# each square always belongs to the same node, so that most of them do not move
			var node: MultiMeshInstance3D = bed.nodes[posmod(cell.y, wide) * wide + posmod(cell.x, wide)]
			var low: Vector2 = Vector2(cell) * bed.side
			var center: Vector2 = low + Vector2.ONE * bed.side * 0.5
			var is_near: bool = maxf(absf(center.x), absf(center.y)) < HALF and (center - eye).length() < bed.end + bed.side * 0.75
			node.visible = is_near
			if is_near:
				node.position = Vector3(low.x, height(center.x, center.y), low.y)


func _make_bed(data: Dictionary, chance: RandomNumberGenerator) -> Bed:
	var bed: Bed = Bed.new()
	bed.side = data["side"]
	bed.end = (data["reach"] as Vector4).w
	bed.around = ceili(bed.end / bed.side)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GRASS
	material.set_shader_parameter(&"height_map", load(FIELD + "height.res"))
	material.set_shader_parameter(&"mask_map", load(FIELD + "mask.res"))
	material.set_shader_parameter(&"reach", data["reach"])
	material.set_shader_parameter(&"tall", data["tall"])
	material.set_shader_parameter(&"kind", data["kind"])
	material.set_shader_parameter(&"soft", data.get("soft", 0.0))
	var mesh: Mesh = _tuft(data, chance)
	mesh.surface_set_material(0, material)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = data["count"]
	# one in each small square, so that there are no bald places
	var line: int = ceili(sqrt(float(data["count"])))
	for i: int in many.instance_count:
		var at: Vector2 = (Vector2(i % line, i / line) + Vector2(chance.randf(), chance.randf())) / line * bed.side
		var size: float = chance.randf_range(0.8, 1.2)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, chance.randf() * TAU).scaled(Vector3(size, 1.0, size)), Vector3(at.x, 0.0, at.y)))
	var folder: Node3D = Node3D.new()
	folder.name = "Grass%d" % _beds.size()
	add_child(folder)
	for i: int in int(pow(bed.around * 2 + 1, 2.0)):
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# the shader gives the height, so the box has room for the slope of the square
		var room: float = bed.side * 0.5 + 2.0
		node.custom_aabb = AABB(Vector3(-1.0, -room, -1.0), Vector3(bed.side + 2.0, room * 2.0, bed.side + 2.0))
		node.visible = false
		folder.add_child(node)
		bed.nodes.append(node)
	return bed


## Some blades from one root, 1 m tall: the shader gives the height. UV.y goes from the root to the tip.
func _tuft(data: Dictionary, chance: RandomNumberGenerator) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in data["blades"]:
		var turn: float = TAU * (i + chance.randf_range(-0.3, 0.3)) / float(data["blades"])
		var out: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var foot: Vector3 = out * chance.randf_range(0.1, 1.0) * float(data["spread"])
		var tall: float = chance.randf_range(0.62, 1.0)
		var lean: float = chance.randf_range(0.10, 0.42) * (0.45 if data["kind"] != 0 else 1.0)
		# the flat of the blade does not look to the middle of the tuft
		var facing: Vector3 = out.rotated(Vector3.UP, chance.randf_range(-1.3, 1.3))
		_blade(tool, foot, out, facing, tall, lean, data["wide"], data["joints"], data["kind"] == 0)
		var tip: Vector3 = foot + out * lean * tall + Vector3.UP * tall * (1.0 - lean * 0.35)
		if data["kind"] == 1:
			_ear(tool, foot, out, tall, lean, chance)
		elif data["kind"] == 2:
			_bloom(tool, tip, chance)
	return tool.commit()


static func _along(foot: Vector3, out: Vector3, tall: float, lean: float, share: float) -> Vector3:
	return foot + out * lean * tall * share * share + Vector3.UP * tall * (share - lean * 0.35 * share * share)


func _blade(tool: SurfaceTool, foot: Vector3, out: Vector3, facing: Vector3, tall: float, lean: float, wide: float, joints: int, sharp: bool) -> void:
	var side: Vector3 = facing.cross(Vector3.UP).normalized() * wide
	var normal: Vector3 = (facing + Vector3.UP * 0.4).normalized()
	for k: int in joints + 1:
		var low: float = float(k) / (joints + 1)
		var high: float = float(k + 1) / (joints + 1)
		var a: Vector3 = _along(foot, out, tall, lean, low)
		var b: Vector3 = _along(foot, out, tall, lean, high)
		var wide_a: float = 1.0 - low * low * (1.0 if sharp else 0.4)
		var wide_b: float = 1.0 - high * high * (1.0 if sharp else 0.4)
		var corners: Array[Array] = [[a - side * wide_a, low], [a + side * wide_a, low], [b + side * wide_b, high], [b - side * wide_b, high]]
		for c: int in ([0, 1, 2] if sharp and k == joints else [0, 1, 2, 0, 2, 3]):
			tool.set_normal(normal)
			tool.set_uv(Vector2(c % 2, corners[c][1]))
			tool.add_vertex(corners[c][0])


## Seeds in two or three rows along the end of the stalk, that hang a little.
func _ear(tool: SurfaceTool, foot: Vector3, out: Vector3, tall: float, lean: float, chance: RandomNumberGenerator) -> void:
	for i: int in 13:
		var share: float = 0.74 + 0.27 * i / 13.0
		var at: Vector3 = _along(foot, out, tall, lean, share)
		var turn: float = i * 2.4
		var away: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var size: float = lerpf(0.060, 0.034, i / 12.0) * chance.randf_range(0.85, 1.15)
		var tip: Vector3 = at + (away * 0.42 + Vector3.UP * 0.80 + out * 0.35).normalized() * size
		var side: Vector3 = away.cross(Vector3.UP) * 0.0062
		var belly: Vector3 = at.lerp(tip, 0.45)
		for corner: Vector3 in [at, belly + side, tip, at, tip, belly - side]:
			tool.set_normal((away + Vector3.UP * 0.5).normalized())
			tool.set_uv(Vector2(0.0, share * 0.98))
			tool.add_vertex(corner)


## A flat head of small white flowers, as yarrow has.
func _bloom(tool: SurfaceTool, tip: Vector3, chance: RandomNumberGenerator) -> void:
	for i: int in 18:
		var turn: float = i * 2.4
		var far: float = sqrt(i / 18.0) * 0.042
		var at: Vector3 = tip + Vector3(cos(turn) * far, chance.randf_range(0.0, 0.010) - far * 0.55, sin(turn) * far)
		var size: float = chance.randf_range(0.0066, 0.0092)
		# seen from the side as well as from above
		for tilt: Basis in [Basis(Vector3.RIGHT, chance.randf_range(-0.5, 0.5)), Basis(Vector3.RIGHT.rotated(Vector3.UP, turn), 1.2)]:
			for corner: Vector3 in [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK]:
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(0.0, 1.0))
				tool.add_vertex(at + tilt * corner * size)
