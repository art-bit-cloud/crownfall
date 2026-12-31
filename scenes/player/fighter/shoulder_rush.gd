class_name ShoulderRush
extends FighterRite
## Investida: he runs behind his shoulder, takes the light ones with him and ends against all of them. The group gets a guard when it lands.

const WIDE: float = 1.35
const AHEAD: float = 1.25
const REACH: float = 1.9

var _shove: AttackData
var _carried: Array[Enemy] = []
var _sides: Array[float] = []
var _met: Array[Enemy] = []


func _open(_spot: Vector3) -> void:
	top_level = true
	# On the way it only takes them along. What the group gets comes from the end of it.
	_shove = attack.duplicate() as AttackData
	_shove.damage = attack.damage * 0.25
	_shove.knockback = 0.5
	_shove.hit_stop = 2
	_shove.poise = 0.0
	_shove.stun_ticks = 40
	_shove.is_starless = true
	_shove.breach = AttackData.BreachUse.NONE
	_shove.gives = null
	effects.play_at(&"brute_swing", player.global_position, 1.1)
	effects.dust(player.global_position, -way, 10)


func _tick() -> void:
	if not is_going():
		queue_free()
		return
	if ticks >= attack.startup_ticks - attack.rite_from:
		_slam()
		return
	if ticks % 3 == 0:
		effects.dust(player.global_position, -way, 4)
	if ticks % 9 == 1:
		effects.play_at(&"brute_step", player.global_position, 1.35)
		effects.shake(0.10)
	_gather()
	_push()


func _gather() -> void:
	var across: Vector3 = way.cross(Vector3.UP)
	for enemy: Enemy in enemies(player.global_position, 4.5):
		var to: Vector3 = enemy.global_position - player.global_position
		var body: float = maxf(enemy.hurtbox.body_radius - 0.4, 0.0)
		if _met.has(enemy) or enemy.is_over(player.global_position) or to.dot(way) < -0.4 or to.dot(way) > REACH + body or absf(to.dot(across)) > WIDE + body:
			continue
		_met.append(enemy)
		var is_light: bool = enemy.can_be_held()
		player.strike_from(enemy.hurtbox, _shove, way, player.global_position, _met.size() - 1)
		effects.punch(enemy.global_position + Vector3.UP, way, true, GOLD)
		if is_light and enemy.is_alive():
			_carried.append(enemy)
			_sides.append(clampf(to.dot(across), -0.8, 0.8))


## In front of the shoulder, each one a little to its side.
func _push() -> void:
	var across: Vector3 = way.cross(Vector3.UP)
	for i: int in _carried.size():
		var enemy: Enemy = _carried[i]
		if not is_instance_valid(enemy) or enemy.state != Enemy.State.HURT:
			continue
		var goal: Vector3 = player.global_position + way * (AHEAD + 0.3 * (i % 3)) + across * _sides[i]
		var pull: Vector3 = (goal - enemy.global_position) * 14.0 + Vector3(player.velocity.x, 0.0, player.velocity.z)
		pull = pull.limit_length(26.0)
		enemy.velocity = Vector3(pull.x, enemy.velocity.y, pull.z)


func _slam() -> void:
	var at: Vector3 = player.global_position + way * 1.2
	effects.scars.break_at(at, 1.5)
	effects.quake(effects.ground(at), attack.radius, &"brute_slam", player.hero.trail_color)
	effects.punch(at + Vector3.UP * 1.1, way, true, GOLD)
	ring(at, attack.radius + 0.6, 0.35)
	effects.shake(0.35)
	strike(player.global_position + way * 0.6, attack.radius, attack, [], way, attack.arc_deg)
	queue_free()
