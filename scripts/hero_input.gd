class_name HeroInput
extends RefCounted
## What the person wants the hero to do. This one reads the devices of this computer; the hero of somebody else would get another one.

## Commands that go through where nobody fights.
const PEACEFUL: Array[StringName] = [&"dodge", &"stance", &"walk"]

## In the square: no blows, no potion, no aim.
var is_peaceful: bool = false

## With two people, each one has the actions of one device only (Duo).
var _prefix: String = ""
var _names: Dictionary[StringName, StringName] = {}


func use(prefix: String) -> void:
	_prefix = prefix
	_names.clear()


func way() -> Vector2:
	return Input.get_vector(_own(&"move_left"), _own(&"move_right"), _own(&"move_forward"), _own(&"move_back"))


func holds(action: StringName) -> bool:
	return _passes(action) and Input.is_action_pressed(_own(action))


func asks(action: StringName) -> bool:
	return _passes(action) and Input.is_action_just_pressed(_own(action))


func side_push() -> float:
	return Input.get_axis(_own(&"look_left"), _own(&"look_right"))


func _own(action: StringName) -> StringName:
	if _prefix == "":
		return action
	if not _names.has(action):
		_names[action] = StringName(_prefix + action)
	return _names[action]


func _passes(action: StringName) -> bool:
	return not is_peaceful or PEACEFUL.has(action)
