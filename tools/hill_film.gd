extends "res://tools/turn_film.gd"
## The Guerreiro on a ramp of 25 degrees: up, stop, down, stop, along it, and up walking. One pass: film it with each version of the code.
## Usage: tools/film.sh --write-movie build/hill.avi -- hill_film --film        Then tools/before_after.py with "before.avi|after.avi".

const HILL_PLAN: Array = [["", 20], ["move_forward", 55], ["", 40], ["move_back", 60], ["", 40], ["move_right", 45], ["", 30], ["move_forward walk", 70], ["", 30]]


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	Session.reset()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	get_tree().root.add_child.call_deferred(arena)
	await arena.ready
	get_tree().physics_frame.connect(HitStop.advance)
	_hero = arena.player
	arena.add_child(Hill.new(25.0))
	_eye = Camera3D.new()
	_eye.fov = 38.0
	add_child(_eye)
	_eye.make_current()
	await _look(20)
	_hero.respawn(Hill.TOP + Vector3(0.0, 0.1, 0.0))
	_hero.set_armed(true)
	_hero.visual.rotation.y = 0.0
	await _look(40)
	print("TURN hill from frame %d" % Engine.get_frames_drawn())
	for part: Array in HILL_PLAN:
		# held again in each tick: a real key or a window that loses the focus would let it go
		for i: int in part[1]:
			_hold(part[0])
			await _look(1)
		print("TURN '%s' done at frame %d, tick %d, at %s, floor %s" % [part[0], Engine.get_frames_drawn(), Engine.get_physics_frames(), _hero.global_position, _hero.is_on_floor()])
	_hold("")
	print("TURN done at frame %d" % Engine.get_frames_drawn())
	get_tree().quit()


func _look(count: int) -> void:
	for i: int in count:
		_hero.view_yaw = 0.0
		var at: Vector3 = _hero.get_global_transform_interpolated().origin
		_eye.look_at_from_position(at + Vector3(4.0, 0.9, 0.6), at + Vector3(0.0, 0.65, 0.0))
		await get_tree().physics_frame
