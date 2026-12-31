class_name CircusKingdom
extends Node3D
## The kingdom of the jester king: a whole circus. For now, its gate and the town that is seen from it: the way in, stalls, wagons, the broken
## carousel and, far off, the great tent with the crown, which shows where to go. See docs/REI_DO_CIRCO.md.
## The gate is at the origin and the way goes to -Z. The canvas is made by art/circus.py.

const CANVAS: Shader = preload("res://scenes/areas/circus/circus_canvas.gdshader")
const GROUND: Shader = preload("res://scenes/areas/circus/circus_ground.gdshader")
const SKY: Shader = preload("res://scenes/areas/circus/circus_sky.gdshader")
const WOOD: Shader = preload("res://scenes/areas/shaders/stone.gdshader")
const DOLL: Shader = preload("res://scenes/areas/circus/circus_doll.gdshader")
const EYES: Shader = preload("res://scenes/areas/circus/circus_eyes.gdshader")
const GRASS: Shader = preload("res://scenes/areas/shaders/grass.gdshader")
const TREES: Array[Mesh] = [preload("res://assets/map/meshes/dead_tree_a.res"), preload("res://assets/map/meshes/dead_tree_b.res"), preload("res://assets/map/meshes/dead_tree_c.res"), preload("res://assets/map/meshes/dead_tree_d.res")]
const GRASSES: Array[Mesh] = [preload("res://assets/map/meshes/grass_a.res"), preload("res://assets/map/meshes/grass_b.res"), preload("res://assets/map/meshes/grass_c.res")]
const MODELS: Dictionary[StringName, PackedScene] = {
	&"gate": preload("res://assets/models/circus/gate.glb"), &"stall": preload("res://assets/models/circus/stall.glb"),
	&"bigtop": preload("res://assets/models/circus/bigtop.glb"), &"post": preload("res://assets/models/circus/post.glb"),
	&"side_a": preload("res://assets/models/circus/side_a.glb"), &"side_b": preload("res://assets/models/circus/side_b.glb"),
	&"lamp": preload("res://assets/models/circus/lamp.glb"),
	&"garland": preload("res://assets/models/circus/garland.glb"), &"carousel": preload("res://assets/models/circus/carousel.glb"),
	&"wagon": preload("res://assets/models/circus/wagon.glb"), &"horse": preload("res://assets/models/circus/horse.glb"),
	&"box": preload("res://assets/models/circus/box.glb"), &"cannon": preload("res://assets/models/circus/cannon.glb"),
	&"dummy": preload("res://assets/models/circus/dummy.glb"), &"king": preload("res://assets/models/circus/king.glb"),
}
## Where the hero comes in, looking at the gate.
const START: Vector3 = Vector3(-0.6, 0.05, 19.0)
const TENT: Vector3 = Vector3(14.0, 0.0, -158.0)
const CAROUSEL: Vector3 = Vector3(-6.5, 0.0, -49.0)
## Outside of the gate the hero stays between the woods: from x, z to x, z.
const FRONT: Rect2 = Rect2(-30.0, -8.0, 60.0, 36.0)
## The wall that closes the circus: its middle, and how far it goes to the sides and to the ends.
const RING: Vector2 = Vector2(4.0, -105.0)
const RING_SIZE: Vector2 = Vector2(60.0, 98.0)
## Where the wall of the gate ends.
const GATE_END: Vector2 = Vector2(46.0, -15.5)
## Stalls: x, z, size, and how much it is turned away from the way.
const STALLS: Array[Vector4] = [
	Vector4(-13.2, 9.4, 1.15, -0.35), Vector4(-9.5, -17.0, 1.0, 0.1), Vector4(13.5, -24.0, 0.92, -0.2), Vector4(-13.0, -33.0, 1.12, -0.15), Vector4(-19.0, -26.0, 1.25, 0.3),
	Vector4(18.5, -40.0, 1.2, 0.1), Vector4(-22.0, -47.0, 1.0, 0.2), Vector4(22.0, -14.0, 1.15, 0.2), Vector4(17.5, -72.0, 1.1, 0.0),
	Vector4(-20.0, -74.0, 1.2, -0.1), Vector4(-23.0, -10.0, 1.1, -0.2), Vector4(26.0, -56.0, 1.3, 0.1), Vector4(-26.0, -60.0, 1.2, 0.0),
	Vector4(-8.0, -90.0, 1.3, 0.1), Vector4(17.5, -98.0, 1.15, -0.1), Vector4(0.0, -111.0, 1.4, 0.2), Vector4(29.0, -115.0, 1.3, 0.0),
	Vector4(-12.0, -126.0, 1.5, 0.1), Vector4(35.0, -90.0, 1.5, -0.2),
]
## Cage wagons: x, z, turn.
const WAGONS: Array[Vector3] = [Vector3(10.2, -17.0, 0.35), Vector3(-10.5, -25.5, 0.45), Vector3(15.5, -49.0, 1.9), Vector3(-24.0, -38.0, 2.4), Vector3(23.0, -30.0, 0.2),
	Vector3(-15.0, -102.0, 0.8), Vector3(27.0, -77.0, 2.0), Vector3(25.0, -127.0, 0.9), Vector3(-3.0, -78.0, 0.3)]
## Posts with a lamp, along the way: metres gone and side.
const POSTS: Array[Vector2] = [
	Vector2(11.0, -1.0), Vector2(18.0, 1.0), Vector2(26.0, -1.0), Vector2(33.0, 1.0), Vector2(41.0, 1.0), Vector2(56.0, 1.0),
	Vector2(72.0, -1.0), Vector2(80.0, 1.0), Vector2(88.0, -1.0), Vector2(96.0, 1.0), Vector2(104.0, -1.0), Vector2(113.0, 1.0), Vector2(122.0, -1.0),
]
## Two benches of dummies that watch whoever comes in, by the way: metres from it, z, and how many sit.
const CROWD: Array[Vector3] = [Vector3(-7.6, -35.0, 3), Vector3(-8.6, -37.2, 4)]
const POST_OFF: float = 5.0
## Where the king stands and looks, one place after the other, and how near one gets before he is gone.
const KING_SPOTS: Array[Vector3] = [Vector3(0.4, -11.0, 16.0), Vector3(7.6, -42.0, 15.0), Vector3(9.5, -84.0, 19.0), Vector3(12.4, -132.0, 15.0)]
const KING_REST: float = 3.0
## The blackout at the carousel: when it starts to be dark, when the lamps come back, red.
const HUSH: float = 1.1
const BLACKOUT: float = 3.6
const BLACKOUT_REACH: float = 13.0
const BLOOD: Color = Color(1.0, 0.13, 0.05)
const WARM: Color = Color(1.0, 0.62, 0.28)

## Who the dolls look at. Without a hero nothing here moves.
var hero: Node3D
## Lent by the place, so that a blackout is a blackout.
var world: Environment
var suns: Array[DirectionalLight3D] = []
var dice: RandomNumberGenerator = RandomNumberGenerator.new()

var _paints: Dictionary[StringName, Material] = {}
var _dolls: Array[Node3D] = []
var _hung: Array[Node3D] = []
var _lamps: Array[OmniLight3D] = []
var _pupils: Array[Node3D] = []
var _wheel: Node3D
var _wheel_speed: float = 0.0
var _follower: Node3D
var _music: AudioStreamPlayer3D
var _time: float = 0.0
var _king: Node3D
var _king_spot: int = 0
var _king_rest: float = 0.0
var _blink: float = 0.0
var _visits: int = 0
## Seconds since the blackout began; below zero, it has not.
var _dark_time: float = -1.0
var _is_red: bool = false
var _circle: Array[Node3D] = []
## The lamps along the way: the light, the pieces that shine with it, and whether it still burns.
var _way_lamps: Array[Dictionary] = []
var _bright: Dictionary[StringName, float] = {}


func _ready() -> void:
	dice.seed = 5
	_mix_paints()
	_lay_ground()
	_raise_gate()
	_close_the_ring()
	_plant_the_wood()
	_fill_town()
	_wake_the_dolls()
	_hang_lamps()
	_grow_grass()
	_lay_mist()
	_add_sounds()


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
	air.ambient_light_energy = 0.33
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.adjustment_saturation = 0.92
	air.tonemap_exposure = 0.92
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	air.fog_light_color = Color(0.082, 0.096, 0.112)
	air.fog_density = 0.0085
	air.fog_sky_affect = 0.0
	air.volumetric_fog_enabled = true
	air.volumetric_fog_density = 0.007
	air.volumetric_fog_albedo = Color(0.66, 0.78, 0.80)
	return air


static func light(key: DirectionalLight3D, rim: DirectionalLight3D) -> void:
	key.basis = Basis.looking_at(-Vector3(-0.95, 0.62, 0.42).normalized())
	key.light_color = Color(0.80, 0.86, 1.0)
	key.light_energy = 0.72
	key.light_specular = 0.0
	key.directional_shadow_max_distance = 90.0
	rim.basis = Basis.looking_at(-Vector3(0.12, 0.28, -1.0).normalized())
	rim.light_color = Color(1.0, 0.74, 0.52)
	rim.light_energy = 0.40
	rim.light_specular = 0.0
	rim.light_volumetric_fog_energy = 0.35


## The middle of the way, by z. The same as in circus_ground.gdshader.
static func lane_x(z: float) -> float:
	var gone: float = maxf(-z, 0.0)
	return 14.0 * smoothstep(20.0, 150.0, gone) + 5.0 * sin(gone * 0.06) * smoothstep(0.0, 20.0, gone)


# --- materials ---------------------------------------------------------------

func _mix_paints() -> void:
	_paints[&"canvas"] = _paint(CANVAS)
	_paints[&"canvas_eyes"] = _paint(CANVAS, {&"has_eyes": true, &"patches": 0.20, &"torn": 0.0})
	_paints[&"canvas_far"] = _paint(CANVAS, {&"patches": 0.10, &"thread": 0.0, &"dirt": 0.7, &"torn": 0.0})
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
		&"leaf_a": load("res://assets/textures/map/forest_leaves_03_a.png"), &"leaf_b": load("res://assets/textures/map/forest_leaves_03_b.png"),
	})
	floor_mesh.position = Vector3(0.0, 0.0, -80.0)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mesh.custom_aabb = AABB(Vector3(-450.0, -5.0, -450.0), Vector3(900.0, 80.0, 900.0))
	add_child(floor_mesh)
	_block(Vector3(300.0, 1.0, 300.0), Vector3(0.0, -0.5, -80.0))
	# nobody leaves by the woods, and this fence does not push the camera
	var middle: Vector2 = FRONT.get_center()
	for side: float in [-1.0, 1.0]:
		_block(Vector3(1.0, 12.0, FRONT.size.y), Vector3(middle.x + side * FRONT.size.x * 0.5, 6.0, middle.y), 0.0, 1)
	_block(Vector3(FRONT.size.x, 12.0, 1.0), Vector3(middle.x, 6.0, FRONT.end.y), 0.0, 1)


## The corners of the wall, from the left end of the gate, around the back, to its right end.
static func ring_corners() -> PackedVector2Array:
	var line: PackedVector2Array = [Vector2(-GATE_END.x, GATE_END.y)]
	for i: int in range(1, 400):
		var turn: float = lerpf(2.154, TAU + 0.987, i / 400.0)
		var side: Vector2 = Vector2(signf(cos(turn)) * sqrt(absf(cos(turn))), signf(sin(turn)) * sqrt(absf(sin(turn))))
		line.append(RING + side * RING_SIZE)
	line.append(GATE_END)
	var length: float = 0.0
	for i: int in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	var each: float = length / roundf(length / 15.5)
	var corners: PackedVector2Array = [line[0]]
	var gone: float = 0.0
	for i: int in line.size() - 1:
		gone += line[i].distance_to(line[i + 1])
		if gone >= each * corners.size() - 0.01:
			corners.append(line[i + 1])
	return corners


func _close_the_ring() -> void:
	var corners: PackedVector2Array = ring_corners()
	for i: int in corners.size() - 1:
		var way: Vector2 = corners[i + 1] - corners[i]
		var middle: Vector2 = (corners[i] + corners[i + 1]) * 0.5
		var turn: float = atan2(-way.y, way.x)
		var piece: Node3D = _stand(&"side_a" if i % 2 == 0 else &"side_b", Vector3(middle.x, 0.0, middle.y), turn)
		piece.scale = Vector3((way.length() + 0.2) / 16.0, 1.0 + 0.10 * sin(i * 2.3), 1.0)
		_block(Vector3(way.length() + 0.6, 12.0, 1.0), Vector3(middle.x, 6.0, middle.y), turn)
		# old tents crowd against the wall
		var inside: Vector2 = Vector2(sin(turn), cos(turn))
		var spot: Vector2 = middle + inside * dice.randf_range(9.0, 13.0)
		if dice.randf() < 0.72 and spot.distance_to(Vector2(TENT.x, TENT.z)) > 34.0 and spot.y < -24.0:
			var size: float = dice.randf_range(1.25, 2.0)
			_stand(&"stall", Vector3(spot.x, 0.0, spot.y), turn + dice.randf_range(-0.5, 0.5), size)
			_drum(2.45 * size, 5.0, Vector3(spot.x, 0.0, spot.y))


## Dead trees at both sides of the way outside, and behind whoever arrives.
func _plant_the_wood() -> void:
	var bark: Material = TREES[0].surface_get_material(0)
	var places: Array[Array] = [[], [], [], []]
	for i: int in 150:
		var spot: Vector2 = Vector2(dice.randf_range(-72.0, 72.0), dice.randf_range(4.0, 78.0))
		var near_way: float = 17.0 if spot.y < 30.0 else 7.0
		if absf(spot.x) < near_way + dice.randf_range(0.0, 7.0) or (absf(spot.x) < 50.0 and spot.y < 9.0):
			continue
		var stand: Basis = Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.8, 1.45))
		(places[i % 4] as Array).append(Transform3D(stand, Vector3(spot.x, -0.1, spot.y)))
	for kind: int in 4:
		_scatter(TREES[kind], places[kind], bark, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func _scatter(mesh: Mesh, places: Array, paint: Material, shadow: GeometryInstance3D.ShadowCastingSetting) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var field: MultiMeshInstance3D = MultiMeshInstance3D.new()
	field.multimesh = many
	field.material_override = paint
	field.cast_shadow = shadow
	add_child(field)
	return field


func _raise_gate() -> void:
	_stand(&"gate", Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_drum(3.7, 16.0, Vector3(side * 10.4, 0.0, -0.3))
		var spots: Array[Vector2] = [Vector2(10.4, -0.6), Vector2(19.5, -1.6), Vector2(28.5, -4.4), Vector2(37.5, -9.0)]
		for i: int in spots.size() - 1:
			var from: Vector3 = Vector3(side * spots[i].x, 5.0, spots[i].y)
			var to: Vector3 = Vector3(side * spots[i + 1].x, 5.0, spots[i + 1].y)
			_block(Vector3(from.distance_to(to) + 0.4, 10.0, 0.9), (from + to) * 0.5, atan2(-(to.z - from.z), to.x - from.x))
		# the lamp of each eye, in front of the dark lining: it follows the hero as a pupil does
		var eye: Node3D = _stand(&"lamp", Vector3(side * 3.75, 14.75 + (0.5 if side > 0.0 else 0.0), -0.55), 0.0, 2.3)
		eye.set_meta(&"home", eye.position.x)
		_pupils.append(eye)
		_lamp(Vector3(side * 3.75, 13.0 + (0.5 if side > 0.0 else 0.0), -0.2), 3.0, 7.0)
		# a light from below, as under a face that tells a story in the dark
		_stand(&"lamp", Vector3(side * 7.4, 0.85, 6.2), 0.4, 1.2)
		_lamp(Vector3(side * 7.0, 0.9, 5.6), 5.0, 17.0)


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
	_wheel = wheel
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
		_seat(Vector3(lane_x(row.y) + row.x, 0.0, row.y), PI + 0.15, int(row.z))
	# a lamp on the ground lights their smiles from below
	var foot: Vector3 = Vector3(lane_x(-32.4) - 6.0, 0.7, -32.4)
	_stand(&"lamp", foot, 0.3)
	_lamp(foot + Vector3(0.0, 0.1, 0.0), 2.6, 7.5)
	_stand(&"bigtop", TENT, -0.1, 0.8, true)
	_drum(21.5, 14.0, TENT)


## A bench and the dolls on it. Their bodies look at the show; their heads, at the hero.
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
		var guest: Node3D = _doll(place, turn + dice.randf_range(-0.12, 0.12), dice.randf_range(0.66, 0.74))
		_dolls.append(guest)
		_circle.append(guest)
	_block(Vector3(plank.size.x, 1.4, 0.8), where + Vector3.UP * 0.7, turn)


func _post_place(post: Vector2) -> Vector3:
	return Vector3(lane_x(-post.x) + post.y * POST_OFF, 0.0, -post.x)


func _hang_lamps() -> void:
	for i: int in POSTS.size():
		var where: Vector3 = _post_place(POSTS[i])
		# the arm looks at the way
		var pieces: Array[Node3D] = [_stand(&"post", where, 0.0 if POSTS[i].y < 0.0 else PI)]
		_drum(0.16, 5.0, where, 1)
		var light: OmniLight3D = _lamp(where + Vector3(-POSTS[i].y * 0.88, 4.4, 0.0), 2.4, 9.0)
		if i + 1 < POSTS.size() and POSTS[i + 1].x - POSTS[i].x < 20.0:
			pieces.append(_hang_garland(where + Vector3.UP * 5.1, _post_place(POSTS[i + 1]) + Vector3.UP * 5.1))
		_way_lamps.append({&"light": light, &"pieces": pieces, &"burns": true})
	for spot: Vector4 in STALLS:
		if absf(spot.x) < 20.0:
			var out: Vector3 = Vector3(0.9, 1.9, 2.5).rotated(Vector3.UP, signf(lane_x(spot.y) - spot.x) * 0.95 + spot.w) * spot.z
			_lamp(Vector3(spot.x, 0.0, spot.y) + out, 2.0, 6.0)


func _hang_garland(from: Vector3, to: Vector3) -> Node3D:
	var piece: Node3D = _stand(&"garland", from)
	var way: Vector3 = to - from
	piece.transform = Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)) * Basis.from_scale(Vector3(way.length() / 8.0, 1.0, 1.0)), from)
	return piece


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
	lamp.set_meta(&"energy", energy)
	_lamps.append(lamp)
	add_child(lamp)
	return lamp


## Neglected grass, in beds of 24 m so that what is far or behind is not drawn.
func _grow_grass() -> void:
	var paint: ShaderMaterial = _paint(GRASS, {
		&"root_color": Color(0.085, 0.080, 0.052), &"tip_color": Color(0.270, 0.255, 0.140), &"moss_color": Color(0.170, 0.180, 0.105), &"dry_color": Color(0.400, 0.330, 0.200),
	})
	var beds: Dictionary[Vector3i, Array] = {}
	for i: int in 52000:
		var spot: Vector2 = Vector2(dice.randf_range(-54.0, 62.0), dice.randf_range(-200.0, 44.0))
		var off: float = absf(spot.x - lane_x(spot.y))
		if off < dice.randf_range(2.6, 6.0) or spot.distance_to(Vector2(-3.0, -50.0)) < dice.randf_range(8.0, 12.0) or spot.distance_to(Vector2(TENT.x, TENT.z)) < 23.0:
			continue
		# in clumps, with bare ground between them
		if sin(spot.x * 0.61 + sin(spot.y * 0.37) * 2.0) + sin(spot.y * 0.53 + spot.x * 0.21) < dice.randf_range(-1.6, 0.9):
			continue
		var bed: Vector3i = Vector3i(floori(spot.x / 24.0), floori(spot.y / 24.0), i % 3)
		var stand: Basis = Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.8, 1.9))
		if not beds.has(bed):
			beds[bed] = []
		beds[bed].append(Transform3D(stand, Vector3(spot.x, 0.0, spot.y)))
	for bed: Vector3i in beds:
		_scatter(GRASSES[bed.z], beds[bed], paint, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF).visibility_range_end = 66.0


# --- what is alive in here -----------------------------------------------------

## A doll that can be turned: it looks at +Z of the node that is given back.
func _doll(where: Vector3, turn: float, size: float = 0.70) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = where
	holder.rotation.y = turn
	add_child(holder)
	var doll: Node3D = _stand_prop(&"dummy", Vector3.ZERO, 0.0, size)
	doll.reparent(holder, false)
	for node: Node in doll.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if not _paints.has(&"doll"):
			# years in the mud
			var skin: BaseMaterial3D = part.mesh.surface_get_material(0)
			var box: AABB = part.get_aabb()
			_paints[&"doll"] = _paint(DOLL, {
				&"skin": skin.albedo_texture, &"bumps": skin.normal_texture,
				&"neck": box.position + box.size * Vector3(0.5, 0.735, 0.36),
			})
		part.set_surface_override_material(0, _paints[&"doll"])
		part.set_instance_shader_parameter(&"head_tilt", dice.randf_range(-0.32, 0.32))
		holder.set_meta(&"head", part)
	return holder


## Dolls in the cages and on strings, one that follows, and eyes in the dark of the tents.
func _wake_the_dolls() -> void:
	for i: int in [0, 1, 4, 6, 8]:
		_dolls.append(_doll(Vector3(WAGONS[i].x, 1.36, WAGONS[i].y), WAGONS[i].z, 0.72))
	# two on the ropes of the gate and the others under the strings of lamps: where, and how high the strings end
	var hooks: Array[Vector4] = [Vector4(-6.4, 3.9, -0.6, 10.4), Vector4(6.7, 5.0, -0.6, 10.4)]
	for i: int in [0, 2, 7, 9]:
		var middle: Vector3 = (_post_place(POSTS[i]) + _post_place(POSTS[i + 1])) * 0.5
		hooks.append(Vector4(middle.x, 2.3, middle.z, 4.25))
	for hook: Vector4 in hooks:
		var puppet: Node3D = _doll(Vector3(hook.x, hook.y, hook.z), 0.0, 0.74)
		for string: Vector2 in [Vector2(-0.26, 0.55), Vector2(0.26, 0.55), Vector2(0.0, 1.4)]:
			var line: CylinderMesh = CylinderMesh.new()
			line.top_radius = 0.012
			line.bottom_radius = 0.012
			line.height = hook.w - hook.y - string.y
			line.radial_segments = 5
			var thread: MeshInstance3D = MeshInstance3D.new()
			thread.mesh = line
			thread.material_override = _paints[&"rope"]
			thread.position = Vector3(string.x, string.y + line.height * 0.5, 0.0)
			puppet.add_child(thread)
		_hung.append(puppet)
	_follower = _doll(Vector3(lane_x(-13.0) - 4.2, 0.0, -13.0), 0.6)
	_give_seat(_follower)
	_dolls.append(_follower)
	_king = _stand_king()
	_go_to_spot(0)
	for spot: Vector4 in STALLS:
		if dice.randf() < 0.7:
			var out: Vector3 = Vector3(dice.randf_range(-0.4, 0.4), 1.55, 0.9).rotated(Vector3.UP, signf(lane_x(spot.y) - spot.x) * 0.95 + spot.w) * spot.z
			_eyes(Vector3(spot.x, 0.0, spot.y) + out, 0.62, 9.0)
	# the largest pair waits inside the great tent
	_eyes(TENT + Vector3(-1.7, 4.2, 19.0), 5.2, 34.0)


func _give_seat(holder: Node3D) -> void:
	var crate: BoxMesh = BoxMesh.new()
	crate.size = Vector3(0.55, 0.42, 0.45)
	var seat: MeshInstance3D = MeshInstance3D.new()
	seat.mesh = crate
	seat.material_override = _paints[&"wood"]
	seat.position = Vector3(0.0, 0.21, -0.22)
	holder.add_child(seat)


## The king himself, always far, always looking.
func _stand_king() -> Node3D:
	var holder: Node3D = Node3D.new()
	add_child(holder)
	var body: Node3D = _stand_prop(&"king", Vector3.ZERO, 0.0, 1.0)
	var tall: float = 0.0
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		tall = maxf(tall, part.get_aabb().size.y * body.scale.y)
		var paint: BaseMaterial3D = part.mesh.surface_get_material(0).duplicate()
		paint.albedo_color = Color(0.62, 0.60, 0.62)
		part.set_surface_override_material(0, paint)
	body.reparent(holder, false)
	holder.scale = Vector3.ONE * 2.7 / tall
	return holder


func _go_to_spot(spot: int) -> void:
	_king_spot = spot
	_king.position = Vector3(KING_SPOTS[spot].x, 0.0, KING_SPOTS[spot].y)
	_king.show()


## Whoever comes near only hears him laugh: the lamps fail for an instant and he is not there.
func _haunt(delta: float, eye: Camera3D) -> void:
	var way: Vector3 = hero.global_position - _king.global_position
	if _king.visible:
		_king.rotation.y = atan2(way.x, way.z)
		if way.length() < KING_SPOTS[_king_spot].z:
			_king.hide()
			_blink = 0.35
			_king_rest = KING_REST
			_cry(&"giggle", _king.global_position + Vector3.UP * 2.0, 4.0)
		return
	_king_rest -= delta
	if _king_rest > 0.0 or _king_spot + 1 >= KING_SPOTS.size():
		return
	var next: Vector3 = Vector3(KING_SPOTS[_king_spot + 1].x, 0.0, KING_SPOTS[_king_spot + 1].y)
	if hero.global_position.distance_to(next) > 30.0 or is_unseen(eye, next):
		_go_to_spot(_king_spot + 1)


## A lamp of the way dies as soon as the hero has left it behind.
func _kill_lamps() -> void:
	for lamp: Dictionary in _way_lamps:
		var light: OmniLight3D = lamp.light
		if lamp.burns and hero.global_position.z < light.position.z - 9.0:
			lamp.burns = false
			light.set_meta(&"dead", true)
			for piece: Node3D in lamp.pieces:
				for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
					var part: MeshInstance3D = node as MeshInstance3D
					for i: int in part.mesh.get_surface_count():
						if part.get_surface_override_material(i) == _paints[&"glow"]:
							part.set_surface_override_material(i, _paints[&"iron"])
			_cry(&"pop", light.global_position, 0.0)


## How dark it is, from 0 to 1. In the dark the guests leave their benches.
func _darkness(delta: float) -> float:
	_blink = maxf(_blink - delta, 0.0)
	var dark: float = 1.0 if _blink > 0.0 else 0.0
	if _dark_time >= 0.0:
		_dark_time += delta
		if _dark_time > HUSH and _dark_time < BLACKOUT:
			dark = 1.0
			if not _is_red:
				_is_red = true
				_turn_red()
				_surround()
		elif _dark_time >= BLACKOUT and _dark_time < BLACKOUT + 0.5:
			# they come back in two starts
			dark = 1.0 if fmod(_dark_time - BLACKOUT, 0.25) > 0.10 else 0.0
	var glow: StandardMaterial3D = _paints[&"glow"]
	glow.emission_energy_multiplier = 7.0 * (1.0 - dark)
	glow.albedo_color = (Color(1.0, 0.25, 0.12) if _is_red else Color(1.0, 0.72, 0.36)) * (1.0 - dark)
	if world != null:
		if _bright.is_empty():
			_bright = {&"ambient": world.ambient_light_energy, &"sky": world.background_energy_multiplier}
			for sun: DirectionalLight3D in suns:
				sun.set_meta(&"energy", sun.light_energy)
		var left: float = 1.0 - 0.94 * (dark if _blink <= 0.0 else 0.0)
		world.ambient_light_energy = _bright[&"ambient"] * left
		world.background_energy_multiplier = _bright[&"sky"] * left
		for sun: DirectionalLight3D in suns:
			sun.light_energy = (sun.get_meta(&"energy") as float) * left
	return dark


func _turn_red() -> void:
	(_paints[&"glow"] as StandardMaterial3D).emission = BLOOD
	for lamp: OmniLight3D in _lamps:
		lamp.light_color = BLOOD


## The guests sit down again, now around the hero.
func _surround() -> void:
	if hero == null:
		return
	for i: int in _circle.size():
		var turn: float = TAU * (i + 0.5) / _circle.size()
		var guest: Node3D = _circle[i]
		guest.global_position = hero.global_position + Vector3(sin(turn), 0.0, cos(turn)) * (3.6 + 0.5 * (i % 2))
		guest.global_position.y = 0.0
		_give_seat(guest)
		_face_hero(guest)


func _cry(sound: StringName, where: Vector3, loud: float) -> void:
	var voice: AudioStreamPlayer3D = _sound("res://assets/audio/circus/%s.wav" % sound, where, loud, 12.0, 70.0)
	voice.finished.connect(voice.queue_free)


## Two smiling eyes that shut when somebody comes nearer than this.
func _eyes(where: Vector3, wide: float, shy: float) -> void:
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(wide, wide * 0.5)
	var pair: MeshInstance3D = MeshInstance3D.new()
	pair.mesh = sheet
	pair.material_override = _paint(EYES, {&"shy": shy, &"luck": dice.randf() * 20.0})
	pair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pair.position = where
	add_child(pair)


func _process(delta: float) -> void:
	_time += delta
	var dark: float = _darkness(delta)
	for i: int in _lamps.size():
		# weak flames; now and then one almost dies
		var beat: float = 0.86 + 0.14 * sin(_time * (7.0 + i % 5) + i * 3.1) * sin(_time * 3.7 + i)
		var fail: float = smoothstep(0.965, 0.99, sin(_time * 0.31 + i * 1.73))
		var burns: float = 0.0 if _lamps[i].has_meta(&"dead") else 1.0
		_lamps[i].light_energy = (_lamps[i].get_meta(&"energy") as float) * beat * (1.0 - 0.85 * fail) * burns * (1.0 - dark)
	for i: int in _hung.size():
		_hung[i].rotation = Vector3(0.05 * sin(_time * 0.8 + i), _hung[i].rotation.y, 0.07 * sin(_time * 0.63 + i * 2.0))
	if hero == null:
		return
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	for pupil: Node3D in _pupils:
		var home: float = pupil.get_meta(&"home")
		pupil.position.x = lerpf(pupil.position.x, home + clampf((hero.global_position.x - home) * 0.16, -1.0, 1.0), 1.0 - exp(-2.0 * delta))
	# it turns by itself and stops when somebody comes to look
	var near: bool = hero.global_position.distance_to(CAROUSEL) < 12.0 or (_dark_time >= 0.0 and _dark_time < BLACKOUT + 2.0)
	_wheel_speed = move_toward(_wheel_speed, 0.0 if near else 0.22, delta * (0.9 if _dark_time >= 0.0 and _dark_time < HUSH else 0.16))
	_wheel.rotate_object_local(Vector3.UP, _wheel_speed * delta)
	_music.pitch_scale = (0.45 if _is_red else 0.62) + 0.38 * _wheel_speed / 0.22
	_music.stream_paused = _dark_time >= HUSH * 0.6 and _dark_time < BLACKOUT + 1.5
	for doll: Node3D in _dolls + _hung:
		if is_unseen(eye, doll.global_position):
			_look_at_hero(doll)
	_follow(eye)
	_kill_lamps()
	_haunt(delta, eye)
	if _dark_time < 0.0 and hero.global_position.distance_to(CAROUSEL) < BLACKOUT_REACH:
		_dark_time = 0.0
		_cry(&"hush", CAROUSEL + Vector3.UP * 2.0, 2.0)


## The dolls only move when nobody looks.
static func is_unseen(eye: Camera3D, where: Vector3) -> bool:
	return (-eye.global_basis.z).dot((where + Vector3.UP - eye.global_position).normalized()) < 0.30


func _face_hero(doll: Node3D) -> void:
	var way: Vector3 = hero.global_position - doll.global_position
	doll.rotation.y = atan2(way.x, way.z)
	_look_at_hero(doll)


## Only the head, however far back it has to go.
func _look_at_hero(doll: Node3D) -> void:
	var way: Vector3 = hero.global_position - doll.global_position
	(doll.get_meta(&"head") as MeshInstance3D).set_instance_shader_parameter(&"head_turn", wrapf(atan2(way.x, way.z) - doll.global_rotation.y, -PI, PI))


## One of them sits down behind the hero again, whenever he goes on, and each time nearer.
func _follow(eye: Camera3D) -> void:
	var here: Vector3 = hero.global_position
	if here.z > -30.0 or here.distance_to(_follower.global_position) < 19.0 or not is_unseen(eye, _follower.global_position):
		return
	var back: float = maxf(12.0 - 2.2 * _visits, 5.5)
	var place: Vector3 = Vector3(lane_x(here.z + back) - 1.6, 0.0, here.z + back)
	if is_unseen(eye, place):
		_follower.global_position = place
		_face_hero(_follower)
		_visits += 1


func _add_sounds() -> void:
	_music = _sound("res://assets/audio/circus/music_box.wav", CAROUSEL + Vector3.UP * 3.0, -7.0, 14.0, 95.0)
	_sound("res://assets/audio/circus/whispers.wav", Vector3(lane_x(-36.0) - 8.0, 1.2, -36.0), -5.0, 5.0, 26.0)
	_sound("res://assets/audio/circus/creak.wav", CAROUSEL + Vector3.UP * 2.0, -8.0, 6.0, 40.0)
	_sound("res://assets/audio/circus/canvas.wav", Vector3(0.0, 9.0, 0.0), -6.0, 10.0, 48.0)
	var wind: AudioStreamPlayer = AudioStreamPlayer.new()
	wind.stream = load("res://assets/audio/circus/wind.wav")
	wind.volume_db = -14.0
	wind.bus = &"Ambience"
	wind.autoplay = true
	add_child(wind)


func _sound(path: String, where: Vector3, loud: float, size: float, reach: float) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.stream = load(path)
	voice.volume_db = loud
	voice.unit_size = size
	voice.max_distance = reach
	voice.bus = &"Ambience"
	voice.position = where
	voice.autoplay = true
	add_child(voice)
	return voice


## Mist that lies on the ground, thicker at the feet of the canvas.
func _lay_mist() -> void:
	for bed: Array in [[Vector3(-14.0, 0.8, 3.5), Vector3(18.0, 2.4, 12.0), 0.13], [Vector3(15.0, 0.8, 3.0), Vector3(18.0, 2.6, 12.0), 0.14], [Vector3(2.0, 0.8, -52.0), Vector3(90.0, 3.0, 90.0), 0.09], [Vector3(6.0, 1.0, -130.0), Vector3(110.0, 4.0, 110.0), 0.05], [Vector3(0.0, 0.8, 34.0), Vector3(130.0, 4.0, 44.0), 0.11]]:
		var paint: FogMaterial = FogMaterial.new()
		paint.density = bed[2]
		paint.albedo = Color(0.66, 0.78, 0.80)
		paint.height_falloff = 1.1
		paint.edge_fade = 0.6
		var mist: FogVolume = FogVolume.new()
		mist.size = bed[1]
		mist.position = bed[0]
		mist.material = paint
		add_child(mist)
