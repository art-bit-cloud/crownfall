class_name EmberShot
extends Node3D
## The burning coal of the Lança-Brasa. Flies straight; a dodge lets it pass.

const BODY_RADIUS: float = 0.35

var _player: Player
var _effects: Effects
var _direction: Vector3
var _attack: AttackData
var _damage: int = 0
var _flown: float = 0.0


func setup(player: Player, effects: Effects, direction: Vector3, attack: AttackData, damage: int) -> void:
	_player = player
	_effects = effects
	_direction = direction
	_attack = attack
	_damage = damage
	add_to_group(&"shots")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(Effects.coal(0.2))
	Sounds.add_loop(self, &"ember_fly_loop", 0.0, 16.0)
	reset_physics_interpolation()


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
	var hit: Hit = Hit.new(_damage, _direction, _attack.knockback)
	hit.burns = true
	for who: Player in Duo.heroes(_player):
		var offset: Vector3 = who.global_position - global_position
		offset.y = 0.0
		if offset.length() < _attack.radius + BODY_RADIUS and who.hurtbox.take(hit):
			_burst()
			return


func _burst() -> void:
	_effects.coal_burst(global_position)
	queue_free()
