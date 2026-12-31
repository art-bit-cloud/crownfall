class_name SoulShot
extends Node3D
## A soul that leaves the staff, bends toward its target and hits once.

const TURN: float = 5.0
const TOUCH: float = 0.55
## More way for a soul that climbs to who flies.
const CLIMB: float = 7.0

var target: Enemy
var velocity: Vector3

var _attack: AttackData
var _effects: Effects
var _hero: StringName
var _strike: Callable
var _flown: float = 0.0
var _reach: float = 0.0
var _card: FxCards.Card
var _is_over: bool = false


## strike(hurtbox, attack, direction): what the player does to whoever is touched.
func setup(attack: AttackData, hero: StringName, effects: Effects, direction: Vector3, p_target: Enemy, strike: Callable) -> void:
	_attack = attack
	_hero = hero
	_effects = effects
	target = p_target
	velocity = direction.normalized() * attack.shot_speed
	_strike = strike
	_reach = attack.reach + (CLIMB if target != null and target.is_over(target.player.global_position) else 0.0)
	add_to_group(&"player_shots")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation()
	add_child(_effects.soul_tail())
	_card = _effects.card(_hero, &"attack_1", global_position, 1.0, 0.0, self, _reach / _attack.shot_speed * 1.6)


func _exit_tree() -> void:
	if _effects != null and is_instance_valid(_effects):
		_effects.end_card(_card)


func _physics_process(delta: float) -> void:
	if HitStop.is_active() or _is_over:
		return
	if is_instance_valid(target) and target.is_alive():
		var way: Vector3 = target.heart() - global_position
		velocity = velocity.slerp(way.normalized() * _attack.shot_speed, minf(TURN * delta * (1.0 + _flown * 0.35), 1.0))
	var step: Vector3 = velocity * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_flown += step.length()
	if _flown > _reach or not space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + step, HitQuery.WORLD_MASK)).is_empty():
		_end()
		return
	global_position += step
	var touched: Hurtbox = HitQuery.touch(space, global_position, TOUCH, HitQuery.ENEMY_HURTBOX_MASK)
	if touched != null:
		var push: Vector3 = Vector3(velocity.x, 0.0, velocity.z).normalized()
		_strike.call(touched, _attack, push)
		_end()


func _end() -> void:
	_is_over = true
	_effects.card(_hero, &"attack_1", global_position, 1.3)
	queue_free()
