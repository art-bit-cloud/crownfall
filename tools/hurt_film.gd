extends Node
## The Guerreiro takes a heavy blow from ahead and from behind, two light ones, and falls. First as it was, then as it is.
## Usage: tools/film.sh --write-movie build/hurt.avi -- hurt_film --film      Each pass takes the same number of ticks.

## [from ahead 1 or from behind -1, heavy, falls, ticks]
const PLAN: Array = [[1, true, false, 58], [-1, true, false, 58], [1, false, false, 26], [-1, false, false, 30], [1, true, true, 84]]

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
	var path: String = hero.hero.hurt_path
	for on: bool in [false, true]:
		hero.hero.hurt_path = path if on else ""
		print("HURT pass %s from frame %d" % [on, Engine.get_frames_drawn()])
		for part: Array in PLAN:
			hero.respawn(Vector3(0.0, 0.05, 0.0))
			hero.set_armed(true)
			hero.visual.rotation.y = 0.0
			await _ticks(24)
			hero._on_hit_taken(Hit.new(1, -hero.get_facing() * float(part[0]), 6.0 if part[1] else 2.0, part[1]))
			if part[2]:
				hero._change_state(Player.State.DEAD)
			await _ticks(part[3])
	print("HURT done")
	get_tree().quit()


func _ticks(count: int) -> void:
	for i: int in count:
		var hero: Player = _arena.player
		hero.view_yaw = 0.0
		var at: Vector3 = hero.get_global_transform_interpolated().origin
		_eye.look_at_from_position(at + Vector3(4.3, 1.7, -2.2), at + Vector3(0.0, 0.75, 0.35 if hero.is_dead() else 0.1))
		await get_tree().physics_frame
