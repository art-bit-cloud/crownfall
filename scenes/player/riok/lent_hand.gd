class_name LentHand
extends RiokRite
## Mao Emprestada: an arm of his goes to the back of an ally and gives again a part of each blow that this ally lands. Alone, it fights
## by his own side.

const WHICH: String = "high_r"
const LAST: int = 480
const FLIGHT: int = 24
const SHARE: float = 0.35
## From the blow of the ally to the one of the hand, and until it may give another.
const LATE: int = 9
const EVERY: int = 16
const REACH: float = 14.0
const LONG: float = 1.05

var who: Player

var _arm: RiokArm
var _goal: Enemy
var _force: int = 0
var _blow: int = -1000
var _leaves: int = -1
var _start: RiokArm.Pose


func _open(_spot: Vector3) -> void:
	who = player
	for ally: StatusComponent in player.status.allies_near(REACH):
		var hero: Player = ally.body() as Player
		if hero != null and hero != player:
			who = hero
			break
	who.struck.connect(_on_struck)
	_arm = lend(WHICH)
	_start = _arm.pose()
	puff(_start.shoulder)
	effects.play_at(&"riok_lend", _start.shoulder)


func _tick() -> void:
	if not is_instance_valid(player) or not is_instance_valid(who):
		queue_free()
		return
	if _leaves < 0 and (ticks > FLIGHT + LAST or who.is_dead() or player.is_dead()):
		_leaves = ticks
		_start = _arm.pose()
	if _leaves >= 0:
		var back: float = smoothstep(0.0, 1.0, float(ticks - _leaves) / FLIGHT)
		_arm.go(between(_start, from_body(WHICH), back))
		if back >= 1.0:
			puff(_arm.pose().shoulder, 5)
			queue_free()
		return
	var rest: RiokArm.Pose = _waiting()
	if ticks <= FLIGHT:
		var t: float = smoothstep(0.0, 1.0, float(ticks) / FLIGHT)
		var on_way: RiokArm.Pose = between(_start, rest, t)
		var rise: Vector3 = Vector3.UP * sin(t * PI) * 0.7
		on_way.shoulder += rise
		on_way.wrist += rise
		_arm.go(on_way)
		if ticks == FLIGHT:
			puff(rest.shoulder)
			effects.lamp(rest.shoulder, HALO, 2.2, 5.0, 0.4)
			effects.play_at(&"riok_land", rest.shoulder)
		return
	_arm.go(_striking(rest))


## Behind the shoulder of who has it, open and waiting.
func _waiting() -> RiokArm.Pose:
	var ahead: Vector3 = who.get_facing()
	var right: Vector3 = ahead.cross(Vector3.UP)
	var out: float = 1.0 if who != player else 1.5
	var sway: Vector3 = Vector3(sin(ticks * 0.05), sin(ticks * 0.071), cos(ticks * 0.043)) * 0.05
	var pose: RiokArm.Pose = RiokArm.Pose.new()
	pose.shoulder = who.global_position + Vector3.UP * 1.38 - ahead * 0.30 + right * 0.20 * out
	pose.wrist = pose.shoulder + right * 0.24 * out + Vector3.UP * 0.62 + ahead * 0.06 + sway
	pose.fingers = Vector3.UP + ahead * 0.35
	pose.palm = ahead
	pose.bend = right - ahead * 0.4
	return pose


func _striking(rest: RiokArm.Pose) -> RiokArm.Pose:
	var age: int = ticks - _blow
	if age > EVERY + 8 or not is_instance_valid(_goal):
		return rest
	var toward: Vector3 = (_goal.global_position - who.global_position) * Vector3(1.0, 0.0, 1.0)
	toward = toward.normalized() if toward.length() > 0.05 else who.get_facing()
	var hit: RiokArm.Pose = RiokArm.Pose.new()
	hit.size = 1.7
	hit.wrist = _goal.heart() - toward * 0.25
	# For who fights from afar, the whole arm flies there.
	var from: Vector3 = hit.wrist - toward * LONG
	hit.shoulder = rest.shoulder if rest.shoulder.distance_to(hit.wrist) < LONG * 1.15 else from
	hit.fingers = toward
	hit.palm = Vector3.DOWN
	hit.bend = rest.bend + Vector3.UP * 0.5
	if age == LATE:
		_give()
	if age < 4:
		var pulled: RiokArm.Pose = between(rest, rest, 0.0)
		pulled.wrist -= toward * 0.5
		pulled.size = 1.2
		return between(rest, pulled, float(age) / 4.0)
	if age <= LATE:
		return between(rest, hit, pow(float(age - 3) / (LATE - 3), 1.8))
	if age <= LATE + 4:
		return hit
	return between(hit, rest, smoothstep(0.0, 1.0, float(age - LATE - 4) / (EVERY + 8 - LATE - 4)))


## Of a blow on many, only the first one.
func _on_struck(enemy: Enemy, hit: Hit) -> void:
	if _leaves >= 0 or ticks <= FLIGHT or ticks - _blow < EVERY or hit.damage <= 0:
		return
	_blow = ticks
	_goal = enemy
	_force = maxi(roundi(hit.damage * SHARE), 1)


func _give() -> void:
	if not _goal.is_alive():
		return
	var push: Vector3 = (_goal.global_position - who.global_position) * Vector3(1.0, 0.0, 1.0)
	push = push.normalized() if push.length() > 0.05 else who.get_facing()
	if not _goal.hurtbox.take(Hit.new(_force, push, 1.5, false, false, true)):
		return
	var where: Vector3 = _goal.heart()
	effects.play_at(&"riok_echo", where)
	effects.lamp(where, HALO, 1.8, 3.5, 0.18)
	burst(where, 0.5, 8, HALO)
