class_name MourningSplit
extends Node3D
## Luto das Pontes: the third blow opens the ground ahead in a straight line. The slabs of the bridge rise as it passes.

const LONG: float = 6.0
const FRONT_TICKS: int = 14
const HALF_WIDE: float = 0.75
const STAY: int = 100
const LEAVE: int = 45
const TINT: Color = Color(0.56, 0.74, 1.0)

var _powers: GearPowers
var _effects: Effects
var _from: Vector3
var _way: Vector3
var _long: float
var _rift: Rift
var _ticks: int = 0
var _struck: Array[Enemy] = []


static func open(powers: GearPowers, hero: Player, way: Vector3) -> void:
	var split: MourningSplit = MourningSplit.new()
	split._powers = powers
	split._effects = hero.effects
	split._way = Vector3(way.x, 0.0, way.z).normalized()
	split._from = hero.global_position + split._way * 0.9
	split._long = LONG
	var space: PhysicsDirectSpaceState3D = hero.get_world_3d().direct_space_state
	while split._long > 1.0 and not HitQuery.is_clear(space, hero.global_position, split._from + split._way * split._long):
		split._long -= 0.5
	hero.effects.add_child(split)


func _ready() -> void:
	_rift = Rift.make(_effects, _from, _way, _long, TINT, 0.25)
	var slabs: GroundTeeth = GroundTeeth.new(GroundTeeth.slab_mesh(), (STAY + 10) / 60.0)
	var side: Vector3 = _way.cross(Vector3.UP)
	var amount: int = maxi(roundi(_long * 3.0), 3)
	for i: int in amount:
		var part: float = (i + 0.5) / amount
		var edge: float = 1.0 if i % 2 == 0 else -1.0
		var place: Vector3 = _effects.ground(_from + _way * _long * part + side * edge * randf_range(0.34, 0.56))
		slabs.add(place, Vector3.UP + side * edge * randf_range(0.45, 0.95) + _way * randf_range(-0.1, 0.45), _way.signed_angle_to(Vector3.RIGHT, Vector3.DOWN) + randf_range(-0.5, 0.5),
				lerpf(0.55, 1.15, part) * randf_range(0.7, 1.1), part * FRONT_TICKS / 60.0)
	_effects.add_child(slabs)
	_effects.play_at(&"brute_slam", _from + _way * 2.0)
	_effects.shake(0.14)


func _physics_process(_delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	var front: float = _long * minf(float(_ticks) / FRONT_TICKS, 1.0)
	if _ticks <= FRONT_TICKS:
		_reach(front)
		if _ticks % 3 == 0:
			var head: Vector3 = _effects.ground(_from + _way * front)
			_effects.dust(head, _way, 7)
			_effects.lamp(head + Vector3.UP * 0.3, TINT, 2.4, 3.2, 0.22)
	var left: float = 1.0 - smoothstep(STAY, STAY + LEAVE, _ticks)
	_rift.write(minf(front + 0.9, _long), 0.75 * exp(-maxf(_ticks - FRONT_TICKS, 0.0) * 0.05), left)
	if _ticks > STAY + LEAVE:
		_rift.queue_free()
		queue_free()


func _reach(front: float) -> void:
	for enemy: Enemy in _powers.enemies(_from + _way * _long * 0.5, _long * 0.5 + 1.0):
		var offset: Vector3 = enemy.global_position - _from
		var along: float = offset.dot(_way)
		var aside: float = absf(offset.dot(_way.cross(Vector3.UP)))
		if _struck.has(enemy) or along > front + enemy.hurtbox.body_radius or along < -0.9 or aside > HALF_WIDE + enemy.hurtbox.body_radius:
			continue
		_struck.append(enemy)
		_powers.hurt(enemy, GearPowers.SPLIT_DAMAGE, _from - _way, 4.0)
