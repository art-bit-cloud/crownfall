extends "res://tools/turn_film.gd"
## Starts and stops of the Guerreiro: first as they were, then with the feet that push and step (Footwork). A run, a walk, four taps and a
## start to the back.
## Usage: tools/film.sh --write-movie build/start.avi -- start_film --film        Then tools/before_after.py, with the frames that this prints.


func _plan() -> Array:
	return [["", 20], ["move_right", 50], ["", 50], ["move_right walk", 60], ["", 45], ["move_right", 8], ["", 8], ["move_right", 8], ["", 8],
			["move_right", 8], ["", 8], ["move_right", 8], ["", 45], ["move_left", 40], ["", 50]]


func _turn_on(on: bool) -> void:
	_hero.hero.starts_on_foot = on
	_hero.visual.start_on_foot(on)
