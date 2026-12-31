class_name BattleSum
extends RefCounted
## A battle that nobody sees, in numbers only: who is in it, on which side, and the life that each one still has.
## It never decides who wins: the hero always finds a fight that goes on.

## It goes on slower than the real one, and stops when a side is this weak.
const PACE: float = 0.25
const WEAKEST: float = 0.35
## Blows that land in a second, more or less, for one fighter.
const BLOWS: float = 0.35


class Fighter:
	extends RefCounted
	var scene: PackedScene
	var side: int = 0
	var life: float = 1.0
	var health: float = 1.0
	var harm: float = 1.0

	func _init(p_scene: PackedScene, p_side: int, p_health: float, p_harm: float) -> void:
		scene = p_scene
		side = p_side
		health = p_health
		harm = p_harm


var fighters: Array[Fighter] = []


func alive(side: int) -> Array[Fighter]:
	return fighters.filter(func(one: Fighter) -> bool: return one.side == side and one.life > 0.0)


## The share of the life that a side still has.
func strength(side: int) -> float:
	var whole: float = 0.0
	var left: float = 0.0
	for one: Fighter in fighters:
		if one.side == side:
			whole += one.health
			left += one.health * one.life
	return left / whole if whole > 0.0 else 0.0


func is_decided() -> bool:
	return alive(1).is_empty() or alive(2).is_empty()


func pass_time(seconds: float) -> void:
	if minf(strength(1), strength(2)) <= WEAKEST:
		return
	var blows: Array[float] = [0.0, 0.0, 0.0]
	for one: Fighter in fighters:
		if one.life > 0.0:
			blows[one.side] += one.harm * BLOWS * seconds * PACE
	for side: int in [1, 2]:
		var victims: Array[Fighter] = alive(side)
		if not victims.is_empty():
			victims[0].life = maxf(victims[0].life - blows[3 - side] / victims[0].health, 0.0)
