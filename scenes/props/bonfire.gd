class_name Bonfire
extends StaticBody3D
## A fire on the ground to rest beside: a ring of stones, burning logs leaning on each other and two fallen trunks to sit on.
## Everything is made of what the hunt already had. lay() puts it on the ground of the open world, and stand() on a flat floor, without the trunks.

const THING: Shader = preload("res://scenes/areas/shaders/field_thing.gdshader")
const IMAGES: String = "res://assets/models/map/"
const MESHES: String = "res://assets/map/meshes/"
const RING: float = 1.25
## How far the trunks to sit on are, and their angles. The hero stands up again at the other side.
const SEAT: float = 2.35
const SEATS: Array[float] = [2.65, 4.45]
const LOGS: int = 6
const LIGHT: Color = Color(1.0, 0.55, 0.24)

static var _materials: Dictionary[String, ShaderMaterial] = {}

var _light: OmniLight3D = OmniLight3D.new()
var _seed: float = 0.0


func _init() -> void:
	collision_layer = 1
	collision_mask = 0


## On stone, inside the castle.
func stand(where: Vector3) -> void:
	_seed = where.x * 0.37 + where.z
	global_position = where
	_build(Vector3.UP)


## Where: the place in the field.
func lay(world: Field, where: Vector2) -> void:
	_seed = where.x * 0.37 + where.y
	global_position = world.ground_point(where.x, where.y)
	# the ring follows the slope, the flames stay upright
	var east: float = world.height(where.x + 0.8, where.y) - world.height(where.x - 0.8, where.y)
	var south: float = world.height(where.x, where.y + 0.8) - world.height(where.x, where.y - 0.8)
	_build(Vector3(-east, 1.6, -south).normalized())
	for angle: float in SEATS:
		_seat(world, where, angle)


## up: how the ground leans.
func _build(up: Vector3) -> void:
	var lean: Basis = Basis(Quaternion(Vector3.UP, up))
	_piece("stone_fire_pit", "stone_fire_pit", Vector3(2.1, 2.0, 1.9), Transform3D((lean * Basis(Vector3.UP, _seed)).scaled_local(Vector3.ONE * RING), up * -0.05))
	_burning(lean)
	var flame: MeshInstance3D = MeshInstance3D.new()
	flame.mesh = load(MESHES + "bonfire1.res")
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.scale = Vector3.ONE * 0.8
	flame.position.y = 0.12
	add_child(flame)
	_light.position.y = 1.1
	_light.light_color = LIGHT
	_light.light_energy = 3.4
	_light.omni_range = 11.0
	_light.omni_attenuation = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 80.0
	add_child(_light)
	var body: CylinderShape3D = CylinderShape3D.new()
	body.radius = 0.85
	body.height = 1.4
	_shape(body, Transform3D(Basis(), Vector3.UP * 0.6))
	Sounds.add_loop(self, &"fire_loop", 0.6, 16.0)


func _process(_delta: float) -> void:
	var now: float = Time.get_ticks_msec() * 0.001 + _seed
	_light.light_energy = 3.4 * (1.0 + 0.07 * sin(now * 9.0) + 0.05 * sin(now * 15.7 + 1.3) + 0.04 * sin(now * 3.1))


## Logs that lean on each other over the ash, already black where the fire is.
func _burning(lean: Basis) -> void:
	for i: int in LOGS:
		var angle: float = TAU * i / LOGS + sin(_seed + i * 2.4) * 0.22
		var foot: Vector3 = lean * Vector3(cos(angle) * 0.60, 0.04, sin(angle) * 0.60)
		var tip: Vector3 = lean * Vector3(-cos(angle) * 0.10, 0.80 + 0.12 * sin(i * 1.9), -sin(angle) * 0.10)
		var way: Vector3 = (tip - foot).normalized()
		var side: Vector3 = way.cross(Vector3.UP).normalized()
		var turn: Basis = Basis(way, side.cross(way).normalized(), side) * Basis(Vector3.RIGHT, i * 1.3)
		_piece("dead_tree_trunk", "charred", Vector3(0.42, 0.36, 0.32), Transform3D(turn.scaled_local(Vector3(0.36, 0.55, 0.55)), (foot + tip) * 0.5))


func _seat(world: Field, where: Vector2, angle: float) -> void:
	var away: Vector2 = Vector2.from_angle(angle)
	var along: Vector2 = away.orthogonal()
	var at: Vector2 = where + away * SEAT
	var one: Vector2 = at - along * 0.8
	var other: Vector2 = at + along * 0.8
	var from: float = world.height(one.x, one.y)
	var to: float = world.height(other.x, other.y)
	var way: Vector3 = Vector3(along.x * 1.6, to - from, along.y * 1.6).normalized()
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	var place: Transform3D = Transform3D(Basis(way, side.cross(way).normalized(), side), Vector3(away.x * SEAT, (from + to) * 0.5 - world.height(where.x, where.y) - 0.07, away.y * SEAT))
	_piece("dead_tree_trunk_02", "dead_tree_trunk_02", Vector3(1.7, 1.55, 1.4), place.scaled_local(Vector3(0.5, 0.52, 0.52)))
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.9, 0.46, 0.44)
	_shape(box, place.translated_local(Vector3.UP * 0.24))


func _piece(kind: String, title: String, tint: Vector3, place: Transform3D) -> void:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = load(MESHES + kind + ".res")
	piece.material_override = _look(kind, title, tint)
	piece.transform = place
	piece.visibility_range_end = 110.0
	add_child(piece)


func _shape(shape: Shape3D, place: Transform3D) -> void:
	var node: CollisionShape3D = CollisionShape3D.new()
	node.shape = shape
	node.transform = place
	add_child(node)


## The same images as in the hunt, with the light of the day.
static func _look(kind: String, title: String, tint: Vector3) -> ShaderMaterial:
	if not _materials.has(title):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = THING
		var file: String = IMAGES + kind + "_" + kind
		made.set_shader_parameter(&"color_map", load(file + "_diff_1k.jpg"))
		made.set_shader_parameter(&"normal_map", load(file + "_nor_gl_1k.jpg"))
		made.set_shader_parameter(&"orm_map", load(file + "_arm_1k.jpg"))
		made.set_shader_parameter(&"tint", tint)
		made.set_shader_parameter(&"saturation", 0.6)
		made.set_shader_parameter(&"field_at", Field.AWAY)
		_materials[title] = made
	return _materials[title]
