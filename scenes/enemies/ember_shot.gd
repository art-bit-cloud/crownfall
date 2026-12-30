class_name EmberShot
extends Node3D
## The burning coal of the Lança-Brasa. Flies straight; a dodge lets it pass.

const BODY_RADIUS: float = 0.35

## In a battle: who threw it and at whom. Null for the player.
var source: Enemy
var rival: Enemy
## Thrown by a friend of the hero: it passes through him.
var spares_hero: bool = false

var _player: Player
var _effects: Effects
var _direction: Vector3
var _attack: AttackData
var _damage: int = 0
var _flown: float = 0.0
var _burns: bool = true


func setup(player: Player, effects: Effects, direction: Vector3, attack: AttackData, damage: int) -> void:
	_player = player
	_effects = effects
	_direction = direction
	_attack = attack
	_damage = damage
	add_to_group(&"shots")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_dress()
	reset_physics_interpolation()


func _dress() -> void:
	add_child(Effects.coal(0.2))
	Sounds.add_loop(self, &"ember_fly_loop", 0.0, 16.0)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	var step: Vector3 = _direction * _attack.shot_speed * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var wall: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position, global_position + step + _direction * 0.2, HitQuery.WORLD_MASK)
	_flown += step.length()
	if _flown > _attack.reach or not space.intersect_ray(wall).is_empty():
		_burst()
		return
	global_position += step
	var has_rival: bool = is_instance_valid(rival) and rival.is_alive()
	if spares_hero and not has_rival:
		return
	var foe: Node3D = rival if has_rival else _player
	var offset: Vector3 = foe.global_position - global_position
	offset.y = 0.0
	var hit: Hit = Hit.new(_damage, _direction, _attack.knockback)
	hit.burns = _burns
	hit.source = source if is_instance_valid(source) else null
	if offset.length() < _attack.radius + BODY_RADIUS and (rival.hurtbox if has_rival else _player.hurtbox).take(hit):
		_reached(foe)
		_burst()


## It got somebody: the hero or another enemy.
func _reached(_foe: Node3D) -> void:
	pass


func _burst() -> void:
	_effects.coal_burst(global_position)
	queue_free()
