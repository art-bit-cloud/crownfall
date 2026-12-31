class_name Boulder
extends Node3D
## A piece of the ground in the hands of the Ciclope, and then in the air. It falls on the mark, whoever is there.
## A blow that stops him before the throw breaks it in his hands.

const SHADER: Shader = preload("res://scenes/effects/scar_stone.gdshader")
const SPEED: float = 0.36
const ARC: float = 0.045
const COMES_TICKS: int = 12

## It breaks up there, on who flies, and leaves nothing on the ground.
var is_high: bool = false

var _enemy: Enemy
var _effects: Effects
var _attack: AttackData
var _stone: MeshInstance3D = MeshInstance3D.new()
var _size: float = 1.5
var _ticks: int = 0
var _flies: bool = false
var _from: Vector3
var _to: Vector3
var _flight: int = 1
var _flown: int = 0
var _harm: int = 0
var _rival_harm: int = 0
var _side: int = 0
var _tumble: float = randf_range(4.0, 6.0)


func _init(enemy: Enemy, attack: AttackData) -> void:
	_enemy = enemy
	_effects = enemy.effects
	_attack = attack


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"is_loose", true)
	var hole: Vector3 = _enemy.global_position + _enemy.get_facing() * 1.3
	_effects.scars.dress(paint, hole)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.5
	ball.height = 0.88
	ball.radial_segments = 9
	ball.rings = 5
	_stone.mesh = ball
	_stone.material_override = paint
	add_child(_stone)
	_effects.scars.break_at(hole, 1.7)
	_effects.dust(hole, Vector3.UP, 14)
	_effects.play_at(&"hit_wall", hole, 0.6)
	_place()
	reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	if _flies:
		_fly()
	elif not is_instance_valid(_enemy) or _enemy.state != Enemy.State.ATTACK:
		_effects.dust(global_position, Vector3.DOWN, 14)
		queue_free()
	else:
		_place()


## Between the two palms, a little beyond them, and out of the ground at the beginning.
func _place() -> void:
	var share: float = smoothstep(0.0, 1.0, float(_ticks) / COMES_TICKS)
	var arms: Vector3 = (_enemy.visual.bone_point(&"hand_r") + _enemy.visual.bone_point(&"hand_l")) * 0.5
	var chest: Vector3 = _enemy.global_position + Vector3.UP * _enemy.data.height * 0.62
	scale = Vector3.ONE * _size * lerpf(0.6, 1.0, share)
	global_position = arms + (arms - chest).normalized() * _size * 0.36 - Vector3.UP * 0.6 * (1.0 - share)


func throw(to: Vector3, harm: int, rival_harm: int, side: int) -> void:
	_flies = true
	_from = global_position
	_to = to
	_harm = harm
	_rival_harm = rival_harm
	_side = side
	_flight = maxi(roundi(_from.distance_to(_to) / SPEED), 12)


func _fly() -> void:
	_flown += 1
	var share: float = minf(float(_flown) / _flight, 1.0)
	global_position = _from.lerp(_to, share) + Vector3.UP * 4.0 * share * (1.0 - share) * minf(_flight * ARC, 2.4)
	_stone.rotate_x(_tumble / 60.0)
	if _flown % 3 == 0:
		_effects.dust(global_position, Vector3.DOWN, 1)
	if share >= 1.0:
		_land()


func _land() -> void:
	if is_high:
		_effects.play_at(&"hit_wall", _to, 0.6)
	else:
		_effects.scars.break_at(_to, _attack.radius * 0.7)
		_effects.quake(_to, _attack.radius, &"brute_slam")
	_effects.dust(_to + Vector3.UP * 0.3, Vector3.UP, 16)
	var mask: int = HitQuery.PLAYER_HURTBOX_MASK | (HitQuery.ENEMY_HURTBOX_MASK | HitQuery.FRIEND_HURTBOX_MASK if _side != 0 else 0)
	for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, _to, Vector3.FORWARD, _attack.radius, 360.0, mask):
		var other: Enemy = target.owner as Enemy
		if other != null and (other.side == 0 or other.side == _side):
			continue
		var way: Vector3 = target.global_position - _to
		way.y = 0.0
		way = way.normalized() if way.length() > 0.1 else (_to - _from).normalized()
		var hit: Hit = Hit.new(_harm if other == null else _rival_harm, way, _attack.knockback, _attack.heavy)
		hit.source = _enemy if _side != 0 and is_instance_valid(_enemy) else null
		target.take(hit)
	queue_free()
