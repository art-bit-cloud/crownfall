extends Node
## The four blows of the Guerreiro, twice: with the speed that changes at once in the contact, then with the weapon that slows down after it.
## Usage: tools/film.sh --write-movie build/blow.avi -- blow_film --film      Each pass takes the same number of ticks.

const TICKS: int = 230

var _arena: Arena
var _eye: Camera3D


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	Session.reset()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	get_tree().root.add_child.call_deferred(_arena)
	await _arena.ready
	get_tree().physics_frame.connect(HitStop.advance)
	_eye = Camera3D.new()
	_eye.fov = 40.0
	add_child(_eye)
	_eye.make_current()
	await _ticks(60)
	var hero: Player = _arena.player
	for on: bool in [false, true]:
		hero.respawn(Vector3(0.0, 0.05, 0.0))
		hero.set_armed(true)
		hero.visual.rotation.y = 0.0
		hero.visual.carries_blows = on
		await _ticks(30)
		print("BLOW pass %s from frame %d" % [on, Engine.get_frames_drawn()])
		for i: int in TICKS:
			if i % 6 == 0 and i < 130:
				Input.action_press(&"attack")
			else:
				Input.action_release(&"attack")
			await _ticks(1)
	print("BLOW done")
	get_tree().quit()


func _ticks(count: int) -> void:
	for i: int in count:
		var hero: Player = _arena.player
		hero.view_yaw = 0.0
		var at: Vector3 = hero.get_global_transform_interpolated().origin
		_eye.look_at_from_position(at + Vector3(4.3, 1.7, -2.2), at + Vector3(0.0, 0.75, 0.35 if hero.is_dead() else 0.1))
		await get_tree().physics_frame
