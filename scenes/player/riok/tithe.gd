class_name Tithe
extends RiokRite
## Dizimo: one of his hands stays over the head of an enemy. While it is there, whoever strikes him gets a little health back.

const WHICH: String = "high_l"
const PAY: BuffData = preload("res://data/buffs/tithe.tres")
const LAST: int = 480
const FLIGHT: int = 20
## Each hero is paid again after this.
const EVERY: int = 24

var _arm: RiokArm
var _goal: Enemy
var _start: RiokArm.Pose
var _ring: MeshInstance3D
var _leaves: int = -1
var _squeeze: int = -100
var _paid: Dictionary[int, int] = {}


func _open(_spot: Vector3) -> void:
	_goal = aimed(attack.aim_range)
	if _goal == null:
		var around: Array[Enemy] = nearest(player.global_position, attack.aim_range)
		_goal = around[0] if not around.is_empty() else null
	_arm = lend(WHICH)
	_start = _arm.pose()
	puff(_start.shoulder)
	effects.play_at(&"riok_reach", _start.shoulder, 1.2)
	for hero: Player in heroes():
		hero.struck.connect(_on_struck.bind(hero))


func _tick() -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	if _leaves < 0 and (ticks > FLIGHT + LAST or not is_instance_valid(_goal) or not _goal.is_alive()):
		_leave()
	if _leaves >= 0:
		var back: float = smoothstep(0.0, 1.0, float(ticks - _leaves) / FLIGHT)
		_arm.go(between(_start, from_body(WHICH), back))
		if back >= 1.0:
			queue_free()
		return
	var over: RiokArm.Pose = _claiming()
	if ticks <= FLIGHT:
		var t: float = smoothstep(0.0, 1.0, float(ticks) / FLIGHT)
		_arm.go(between(_start, over, t))
		if ticks == FLIGHT:
			_mark()
		return
	_arm.go(over)
	_ring.global_position = _over_head()
	_ring.scale = Vector3.ONE * (0.85 + 0.06 * sin(ticks * 0.1) + 0.5 * maxf(1.0 - (ticks - _squeeze) / 12.0, 0.0))


func _over_head() -> Vector3:
	return _goal.global_position + Vector3.UP * (_goal.data.height + 0.28)


## From above, with the fingers down around the ring, as who holds a purse.
func _claiming() -> RiokArm.Pose:
	var closes: float = maxf(1.0 - (ticks - _squeeze) / 14.0, 0.0)
	var pose: RiokArm.Pose = RiokArm.Pose.new()
	pose.size = 1.25
	pose.wrist = _over_head() + Vector3.UP * (0.42 - 0.16 * closes + 0.03 * sin(ticks * 0.07))
	pose.shoulder = pose.wrist + Vector3.UP * 0.80 - way * 0.35
	pose.fingers = Vector3.DOWN + way * 0.15
	pose.palm = way
	pose.bend = way.cross(Vector3.UP) * -1.0 - way * 0.5
	return pose


func _mark() -> void:
	_ring = corona(_over_head(), 0.85, 0.0, HALO, 0.62)
	effects.play_at(&"riok_tithe", _over_head())
	effects.lamp(_over_head(), HALO, 2.6, 5.0, 0.5)
	strike_one(_goal, attack, player.global_position, 0)


func _on_struck(enemy: Enemy, hit: Hit, hero: Player) -> void:
	if _leaves >= 0 or enemy != _goal or ticks <= FLIGHT or hit.damage <= 0 or not is_instance_valid(player):
		return
	var id: int = hero.get_instance_id()
	if ticks - _paid.get(id, -EVERY) < EVERY:
		return
	_paid[id] = ticks
	_squeeze = ticks
	if hero.status.take(PAY, player.status):
		effects.play_at(&"riok_coin", enemy.heart())
		LightThreads.send(effects, _over_head(), hero, 1.2, 0.3, 2, 0.10, HALO, 1.4, Callable())


func _leave() -> void:
	_leaves = ticks
	_start = _arm.pose()
	if _ring != null:
		_ring.queue_free()
		_ring = null
	puff(_arm.wrist(), 6)
