class_name DarkBolt
extends SkyRite
## The common blow: a small disc from the stone to whoever he looks at.

const SPEED: float = 25.0
const SIZE: float = 0.62

var _discs: Array[FlyingDisc] = []


func _open(_spot: Vector3) -> void:
	var goal: Enemy = aimed(attack.reach)
	for lean: float in _ways():
		var ahead: Vector3 = way
		if goal != null and is_zero_approx(lean):
			ahead = (goal.heart() - stone()).normalized()
		_discs.append(FlyingDisc.new(self, stone(), (ahead.rotated(Vector3.UP, lean) + Vector3.UP * absf(lean) * 0.35).normalized() * SPEED, goal, SIZE))
	effects.play_at(&"crow_bolt", stone())
	effects.lamp(stone(), HOT, 1.6, 4.0, 0.18)


## To where each one leaves, in radians from the front.
func _ways() -> Array[float]:
	return [0.0]


func _tick() -> void:
	for disc: FlyingDisc in _discs.duplicate():
		var goes: bool = disc.fly(0.06 + disc.age * 0.022)
		var hit: Enemy = disc.touched()
		if hit != null:
			strike_one(hit, attack, disc.at - disc.velocity * 0.05, 0)
			effects.play_at(&"crow_bolt_hit", disc.at)
			burst(disc.at, 0.6, 10)
			effects.lamp(disc.at, HOT, 1.8, 4.0, 0.2)
		if hit != null or not goes or disc.flown > attack.reach + (7.0 if disc.has_goal() and disc.goal.is_over(player.global_position if is_instance_valid(player) else disc.at) else 0.0):
			if hit == null:
				burst(disc.at, 0.35, 6)
			disc.end()
			_discs.erase(disc)
	if _discs.is_empty():
		queue_free()
