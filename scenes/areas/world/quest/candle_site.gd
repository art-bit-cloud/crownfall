class_name CandleSite
extends QuestSite
## "As velas acesas": a guardian among three candles that give him more life than anybody can take from him. First the candles.

const SHARE: float = 0.045

var _guardian: Enemy


func _wake() -> void:
	call_foes([Arena.GUARDIAN])
	_guardian = foes[0] if not foes.is_empty() else null
	call_foes([Arena.PENITENT, Arena.THIEF])
	_light_candles(3, 7.5)
	chime(&"bell", global_position + Vector3.UP * 2.0, 0.85)
	_hud.say_place(&"QUEST_CANDLES_SAY")


func words() -> String:
	return tr(&"QUEST_CANDLES_LEFT") % burning().size() if is_awake and not burning().is_empty() else ""


func _go_on() -> void:
	_heal(_guardian, SHARE)
	if all_down():
		_finish()
