class_name QuestBellSite
extends QuestSite
## "Sinos na mata": the wood is quiet until the bell rings; then the pack rises. While they fight it goes on ringing, and each time a hand
## of wax comes after it. The bell before the blow is how the bishop fights.

const FIRST_TOLL: int = 170
const EVERY: int = 270

var pack: Array = []


func _dress() -> void:
	_plant(Vector3.ZERO)


func _wake() -> void:
	ring()
	_hud.say_place(&"QUEST_BELLS_SAY")


func _go_on() -> void:
	if _ticks == 60:
		call_foes(pack)
	elif _ticks > 60 and all_down():
		_bury_staff()
		_finish()
	elif _ticks >= FIRST_TOLL and (_ticks - FIRST_TOLL) % EVERY == 0:
		_toll()
