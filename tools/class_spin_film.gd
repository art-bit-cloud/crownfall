extends "res://tools/spin_film.gd"
## The turns on the spot of a class, as they were and with all the new steps.
## Usage: tools/film.sh --write-movie build/spin.avi -- class_spin_film who=fighter --film


func _turn_on(on: bool) -> void:
	(load("res://tools/class_steps_film.gd") as GDScript).all_on(_hero, on)
