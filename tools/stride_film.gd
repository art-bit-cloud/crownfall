extends Node
## The steps of the Guerreiro: first as they were, then mixed by the speed (StrideBlend). The stick slowly to the end and back, walking and
## running in turns, a turn of 90 degrees and another of 180, and the steps around a locked enemy.
## Usage: tools/film.sh --write-movie build/stride.avi -- stride_film --film        Then tools/before_after.py, with the frames that this prints.

## [keys, ticks, how far the stick is at the beginning and at the end]
const PLAN: Array = [["", 20, 1.0, 1.0], ["move_forward", 150, 0.3, 1.0], ["move_forward", 100, 1.0, 0.3], ["move_forward walk", 40, 1.0, 1.0],
		["move_forward", 40, 1.0, 1.0], ["move_forward walk", 40, 1.0, 1.0], ["move_forward", 45, 1.0, 1.0], ["move_right", 55, 1.0, 1.0],
		["move_left", 70, 1.0, 1.0], ["move_forward move_right", 40, 1.0, 1.0], ["", 40, 1.0, 1.0]]
const LOCKED: Array = [["move_right", 60, 1.0, 1.0], ["move_right move_back", 35, 1.0, 1.0], ["move_back", 35, 1.0, 1.0], ["move_back move_left", 35, 1.0, 1.0],
		["move_left", 50, 1.0, 1.0], ["move_right", 60, 1.0, 1.0], ["move_right", 60, 1.0, 0.3], ["", 30, 1.0, 1.0]]

var _arena: Arena
var _hero: Player
var _eye: Camera3D
var _from: Vector3


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	Session.reset()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	get_tree().root.add_child.call_deferred(_arena)
	await _arena.ready
	get_tree().physics_frame.connect(HitStop.advance)
	_hero = _arena.player
	_arena.add_child(LongFloor.new())
	_eye = Camera3D.new()
	_eye.fov = 34.0
	add_child(_eye)
	_eye.make_current()
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = null
	enemy.setup(_hero, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = LongFloor.TOP + Vector3(0.0, 0.05, -4.6)
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(1000000)
	await _ticks(70)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	for plan: Array in [PLAN, LOCKED]:
		for on: bool in [false, true]:
			_hero.hero.blends_steps = on
			_hero.visual.blend_steps(on)
			_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0 if plan == LOCKED else 7.0))
			_hero.set_armed(true)
			_hero.visual.rotation.y = 0.0
			enemy.visible = plan == LOCKED
			_from = Vector3(2.5, 1.5, 4.2) if plan == LOCKED else Vector3(5.2, 1.2, 1.4)
			if plan == LOCKED:
				_hero._lock(enemy)
			await _ticks(30)
			print("STRIDE %s %s from frame %d" % ["locked" if plan == LOCKED else "free", "after" if on else "before", Engine.get_frames_drawn()])
			for part: Array in plan:
				for i: int in part[1]:
					_hold(part[0], lerpf(part[2], part[3], float(i) / part[1]))
					await _ticks(1)
			_hold("", 0.0)
	print("STRIDE done at frame %d" % Engine.get_frames_drawn())
	get_tree().quit()


func _hold(keys: String, push: float) -> void:
	for key: String in ["move_right", "move_left", "move_back", "move_forward", "walk"]:
		if key in keys.split(" "):
			Input.action_press(key, push if key != "walk" else 1.0)
		else:
			Input.action_release(key)


func _ticks(count: int) -> void:
	for i: int in count:
		_hero.view_yaw = 0.0
		var at: Vector3 = _hero.get_global_transform_interpolated().origin
		_eye.look_at_from_position(at + _from, at + Vector3(0.0, 0.85, 0.0))
		await get_tree().physics_frame
