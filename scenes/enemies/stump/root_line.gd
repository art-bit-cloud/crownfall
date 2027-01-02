class_name RootLine
extends Node3D
## The root that runs under the ground, away from the Cepo, and comes out in a row of spikes. It counts once; a step to the side or a dodge lets it pass.

const SPIKE: PackedScene = preload("res://assets/models/root_spike.glb")
const WIDTH: float = 1.5
## Where the first one comes out, how far apart they are and the ticks between two of them.
const FROM: float = 2.1
const STEP: float = 0.95
const PACE: int = 4
const RISE: float = 0.10
const STAYS: float = 0.75
const SINKS: float = 0.45
## A step of the ground higher than this stops the root.
const LEDGE: float = 1.3

var _source: Enemy
var _is_fight: bool = false
var _way: Vector3
var _from: Vector3
var _attack: AttackData
var _damage: int = 0
var _rival_damage: int = 0
var _side: int = 0
var _ticks: int = 0
var _done: int = 0
var _has_hit: bool = false


func setup(who: Enemy, attack: AttackData) -> void:
	_source = who
	_side = who.side
	_is_fight = _side != 0
	_way = who.get_facing()
	_from = who.global_position
	_attack = attack
	_damage = roundi(attack.damage * who.damage_mult)
	_rival_damage = roundi(attack.damage * who.rival_harm)
	# the trunk itself already got somebody
	_has_hit = who._attack_landed


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	if _ticks % PACE == 0 and not _spike():
		set_physics_process(false)
		get_tree().create_timer(RISE + STAYS + SINKS + 0.3).timeout.connect(queue_free)
	_ticks += 1


func _spike() -> bool:
	var far: float = FROM + STEP * _done
	if far > _attack.reach:
		return false
	var effects: Effects = get_parent() as Effects
	var last: float = _from.y
	var flat: Vector3 = _from + _way * far
	var where: Vector3 = effects.ground(Vector3(flat.x, last + LEDGE, flat.z), LEDGE * 2.0)
	var wall: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_from + Vector3.UP * LEDGE, Vector3(where.x, where.y + LEDGE, where.z), HitQuery.WORLD_MASK)
	if absf(where.y - last) > LEDGE or not get_world_3d().direct_space_state.intersect_ray(wall).is_empty():
		return false
	_from = Vector3(_from.x, where.y, _from.z)
	_done += 1
	var spike: Node3D = SPIKE.instantiate()
	add_child(spike)
	var size: float = randf_range(0.75, 1.05) * (0.85 + 0.35 * far / _attack.reach)
	spike.global_position = where + Vector3.DOWN * size
	spike.rotation.y = atan2(-_way.x, -_way.z) + randf_range(-0.5, 0.5)
	spike.scale = Vector3.ONE * size
	var move: Tween = spike.create_tween()
	move.tween_property(spike, "global_position:y", where.y, RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move.tween_interval(STAYS)
	move.tween_property(spike, "global_position:y", where.y - size * 1.1, SINKS).set_ease(Tween.EASE_IN)
	move.tween_callback(spike.queue_free)
	effects.dust(where, Vector3.UP, 5)
	if _done % 2 == 1:
		effects.play_at(&"brute_slam", where, 1.5)
	if not _has_hit:
		_reach(where)
	return true


func _reach(where: Vector3) -> void:
	var mask: int = HitQuery.PLAYER_HURTBOX_MASK | (HitQuery.ENEMY_HURTBOX_MASK | HitQuery.FRIEND_HURTBOX_MASK if _is_fight else 0)
	for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, where, _way, WIDTH * 0.5, 360.0, mask):
		var other: Enemy = target.owner as Enemy
		if absf(target.global_position.y - where.y) > 1.0 or other != null and (other.side == 0 or other.side == _side):
			continue
		var hit: Hit = Hit.new(_damage if other == null else _rival_damage, _way, _attack.knockback, _attack.heavy)
		hit.source = _source if _is_fight and is_instance_valid(_source) else null
		_has_hit = target.take(hit) or _has_hit
