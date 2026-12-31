extends Node
## The hero crosses the stretch by himself, from the field to the ruin, around it and in through its door.
## Usage: godot --path . [--headless --fixed-fps 60 | --windowed ... --disable-vsync] -s res://tools/play.gd -- world_walk --mundo --film [times=20] [first=0] [bench] [fight] [graphics=2]
## times: crossings, each one by another line. bench: time of each picture. fight: the packs rise and he fights them, for the films.

const ROUTE: Array[Vector2] = [Vector2(3, 516), Vector2(-3, 542), Vector2(-20, 578), Vector2(-31, 614), Vector2(-24, 636), Vector2(-12, 652), Vector2(9, 686), Vector2(14, 714), Vector2(4, 748), Vector2(-24, 782), Vector2(-20, 812), Vector2(8, 834), Vector2(28, 848), Vector2(26, 862), Vector2(31, 876), Vector2(40.2, 874.5), Vector2(39.5, 867)]

var _main: Main
var _world: OpenWorld
var _times: PackedFloat32Array = []
var _slow: Array[String] = []
var _card: float = 0.0
var _draw: float = 0.0
var _last: int = 0
var _is_timing: bool = false
var _falls: int = 0
var _stuck: int = 0
var _pieces_before: int = 0


func _ready() -> void:
	get_window().unfocusable = true
	for action: StringName in InputMap.get_actions():
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
	Settings.set_process_input(false)
	var words: Dictionary = {}
	for word: String in OS.get_cmdline_user_args():
		words[word.get_slice("=", 0)] = word.get_slice("=", 1)
	if words.has("graphics"):
		Settings.graphics_quality = int(words["graphics"])
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	_world = _main.field
	_main.is_playing = false
	_main._update_mouse()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if not words.has("fight"):
		_main.expedition.beaten.fill(true)
	for i: int in 90:
		await get_tree().process_frame
	while _main._curtain.visible:
		await get_tree().process_frame
	_last = Time.get_ticks_usec()
	_is_timing = words.has("bench")
	var first: int = int(words.get("first", "0"))
	for turn: int in int(words.get("times", "1")):
		var number: int = first + turn
		var aside: float = [0.0, 1.5, -1.5, 3.0, -3.0, 5.0, -5.0, 0.8, -0.8, 2.2][number % 10]
		var goes_back: bool = number % 2 == 1
		var line: Array[Vector2] = ROUTE.duplicate()
		if goes_back:
			line.reverse()
		_world.prepare(line[0])
		_main._put_hero(_world.ground_point(line[0].x, line[0].y) + Vector3.UP * 0.05, Vector3(line[1].x - line[0].x, 0.0, line[1].y - line[0].y).normalized(), words.has("fight"))
		for i: int in range(1, line.size()):
			var way: Vector2 = (line[i] - line[i - 1]).normalized().orthogonal()
			await _go(line[i] + way * (aside if i < line.size() - 1 and i > 1 and line[i].y < 845.0 else 0.0))
			if words.has("fight"):
				await _fight()
		print("CROSSING %d ends %.1f m from the goal, pieces %d, memory %d MB, video %d MB" % [number, _here().distance_to(line[-1]), _world.pieces.size(), OS.get_static_memory_usage() / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	if words.has("fight"):
		await _go(Expedition.CHEST + Vector2(0, -1.5), 1.2)
		await get_tree().create_timer(3.0).timeout
	print("WALK falls %d, stuck %d" % [_falls, _stuck])
	if _is_timing:
		_times.sort()
		var sum: float = 0.0
		for time: float in _times:
			sum += time
		var many: int = _times.size()
		print("WALK_BENCH %d pictures: mean %.2f, 95%% %.2f, 99%% %.2f, worst %.2f ms; card %.2f, drawing %.2f; %d draws, %d triangles at the end" % [many, sum / many, _times[int(many * 0.95)], _times[int(many * 0.99)], _times[-1], _card / many, _draw / many, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		for line: String in _slow:
			print(line)
	get_tree().quit(1 if _falls + _stuck > 0 else 0)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _is_timing:
		var time: float = (now - _last) / 1000.0
		_times.append(time)
		_card += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_draw += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		if time > 25.0 and _slow.size() < 30:
			_slow.append("SLOW %.1f ms at %s, pieces %d (before %d)" % [time, _here().round(), _world.pieces.size(), _pieces_before])
		_pieces_before = _world.pieces.size()
	_last = now


func _here() -> Vector2:
	var here: Vector3 = _world.to_local(_main.player.global_position)
	return Vector2(here.x, here.z)


func _go(to: Vector2, near: float = 1.8, limit: int = 60 * 30) -> void:
	var ticks: int = 0
	var aside: int = 0
	var side: float = 1.0
	var before: Vector2 = Vector2.INF
	while ticks < limit:
		ticks += 1
		var left: Vector2 = to - _here()
		if left.length() < near:
			break
		var here: Vector3 = _world.to_local(_main.player.global_position)
		if here.y < _world.height(here.x, here.z) - 0.8:
			_falls += 1
			print("WALK_FALL at %s: %.2f under the ground" % [_here(), _world.height(here.x, here.z) - here.y])
			_main.player.global_position = _world.ground_point(here.x, here.z) + Vector3.UP * 0.2
		if ticks % 45 == 0:
			if _here().distance_to(before) < 0.8:
				aside = 45
				side = -side
			before = _here()
		aside -= 1
		var way: Vector3 = Vector3(left.x, 0.0, left.y).rotated(Vector3.UP, 1.25 * side if aside > 0 else 0.0)
		_main.camera_rig._yaw += clampf(angle_difference(_main.camera_rig._yaw, ViewMath.facing_yaw(way)), -0.05, 0.05)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	if ticks >= limit:
		_stuck += 1
		print("WALK_STUCK at %s before %s" % [_here(), to])
	Input.action_release(&"move_forward")


## With the health always full: this shows the place, not the difficulty.
func _fight() -> void:
	var commands: Array[StringName] = [&"attack", &"attack", &"spin", &"attack", &"skill_2", &"attack", &"skill_3", &"attack", &"skill_4"]
	for i: int in 70:
		var near: Enemy = null
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var enemy: Enemy = node
			if enemy.is_alive() and (near == null or enemy.global_position.distance_to(_main.player.global_position) < near.global_position.distance_to(_main.player.global_position)):
				near = enemy
		if near == null:
			return
		_main.player.health.heal(100000)
		var place: Vector3 = _world.to_local(near.global_position)
		if near.global_position.distance_to(_main.player.global_position) > 2.6:
			await _go(Vector2(place.x, place.z), 2.4, 50)
		Input.action_press(commands[i % commands.size()])
		await get_tree().create_timer(0.1).timeout
		Input.action_release(commands[i % commands.size()])
		await get_tree().create_timer(0.55).timeout
