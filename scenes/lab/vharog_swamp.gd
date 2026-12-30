class_name VharogSwamp
extends Node3D
## The drowned temple where Vharog waits: an island of mud, dark water around it, ruins, dead trees and the idol of the toad.
## The pieces come from Tripo and are prepared by art/vharog/swamp.py.

const RADIUS: float = 17.0
const SOLID: int = 65
const WET: Array[Vector3] = [Vector3(-6.0, 0.0, -5.0), Vector3(7.0, 0.0, 1.0), Vector3(-3.0, 0.0, 7.5), Vector3(4.0, 0.0, -9.0)]
const WET_RADIUS: float = 3.4
const FOLDER: String = "res://assets/models/swamp/%s.glb"

## Name, place, turn in degrees, size.
const PIECES: Array[Array] = [
	["idol", Vector3(0.0, 0.0, -19.2), 0.0, 1.0],
	["ruin", Vector3(-7.4, 0.0, -17.6), 22.0, 1.15], ["ruin_low", Vector3(7.4, 0.0, -17.6), -24.0, 1.15],
	["ruin_low", Vector3(-13.6, 0.0, -13.2), 48.0, 1.1], ["ruin", Vector3(17.6, 0.0, -7.2), -68.0, 1.2],
	["ruin_low", Vector3(-18.2, 0.0, 5.0), 104.0, 1.2], ["ruin", Vector3(12.6, 0.0, 14.2), 222.0, 1.1],
	["tree", Vector3(-19.5, -0.2, -4.0), 40.0, 1.15], ["tree", Vector3(19.0, -0.2, 3.5), 200.0, 1.25], ["tree", Vector3(-12.5, -0.2, 17.5), 110.0, 1.0],
	["tree", Vector3(12.5, -0.2, -20.5), 300.0, 1.35], ["tree", Vector3(-23.0, -0.2, -15.5), 170.0, 1.5], ["tree", Vector3(3.0, -0.2, 22.0), 20.0, 1.3],
	["log", Vector3(-12.2, 0.0, 9.6), 38.0, 1.0], ["log", Vector3(14.4, 0.0, 7.4), 118.0, 0.85],
	["rocks", Vector3(-14.6, 0.0, 0.4), 15.0, 1.0], ["rocks", Vector3(13.8, 0.0, -11.2), 190.0, 1.15], ["rocks", Vector3(5.6, 0.0, 15.4), 80.0, 0.9],
	["boat", Vector3(-5.4, -0.05, 17.4), 24.0, 1.1],
	["shrine", Vector3(-16.2, 0.0, -6.4), -21.5, 1.1],
	["fungus", Vector3(16.7, 0.0, -2.2), 70.0, 1.25], ["fungus", Vector3(-10.6, 0.0, -15.8), 10.0, 1.3], ["fungus", Vector3(-16.4, 0.0, 9.2), 150.0, 1.0], ["fungus", Vector3(9.0, 0.0, 17.4), 240.0, 1.4],
]
## Which pieces stop who walks, with the size of the box.
const BLOCKS: Dictionary[String, Vector3] = {
	"log": Vector3(4.4, 1.5, 1.3), "rocks": Vector3(2.9, 1.7, 2.2), "ruin": Vector3(6.4, 3.0, 0.9), "ruin_low": Vector3(6.4, 2.6, 0.7), "boat": Vector3(4.2, 1.3, 1.7),
	"idol": Vector3(4.2, 5.2, 4.1), "shrine": Vector3(2.0, 2.8, 2.5), "fungus": Vector3(1.0, 2.2, 1.0),
}

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


static func is_wet(where: Vector3) -> bool:
	if Vector2(where.x, where.z).length() > RADIUS - 1.5:
		return true
	for spot: Vector3 in WET:
		if Vector2(where.x - spot.x, where.z - spot.z).length() < WET_RADIUS - 0.4:
			return true
	return false


func _ready() -> void:
	_dice.seed = 7
	_make_floor()
	add_child(VharogMarsh.new())
	_make_limits()
	for piece: Array in PIECES:
		_put(piece[0], piece[1], deg_to_rad(piece[2]), piece[3])
	_scatter("lily", 46, func(i: int) -> Transform3D:
		var angle: float = _dice.randf() * TAU
		var far: float = _dice.randf_range(RADIUS + 2.2, RADIUS + 14.0)
		return Transform3D(Basis(Vector3.UP, _dice.randf() * TAU).scaled(Vector3.ONE * _dice.randf_range(0.7, 1.3)), Vector3(sin(angle) * far, -0.23, cos(angle) * far)))
	_light(Vector3(0.0, 5.6, -16.4), Color(0.45, 0.95, 0.25), 2.6, 11.0)
	_light(Vector3(-3.6, 2.0, 16.6), Color(1.0, 0.62, 0.28), 1.6, 6.5)
	# the candles of the shrine
	_light(Vector3(-14.8, 1.7, -5.85), Color(1.0, 0.62, 0.28), 1.8, 5.0)
	_make_mist()
	_make_fireflies()


func _put(piece: String, where: Vector3, turn: float, size: float) -> void:
	var thing: Node3D = (load(FOLDER % piece) as PackedScene).instantiate()
	thing.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), where)
	add_child(thing)
	if piece == "idol":
		make_stone(thing)
	elif piece == "fungus":
		make_dull(thing, Color(0.86, 0.84, 0.76))
	if BLOCKS.has(piece):
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = BLOCKS[piece] * size
		_wall(shape, where + Vector3.UP * shape.size.y * 0.5, turn)
	elif piece == "tree" and Vector2(where.x, where.z).length() < RADIUS + 4.0:
		var trunk: CylinderShape3D = CylinderShape3D.new()
		trunk.radius = 1.5 * size
		trunk.height = 9.0
		_wall(trunk, where + Vector3.UP * 4.0, 0.0)


## The toad came out of Tripo green as a toy: here it becomes wet old stone, and the moss stays.
static func make_stone(thing: Node) -> void:
	for drawn: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var paint: StandardMaterial3D = drawn.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		paint.albedo_color = Color(0.62, 0.50, 0.56)
		paint.metallic = 0.0
		paint.roughness = 0.9
		drawn.material_override = paint


## Less shine and a darker color, for what came out of Tripo as if varnished.
static func make_dull(thing: Node, tint: Color) -> void:
	for drawn: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var paint: StandardMaterial3D = drawn.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		paint.albedo_color = tint
		paint.metallic = 0.0
		paint.metallic_specular = 0.2
		drawn.material_override = paint


func _wall(shape: Shape3D, where: Vector3, turn: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = SOLID
	body.collision_mask = 0
	body.position = where
	body.rotation.y = turn
	var touch: CollisionShape3D = CollisionShape3D.new()
	touch.shape = shape
	body.add_child(touch)
	add_child(body)


## The same mesh many times, in one draw.
func _scatter(piece: String, amount: int, place: Callable) -> void:
	var sample: Node = (load(FOLDER % piece) as PackedScene).instantiate()
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = (sample.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	many.instance_count = amount
	sample.free()
	for i: int in amount:
		many.set_instance_transform(i, place.call(i))
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.visibility_range_end = 46.0
	add_child(drawn)


## The floor that is touched is flat. What is seen comes from VharogMarsh.
func _make_floor() -> void:
	var slab: BoxShape3D = BoxShape3D.new()
	slab.size = Vector3(90.0, 1.0, 90.0)
	_wall(slab, Vector3(0.0, -0.5, 0.0), 0.0)


## Nobody goes into the deep water. These walls do not push the camera.
func _make_limits() -> void:
	const SIDES: int = 28
	for i: int in SIDES:
		var angle: float = TAU * i / SIDES
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(4.4, 5.0, 1.0)
		_wall(shape, Vector3(sin(angle), 0.0, cos(angle)) * (RADIUS + 0.5) + Vector3.UP * 2.5, angle)
		(get_child(-1) as StaticBody3D).collision_layer = 1


func _light(where: Vector3, color: Color, energy: float, reach: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = where
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_volumetric_fog_energy = 0.7
	add_child(lamp)


## Low mist that the lights cut. The sheets of the distance are in VharogMarsh.
func _make_mist() -> void:
	var fog: FogVolume = FogVolume.new()
	fog.size = Vector3(90.0, 2.2, 90.0)
	fog.position.y = 0.5
	var thick: FogMaterial = FogMaterial.new()
	thick.density = 0.022
	thick.albedo = Color(0.60, 0.62, 0.48)
	thick.height_falloff = 1.6
	thick.edge_fade = 0.4
	fog.material = thick
	add_child(fog)


func _make_fireflies() -> void:
	var flies: CPUParticles3D = CPUParticles3D.new()
	flies.amount = 46
	flies.lifetime = 7.0
	flies.preprocess = 7.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(20.0, 1.4, 20.0)
	flies.position.y = 1.7
	flies.gravity = Vector3.ZERO
	flies.spread = 180.0
	flies.initial_velocity_min = 0.1
	flies.initial_velocity_max = 0.4
	flies.scale_amount_min = 0.5
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.018
	ball.height = 0.036
	ball.radial_segments = 6
	ball.rings = 3
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.1, 1.9, 0.5)
	ball.material = paint
	flies.mesh = ball
	var blink: Curve = Curve.new()
	for point: Vector2 in [Vector2(0.0, 0.0), Vector2(0.2, 1.0), Vector2(0.5, 0.25), Vector2(0.75, 1.0), Vector2(1.0, 0.0)]:
		blink.add_point(point)
	flies.scale_amount_curve = blink
	add_child(flies)
