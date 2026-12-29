extends "res://tools/skill_film.gd"
## The Necromante resting on the staff and his first blow, from the two sides, with time to see each one.
## godot_console --path . --windowed --resolution 1920x1080 --write-movie out.avi --fixed-fps 60 -s res://tools/caster_film.gd -- "Agora" class=4 one
## slow: the clock of the pictures stays, but each blow is seen again in slow motion by whoever edits the film.


func _one() -> void:
	var title: String = _label.text
	_label.text = title + "  parado"
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		await _go(200)
	_label.text = title + "  primeiro golpe"
	for turn: int in 4:
		_side = 1.0 if turn % 2 == 0 else -1.0
		await _dummies(4.5, 1)
		await _go(10)
		_pack[0].set_physics_process(true)
		await _tap(&"attack")
		await _go(90)


## Nearer than the other films: the hands matter here.
func _aim() -> void:
	super()
	if _hero == null:
		return
	var at: Vector3 = _hero.get_global_transform_interpolated().origin
	var ahead: Vector3 = -(_hero.get("visual") as Node3D).global_basis.z
	var right: Vector3 = ahead.cross(Vector3.UP)
	_front.look_at_from_position(at + ahead * 2.4 + right * 3.4 * _side + Vector3.UP * 1.7, at + ahead * 0.7 + Vector3.UP * 1.2)
