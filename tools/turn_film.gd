extends Node
## The turns of the Guerreiro: first as they were, then with the foot that holds the ground (TurnSteps). Turns of 90, 180, 45 and 135
## degrees when he runs, back and forth, a start to the back from standing, and a circle.
## Usage: tools/film.sh --write-movie build/turn.avi -- turn_film --film        Then tools/before_after.py, with the frames that this prints.

## [keys, ticks]
const PLAN: Array = [["", 15], ["move_forward", 40], ["move_right", 45], ["move_left", 55], ["move_left move_forward", 30],
		["move_right", 45], ["", 40], ["move_left", 50], ["move_right", 14], ["move_left", 14], ["move_right", 30],
		["move_right move_back", 14], ["move_back", 14], ["move_back move_left", 14], ["move_left", 14], ["move_left move_forward", 14], ["move_forward", 30], ["", 30]]
const FROM: Vector3 = Vector3(2.6, 1.1, 3.4)

var _hero: Player
var _eye: Camera3D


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
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("who="):
			_hero.become(load("res://data/classes/%s.tres" % word.trim_prefix("who=")) as HeroClass)
	arena.add_child(LongFloor.new())
	_eye = Camera3D.new()
	_eye.fov = 36.0
	add_child(_eye)
	_eye.make_current()
	await _ticks(40)
	for on: bool in [false, true]:
		_turn_on(on)
		_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0))
		_hero.set_armed(true)
		_hero.visual.rotation.y = 0.0
		await _ticks(30)
		print("TURN %s from frame %d" % ["after" if on else "before", Engine.get_frames_drawn()])
		for part: Array in _plan():
			_hold(part[0])
			await _ticks(part[1])
		_hold("")
	print("TURN done at frame %d" % Engine.get_frames_drawn())
	get_tree().quit()


func _plan() -> Array:
	return PLAN


func _turn_on(on: bool) -> void:
	_hero.hero.turns_on_foot = on
	_hero.visual.turn_on_foot(on)


func _hold(keys: String) -> void:
	for key: String in ["move_right", "move_left", "move_back", "move_forward", "walk"]:
		if key in keys.split(" "):
			Input.action_press(key)
		else:
			Input.action_release(key)


func _ticks(count: int) -> void:
	for i: int in count:
		_hero.view_yaw = 0.0
		var at: Vector3 = _hero.get_global_transform_interpolated().origin
		_eye.look_at_from_position(at + FROM, at + Vector3(0.0, 0.8, 0.0))
		await get_tree().physics_frame
