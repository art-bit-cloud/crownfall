extends "res://tools/class_steps_film.gd"
## The blow out of the run: first the feet slide with the body, then each one steps to its place. Everything else is the same.
## Usage: tools/film.sh --write-movie build/blow.avi -- blow_steps_film who=fighter --film        Then tools/before_after.py.


func _plan() -> Array:
	var plan: Array = [["", 20]]
	for wait: int in [44, 51, 58]:
		plan.append_array([["move_right", wait], ["move_right attack", 3], ["move_right", 42], ["", 30], ["move_left", wait], ["attack", 3], ["", 50]])
	return plan


func _turn_on(on: bool) -> void:
	_hero.visual.steps_into_blows = on


func _hold(keys: String) -> void:
	super(keys)
	if "attack" in keys:
		Input.action_press(&"attack")
	else:
		Input.action_release(&"attack")
