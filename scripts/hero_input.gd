class_name HeroInput
extends RefCounted
## What the person wants the hero to do. This one reads the devices of this computer; the hero of somebody else would get another one.

## Commands that go through where nobody fights.
const PEACEFUL: Array[StringName] = [&"dodge", &"stance", &"walk"]

## In the square: no blows, no potion, no aim.
var is_peaceful: bool = false
## Where a click sends the hero, as the stick would (x right, y down). The keys win over it.
var led: Vector2 = Vector2.ZERO


func way() -> Vector2:
	var by_hand: Vector2 = _by_hand()
	return by_hand if not by_hand.is_zero_approx() else led


func is_walking_by_hand() -> bool:
	return not _by_hand().is_zero_approx()


func _by_hand() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")


func holds(action: StringName) -> bool:
	return _passes(action) and Input.is_action_pressed(action)


func asks(action: StringName) -> bool:
	return _passes(action) and Input.is_action_just_pressed(action)


func side_push() -> float:
	return Input.get_axis(&"look_left", &"look_right")


func _passes(action: StringName) -> bool:
	return not is_peaceful or PEACEFUL.has(action)
