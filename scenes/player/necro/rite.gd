class_name Rite
extends Node3D
## An ability that goes on by itself after the hero called it. The attack that has one does not strike: the rite does it.

const HERO: StringName = &"necromancer"
const GREEN: Color = Color(0.20, 1.0, 0.45)

var player: Player
var attack: AttackData
var effects: Effects
## Where the hero looked, on the ground.
var way: Vector3 = Vector3.FORWARD
var ticks: int = 0


func begin(p_player: Player, p_attack: AttackData, spot: Vector3, p_way: Vector3) -> void:
	player = p_player
	attack = p_attack
	effects = p_player.effects
	way = p_way
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_open(spot)
	reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	ticks += 1
	_tick()


func _open(_spot: Vector3) -> void:
	pass


func _tick() -> void:
	pass


## Strikes whoever is there and was not struck yet. Returns how many.
func strike(where: Vector3, radius: float, blow: AttackData, struck: Array[Hurtbox] = [], facing: Vector3 = Vector3.FORWARD, arc: float = 360.0) -> int:
	var hits: int = 0
	if not is_instance_valid(player):
		return hits
	for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, where, facing, radius, arc, HitQuery.ENEMY_HURTBOX_MASK):
		if struck.has(target):
			continue
		struck.append(target)
		var push: Vector3 = Vector3(target.global_position.x - where.x, 0.0, target.global_position.z - where.z)
		player.strike_from(target, blow, push.normalized() if push.length() > 0.05 else facing, where, hits)
		hits += 1
	return hits


func enemies(near: Vector3, reach: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and enemy.is_alive() and enemy.global_position.distance_to(near) <= reach:
			found.append(enemy)
	return found
