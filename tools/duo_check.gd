extends Node
## Opens a world for two, plays both heroes by itself with the actions of each device, takes pictures and measures if both stay in the picture.
## Usage: godot --path . -s res://tools/play.gd -- duo_check <world> <seconds> [shots]

var _world: String
var _seconds: float
var _shots: bool
var _time: float = 0.0
var _seen: int = 0
var _frames: int = 0
var _worst: float = 0.0
var _next: float = 3.0
var _hold: Dictionary[StringName, bool] = {}
var _hurt: Array[int] = [0, 0]
var _falls: int = 0
var _was_dead: Array[bool] = [false, false]
var _started: bool = false
var _step: int = 0
var _is_falling: bool = OS.get_cmdline_user_args().has("fall")
var _fell: bool = false
var _stood: bool = false
var _spot: Vector3
var _is_listening: bool = false
var _gifts: Dictionary[String, int] = {}
var _asked: bool = false
var _was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _stuck: Array[int] = [0, 0]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_world = args[1]
	_seconds = float(args[2])
	_shots = args.has("shots")
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _world == "menu":
		get_tree().change_scene_to_file(Duo.MENU)
		return
	for arg: String in args:
		if arg.begins_with("classes="):
			Duo.classes.clear()
			for number: String in arg.trim_prefix("classes=").split(","):
				Duo.classes.append(Session.CLASSES[int(number)])
	if args.has("others"):
		Duo.classes.assign([Session.CLASSES[3], Session.CLASSES[4]])
	Duo.is_on = true
	Duo.world = StringName(_world)
	get_tree().change_scene_to_file(DuoMenu.SCENES.get(Duo.world, DuoMenu.MAIN))


func _push(action: String, down: bool) -> void:
	if down and not _hold.has(action):
		_hold[action] = true
		Input.action_press(action)
	elif not down and _hold.has(action):
		_hold.erase(action)
		Input.action_release(action)


func _process(delta: float) -> void:
	_time += delta
	if _world == "menu" and OS.get_cmdline_user_args().has("pick") and not _asked and _time > 1.0:
		_asked = true
		_try_pick()
	if _world == "menu" and not _asked and _time > _seconds:
		await _picture("menu")
		get_tree().quit()
	if not Duo.is_here():
		return
	var main: Main = get_tree().current_scene as Main
	if main != null and _world == "start" and not _started and _time > 4.0:
		_picture("title")
		_started = true
		main._ask_new_game()
	if OS.get_cmdline_user_args().has("guide") and _time > 9.0 and not _asked:
		_asked = true
		for down: bool in [true, false]:
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = KEY_1
			key.pressed = down
			Input.parse_input_event(key)
		await get_tree().create_timer(0.5).timeout
		print("painel aberto, pausado=", get_tree().paused)
		await _picture("guide_" + _world)
		get_tree().quit()
	if _time > _next:
		_next += 5.0
		_picture("%s_%02d" % [_world, int(_time)])
		print("t=%d dist=%.1f vida=%d/%d inimigos=%d lead=%s" % [_time, Duo.lead.global_position.distance_to(Duo.partner.global_position), Duo.lead.health.health, Duo.partner.health.health, get_tree().get_nodes_in_group(&"enemies").size(), Duo.lead.global_position.snappedf(0.1)])
		if main != null and main.journey != null and main.journey.arrival.is_done:
			var story: Arrival = main.journey.arrival
			var seen: Array[String] = []
			for who: Player in Duo.heroes(Duo.lead):
				seen.append(str(story._castle.to_local(who.global_position).snappedf(0.1)))
				for k: int in who.get_slide_collision_count():
					seen.append(str(story.get_path_to(who.get_slide_collision(k).get_collider() as Node)) + str(who.get_slide_collision(k).get_position().snappedf(0.1)))
			print("castelo ", seen, " tranca=", not story._block.disabled, " espera=", main.journey._gate_left)
	if _is_falling and _time > 6.0 and not _fell:
		_fell = true
		_spot = Duo.partner.global_position
		Duo.lead.health.damage(99999)
	if _fell and not _stood and not Duo.lead.is_dead():
		_stood = true
		print("levantou aos %.1f s com %d; o amigo tem %d e andou %.1f m" % [_time, Duo.lead.health.health, Duo.partner.health.health, Duo.partner.global_position.distance_to(_spot)])
	if _time > _seconds:
		print("%s: os dois na tela em %.1f%% de %d quadros; maior distancia %.1f; quedas %d; fps %d" % [_world, 100.0 * _seen / maxi(_frames, 1), _frames, _worst, _falls, Engine.get_frames_per_second()])
		print("passou de um para o outro: ", _gifts)
		get_tree().quit()
	if not Duo.lead.has_controls or not Duo.lead.is_physics_processing():
		return
	var eye: Camera3D = get_viewport().get_camera_3d()
	_frames += 1
	var all_in: bool = true
	for who: Player in Duo.heroes(Duo.lead):
		all_in = all_in and eye.is_position_in_frustum(who.get_global_transform_interpolated().origin + Vector3.UP * 1.0)
	_seen += 1 if all_in else 0
	if not _is_listening:
		_is_listening = true
		for who: Player in Duo.heroes(Duo.lead):
			who.status.received.connect(func(buff: BuffData, from: StatusComponent, _heals: int) -> void:
				if from != who.status:
					var line: String = "%s: %d -> %d" % [tr(buff.name_key), Duo.number_of(from.body() as Player) + 1, Duo.number_of(who) + 1]
					_gifts[line] = _gifts.get(line, 0) + 1)
	if not all_in and Engine.get_process_frames() % 60 == 0:
		var rig: CameraRig = eye.get_parent() as CameraRig
		print("FORA lead=%s partner=%s z=%.1f alcance=%.1f giro=%s" % [Duo.lead.global_position, Duo.partner.global_position, eye.position.z, rig._reach, rig.rotation_degrees])
	_worst = maxf(_worst, Duo.lead.global_position.distance_to(Duo.partner.global_position))
	for i: int in 2:
		var hero: Player = Duo.heroes(Duo.lead)[i]
		if hero.is_dead() and not _was_dead[i]:
			_falls += 1
		_was_dead[i] = hero.is_dead()
		_drive(hero, Duo.PREFIXES[i], i)


## To the nearest enemy and strike it; with nobody, to where the world goes on, one of them slower than the other.
func _drive(who: Player, prefix: String, number: int) -> void:
	var goal: Vector3 = who.global_position
	var foe: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var one: Enemy = node as Enemy
		if one != null and one.is_alive() and (foe == null or one.global_position.distance_to(who.global_position) < foe.global_position.distance_to(who.global_position)):
			foe = one
	var other: Player = Duo.other_of(who)
	var far: float = 0.0
	if other.is_dead():
		goal = other.global_position
		far = 1.5
	elif foe != null:
		goal = foe.global_position
		far = 2.0
	else:
		goal = _way_on(who, number)
	var way: Vector3 = goal - who.global_position
	way.y = 0.0
	if way.length() > far and who.state == Player.State.MOVE:
		_stuck[number] = _stuck[number] + 1 if _was[number].distance_to(who.global_position) < 0.03 or _stuck[number] > 40 else 0
		if _stuck[number] > 110:
			_stuck[number] = 0
		elif _stuck[number] > 40:
			way = way.rotated(Vector3.UP, 1.75 if (number + int(_time / 12.0)) % 2 == 0 else -1.75)
	_was[number] = who.global_position
	var stick: Vector3 = Vector3.ZERO
	if way.length() > far:
		stick = way.normalized().rotated(Vector3.UP, -who.view_yaw)
	_push(prefix + "move_right", stick.x > 0.38)
	_push(prefix + "move_left", stick.x < -0.38)
	_push(prefix + "move_back", stick.z > 0.38)
	_push(prefix + "move_forward", stick.z < -0.38)
	var beat: int = int(_time * 10.0) + number * 7
	_push(prefix + "attack", foe != null and way.length() < 3.2)
	_push(prefix + "skill_2", foe != null and beat % 40 < 2)
	_push(prefix + "spin", foe != null and beat % 55 < 2)
	_push(prefix + "skill_3", foe != null and beat % 70 < 2)
	_push(prefix + "skill_4", foe != null and (beat % 90 < 2 if not _is_falling else Duo.other_of(who).is_dead()))
	_push(prefix + "dodge", foe != null and beat % 23 < 2)
	_push(prefix + "potion", who.health.health * 2 < who.health.max_health and beat % 9 < 2)


func _way_on(who: Player, number: int) -> Vector3:
	var main: Main = get_tree().current_scene as Main
	if main == null:
		return who.global_position + Vector3(8.0 if number == 0 else -8.0, 0.0, 0.0)
	if main.journey != null:
		var points: Array[Vector2] = [Vector2(12, -26), Vector2(24, -46), Vector2(33, -56), Vector2(34, -86), Vector2(25, -114), Vector2(14, -150), Vector2(14, -181), Vector2(34, -204), Vector2(104, -236), Vector2(147, -274)]
		var here: Vector3 = main.field.to_local(who.global_position)
		if _step < points.size() and Vector2(here.x, here.z).distance_to(points[_step]) < 5.0:
			_step += 1
			print("ponto %d, licao %d" % [_step, main.journey.lesson])
		if _step < points.size():
			return main.field.to_global(Vector3(points[_step].x + number * 2.0, 0.0, points[_step].y))
		return (main.field.get_node(^"Castle") as Node3D).to_global(Vector3(0.0, 0.0, 14.0))
	if main.is_in_square:
		return main.square.spot_point(&"portal") if number == 0 else who.global_position
	var stage: Rect2 = Kingdom.STAGES[(main.arena as Kingdom).stage() - 1]["spawn"]
	var map: RID = who.get_world_3d().navigation_map
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, who.global_position, Vector3(stage.get_center().x, who.global_position.y, stage.get_center().y), true)
	return path[1] if path.size() > 1 else who.global_position


func _picture(title: String) -> void:
	if not _shots:
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/duo")
	get_viewport().get_texture().get_image().save_jpg("res://build/duo/%s.jpg" % title, 0.85)


## Chooses as the two would: the first with the controller, the second with the keyboard.
func _try_pick() -> void:
	(get_tree().current_scene as DuoMenu)._ask_classes(&"bishop")
	await get_tree().create_timer(1.0).timeout
	await _picture("pick_a")
	for i: int in 6:
		_pad(JOY_BUTTON_DPAD_RIGHT)
		await get_tree().create_timer(0.1).timeout
	_key(KEY_A)
	await get_tree().create_timer(1.0).timeout
	_key(KEY_ENTER)
	await get_tree().create_timer(0.3).timeout
	await _picture("pick_b")
	_pad(JOY_BUTTON_A)
	await get_tree().create_timer(4.0).timeout
	print("no jogo: ", tr(Duo.lead.hero.name_key), " e ", tr(Duo.partner.hero.name_key))
	_key(KEY_1)
	await get_tree().create_timer(0.5).timeout
	await _picture("pick_c")
	get_tree().quit()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
