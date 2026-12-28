class_name VharogSeed
extends Node3D
## The drop that the point of the lance throws. Where it falls there is a pool.

const BODY_RADIUS: float = 0.35

var _stage: VharogStage
var _effects: Effects
var _from: Vector3
var _to: Vector3
var _attack: AttackData
var _damage: int
var _pool_damage: int
var _ticks: int = 0
var _length: int = 1


func setup(stage: VharogStage, effects: Effects, from: Vector3, to: Vector3, attack: AttackData, damage: int, pool_damage: int) -> void:
	_stage = stage
	_effects = effects
	_from = from
	_to = to
	_attack = attack
	_damage = damage
	_pool_damage = pool_damage
	_length = maxi(roundi(Vector2(to.x - from.x, to.z - from.z).length() / attack.shot_speed * 60.0), 12)


func ticks() -> int:
	return _length


func _ready() -> void:
	add_child(drop(0.13))
	global_position = _from


static func drop(radius: float) -> MeshInstance3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.16, 0.34, 0.04)
	paint.roughness = 0.1
	paint.emission_enabled = true
	paint.emission = Color(0.35, 0.95, 0.10)
	paint.emission_energy_multiplier = 1.4
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.3
	ball.radial_segments = 14
	ball.rings = 7
	ball.material = paint
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = ball
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	var share: float = minf(float(_ticks) / _length, 1.0)
	var next: Vector3 = _from.lerp(_to, share) + Vector3.UP * sin(share * PI) * (0.5 + _length * 0.012)
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, next, HitQuery.WORLD_MASK))
	if not wall.is_empty() and share < 1.0:
		next = wall["position"]
		share = 1.0
	global_position = next
	var way: Vector3 = Vector3(_to.x - _from.x, 0.0, _to.z - _from.z).normalized()
	var touched: Hurtbox = HitQuery.touch(get_world_3d().direct_space_state, global_position, BODY_RADIUS, HitQuery.PLAYER_HURTBOX_MASK)
	if touched != null and touched.take(Hit.new(_damage, way, _attack.knockback)):
		share = 1.0
	if share >= 1.0:
		_stage.pool(global_position, _attack.radius, 300, _pool_damage)
		queue_free()
