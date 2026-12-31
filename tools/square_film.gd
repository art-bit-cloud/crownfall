extends Node
## The whole way as a person plays it: menu, new hero, square, mirror, portal, a fight, a fall and back to the square.
## It keeps its own saves. A picture is taken at each step. With "bench" it only measures the frames in the square,
## and with "reopen" it opens the match that the last film left.
## Usage: godot --path . --windowed --resolution 1920x1080 --write-movie build/x.avi --fixed-fps 60 -s res://tools/play.gd -- square_film <tag> [bench|short|reopen]

const FOLDER: String = "user://film_saves"

var _main: Main
var _tag: String
var _shot: int = 0
## Without the fight and its fall, to look at the square only.
var _is_short: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	_is_short = args.has("short")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if args.has("reopen"):
		await _reopen()
		get_tree().quit()
		return
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	seed(7)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(2.0)
	if args.has("bench"):
		await _bench()
		get_tree().quit()
		return
	await _take("menu")
	_main._ask_new_game()
	await _wait(1.6)
	_main._on_new_class(Session.CLASSES[0])
	await _wait(1.4)
	var screen: BodyScreen = _main.body_screen
	screen._change_sex()
	await _wait(1.2)
	for i: int in 3:
		screen._change_hair(1)
		await _wait(0.9)
	await _take("create")
	screen._action.call(screen._look.copy())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	await _wait(0.6)
	await _take("born")
	await _wait(1.4)
	# Around the crown by the left, to the mirror.
	await _walk([Vector3(-6.0, 0, 9.5), Vector3(-6.6, 0, 5.0), Vector3(-11.2, 0, 5.4)])
	await _take("forge")
	await _wait(1.2)
	await _walk([Vector3(-12.6, 0, 7.6)])
	await _wait(1.0)
	await _take("soon")
	await _walk([Vector3(-13.0, 0, 3.0), Vector3(-16.2, 0, 0.0)])
	await _wait(0.8)
	await _take("mirror")
	await _press(&"interact")
	await _wait(1.6)
	screen._change_hair(1)
	await _wait(0.9)
	screen._change_mask(1)
	await _wait(1.2)
	await _take("dress")
	screen._action.call(screen._look.copy())
	await _wait(1.0)
	await _walk([Vector3(-12.0, 0, 1.6), Vector3(-8.4, 0, -4.0), Vector3(-2.5, 0, -11.5)])
	await _take("way")
	await _walk([Vector3(0, 0, -17.2)])
	await _wait(0.8)
	await _take("portal")
	if _is_short:
		get_tree().quit()
		return
	await _press(&"interact")
	await _until(func() -> bool: return not _main.is_in_square and _main.is_playing and not _main._is_moving)
	await _wait(0.8)
	await _take("hunt")
	await _fight(9.0)
	_main.player.health.damage(1000000)
	await _wait(1.6)
	await _take("fall")
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving)
	await _wait(1.0)
	await _take("back")
	await _wait(1.5)
	get_tree().quit()


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		await get_tree().physics_frame


func _until(done: Callable) -> void:
	for i: int in 900:
		if done.call():
			return
		await get_tree().physics_frame
	push_error("the film got stuck")


func _take(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg("res://build/captures/square_%s_%02d_%s.jpg" % [_tag, _shot, title], 0.92)
	_shot += 1


func _press(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await get_tree().physics_frame


func _turn_to(where: Vector3) -> void:
	var way: Vector3 = where - _main.player.global_position
	_main.camera_rig._yaw = lerp_angle(_main.camera_rig._yaw, ViewMath.facing_yaw(way), 0.045)


## Places of the square, one after the other, with the stick held ahead.
func _walk(places: Array[Vector3]) -> void:
	for place: Vector3 in places:
		var goal: Vector3 = _main.square.to_global(place)
		for i: int in 600:
			var way: Vector3 = goal - _main.player.global_position
			way.y = 0.0
			if way.length() < 0.7:
				break
			_turn_to(goal)
			_lead(way.normalized())
			await get_tree().physics_frame
	_lead(Vector3.ZERO)


func _lead(way: Vector3) -> void:
	var side: Vector3 = way.rotated(Vector3.UP, -_main.camera_rig._yaw)
	_push(&"move_left", &"move_right", side.x)
	_push(&"move_forward", &"move_back", side.z)


func _push(less: StringName, more: StringName, value: float) -> void:
	Input.action_press(more, maxf(value, 0.0))
	Input.action_press(less, maxf(-value, 0.0))


func _fight(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		_main.player.health.heal(100000)
		var near: Node3D = null
		for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
			if (enemy as Enemy).is_alive() and (near == null or (enemy as Node3D).global_position.distance_to(_main.player.global_position) < near.global_position.distance_to(_main.player.global_position)):
				near = enemy
		var goal: Vector3 = near.global_position if near != null else _main.player.global_position + _main.arena.first_view() * 3.0
		_turn_to(goal)
		var way: Vector3 = goal - _main.player.global_position
		way.y = 0.0
		var is_near: bool = near != null and way.length() < 2.4
		_lead(way.normalized() * (0.0 if is_near else 1.0))
		if is_near:
			Input.action_press(&"attack")
		else:
			Input.action_release(&"attack")
		await get_tree().physics_frame
	Input.action_release(&"attack")
	_lead(Vector3.ZERO)


## Turns slowly at the place where the hero is born, and says how long each frame took.
func _bench() -> void:
	_main._begin_new(Session.CLASSES[0])
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	await _wait(2.0)
	var times: PackedFloat32Array = []
	var last: int = Time.get_ticks_usec()
	while times.size() < 4000:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		_main.camera_rig._yaw += 0.0016
	times.sort()
	print("SQUARE quality %d, %s: median %.2f ms, p95 %.2f ms, worst %.2f ms, %d draw calls" % [Settings.effects_quality, get_tree().root.size, times[2000], times[3800], times[-1], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


## Another run of the program, with the save that the last one left.
func _reopen() -> void:
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(2.0)
	_main._begin()
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	print("REOPENED in the square: %s, level %d, gold %d, wave %d, look %s" % [Session.hero.id, Session.level, Session.gold, Session.wave, Session.body_look.to_data()])
	await _wait(0.8)
	await _take("reopened")
