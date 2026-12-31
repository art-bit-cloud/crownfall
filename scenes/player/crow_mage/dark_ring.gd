class_name DarkRing
extends SkyRite
## The third common blow: the foot of the staff falls, and a black sun opens and closes under the target.

const STAY: int = 20

var _sun: MeshInstance3D
var _where: Vector3


func _open(spot: Vector3) -> void:
	var goal: Enemy = aimed(attack.aim_range)
	if goal != null and is_instance_valid(player) and goal.is_over(player.global_position):
		# Who flies has the black sun around the body.
		_where = goal.heart() - Vector3.UP * 0.9
		_sun = corona(goal.heart(), 0.2, 1.0)
		burst(goal.heart(), 0.9, 18)
		effects.play_at(&"dark_ring", goal.heart())
		effects.lamp(goal.heart(), HOT, 2.6, 6.0, 0.3)
		strike_one(goal, attack, _where, 0)
		return
	_where = effects.ground(spot, 40.0)
	_sun = corona(_where + Vector3.UP * 0.9, 0.2, 1.0)
	shock(_where, attack.radius * 1.15, 0.42)
	burst(_where + Vector3.UP * 0.4, 0.9, 18)
	effects.play_at(&"dark_ring", _where)
	effects.lamp(_where + Vector3.UP, HOT, 2.6, 6.0, 0.3)
	effects.shake(0.18)
	strike(_where, attack.radius, attack, [], way)


func _tick() -> void:
	var t: float = float(ticks) / STAY
	_sun.scale = Vector3.ONE * maxf(2.7 * sin(PI * sqrt(minf(t, 1.0))), 0.01)
	if t >= 1.0:
		queue_free()
