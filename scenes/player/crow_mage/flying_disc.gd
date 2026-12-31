class_name FlyingDisc
extends RefCounted
## One disc of black magic in the air. A rite moves it and says what happens when it touches somebody.

const TOUCH: float = 0.62

var at: Vector3
var velocity: Vector3
var goal: Enemy
var flown: float = 0.0
var age: int = 0

var _rite: SkyRite
var _mesh: MeshInstance3D
var _tail: CPUParticles3D
var _size: float


func _init(rite: SkyRite, where: Vector3, p_velocity: Vector3, p_goal: Enemy, size: float) -> void:
	_rite = rite
	at = where
	velocity = p_velocity
	goal = p_goal
	_size = size
	_mesh = rite.shape(SkyRite.quad(), SkyRite.paint(SkyRite.DISC), at, size)
	_tail = rite.tail(size * 0.42, 16)
	_lean()
	_mesh.reset_physics_interpolation()
	_tail.reset_physics_interpolation()


func has_goal() -> bool:
	return is_instance_valid(goal) and goal.is_alive()


## One tick. turn: from 0, straight ahead, to 1, right to the goal. False when a wall is in the way.
func fly(turn: float) -> bool:
	age += 1
	if has_goal():
		velocity = velocity.slerp((goal.heart() - at).normalized() * velocity.length(), clampf(turn, 0.0, 1.0))
	var step: Vector3 = velocity / 60.0
	var space: PhysicsDirectSpaceState3D = _rite.get_world_3d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + step, HitQuery.WORLD_MASK)).is_empty():
		return false
	at += step
	flown += step.length()
	_lean()
	return true


## Whoever it goes through now.
func touched() -> Enemy:
	var box: Hurtbox = HitQuery.touch(_rite.get_world_3d().direct_space_state, at, TOUCH, HitQuery.ENEMY_HURTBOX_MASK)
	return box.owner as Enemy if box != null else null


func fade(share: float) -> void:
	(_mesh.material_override as ShaderMaterial).set_shader_parameter(&"there", share)


func end() -> void:
	_rite.let_go(_tail)
	_mesh.queue_free()


## It lies in the way that it goes, but shows its face to who comes behind.
func _lean() -> void:
	var ahead: Vector3 = velocity.normalized()
	var across: Vector3 = ahead.cross(Vector3.UP).normalized() if absf(ahead.y) < 0.98 else Vector3.RIGHT
	var face: Vector3 = (across.cross(ahead) * 0.8 - ahead * 0.6).rotated(ahead, 0.35 * sin(age * 0.18)).normalized()
	var side: Vector3 = ahead.cross(face).normalized()
	_mesh.basis = Basis(side, face.cross(side), face).scaled_local(Vector3.ONE * _size)
	_mesh.global_position = at
	_tail.global_position = at
