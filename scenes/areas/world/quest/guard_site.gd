class_name GuardSite
extends QuestSite
## "O guarda da procissão": the Capataz das Correntes stronger than the others, with all that the first three taught: the bell calls the hands,
## and at half of his life the candles take fire. When he falls, the way to the bishop opens.

const HEALTH: float = 2.4
const POWER: float = 1.15
const FIRST_TOLL: int = 260
const EVERY: int = 300
const SHARE: float = 0.03

var _guard: Enemy
var _has_lit: bool = false


func _dress() -> void:
	_plant(Vector3(0.0, 0.0, -3.0))


func _wake() -> void:
	_has_lit = false
	ring(0.9)
	call_foes([Arena.CHAINER], HEALTH, POWER)
	_guard = foes[0] if not foes.is_empty() else null
	call_foes([Arena.THIEF, Arena.EMBER])
	if _guard != null:
		_hud.show_boss(_guard, &"QUEST_GUARD_NAME")


func words() -> String:
	return tr(&"QUEST_CANDLES_LEFT") % burning().size() if is_awake and not burning().is_empty() else ""


func _go_on() -> void:
	_heal(_guard, SHARE)
	if is_instance_valid(_guard) and _guard.is_alive():
		if not _has_lit and _guard.health.health * 2 <= _guard.health.max_health:
			_has_lit = true
			ring(1.15)
			_light_candles(3, 7.0)
			_hud.say_place(&"QUEST_CANDLES_SAY")
		elif _ticks >= FIRST_TOLL and (_ticks - FIRST_TOLL) % EVERY == 0:
			_toll()
	if all_down():
		_bury_staff()
		_finish()
