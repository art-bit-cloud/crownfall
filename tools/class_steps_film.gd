extends "res://tools/turn_film.gd"
## A class with the steps of before and with all the new ones: guard, start, stop, walk, turns, back and forth, and the breath after a run.
## Usage: tools/film.sh --write-movie build/steps.avi -- class_steps_film who=fighter --film        Then tools/before_after.py, with the frames that this prints.


func _plan() -> Array:
	return [["", 150], ["move_right", 50], ["", 55], ["move_right walk", 55], ["", 45], ["move_left", 45], ["move_forward", 45], ["move_back", 55], ["move_right", 45],
			["move_left", 14], ["move_right", 14], ["move_left", 14], ["move_right", 45], ["", 50], ["move_left", 50], ["", 90]]


func _turn_on(on: bool) -> void:
	all_on(_hero, on)


static func all_on(hero: Player, on: bool) -> void:
	hero.hero.blends_steps = on
	hero.hero.turns_on_foot = on
	hero.hero.starts_on_foot = on
	hero.hero.leans_in_parts = on
	hero.hero.plants_feet = on
	hero.visual.blend_steps(on)
	hero.visual.turn_on_foot(on)
	hero.visual.start_on_foot(on)
	hero.visual.lean_in_parts(on, hero.hero.body_style)
	hero.visual.plant_feet(on)
	hero.visual.open_skirt(hero.hero.body_style.skirt_room if on and hero.hero.body_style != null else 0.0)
