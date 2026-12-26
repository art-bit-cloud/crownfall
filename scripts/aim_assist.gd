class_name AimAssist
extends RefCounted
## Picks a target by angle and distance (GDD section 4). No scene, so it can be tested.

const RANGE: float = 4.5
const MAX_ANGLE: float = 60.0
const CURRENT_BONUS: float = 0.15


## Returns the index in offsets (target minus player) of the best target, or -1.
## A zero direction ignores the angle and only compares distance.
static func pick(direction: Vector3, offsets: Array[Vector3], current: int, reach: float = RANGE) -> int:
	var best: int = -1
	var best_score: float = INF
	for i: int in offsets.size():
		var offset: Vector3 = Vector3(offsets[i].x, 0.0, offsets[i].z)
		var distance: float = offset.length()
		if distance > reach:
			continue
		var score: float = distance / reach
		if not direction.is_zero_approx():
			var angle: float = rad_to_deg(direction.angle_to(offset)) if distance > 0.01 else 0.0
			if angle > MAX_ANGLE:
				continue
			score = 0.7 * angle / MAX_ANGLE + 0.3 * distance / reach
		if i == current:
			score -= CURRENT_BONUS
		if score < best_score:
			best_score = score
			best = i
	return best


## How far to step toward the target: up to 2 m, stopping 1.5 m away. 0.4 m without a target.
static func lunge_distance(target_distance: float) -> float:
	return 0.4 if target_distance < 0.0 else clampf(target_distance - 1.5, 0.0, 2.0)
