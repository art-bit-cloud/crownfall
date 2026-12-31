class_name HeroInput
extends RefCounted
## What the person wants the hero to do. This one reads the devices of this computer; the hero of somebody else would get another one.

## Commands that go through where nobody fights.
const PEACEFUL: Array[StringName] = [&"dodge", &"stance", &"walk"]

## On the controller: with the left trigger held, the buttons of the front are the abilities, and not what they are alone.
const PAD_SKILLS: Dictionary[StringName, StringName] = {&"spin": &"pad_skill_1", &"skill_2": &"pad_skill_2", &"skill_3": &"pad_skill_3", &"skill_4": &"pad_skill_4"}
const PAD_ALONE: Array[StringName] = [&"dodge", &"potion"]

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
	return _passes(action) and (Input.is_action_pressed(action) or (PAD_SKILLS.has(action) and is_casting() and Input.is_action_pressed(PAD_SKILLS[action])))


func asks(action: StringName) -> bool:
	if not _passes(action):
		return false
	if is_casting():
		if PAD_SKILLS.has(action) and Input.is_action_just_pressed(PAD_SKILLS[action]):
			return true
		if PAD_ALONE.has(action):
			return false
	return Input.is_action_just_pressed(action)


## The left trigger is held, where there are fights.
func is_casting() -> bool:
	return not is_peaceful and Input.is_action_pressed(&"use_skill")


func side_push() -> float:
	return Input.get_axis(&"look_left", &"look_right")


func _passes(action: StringName) -> bool:
	return not is_peaceful or PEACEFUL.has(action)
