class_name TornGuard
extends RiokRite
## Arrancar: the two low arms fly, hold somebody and bring him; the high ones tear his guard off. It opens a breach, and what was torn
## becomes the shield of the group.

const ARMS: Array[String] = ["low_r", "low_l"]
const GRAB: int = 10
## The haul and the tear, in the ticks of the clip (art/riok_own.py).
const HAUL_FROM: int = 14
const HAUL_UNTIL: int = 23
const TEAR: int = 37
const HOME: int = 50
const NEAR: float = 1.9
const EMPTY: float = 6.5
const SIZE: float = 1.9

var _arms: Array[RiokArm] = []
var _starts: Array[RiokArm.Pose] = []
var _goal: Enemy
var _far: Vector3
var _from: Vector3
var _is_held: bool = false
var _returns: int = -1


func _open(_spot: Vector3) -> void:
	_goal = aimed(attack.aim_range)
	_far = player.global_position + way * EMPTY
	for which: String in ARMS:
		var arm: RiokArm = lend(which)
		_arms.append(arm)
		_starts.append(arm.pose())
	puff(player.global_position + Vector3.UP * 1.4 - way * 0.2, 10)
	effects.play_at(&"riok_reach", player.global_position + Vector3.UP)


func _tick() -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	if _returns < 0 and (ticks > TEAR or player.state != Player.State.ATTACK or (ticks > GRAB and not _is_held) or (_is_held and not _is_there())):
		_come_back()
	if _returns >= 0:
		var t: float = smoothstep(0.0, 1.0, float(ticks - _returns) / (HOME - TEAR))
		for i: int in ARMS.size():
			_arms[i].go(between(_starts[i], from_body(ARMS[i]), t))
		if t >= 1.0:
			queue_free()
		return
	if ticks == GRAB:
		_hold()
	if _is_held and ticks >= HAUL_FROM and ticks <= HAUL_UNTIL:
		_haul()
	for i: int in ARMS.size():
		var held: RiokArm.Pose = _holding(i)
		_arms[i].go(between(_starts[i], held, pow(minf(float(ticks) / GRAB, 1.0), 1.4)))
	if _is_held and ticks == TEAR:
		_tear()


func _is_there() -> bool:
	return is_instance_valid(_goal) and _goal.is_alive()


## One hand at each side of the body, with the forearms that come from him.
func _holding(i: int) -> RiokArm.Pose:
	var middle: Vector3 = _goal.heart() if _is_there() else effects.ground(_far) + Vector3.UP * 1.1
	var toward: Vector3 = (middle - player.global_position) * Vector3(1.0, 0.0, 1.0)
	toward = toward.normalized() if toward.length() > 0.05 else way
	var side: Vector3 = toward.cross(Vector3.UP) * (1.0 if i == 0 else -1.0)
	var wide: float = _goal.hurtbox.body_radius + 0.12 if _is_there() else 0.35
	var pose: RiokArm.Pose = RiokArm.Pose.new()
	pose.size = SIZE
	pose.wrist = middle + side * wide - toward * 0.15
	pose.shoulder = middle + side * (wide + 0.25) - toward * 1.0 + Vector3.UP * 0.15
	pose.fingers = toward
	pose.palm = -side
	pose.bend = side + Vector3.UP * 0.3
	return pose


func _hold() -> void:
	if not _is_there() or player.far_to(_goal) > attack.aim_range + 3.0:
		effects.play_at(&"riok_miss", _far + Vector3.UP)
		return
	_is_held = true
	_from = _goal.global_position
	_goal.stun(50, false)
	effects.play_at(&"riok_grab", _goal.global_position + Vector3.UP)
	effects.lamp(_goal.heart(), EMBER, 2.5, 4.0, 0.3)
	effects.shake(0.2)


## The great ones do not leave their place.
func _haul() -> void:
	if _goal is King or _goal.data.is_colossal or _goal.state == Enemy.State.DOWN:
		return
	var home: Vector3 = player.global_position + player.get_facing() * (NEAR + maxf(_goal.hurtbox.body_radius - 0.4, 0.0))
	if player.global_position.distance_to(_from) < player.global_position.distance_to(home):
		return
	var t: float = float(ticks - HAUL_FROM + 1) / (HAUL_UNTIL - HAUL_FROM + 1)
	var step: Vector3 = _from.lerp(home, t * t * (3.0 - 2.0 * t)) - _goal.global_position
	step.y = 0.0
	_goal.velocity = Vector3.ZERO
	_goal.move_and_collide(step)
	if ticks % 3 == 0:
		effects.dust(_goal.global_position, -way, 6)


func _tear() -> void:
	var where: Vector3 = _goal.heart()
	effects.play_at(&"riok_tear", where)
	effects.shake(0.45)
	effects.lamp(where, GuardLook.STYLE.tint, 4.0, 7.0, 0.4)
	burst(where, 1.0, 26, HALO)
	# What protected him goes to the air in pieces.
	var plates: GuardLook = GuardLook.new()
	add_child(plates)
	var shards: ShardBurst = ShardBurst.new(plates.pieces(), Vector3.ZERO, 0.8, 4.6, 7.0, GuardLook.STYLE.tint, true)
	plates.queue_free()
	effects.add_child(shards)
	shards.global_position = _goal.global_position
	strike_one(_goal, attack, player.global_position, 0)


func _come_back() -> void:
	_returns = ticks
	_starts.clear()
	for arm: RiokArm in _arms:
		_starts.append(arm.pose())
