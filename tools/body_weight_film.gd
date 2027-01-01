extends "res://tools/turn_film.gd"
## The weight of the Guerreiro: first as a board, then by parts (BodyWeight). He stands, starts, turns, stops, runs until he is out of
## breath, and rests.
## Usage: tools/film.sh --write-movie build/body_weight.avi -- body_weight_film --film        Then tools/before_after.py, with the frames that this prints.


func _plan() -> Array:
	return [["", 130], ["move_right", 45], ["move_left", 50], ["", 50], ["move_right", 45], ["move_back", 40], ["move_left", 45], ["move_forward", 40],
			["move_right", 45], ["move_back", 40], ["move_left", 45], ["move_forward", 40], ["move_right", 45], ["move_back", 40], ["move_left", 45], ["move_forward", 40], ["move_right", 45], ["", 240]]


func _turn_on(on: bool) -> void:
	_hero.hero.leans_in_parts = on
	_hero.visual.lean_in_parts(on, _hero.hero.body_style)
