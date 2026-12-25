class_name TargetLock
extends RefCounted
## Chooses who gets the aim lock (GDD section 4). No scene, so it can be tested.

const RANGE: float = 16.0
## Beyond this, or this long behind a wall, the lock lets go.
const LOSE_RANGE: float = 21.0
const HIDDEN_TICKS: int = 90
## A boss or an elite this near comes before the nearest enemy.
const STRONG_RANGE: float = 14.0


## Index of the nearest strong enemy, or else of the nearest one. -1 when nobody is in range.
static func pick(offsets: Array[Vector3], strong: Array[bool]) -> int:
	var best: int = -1
	var best_distance: float = INF
	var best_is_strong: bool = false
	for i: int in offsets.size():
		var distance: float = Vector2(offsets[i].x, offsets[i].z).length()
		if distance > RANGE:
			continue
		var is_strong: bool = strong[i] and distance <= STRONG_RANGE
		if (is_strong and not best_is_strong) or (is_strong == best_is_strong and distance < best_distance):
			best = i
			best_distance = distance
			best_is_strong = is_strong
	return best


## The next enemy to the right (side 1) or to the left (side -1) of the current one, or -1.
static func beside(offsets: Array[Vector3], current: int, side: int) -> int:
	var best: int = -1
	var best_turn: float = PI
	var from: float = ViewMath.facing_yaw(offsets[current])
	for i: int in offsets.size():
		if i == current or Vector2(offsets[i].x, offsets[i].z).length() > RANGE:
			continue
		var turn: float = -angle_difference(from, ViewMath.facing_yaw(offsets[i])) * side
		if turn > 0.0 and turn < best_turn:
			best = i
			best_turn = turn
	return best
