class_name AllyInput
extends HeroInput
## What a hero that nobody here plays wants to do. In a match on the net, it would come from the other computer.

var wanted_way: Vector2 = Vector2.ZERO

var _asked: Array[StringName] = []


func ask(action: StringName) -> void:
	_asked.append(action)


## The commands count for one tick only.
func forget() -> void:
	_asked.clear()


func way() -> Vector2:
	return wanted_way


func holds(_action: StringName) -> bool:
	return false


func asks(action: StringName) -> bool:
	return _asked.has(action)


func side_push() -> float:
	return 0.0
