class_name Carcass
extends Node3D
## A fallen stag that a pack of wolves eats. It keeps a place for each one of them, around what is open.
## Head to -Z, back to -X, belly and legs to +X. Made by art/carcass.py.

const MODEL: PackedScene = preload("res://assets/models/carcass.glb")
## Where each one stands and what its mouth looks for.
const SEATS: Array[Array] = [
	[Vector3(-0.96, 0.0, -0.36), Vector3(0.0, 0.0, -0.14)],
	[Vector3(-0.96, 0.0, 0.54), Vector3(0.0, 0.0, 0.18)],
	[Vector3(0.98, 0.0, 0.04), Vector3(0.0, 0.0, 0.02)],
	[Vector3(-0.10, 0.0, 1.66), Vector3(-0.08, 0.0, 0.60)],
]
const SIGHT: float = 120.0
## Nobody walks through the body: who goes to the other side goes around it, at ROUND from the middle.
const BODY: float = 1.35
const ROUND: float = 2.3
## No grass is pressed there.
const NOWHERE: Vector4 = Vector4(100000.0, 100000.0, 1.0, 0.0)

static var _pressing: Carcass = null


func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		part.visibility_range_end = SIGHT


func _exit_tree() -> void:
	if _pressing == self:
		_pressing = null
		RenderingServer.global_shader_parameter_set(&"laid_place", NOWHERE)


## The grass lies down under it. The shader knows one place: the nearest to the hero.
func press_grass() -> void:
	if _pressing == self:
		return
	_pressing = self
	RenderingServer.global_shader_parameter_set(&"laid_place", Vector4(global_position.x, global_position.z, global_basis.x.x, global_basis.x.z))


## Lays it on the land with a turn of its own.
func lay(world: OpenWorld, at: Vector2, yaw: float) -> void:
	const STEP: float = 0.8
	var slope: Vector3 = Vector3(world.height(at.x - STEP, at.y) - world.height(at.x + STEP, at.y), STEP * 2.0,
			world.height(at.x, at.y - STEP) - world.height(at.x, at.y + STEP)).normalized()
	global_position = world.ground_point(at.x, at.y)
	global_basis = Basis(Quaternion(Vector3.UP, slope)) * Basis(Vector3.UP, yaw)
	_pressing = null
	press_grass()


func seat(index: int) -> Vector3:
	return to_global(SEATS[index % SEATS.size()][0])


## The way from a place to the meat.
func way_from(index: int) -> Vector3:
	var way: Vector3 = to_global(SEATS[index % SEATS.size()][1]) - seat(index)
	way.y = 0.0
	return way.normalized()


## Where to walk now to get from one place to the other without stepping on the body.
func around(from: Vector3, to: Vector3) -> Vector3:
	var a: Vector2 = Vector2(from.x - global_position.x, from.z - global_position.z)
	var b: Vector2 = Vector2(to.x - global_position.x, to.z - global_position.z)
	var near: float = Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length()
	if near >= minf(BODY, minf(a.length(), b.length()) - 0.05):
		return to
	var turn: float = clampf(a.angle_to(b), -0.7, 0.7)
	var next: Vector2 = a.normalized().rotated(turn) * ROUND
	return Vector3(global_position.x + next.x, to.y, global_position.z + next.y)
