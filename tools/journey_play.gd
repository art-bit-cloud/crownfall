extends Node
## Plays the beginning of a new match with real keys: walks, looks around, breaks the crates, takes and wears the sword and goes to the gate.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1920x1080 -s res://tools/play.gd -- journey_play <tag> [class] [short | bench]
## short: ends after the sword. Pictures in build/captures.

const FOLDER: String = "user://journey_saves"

var _main: Main
var _tag: String
var _times: PackedFloat32Array = []
var _frame_at: int = 0
var _is_timing: bool = false
var _gpu: float = 0.0
var _cpu: float = 0.0


func _ready() -> void:
	# somebody may be using the computer: neither take the focus nor hear the controller of another game
	get_window().unfocusable = true
	for action: StringName in InputMap.get_actions():
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
	Settings.set_process_input(false)
	get_tree().create_timer(600.0).timeout.connect(func() -> void: print("JOURNEY_FAIL time"); get_tree().quit(1))
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(1.5)
	_main._begin_new(Session.find_class(words[2] if words.size() > 2 else "warrior"), BodyLook.new())
	while _main.journey == null or _main._curtain.visible:
		await get_tree().process_frame
	# nobody pauses it, and the mouse stays with whoever is using the computer
	_main.is_playing = false
	_main._update_mouse()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_is_timing = true
	await _wait(1.6)
	_picture("start")
	await _go(Vector2(3.0, -10.0))
	for i: int in 30:
		_main.camera_rig._yaw -= 0.05
		await get_tree().process_frame
	await _go(Vector2(11.0, -25.0))
	await _look(Vector2(16.6, -28.4))
	await _wait(1.7)
	_picture("dodge")
	await _wait(1.6)
	await _press(&"dodge", 0.9)
	_picture("dodged")
	await _go(Vector2(24.6, -51.6))
	_picture("cart")
	for place: Vector2 in [Vector2(-1.9, 1.6), Vector2(-2.7, 0.5), Vector2(1.9, 2.2)]:
		await _strike(Journey.CART + place)
	await _wait(0.6)
	_picture("found")
	_say("cart")
	_main.hud.equip_card()
	Session.equip_best()
	await _wait(0.6)
	_say("sword")
	await _go(Vector2(33.0, -70.0))
	await _go(Vector2(33.4, -83.0))
	await _look(Vector2(35.5, -92.0))
	await _wait(1.0)
	_picture("aim")
	await _wait(1.6)
	await _go(Vector2(30.0, -103.0))
	await _wait(0.8)
	await _press(&"lock", 0.5)
	_picture("locked")
	await _fight([&"attack"])
	_say("first")
	await _go(Vector2(13.0, -138.0))
	await _go(Vector2(12.6, -146.5))
	await _look(Vector2(16.0, -153.0))
	for i: int in 4:
		await _wait(1.3)
		_picture("skills%d" % i)
	await _go(Vector2(13.4, -167.0))
	await _wait(0.8)
	_picture("pack")
	await _fight([&"spin", &"attack", &"skill_2", &"attack", &"skill_3", &"attack", &"skill_4"])
	_say("pack")
	_picture("after")
	await _go(Vector2(14.0, -186.0))
	await _go(Vector2(33.0, -202.0))
	await _wait(0.5)
	_picture("potion")
	if _main.player.health.health == _main.player.health.max_health:
		_main.player.health.take(120) if _main.player.health.has_method(&"take") else null
	await _press(&"potion", 0.8)
	_say("potion")
	await _go(Vector2(58.0, -226.0))
	await _go(Vector2(98.0, -236.0))
	_picture("chest")
	await _go(Vector2(107.0, -237.0), 1.0)
	await _wait(2.0)
	_picture("opened")
	_say("chest")
	_main.hud.equip_card()
	Session.equip_best()
	await _wait(1.0)
	_say("bag")
	if not words.has("short"):
		await _go(Vector2(107.0, -241.0))
		await _go(Vector2(140.0, -259.0))
		await _wait(0.8)
		_picture("last")
		await _fight([&"spin", &"attack", &"skill_2", &"attack", &"skill_3", &"attack", &"skill_4"])
		_say("last")
		for place: Vector2 in [Vector2(150, -270), Vector2(141, -298), Vector2(166, -322), Vector2(196, -344), Vector2(205, -368)] as Array[Vector2]:
			await _go(place)
			if _main.field == null:
				break
			_picture("way%d" % int(place.x))
		while not _main.is_in_square or _main._curtain.visible:
			await get_tree().process_frame
		await _wait(1.0)
		_picture("square")
		print("JOURNEY square %s" % _main.is_in_square)
	_times.sort()
	var sum: float = 0.0
	for time: float in _times:
		sum += time
	print("JOURNEY_BENCH mean %.2f ms, 95%% %.2f ms, 99%% %.2f ms, worst %.2f ms" % [sum / _times.size(), _times[int(_times.size() * 0.95)], _times[int(_times.size() * 0.99)], _times[_times.size() - 1]])
	print("JOURNEY_BENCH card %.2f ms, processor drawing %.2f ms" % [_gpu / _times.size(), _cpu / _times.size()])
	get_tree().quit()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _is_timing and _main.field != null:
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		_times.append((now - _frame_at) / 1000.0)
	_frame_at = now


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _picture(title: String) -> void:
	print("JOURNEY_FRAME %d %s" % [Engine.get_frames_drawn(), title])
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/journey_%s_%s.jpg" % [_tag, title], 0.9)
	_frame_at = Time.get_ticks_usec()


## Holds the key and turns the view little by little, as a hand would.
func _go(to: Vector2, near: float = 1.6, limit: int = 60 * 40) -> void:
	Input.action_press(&"move_forward")
	var ticks: int = 0
	var aside: int = 0
	var before: Vector3 = Vector3.INF
	while _main.field != null and ticks < limit:
		ticks += 1
		var here: Vector3 = _main.field.to_local(_main.player.global_position)
		var left: Vector2 = to - Vector2(here.x, here.z)
		if left.length() < near:
			break
		var turn: float = angle_difference(_main.camera_rig._yaw, ViewMath.facing_yaw(Vector3(left.x, 0.0, left.y)))
		# something in the way: a few steps to the side
		if ticks % 45 == 0:
			if here.distance_to(before) < 0.6:
				aside = 50
			before = here
		if aside > 0:
			aside -= 1
			turn = angle_difference(_main.camera_rig._yaw, ViewMath.facing_yaw(Vector3(left.x, 0.0, left.y).rotated(Vector3.UP, 1.2)))
		_main.camera_rig._yaw += clampf(turn, -0.05, 0.05)
		# a change of window lets go of the keys
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	if ticks >= 60 * 40:
		print("JOURNEY_FAIL stuck before ", to)
	Input.action_release(&"move_forward")


func _strike(at: Vector2) -> void:
	await _go(at, 2.0)
	for i: int in 3:
		Input.action_press(&"attack")
		await _wait(0.15)
		Input.action_release(&"attack")
		await _wait(0.75)


func _press(action: StringName, after: float) -> void:
	Input.action_press(action)
	await _wait(0.1)
	Input.action_release(action)
	await _wait(after)


func _look(at: Vector2) -> void:
	for i: int in 90:
		var here: Vector3 = _main.field.to_local(_main.player.global_position)
		var turn: float = angle_difference(_main.camera_rig._yaw, ViewMath.facing_yaw(Vector3(at.x - here.x, 0.0, at.y - here.z)))
		_main.camera_rig._yaw += clampf(turn, -0.05, 0.05)
		await get_tree().physics_frame
		if absf(turn) < 0.02:
			break


## Goes to who is near and uses the commands in turn, until nobody stands.
func _fight(commands: Array[StringName]) -> void:
	var turn: int = 0
	for i: int in 60:
		var near: Enemy = null
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var enemy: Enemy = node
			if enemy.is_alive() and (near == null or enemy.global_position.distance_to(_main.player.global_position) < near.global_position.distance_to(_main.player.global_position)):
				near = enemy
		if near == null:
			return
		var place: Vector3 = _main.field.to_local(near.global_position)
		if near.global_position.distance_to(_main.player.global_position) > 2.6:
			await _go(Vector2(place.x, place.z), 2.4, 40)
		await _press(commands[turn % commands.size()], 0.75)
		turn += 1
		if turn == 2:
			_picture("fight%d" % int(place.x))
	print("JOURNEY_FAIL the fight did not end")


func _say(moment: String) -> void:
	print("JOURNEY %s: lesson %d, done %s, health %d, lost %s" % [moment, _main.journey.lesson, _main.journey.done.keys(), _main.player.health.health, _main.player.is_dead()])
