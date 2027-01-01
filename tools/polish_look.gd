extends Node
## The same pictures before and after a change of the finish: title, pause, numbers of damage, the characters from close and a roll.
## Usage: tools/film.sh -- polish_look <tag> [title] [fight] [close] [roll] [turn] [noink] [movie] [rim]      Pictures in build/captures/polish_<tag>_*.png

const AT: Vector3 = Vector3(-30.5, 2.6, 2.5)

var _main: Main
var _eye: Camera3D
var _tag: String


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[1]
	Session.store.folder = "user://polish_saves"
	Session.reset()
	Session.level = 6
	Session.is_saving = true
	Session.save_now()
	Session.finish_saving()
	Session.is_saving = false
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = words.has("title")
	(_main.get_node("World/Arena") as Arena).spawns_waves = false
	add_child(_main)
	await _wait(90)
	if words.has("title"):
		_main.main_menu.word(&"NEW_GAME").grab_focus()
		await _shoot("title")
		_main.call(&"_begin")
		await _wait(60)
	_main.player.health.setup(100000)
	if words.has("noink"):
		RenderingServer.global_shader_parameter_set(&"ink_width", 0.0)
	if words.has("movie"):
		await _movie()
	if words.has("rim"):
		await _rim()
	if words.has("fight"):
		await _fight()
	if words.has("close"):
		await _close()
	if words.has("roll"):
		await _roll()
	if words.has("turn"):
		await _turn()
	if words.has("title"):
		_main.screens.open(_main.pause_menu)
		await _shoot("pause")
	get_tree().quit()


## With --write-movie: runs, sharp turns, rolls that go on and that stop, from the side and near.
func _movie() -> void:
	_own_eye()
	get_tree().process_frame.connect(_follow)
	_place()
	_main.player.set_armed(true)
	_main.camera_rig.set("_yaw", PI / 2.0)
	await _wait(60)
	for step: Array in [[&"move_forward", 40], [&"move_back", 55], [&"move_left", 35], [&"move_right", 50], [&"move_forward", 25], [&"dodge", 60], [&"move_back", 45], [&"dodge", 28], [&"", 60]]:
		if step[0] == &"dodge":
			Input.action_press(&"dodge")
			await _wait(2)
			Input.action_release(&"dodge")
		else:
			for key: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
				Input.action_release(key)
			if step[0] != &"":
				Input.action_press(step[0])
		await _wait(step[1])


func _follow() -> void:
	var at: Vector3 = _main.player.get_global_transform_interpolated().origin
	_eye.look_at_from_position(at + Vector3(0.8, 1.7, 6.2), at + Vector3(0.0, 1.0, 0.0))


## The same instant without and with the light on the edge: in each place with the camera of the game, and then each one from near.
func _rim() -> void:
	(_main.get_node("GUI") as CanvasLayer).hide()
	for place: String in ["forest", "court", "throne"]:
		var at: Vector3 = Bench.PLACES[place]
		_main.player.global_position = at
		_main.player.reset_physics_interpolation()
		_main.player.set_armed(true)
		var kinds: Array[String] = ["thief", "guardian", "zombie", "minotaur"]
		var others: Array[Enemy] = []
		for i: int in kinds.size():
			var path: String = "res://scenes/enemies/%s.tscn" % kinds[i]
			if not ResourceLoader.exists(path):
				continue
			var enemy: Enemy = (load(path) as PackedScene).instantiate()
			enemy.setup(_main.player, _main.arena.director, _main.arena.effects, 1.0, 0.0)
			enemy.position = at + Vector3(i * 2.4 - 3.6, 0.0, -2.6)
			_main.arena.get_node("Enemies").add_child(enemy)
			others.append(enemy)
		await _wait(72)
		await _pair("rim_" + place)
		for enemy: Enemy in others:
			enemy.queue_free()
	_own_eye()
	for i: int in Session.CLASSES.size():
		_main.player.become(Session.CLASSES[i])
		_place()
		_main.player.set_armed(true)
		await _wait(70)
		var at: Vector3 = _main.player.global_position
		_eye.look_at_from_position(at + Vector3(2.6, 1.8, 1.6), at + Vector3(0.0, 1.05, 0.0))
		await _pair("rim_class%d" % i)


func _pair(title: String) -> void:
	var light: Vector3 = ProjectSettings.get_setting("shader_globals/rim_light")["value"]
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	for is_on: bool in [false, true]:
		RenderingServer.global_shader_parameter_set(&"rim_light", light if is_on else Vector3.ZERO)
		for i: int in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot: Image = get_viewport().get_texture().get_image()
		if get_viewport().get_camera_3d() != _eye:
			# The middle of the screen, where the fight is.
			shot = shot.get_region(Rect2i(shot.get_size() / 4, shot.get_size() / 2))
		shot.save_jpg("res://build/captures/polish_%s_%s_%s.jpg" % [_tag, title, "on" if is_on else "off"], 0.93)
	_main.process_mode = Node.PROCESS_MODE_INHERIT


func _fight() -> void:
	_place()
	_main.arena.effects.damage_number(AT + Vector3(3.0, 1.6, -1.2), 1284, false)
	_main.arena.effects.damage_number(AT + Vector3(3.0, 2.0, 0.2), 7935, true)
	_main.arena.effects.heal_number(AT + Vector3(2.0, 1.0, 1.4), 460)
	await _wait(12)
	await _shoot("numbers", 0)


func _place() -> void:
	_main.player.global_position = AT
	_main.player.reset_physics_interpolation()
	_main.player.visual.rotation.y = -PI / 2.0
	_main.camera_rig.set("_yaw", -PI / 2.0)


func _own_eye() -> void:
	if _eye == null:
		_eye = Camera3D.new()
		_eye.fov = 38.0
		add_child(_eye)
	_eye.make_current()
	(_main.get_node("GUI") as CanvasLayer).hide()


func _close() -> void:
	_own_eye()
	for i: int in [0, 0, 1, 4]:
		_main.player.become(Session.CLASSES[i])
		_place()
		_main.player.set_armed(true)
		await _wait(70)
		var at: Vector3 = _main.player.global_position
		_eye.look_at_from_position(at + Vector3(2.3, 1.5, 1.4), at + Vector3(0.0, 1.15, 0.0))
		await _shoot("class%d" % i, 0)
	_main.player.become(Session.CLASSES[0])
	_place()
	_main.player.global_position += Vector3(0.0, 0.0, 9.0)
	for kind: String in ["thief", "guardian"]:
		var enemy: Enemy = (load("res://scenes/enemies/%s.tscn" % kind) as PackedScene).instantiate()
		enemy.setup(_main.player, _main.arena.director, _main.arena.effects, 1.0, 0.0)
		enemy.position = AT + Vector3(0.0, -1.0, 0.0)
		_main.arena.get_node("Enemies").add_child(enemy)
		await _wait(60)
		enemy.set_physics_process(false)
		var at: Vector3 = enemy.global_position
		var ahead: Vector3 = -enemy.visual.global_basis.z
		_eye.look_at_from_position(at + ahead * 2.9 + ahead.cross(Vector3.UP) * 1.2 + Vector3.UP * 1.6, at + Vector3.UP * 1.1)
		await _wait(5)
		await _shoot(kind, 0)
		enemy.queue_free()


## The way out of the roll, one picture each three ticks: running on, and then stopping.
func _roll() -> void:
	_own_eye()
	for is_running: bool in [true, false]:
		_place()
		_main.player.set_armed(true)
		_main.camera_rig.set("_yaw", PI / 2.0)
		await _wait(50)
		Input.action_press(&"move_forward")
		await _wait(8)
		Input.action_press(&"dodge")
		await _wait(2)
		Input.action_release(&"dodge")
		if not is_running:
			Input.action_release(&"move_forward")
		await _strip("roll" if is_running else "rollstop", 15, 3)
		Input.action_release(&"move_forward")
		await _wait(40)


## Running to one side and at once to the other.
func _turn() -> void:
	_own_eye()
	_place()
	_main.player.set_armed(true)
	_main.camera_rig.set("_yaw", PI / 2.0)
	await _wait(50)
	Input.action_press(&"move_forward")
	await _wait(30)
	Input.action_release(&"move_forward")
	Input.action_press(&"move_back")
	await _strip("turn", 15, 3)
	Input.action_release(&"move_back")


func _strip(title: String, shots: int, every: int) -> void:
	for shot: int in shots:
		await _wait(every)
		var at: Vector3 = _main.player.get_global_transform_interpolated().origin
		_eye.look_at_from_position(at + Vector3(0.6, 1.3, 4.8), at + Vector3(0.0, 0.95, 0.0))
		await _shoot("%s%02d" % [title, shot], 0)


func _shoot(title: String, wait: int = 40) -> void:
	await _wait(wait)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/polish_%s_%s.jpg" % [_tag, title], 0.93)


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
