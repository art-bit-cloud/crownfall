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
const GRASS_SHARE: Array[float] = [0.35, 0.6, 0.9, 1.0]
const KINDS: Array[Dictionary] = [
	{"side": 6.0, "count": 2600, "reach": Vector4(-2.0, -1.0, 14.0, 20.0), "blades": 6, "joints": 2, "wide": 0.0085, "spread": 0.10, "tall": 0.52, "kind": 0},
	{"side": 14.0, "count": 3000, "reach": Vector4(12.0, 17.0, 46.0, 58.0), "blades": 5, "joints": 1, "wide": 0.023, "spread": 0.24, "tall": 0.50, "kind": 0, "soft": 0.35},
	{"side": 36.0, "count": 2400, "reach": Vector4(42.0, 54.0, 150.0, 190.0), "blades": 4, "joints": 0, "wide": 0.125, "spread": 0.60, "tall": 0.52, "kind": 0, "soft": 0.9},
	{"side": 10.0, "count": 420, "reach": Vector4(0.6, 1.2, 34.0, 48.0), "blades": 3, "joints": 4, "wide": 0.0044, "spread": 0.09, "tall": 0.98, "kind": 1},
	{"side": 10.0, "count": 620, "reach": Vector4(0.6, 1.2, 24.0, 32.0), "blades": 4, "joints": 1, "wide": 0.0036, "spread": 0.13, "tall": 0.62, "kind": 2},
]

## How far the finer meshes of each kind of grass go. Beyond it, the same plants with fewer pieces. The field of the title keeps the fine ones.
var fine_until: Array[float] = [INF, INF, INF, INF, INF]
## The images of the ground and the part of the land they cover. The open world has larger ones.
var maps: String = FIELD
var land: Rect2 = Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0)

var _air: Environment
var _heights: Image
var _masks: Image
var _mask_dots: PackedByteArray = []
var _hero: Node3D
var _beds: Array[Bed] = []
var _loose: GPUParticles3D


## The squares of one kind of grass.
class Bed:
	var side: float
	var end: float
	var around: int
	var nodes: Array[MultiMeshInstance3D] = []
	var many: MultiMesh
	## The same plants for who sees them from farther, from fine_until on. Null: only the fine ones.
	var light: MultiMesh
	var fine: float = INF
	var kind: int
	## Squares already looked up in the mask: if anything of this kind grows there.
	var grows: Dictionary[Vector2i, bool] = {}
	var middle: Vector2i = Vector2i(999999, 0)


func _ready() -> void:
	_heights = (load(maps + "height.res") as Texture2D).get_image()
	_masks = (load(maps + "mask.res") as Texture2D).get_image()
	_mask_dots = _masks.get_data()
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 3
	for data: Dictionary in KINDS:
		_beds.append(_make_bed(data, chance))
	_loose = _loose_leaves()
	add_child(_loose)
	Settings.graphics_changed.connect(_thin_out)
	_thin_out()


## Weaker cards draw fewer tufts. They are in no order, so none of the ground is left bald.
func _thin_out() -> void:
	for bed: Bed in _beds:
		for many: MultiMesh in [bed.many, bed.light]:
			if many != null:
				many.visible_instance_count = roundi(many.instance_count * GRASS_SHARE[Settings.graphics_quality])
	_loose.amount_ratio = GRASS_SHARE[Settings.graphics_quality]


## Takes its place in a world that already has air: from here on the air is only lent.
func settle() -> void:
	position = AWAY
	var world: WorldEnvironment = $WorldEnvironment
	_air = Grade.mark(world.environment, &"day", 1.25)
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
	var at: Vector2 = (Vector2(x, z) - land.position) / STEP
	at = at.clamp(Vector2.ZERO, land.size / STEP - Vector2.ONE * 0.001)
	var i: Vector2i = Vector2i(at)
	var part: Vector2 = at - Vector2(i)
	return lerpf(lerpf(_heights.get_pixel(i.x, i.y).r, _heights.get_pixel(i.x + 1, i.y).r, part.x),
			lerpf(_heights.get_pixel(i.x, i.y + 1).r, _heights.get_pixel(i.x + 1, i.y + 1).r, part.x), part.y)


## A place of the field in the world, on the ground.
func ground_point(x: float, z: float) -> Vector3:
	return to_global(Vector3(x, height(x, z), z))


## What the feet touch, by the place in the world.
func surface_at(where: Vector3) -> StringName:
	var at: Vector2i = Vector2i(Vector2(where.x - global_position.x, where.z - global_position.z) - land.position).clamp(Vector2i.ZERO, Vector2i(land.size) - Vector2i.ONE)
	return &"dirt" if _masks.get_pixelv(at).r > 0.4 else &"grass"


## Bare, trodden earth around some places: whole up to one distance, gone at the other. The grass and the ground read the same image.
func tread(places: Array[Vector2], whole: float, gone: float) -> void:
	var texture: ImageTexture = load(maps + "mask.res") as ImageTexture
	if texture == null:
		return
	for place: Vector2 in places:
		var reach: int = ceili(gone)
		for z: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var dot: Vector2i = Vector2i(place - land.position) + Vector2i(x, z)
				if not Rect2i(Vector2i.ZERO, _masks.get_size()).has_point(dot):
					continue
				var worn: float = 1.0 - smoothstep(whole, gone, (Vector2(dot) + Vector2.ONE * 0.5 + land.position).distance_to(place))
				var now: Color = _masks.get_pixelv(dot)
				_masks.set_pixelv(dot, Color(maxf(now.r, worn * 0.95), now.g, now.b * (1.0 - worn), now.a * (1.0 - worn)))
	_mask_dots = _masks.get_data()
	texture.update(_masks)
	for bed: Bed in _beds:
		bed.grows.clear()
		bed.middle = Vector2i(999999, 0)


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
	_loose.global_position = eye.global_position - eye.global_basis.z * 7.0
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
			# the shader ends each tuft at bed.end, give or take 1.5 m
			var away: float = eye.distance_to(eye.clamp(low, low + Vector2.ONE * bed.side))
			var is_near: bool = land.has_point(center) and away < bed.end + 2.0 and _grows(bed, cell)
			node.visible = is_near
			if is_near:
				if bed.light != null:
					node.multimesh = bed.many if away < bed.fine else bed.light
				node.position = Vector3(low.x, height(center.x, center.y), low.y)


## Nothing is drawn where the shader would shrink every plant to nothing. The same limits as in field_grass.gdshader.
func _grows(bed: Bed, cell: Vector2i) -> bool:
	if bed.grows.has(cell):
		return bed.grows[cell]
	var size: Vector2i = _masks.get_size()
	var from: Vector2i = (Vector2i((Vector2(cell) * bed.side - land.position).floor()) - Vector2i.ONE * 2).clamp(Vector2i.ZERO, size)
	var to: Vector2i = (Vector2i(((Vector2(cell) + Vector2.ONE) * bed.side - land.position).ceil()) + Vector2i.ONE * 2).clamp(Vector2i.ZERO, size)
	var found: bool = false
	for z: int in range(from.y, to.y):
		for i: int in range((z * size.x + from.x) * 4, (z * size.x + to.x) * 4, 4):
			if (_mask_dots[i] < 223) if bed.kind == 0 else ((_mask_dots[i + 2] > 106) if bed.kind == 1 else (_mask_dots[i + 3] > 30)):
				found = true
				break
		if found:
			break
	bed.grows[cell] = found
	return found


func _make_bed(data: Dictionary, chance: RandomNumberGenerator) -> Bed:
	var bed: Bed = Bed.new()
	bed.side = data["side"]
	bed.end = (data["reach"] as Vector4).w
	bed.around = ceili(bed.end / bed.side)
	bed.kind = data["kind"]
	bed.fine = fine_until[_beds.size()]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GRASS
	material.set_shader_parameter(&"height_map", load(maps + "height.res"))
	material.set_shader_parameter(&"mask_map", load(maps + "mask.res"))
	material.set_shader_parameter(&"map_middle", land.get_center())
	material.set_shader_parameter(&"map_size", land.size)
	material.set_shader_parameter(&"reach", data["reach"])
	material.set_shader_parameter(&"tall", data["tall"])
	material.set_shader_parameter(&"kind", data["kind"])
	material.set_shader_parameter(&"soft", data.get("soft", 0.0))
	var plain: Mesh = null
	if bed.fine < INF:
		# the same numbers, so that each blade is at the same place in both
		var same: RandomNumberGenerator = RandomNumberGenerator.new()
		same.state = chance.state
		plain = _tuft(data, same, true)
		plain.surface_set_material(0, material)
	var mesh: Mesh = _tuft(data, chance)
	mesh.surface_set_material(0, material)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = data["count"]
	# one in each small square, so that there are no bald places
	var line: int = ceili(sqrt(float(data["count"])))
	var order: Array = range(many.instance_count)
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = chance.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[j]
		order[j] = kept
	var places: Array[Transform3D] = []
	places.resize(many.instance_count)
	for i: int in many.instance_count:
		var at: Vector2 = (Vector2(i % line, i / line) + Vector2(chance.randf(), chance.randf())) / line * bed.side
		var size: float = chance.randf_range(0.8, 1.2)
		places[order[i]] = Transform3D(Basis(Vector3.UP, chance.randf() * TAU).scaled(Vector3(size, 1.0, size)), Vector3(at.x, 0.0, at.y))
		many.set_instance_transform(order[i], places[order[i]])
	bed.many = many
	if plain != null:
		bed.light = MultiMesh.new()
		bed.light.transform_format = MultiMesh.TRANSFORM_3D
		bed.light.mesh = plain
		bed.light.instance_count = many.instance_count
		for i: int in places.size():
			bed.light.set_instance_transform(i, places[i])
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


## Leaves that the same wind carries around the camera.
func _loose_leaves() -> GPUParticles3D:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(13.0, 3.5, 13.0)
	way.direction = Vector3(0.944, -0.12, 0.330)
	way.spread = 14.0
	way.initial_velocity_min = 1.6
	way.initial_velocity_max = 3.6
	way.gravity = Vector3(0.0, -0.22, 0.0)
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.angular_velocity_min = -160.0
	way.angular_velocity_max = 160.0
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 1.1
	way.turbulence_noise_scale = 3.2
	way.turbulence_influence_min = 0.05
	way.turbulence_influence_max = 0.16
	way.scale_min = 0.6
	way.scale_max = 1.3
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_texture = load(FIELD + "leaf_one.png")
	paint.albedo_color = Color(1.0, 0.86, 0.50)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.backlight_enabled = true
	paint.backlight = Color(0.3, 0.26, 0.1)
	var leaf: QuadMesh = QuadMesh.new()
	leaf.size = Vector2(0.10, 0.10)
	leaf.material = paint
	var leaves: GPUParticles3D = GPUParticles3D.new()
	leaves.name = "Leaves"
	leaves.amount = 34
	leaves.lifetime = 7.0
	leaves.preprocess = 7.0
	leaves.process_material = way
	leaves.draw_pass_1 = leaf
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	leaves.visibility_aabb = AABB(Vector3(-40, -15, -40), Vector3(80, 30, 80))
	return leaves


## Some blades from one root, 1 m tall: the shader gives the height. UV.y goes from the root to the tip.
func _tuft(data: Dictionary, chance: RandomNumberGenerator, is_light: bool = false) -> ArrayMesh:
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
		_blade(tool, foot, out, facing, tall, lean, data["wide"], maxi(int(data["joints"]) - (1 if data["kind"] == 0 else 3), 0) if is_light else int(data["joints"]), data["kind"] == 0)
		var tip: Vector3 = foot + out * lean * tall + Vector3.UP * tall * (1.0 - lean * 0.35)
		if data["kind"] == 1:
			_ear(tool, foot, out, tall, lean, chance, is_light)
		elif data["kind"] == 2:
			_bloom(tool, tip, chance, is_light)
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
func _ear(tool: SurfaceTool, foot: Vector3, out: Vector3, tall: float, lean: float, chance: RandomNumberGenerator, is_light: bool = false) -> void:
	for i: int in 13:
		var share: float = 0.74 + 0.27 * i / 13.0
		var at: Vector3 = _along(foot, out, tall, lean, share)
		var turn: float = i * 2.4
		var away: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var size: float = lerpf(0.060, 0.034, i / 12.0) * chance.randf_range(0.85, 1.15)
		# one of each two, wider
		if is_light and i % 2 == 1:
			continue
		var tip: Vector3 = at + (away * 0.42 + Vector3.UP * 0.80 + out * 0.35).normalized() * size
		var side: Vector3 = away.cross(Vector3.UP) * (0.0112 if is_light else 0.0062)
		var belly: Vector3 = at.lerp(tip, 0.45)
		for corner: Vector3 in [at, belly + side, tip, at, tip, belly - side]:
			tool.set_normal((away + Vector3.UP * 0.5).normalized())
			tool.set_uv(Vector2(0.0, share * 0.98))
			tool.add_vertex(corner)


## A flat head of small white flowers, as yarrow has.
func _bloom(tool: SurfaceTool, tip: Vector3, chance: RandomNumberGenerator, is_light: bool = false) -> void:
	for i: int in 18:
		var turn: float = i * 2.4
		var far: float = sqrt(i / 18.0) * 0.042
		var at: Vector3 = tip + Vector3(cos(turn) * far, chance.randf_range(0.0, 0.010) - far * 0.55, sin(turn) * far)
		var size: float = chance.randf_range(0.0066, 0.0092)
		# seen from the side as well as from above
		var tilts: Array[Basis] = [Basis(Vector3.RIGHT, chance.randf_range(-0.5, 0.5)), Basis(Vector3.RIGHT.rotated(Vector3.UP, turn), 1.2)]
		if is_light:
			# one of each three, larger, half of them from each side
			if i % 3 != 0:
				continue
			tilts = [tilts[(i / 3) % 2]]
			size *= 2.2
		for tilt: Basis in tilts:
			for corner: Vector3 in [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK]:
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(0.0, 1.0))
				tool.add_vertex(at + tilt * corner * size)
