extends SceneTree
## A bot fights the endless packs with the real rules, to measure times and danger. It is not a test.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tests/sim_fight.gd -- [waves] [dodge chance] [runs]

const REACTION_TICKS: int = 14
## A person does not change target on every tick.
const RETARGET_TICKS: int = 30

# Untyped on purpose: autoloads do not exist yet when this script compiles.
var _main: Node
var _arena: Node
var _player: Node3D
var _session: Node
var _dodge_chance: float = 0.5
var _seen: Dictionary[int, int] = {}
var _dodge_at: int = -1
var _times: Array[float] = []
var _lost: Array[int] = []
var _falls: int = 0
var _dodge_from: Vector3
var _target: Node3D
var _next_target: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var waves: int = int(options[0]) if options.size() > 0 else 8
	_dodge_chance = float(options[1]) if options.size() > 1 else 0.5
	var runs: int = int(options[2]) if options.size() > 2 else 3
	_session = root.get_node("Session")
	for run: int in runs:
		seed(run + 1)
		_session.call("reset")
		_session.get("roller").get("rng").seed = run + 1
		_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
		_main.set("starts_in_menu", false)
		root.add_child(_main)
		_arena = _main.get("arena")
		_player = _main.get("player")
		print("run %d, dodges %d%% of the warnings" % [run + 1, _dodge_chance * 100.0])
		print("wave | seconds | lost %% | potions | falls | level | attack | health")
		for wave: int in waves:
			await _fight()
		_main.queue_free()
		await physics_frame
		await physics_frame
	_times.sort()
	_lost.sort()
	print("SUMMARY seconds: median %.1f, slowest %.1f | health lost: median %d%%, worst %d%% | falls %d in %d packs" % [
			_times[_times.size() / 2], _times[-1], _lost[_lost.size() / 2], _lost[-1], _falls, _times.size()])
	quit()


func _fight() -> void:
	var wave: int = _arena.get("wave")
	while _enemies().is_empty():
		_go_to_the_pack()
		await physics_frame
	var health: Node = _player.get("health")
	var ticks: int = 0
	var lost: int = 0
	var potions: int = 0
	var falls: int = 0
	var before: int = health.get("health")
	var was_dead: bool = false
	while int(_arena.get("wave")) == wave and ticks < 60 * 180:
		if _enemies().is_empty() and not bool(_player.call("is_dead")):
			_go_to_the_pack()
		_play()
		var potion_ready: bool = int(_player.get("potion_ticks")) == 0
		await physics_frame
		if paused:
			_main.get("screens").call("close_all")
		ticks += 1
		var now: int = health.get("health")
		lost += maxi(before - now, 0)
		before = now
		if potion_ready and int(_player.get("potion_ticks")) > 0:
			potions += 1
		var is_dead: bool = _player.call("is_dead")
		if is_dead and not was_dead:
			falls += 1
			ticks = 0
		was_dead = is_dead
	_release()
	_times.append(ticks / 60.0)
	_lost.append(lost * 100 / int(health.get("max_health")))
	_falls += falls
	print("%4d | %7.1f | %6d | %7d | %5d | %5d | %6d | %6d" % [wave, ticks / 60.0, lost * 100 / int(health.get("max_health")), potions, falls,
			_session.get("level"), _session.call("get_attack"), health.get("max_health")])
	for i: int in 60:
		await physics_frame
	_session.call("equip_best")


## Runs to the nearest enemy, holds the attack, spins in a crowd and answers some of the warnings.
func _play() -> void:
	var nearest: Node3D = null
	var close: int = 0
	var tick: int = Engine.get_physics_frames()
	for enemy: Node3D in _enemies():
		var distance: float = enemy.position.distance_to(_player.position)
		close += 1 if distance < 2.6 else 0
		if nearest == null or distance < nearest.position.distance_to(_player.position):
			nearest = enemy
		var id: int = enemy.get_instance_id()
		if int(enemy.get("state")) == 3:
			if not _seen.has(id):
				_seen[id] = tick
				var attack: Resource = enemy.get("_attack")
				if randf() < _dodge_chance and distance < maxf(3.5, float(attack.get("radius")) + 1.0):
					_dodge_at = tick + maxi(REACTION_TICKS, int(attack.get("startup_ticks")) - 12) + randi() % 8
					_dodge_from = enemy.position
		else:
			_seen.erase(id)
	_release()
	# keeps the aim locked, as a player would, so the camera follows the fight
	if not bool(_player.call("has_lock")) and tick % 6 == 0:
		_press(&"lock")
	if not is_instance_valid(_target) or not _target.is_in_group(&"enemies") or tick >= _next_target:
		_target = nearest
		_next_target = tick + RETARGET_TICKS
	nearest = _target
	if nearest == null:
		return
	var way: Vector3 = nearest.position - _player.position
	if tick == _dodge_at:
		way = _player.position - _dodge_from
		_press(&"dodge")
	else:
		if way.length() < 4.0:
			Input.action_press(&"attack")
		if close >= 3 and tick % 4 == 0 and int(_player.get("spin_ticks")) == 0:
			_press(&"spin")
	var health: Node = _player.get("health")
	if int(health.get("health")) < int(health.get("max_health")) * 0.4 and tick % 4 == 2:
		_press(&"potion")
	if way.length() > 1.8 or tick == _dodge_at:
		way = way.rotated(Vector3.UP, -float(_main.get("camera_rig").call("get_view_yaw")))
		var push: Vector2 = Vector2(way.x, way.z).normalized()
		Input.action_press(&"move_right" if push.x > 0.0 else &"move_left", absf(push.x))
		Input.action_press(&"move_back" if push.y > 0.0 else &"move_forward", absf(push.y))


## A tap sent as an event, as a key would.
func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release() -> void:
	for action: StringName in [&"attack", &"spin", &"dodge", &"potion", &"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(action)


func _enemies() -> Array[Node]:
	return get_nodes_in_group(&"enemies")


## The hero only fights here: he goes straight to where the pack wakes up.
func _go_to_the_pack() -> void:
	if not _arena.has_method("stage"):
		return
	var middle: Vector2 = (_arena.get("STAGES")[_arena.call("stage") - 1]["wakes"] as Rect2).get_center()
	var ground: Vector3 = NavigationServer3D.map_get_closest_point(_player.get_world_3d().navigation_map, Vector3(middle.x, 1.5, middle.y))
	if _player.global_position.distance_to(ground) > 3.0:
		_player.global_position = ground + Vector3.UP * 0.1
