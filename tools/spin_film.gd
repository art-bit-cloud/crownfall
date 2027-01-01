extends "res://tools/turn_film.gd"
## The Guerreiro turns where he stands: first as it was, then with the head, the chest and the steps. Locked on an enemy that goes around
## him, then free with the camera that looks around, then with an enemy that comes near.
## Usage: tools/film.sh --write-movie build/spin.avi -- spin_film --film        Then tools/before_after.py, with the frames that this prints.

## [what, degrees at the beginning and at the end, ticks]
const SPIN_PLAN: Array = [["lock", 0, 0, 20], ["lock", 90, 90, 45], ["lock", -90, -90, 60], ["lock", -45, -45, 40], ["lock", -45, -200, 80],
		["look", 0, 0, 30], ["look", 0, 80, 45], ["look", 80, -80, 80], ["look", -80, -80, 25], ["look", 0, 0, 30], ["near", 90, 50, 60], ["near", -25, -75, 60]]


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
	_eye.fov = 42.0
	add_child(_eye)
	_eye.make_current()
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = null
	enemy.setup(_hero, arena.director, arena.effects, 1.0, 0.0)
	enemy.position = LongFloor.TOP + Vector3(0.0, 0.05, -3.0)
	arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(1000000)
	await _watch(60)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	for on: bool in [false, true]:
		_turn_on(on)
		_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0))
		_hero.set_armed(true)
		_hero.visual.rotation.y = 0.0
		_hero.view_yaw = 0.0
		enemy.global_position = LongFloor.TOP + Vector3(0.0, 0.05, -3.0)
		_hero._lock(enemy)
		await _watch(50)
		print("TURN %s from frame %d" % ["after" if on else "before", Engine.get_frames_drawn()])
		for part: Array in SPIN_PLAN:
			if part[0] != "lock" and _hero.has_lock():
				_hero._lock(null)
				_hero.visual.rotation.y = 0.0
			for i: int in part[3]:
				var angle: float = deg_to_rad(lerpf(part[1], part[2], float(i) / part[3]))
				var far: float = 40.0 if part[0] == "look" else 3.0
				enemy.global_position = LongFloor.TOP + Vector3(0.0, 0.05, 0.0) + Vector3(sin(angle), 0.0, -cos(angle)) * far
				_hero.view_yaw = -angle if part[0] == "look" else 0.0
				await _watch(1)
	print("TURN done at frame %d" % Engine.get_frames_drawn())
	get_tree().quit()


func _watch(count: int) -> void:
	for i: int in count:
		var at: Vector3 = LongFloor.TOP
		_eye.look_at_from_position(at + Vector3(1.6, 1.7, -4.2), at + Vector3(0.0, 0.95, 0.0))
		await get_tree().physics_frame
