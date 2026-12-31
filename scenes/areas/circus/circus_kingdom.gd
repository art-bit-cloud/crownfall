class_name CircusKingdom
extends Node3D
## The kingdom of the jester king: a whole circus. For now, its gate and the town that is seen from it: the way in, stalls, wagons, the broken
## carousel and, far off, the great tent with the crown, which shows where to go. See docs/REI_DO_CIRCO.md.
## The gate is at the origin and the way goes to -Z. The canvas is made by art/circus.py.

const CANVAS: Shader = preload("res://scenes/areas/circus/circus_canvas.gdshader")
const GROUND: Shader = preload("res://scenes/areas/circus/circus_ground.gdshader")
const SKY: Shader = preload("res://scenes/areas/circus/circus_sky.gdshader")
const WOOD: Shader = preload("res://scenes/areas/shaders/stone.gdshader")
const GRASS: Material = preload("res://assets/map/materials/grass.tres")
const GRASSES: Array[Mesh] = [preload("res://assets/map/meshes/grass_a.res"), preload("res://assets/map/meshes/grass_b.res"), preload("res://assets/map/meshes/grass_c.res")]
const MODELS: Dictionary[StringName, PackedScene] = {
	&"gate": preload("res://assets/models/circus/gate.glb"), &"stall": preload("res://assets/models/circus/stall.glb"),
	&"bigtop": preload("res://assets/models/circus/bigtop.glb"), &"post": preload("res://assets/models/circus/post.glb"),
	&"garland": preload("res://assets/models/circus/garland.glb"), &"carousel": preload("res://assets/models/circus/carousel.glb"),
	&"wagon": preload("res://assets/models/circus/wagon.glb"), &"horse": preload("res://assets/models/circus/horse.glb"),
	&"box": preload("res://assets/models/circus/box.glb"), &"cannon": preload("res://assets/models/circus/cannon.glb"),
	&"dummy": preload("res://assets/models/circus/dummy.glb"),
}
## Where the hero comes in, looking at the gate.
const START: Vector3 = Vector3(-0.6, 0.05, 19.0)
const TENT: Vector3 = Vector3(14.0, 0.0, -158.0)
const CAROUSEL: Vector3 = Vector3(-6.5, 0.0, -49.0)
## Where the hero may walk: from x, z to x, z.
const LAND: Rect2 = Rect2(-32.0, -94.0, 66.0, 118.0)
## Stalls: x, z, size, and how much it is turned away from the way.
const STALLS: Array[Vector4] = [
	Vector4(-13.2, 9.4, 1.15, -0.35), Vector4(-9.5, -17.0, 1.0, 0.1), Vector4(13.5, -24.0, 0.92, -0.2), Vector4(-13.0, -33.0, 1.12, -0.15), Vector4(-19.0, -26.0, 1.25, 0.3),
	Vector4(18.5, -40.0, 1.2, 0.1), Vector4(-22.0, -47.0, 1.0, 0.2), Vector4(22.0, -14.0, 1.15, 0.2), Vector4(17.5, -72.0, 1.1, 0.0),
	Vector4(-20.0, -74.0, 1.2, -0.1), Vector4(-23.0, -10.0, 1.1, -0.2), Vector4(26.0, -56.0, 1.3, 0.1), Vector4(-26.0, -60.0, 1.2, 0.0),
]
## Cage wagons: x, z, turn.
const WAGONS: Array[Vector3] = [Vector3(10.2, -17.0, 0.35), Vector3(-10.5, -25.5, 0.45), Vector3(15.5, -49.0, 1.9), Vector3(-24.0, -38.0, 2.4), Vector3(23.0, -30.0, 0.2)]
## Posts with a lamp, along the way: metres gone and side.
const POSTS: Array[Vector2] = [
	Vector2(11.0, -1.0), Vector2(18.0, 1.0), Vector2(26.0, -1.0), Vector2(33.0, 1.0), Vector2(41.0, 1.0), Vector2(56.0, 1.0),
	Vector2(80.0, -1.0), Vector2(86.0, 1.0),
]
## Two benches of dummies that watch whoever comes in, by the way: metres from it, z, and how many sit.
const CROWD: Array[Vector3] = [Vector3(-7.6, -35.0, 3), Vector3(-8.6, -37.2, 4)]
const POST_OFF: float = 5.0
const WARM: Color = Color(1.0, 0.62, 0.28)

var dice: RandomNumberGenerator = RandomNumberGenerator.new()

var _paints: Dictionary[StringName, Material] = {}


func _ready() -> void:
	dice.seed = 5
	_mix_paints()
	_lay_ground()
	_raise_gate()
	_fill_town()
	_hang_lamps()
	_grow_grass()
	_lay_mist()


static func air() -> Environment:
	var air: Environment = (load("res://scenes/areas/arena_environment.tres") as Environment).duplicate(true)
	var dusk: ShaderMaterial = ShaderMaterial.new()
	dusk.shader = SKY
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	air.sky.sky_material = dusk
	air.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.60, 0.68, 0.82)
	air.ambient_light_energy = 0.42
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.adjustment_saturation = 0.92
	air.tonemap_exposure = 0.92
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	air.fog_light_color = Color(0.170, 0.192, 0.230)
	air.fog_density = 0.0052
	air.fog_sky_affect = 0.0
	air.volumetric_fog_enabled = true
	air.volumetric_fog_density = 0.004
	air.volumetric_fog_albedo = Color(0.72, 0.78, 0.88)
	return air


static func light(key: DirectionalLight3D, rim: DirectionalLight3D) -> void:
	key.basis = Basis.looking_at(-Vector3(-0.95, 0.62, 0.42).normalized())
	key.light_color = Color(0.80, 0.86, 1.0)
	key.light_energy = 0.95
	key.light_specular = 0.2
	key.directional_shadow_max_distance = 70.0
	rim.basis = Basis.looking_at(-Vector3(0.12, 0.28, -1.0).normalized())
	rim.light_color = Color(1.0, 0.74, 0.52)
	rim.light_energy = 0.45
	rim.light_specular = 0.0


## The middle of the way, by z. The same as in circus_ground.gdshader.
static func lane_x(z: float) -> float:
	var gone: float = maxf(-z, 0.0)
	return 14.0 * smoothstep(20.0, 150.0, gone) + 5.0 * sin(gone * 0.06) * smoothstep(0.0, 20.0, gone)


# --- materials ---------------------------------------------------------------

func _mix_paints() -> void:
	_paints[&"canvas"] = _paint(CANVAS)
	_paints[&"canvas_eyes"] = _paint(CANVAS, {&"has_eyes": true, &"patches": 0.20})
	_paints[&"canvas_far"] = _paint(CANVAS, {&"patches": 0.10, &"thread": 0.0, &"dirt": 0.7})
	var plank: Dictionary[StringName, Variant] = {
		&"map_a": load("res://assets/textures/map/medieval_wood_a.png"), &"map_b": load("res://assets/textures/map/medieval_wood_b.png"),
		&"tint": Vector3(0.62, 0.52, 0.44), &"moss": 0.0, &"uses_uv": true,
	}
	_paints[&"wood"] = _paint(WOOD, plank)
	_paints[&"wood_box"] = _paint(WOOD, plank)
	_paints[&"rope"] = _plain(Color(0.33, 0.25, 0.155), 0.95)
	_paints[&"iron"] = _plain(Color(0.045, 0.045, 0.05), 0.55, 0.7)
	_paints[&"dark"] = _plain(Color(0.030, 0.032, 0.045), 1.0)
	_paints[&"flag"] = _plain(Color(0.36, 0.05, 0.06), 0.95)
	var gold: StandardMaterial3D = _plain(Color(0.78, 0.52, 0.17), 0.42, 0.6)
	# it shows the way from everywhere
	gold.emission_enabled = true
	gold.emission = Color(0.62, 0.36, 0.09)
	gold.emission_energy_multiplier = 0.9
	_paints[&"gold"] = gold
	var lamp: StandardMaterial3D = _plain(Color(1.0, 0.72, 0.36), 0.6)
	lamp.emission_enabled = true
	lamp.emission = WARM
	lamp.emission_energy_multiplier = 7.0
	_paints[&"glow"] = lamp


static func _paint(shader: Shader, values: Dictionary[StringName, Variant] = {}) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	for key: StringName in values:
		paint.set_shader_parameter(key, values[key])
	return paint


static func _plain(color: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = rough
	paint.metallic = metal
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


# --- pieces ------------------------------------------------------------------

func _stand(model: StringName, where: Vector3, turn: float = 0.0, size: float = 1.0, is_far: bool = false) -> Node3D:
	var piece: Node3D = MODELS[model].instantiate()
	piece.position = where
	piece.rotation.y = turn
	piece.scale = Vector3.ONE * size
	add_child(piece)
	for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			var paint: StringName = StringName(part.mesh.surface_get_material(i).resource_name)
			if is_far and paint == &"canvas":
				paint = &"canvas_far"
			if _paints.has(paint):
				part.set_surface_override_material(i, _paints[paint])
			if paint in [&"glow", &"rope"]:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece


## A model of Meshy, about 1 m long and with its middle anywhere: as long as asked and with its feet on the place.
func _stand_prop(model: StringName, where: Vector3, turn: float, length: float) -> Node3D:
	var piece: Node3D = _stand(model, Vector3.ZERO)
	var box: AABB = AABB()
	for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var own: AABB = part.transform * part.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	var size: float = length / box.size.x
	piece.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), where) * Transform3D(Basis.IDENTITY, -Vector3(box.get_center().x, box.position.y, box.get_center().z))
	return piece


func _solid(shape: Shape3D, where: Vector3, turn: float = 0.0, layer: int = 65) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = where
	body.rotation.y = turn
	var touch: CollisionShape3D = CollisionShape3D.new()
	touch.shape = shape
	body.add_child(touch)
	add_child(body)


func _block(size: Vector3, where: Vector3, turn: float = 0.0, layer: int = 65) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	_solid(shape, where, turn, layer)


func _drum(radius: float, tall: float, where: Vector3, layer: int = 65) -> void:
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall
	_solid(shape, where + Vector3.UP * tall * 0.5, 0.0, layer)


# --- the place ---------------------------------------------------------------

func _lay_ground() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(900.0, 900.0)
	plane.subdivide_width = 180
	plane.subdivide_depth = 180
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	floor_mesh.mesh = plane
	floor_mesh.material_override = _paint(GROUND, {
		&"mud_a": load("res://assets/textures/map/mud_forest_a.png"), &"mud_b": load("res://assets/textures/map/mud_forest_b.png"),
		&"dirt_a": load("res://assets/textures/map/brown_mud_02_a.png"), &"dirt_b": load("res://assets/textures/map/brown_mud_02_b.png"),
	})
	floor_mesh.position = Vector3(0.0, 0.0, -80.0)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mesh.custom_aabb = AABB(Vector3(-450.0, -5.0, -450.0), Vector3(900.0, 80.0, 900.0))
	add_child(floor_mesh)
	_block(Vector3(300.0, 1.0, 300.0), Vector3(0.0, -0.5, -80.0))
	# nobody leaves the land, and the fence does not push the camera
	var middle: Vector2 = LAND.get_center()
	for side: float in [-1.0, 1.0]:
		_block(Vector3(1.0, 12.0, LAND.size.y), Vector3(middle.x + side * LAND.size.x * 0.5, 6.0, middle.y), 0.0, 1)
		_block(Vector3(LAND.size.x, 12.0, 1.0), Vector3(middle.x, 6.0, middle.y + side * LAND.size.y * 0.5), 0.0, 1)


func _raise_gate() -> void:
	_stand(&"gate", Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_drum(3.7, 16.0, Vector3(side * 10.4, 0.0, -0.3))
		var spots: Array[Vector2] = [Vector2(10.4, -0.6), Vector2(19.5, -1.6), Vector2(28.5, -4.4), Vector2(37.5, -9.0)]
		for i: int in spots.size() - 1:
			var from: Vector3 = Vector3(side * spots[i].x, 5.0, spots[i].y)
			var to: Vector3 = Vector3(side * spots[i + 1].x, 5.0, spots[i + 1].y)
			_block(Vector3(from.distance_to(to) + 0.4, 10.0, 0.9), (from + to) * 0.5, atan2(-(to.z - from.z), to.x - from.x))
		# the lamps of the eyes, in front of the dark lining
		var eye: OmniLight3D = _lamp(Vector3(side * 3.75, 13.0 + (0.5 if side > 0.0 else 0.0), -0.2), 3.0, 7.0)
		eye.shadow_enabled = false


func _fill_town() -> void:
	for spot: Vector4 in STALLS:
		var to_way: float = signf(lane_x(spot.y) - spot.x)
		_stand(&"stall", Vector3(spot.x, 0.0, spot.y), to_way * 0.95 + spot.w, spot.z)
		_drum(2.45 * spot.z, 4.0, Vector3(spot.x, 0.0, spot.y))
	for spot: Vector3 in WAGONS:
		var where: Vector3 = Vector3(spot.x, 0.0, spot.y)
		_stand_prop(&"wagon", where, spot.z, 5.6)
		_block(Vector3(5.0, 3.6, 2.4), where + Vector3.UP * 1.8, spot.z)
	var wheel: Node3D = _stand(&"carousel", CAROUSEL + Vector3.DOWN * 0.15)
	wheel.rotation = Vector3(0.13, 0.4, -0.17)
	_drum(4.7, 5.0, CAROUSEL)
	for i: int in 10:
		var turn: float = TAU * i / 10.0
		if i in [3, 7]:
			continue
		var horse: Node3D = _stand_prop(&"horse", Vector3(cos(turn) * 3.5, 0.85 + 0.5 * absf(sin(i * 1.9)), -sin(turn) * 3.5), turn + PI * 0.5, 1.9)
		horse.reparent(wheel, false)
	# two that fell
	var fallen: Node3D = _stand_prop(&"horse", CAROUSEL + Vector3(6.6, 0.45, 3.0), 0.7, 1.9)
	fallen.rotate_object_local(Vector3.RIGHT, 1.35)
	var box: Vector3 = Vector3(lane_x(-24.0) - 5.4, 0.0, -24.0)
	_stand_prop(&"box", box, 0.5, 1.25)
	_block(Vector3(1.1, 1.0, 1.1), box + Vector3.UP * 0.5, 0.5)
	var cannon: Vector3 = Vector3(lane_x(-37.0) + 6.4, 0.0, -37.0)
	_stand_prop(&"cannon", cannon, 2.6, 2.3)
	_block(Vector3(2.0, 2.2, 3.0), cannon + Vector3.UP * 1.1, 2.6)
	for row: Vector3 in CROWD:
		_seat(Vector3(lane_x(row.y) + row.x, 0.0, row.y), 0.35, int(row.z))
	_stand(&"bigtop", TENT, -0.1, 0.8, true)


## A bench and the dummies on it. They look at +Z, where the hero comes from.
func _seat(where: Vector3, turn: float, many: int) -> void:
	var plank: BoxMesh = BoxMesh.new()
	plank.size = Vector3(many * 0.95 + 0.5, 0.09, 0.42)
	var stand: Basis = Basis(Vector3.UP, turn)
	var bench: MeshInstance3D = MeshInstance3D.new()
	bench.mesh = plank
	bench.material_override = _paints[&"wood"]
	bench.transform = Transform3D(stand, where + Vector3.UP * 0.40)
	add_child(bench)
	for side: float in [-1.0, 1.0]:
		var leg: BoxMesh = BoxMesh.new()
		leg.size = Vector3(0.12, 0.38, 0.38)
		var foot: MeshInstance3D = MeshInstance3D.new()
		foot.mesh = leg
		foot.material_override = _paints[&"wood"]
		foot.transform = Transform3D(stand, where + stand * Vector3(side * many * 0.42, 0.18, 0.0))
		add_child(foot)
	for i: int in many:
		var place: Vector3 = where + stand * Vector3((i - (many - 1) * 0.5) * 0.95, 0.0, 0.20)
		_stand_prop(&"dummy", place, turn + dice.randf_range(-0.25, 0.25), dice.randf_range(0.66, 0.74))
	_block(Vector3(plank.size.x, 1.4, 0.8), where + Vector3.UP * 0.7, turn)


func _post_place(post: Vector2) -> Vector3:
	return Vector3(lane_x(-post.x) + post.y * POST_OFF, 0.0, -post.x)


func _hang_lamps() -> void:
	for i: int in POSTS.size():
		var where: Vector3 = _post_place(POSTS[i])
		# the arm looks at the way
		_stand(&"post", where, 0.0 if POSTS[i].y < 0.0 else PI)
		_drum(0.16, 5.0, where, 1)
		_lamp(where + Vector3(-POSTS[i].y * 0.88, 4.4, 0.0), 2.4, 9.0)
		if i + 1 < POSTS.size() and POSTS[i + 1].x - POSTS[i].x < 20.0:
			_hang_garland(where + Vector3.UP * 5.1, _post_place(POSTS[i + 1]) + Vector3.UP * 5.1)
	for spot: Vector4 in STALLS:
		if absf(spot.x) < 20.0:
			var out: Vector3 = Vector3(0.9, 1.9, 2.5).rotated(Vector3.UP, signf(lane_x(spot.y) - spot.x) * 0.95 + spot.w) * spot.z
			_lamp(Vector3(spot.x, 0.0, spot.y) + out, 2.0, 6.0)


func _hang_garland(from: Vector3, to: Vector3) -> void:
	var piece: Node3D = _stand(&"garland", from)
	var way: Vector3 = to - from
	piece.transform = Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)) * Basis.from_scale(Vector3(way.length() / 8.0, 1.0, 1.0)), from)


func _lamp(where: Vector3, energy: float, reach: float) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = WARM
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_specular = 0.3
	lamp.position = where
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 60.0
	lamp.distance_fade_length = 20.0
	add_child(lamp)
	return lamp


func _grow_grass() -> void:
	for kind: int in GRASSES.size():
		var places: Array[Transform3D] = []
		for i: int in 2600:
			var spot: Vector2 = Vector2(dice.randf_range(-34.0, 36.0), dice.randf_range(-96.0, 34.0))
			var off: float = absf(spot.x - lane_x(spot.y))
			if off < dice.randf_range(3.2, 6.5) or spot.distance_to(Vector2(-3.0, -50.0)) < dice.randf_range(8.0, 12.0):
				continue
			var stand: Basis = Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.5, 1.15))
			places.append(Transform3D(stand, Vector3(spot.x, 0.0, spot.y)))
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = GRASSES[kind]
		many.instance_count = places.size()
		for i: int in places.size():
			many.set_instance_transform(i, places[i])
		var field: MultiMeshInstance3D = MultiMeshInstance3D.new()
		field.multimesh = many
		field.material_override = GRASS
		field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(field)


## Mist that lies on the ground, thicker at the feet of the canvas.
func _lay_mist() -> void:
	for bed: Array in [[Vector3(-14.0, 0.8, 3.5), Vector3(18.0, 2.6, 12.0), 0.13], [Vector3(15.0, 0.8, 3.0), Vector3(18.0, 2.6, 12.0), 0.14], [Vector3(2.0, 0.8, -52.0), Vector3(80.0, 3.0, 90.0), 0.045]]:
		var paint: FogMaterial = FogMaterial.new()
		paint.density = bed[2]
		paint.albedo = Color(0.74, 0.80, 0.90)
		paint.height_falloff = 1.1
		paint.edge_fade = 0.6
		var mist: FogVolume = FogVolume.new()
		mist.size = bed[1]
		mist.position = bed[0]
		mist.material = paint
		add_child(mist)
