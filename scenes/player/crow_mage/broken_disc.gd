class_name BrokenDisc
extends SkyRite
## Disco Partido: the great disc breaks on the first body, and each piece looks for another one near. When there is no other, all of them
## come back to the same one.

const SHARD: AttackData = preload("res://data/attacks/crow_shard.tres")
const SHARDS: int = 6
const SPEED: float = 23.0
const SIZE: float = 1.35
## How far from the place where it broke the pieces look for somebody.
const SEEK: float = 9.0
const OPEN_TICKS: int = 9
const SHARD_SPEED: float = 15.0
const LIMIT: int = 100

var _disc: FlyingDisc
var _shards: Array[FlyingDisc] = []
var _landed: int = 0


func _open(_spot: Vector3) -> void:
	var goal: Enemy = aimed(attack.reach)
	var ahead: Vector3 = (goal.heart() - stone()).normalized() if goal != null else way
	_disc = FlyingDisc.new(self, stone(), ahead * SPEED, goal, SIZE)
	effects.play_at(&"disc_throw", stone())
	effects.lamp(stone(), HOT, 2.6, 6.0, 0.25)
	effects.shake(0.12)


func _tick() -> void:
	if _disc != null:
		var goes: bool = _disc.fly(0.07 + _disc.age * 0.02)
		var hit: Enemy = _disc.touched()
		var far: float = attack.reach + (7.0 if _disc.has_goal() and _disc.goal.is_over(_disc.at) else 0.0)
		if hit != null or not goes or _disc.flown > far:
			_break(hit)
		return
	for shard: FlyingDisc in _shards.duplicate():
		_send(shard)
	if _shards.is_empty() and ticks > 2:
		queue_free()


func _break(hit: Enemy) -> void:
	var at: Vector3 = _disc.at
	var ahead: Vector3 = _disc.velocity.normalized()
	if hit != null:
		strike_one(hit, attack, at - ahead, 0)
	effects.play_at(&"disc_break", at)
	burst(at, 1.1, 26)
	effects.lamp(at, HOT, 3.6, 8.0, 0.35)
	effects.shake(0.22)
	var sun: MeshInstance3D = corona(at, 2.6, 0.9)
	var closes: Tween = sun.create_tween()
	closes.tween_property(sun, ^"scale", Vector3.ONE * 0.05, 0.22).set_ease(Tween.EASE_IN)
	closes.tween_callback(sun.hide)
	var others: Array[Enemy] = nearest(at, SEEK)
	others.erase(hit)
	if others.is_empty() and hit != null and hit.is_alive():
		others = [hit]
	var across: Vector3 = ahead.cross(Vector3.UP).normalized() if absf(ahead.y) < 0.98 else Vector3.RIGHT
	var up: Vector3 = across.cross(ahead)
	for i: int in SHARDS:
		var turn: float = TAU * i / SHARDS + 0.4
		var out: Vector3 = (across * cos(turn) + up * (sin(turn) * 0.55 + 0.45) + ahead * 0.35).normalized()
		_shards.append(FlyingDisc.new(self, at, out * SHARD_SPEED, others[i % others.size()] if not others.is_empty() else null, 0.55))
	_disc.end()
	_disc = null


func _send(shard: FlyingDisc) -> void:
	if not shard.has_goal() and shard.age > OPEN_TICKS:
		# Its body fell to another piece.
		var left: Array[Enemy] = nearest(shard.at, SEEK)
		shard.goal = left[0] if not left.is_empty() else null
	var turn: float = clampf((shard.age - OPEN_TICKS) * 0.035, 0.0, 1.0)
	var goes: bool = shard.fly(turn)
	if not goes and shard.age < LIMIT:
		# The ground or a wall does not stop a piece: it jumps and goes on.
		var speed: float = shard.velocity.length()
		shard.velocity = (Vector3(-shard.velocity.x, absf(shard.velocity.y) + speed, -shard.velocity.z)).normalized() * speed
		return
	if shard.age > OPEN_TICKS and shard.has_goal() and shard.at.distance_to(shard.goal.heart()) < 0.55 + shard.goal.hurtbox.body_radius:
		strike_one(shard.goal, SHARD, shard.at - shard.velocity * 0.05, _landed)
		_landed += 1
		effects.play_at(&"disc_shard", shard.at, 0.94 + 0.05 * _landed)
		burst(shard.at, 0.55, 8)
	elif goes and shard.age < (LIMIT if shard.has_goal() else 34):
		if not shard.has_goal():
			shard.fade(1.0 - shard.age / 34.0)
		return
	shard.end()
	_shards.erase(shard)
