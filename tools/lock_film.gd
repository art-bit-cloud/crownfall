extends Node
## The Guerreiro with the eyes locked on an enemy: to the sides, back, ahead, and out of a step into the blows. First as it was, then as it is.
## Usage: tools/film.sh --write-movie build/lock.avi -- lock_film --film      Each pass takes PASS ticks, to put the two side by side.

const PLAN: Array = [["", 20], ["move_right", 62], ["move_left", 72], ["move_back", 46], ["move_forward", 34], ["move_right move_forward", 40],
		["attack", 74], ["move_left", 46], ["move_right walk", 64], ["", 30]]

var _arena: Arena
var _eye: Camera3D
var _enemy: Enemy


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
	_enemy = Arena.THIEF.instantiate()
	_enemy.data = _enemy.data.duplicate()
	_enemy.data.temper = null
	_enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	_enemy.position = Vector3(0.0, 0.05, -4.6)
	_arena.get_node("Enemies").add_child(_enemy)
	_enemy.health.setup(1000000)
	await _ticks(70)
	_enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var hero: HeroClass = _arena.player.hero
	var path: String = hero.strafe_path
	for on: bool in [false, true]:
		hero.strafe_path = path if on else ""
		_arena.player.visual.plant_feet(on)
		_arena.player.respawn(Vector3(0.0, 0.05, 0.0))
		_arena.player.set_armed(true)
		_arena.player.visual.rotation.y = 0.0
		_arena.player._lock(_enemy)
		await _ticks(30)
		print("LOCK pass %s from frame %d" % [on, Engine.get_frames_drawn()])
		for part: Array in PLAN:
			for i: int in part[1]:
				for key: String in ["move_right", "move_left", "move_back", "move_forward", "walk"]:
					if key in (part[0] as String).split(" "):
						Input.action_press(key)
					else:
						Input.action_release(key)
				if part[0] == "attack":
					_arena.player.visual.process_mode = Node.PROCESS_MODE_INHERIT
					if i % 6 == 0 and i < 44:
						Input.action_press(&"attack")
					else:
						Input.action_release(&"attack")
				await _ticks(1)
	print("LOCK done, clip %s" % _arena.player.visual.current_clip())
	get_tree().quit()


func _ticks(count: int) -> void:
	for i: int in count:
		var hero: Player = _arena.player
		hero.view_yaw = 0.0
		var at: Vector3 = hero.get_global_transform_interpolated().origin
		_eye.look_at_from_position(at + Vector3(2.5, 1.75, 3.9), at + Vector3(0.0, 0.95, -0.5))
		await get_tree().physics_frame
