extends SceneTree
## Films the four abilities of a class against enemies, through the camera of the game (left) and from the side (right).
## godot_console --path . --windowed --resolution 1280x720 --write-movie out.avi --fixed-fps 60 -s res://tools/skill_film.gd -- "Guerreiro" [stills] [class=0] [only=2] [combo]
## dodge: the dodge to the side and through an enemy.
## combo: the four blows of the button of attack before the abilities; with only=0 nothing else.
## show: standing, the draw, a run, the whole combo and the ability against three that do not fall nor strike back.
## one: only the first blow, alone and with time to end, from the two sides.
## drink: the potion, standing, running and cut by a blow.
## rest: how he stands between the fights, and what leaves from there.
## stills: saves both views each 3 ticks in build/captures/sf_<ability>_*.png.

const START: Vector3 = Vector3(-30.5, 2.6, 2.5)

## Not typed by class: a script of the main loop is compiled before the autoloads exist.
var _main: Node
var _hero: Node3D
var _game: Camera3D
var _front: Camera3D
var _side: float = 1.0
## The second camera stays close behind the head.
var _is_behind: bool = false
## Both cameras near the hero: the left one ahead, the right one at the side.
var _is_close: bool = false
var _shot: int = 0
var _every: int = 0
var _tick: int = 0
var _name: String = ""
var _label: Label
var _pack: Array[Node] = []


func _initialize() -> void:
	_run.call_deferred()


func _view(at: int, wide: int) -> Camera3D:
	var box: SubViewportContainer = SubViewportContainer.new()
	box.position = Vector2(at, 0)
	box.size = Vector2(wide, 1080)
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(wide, 1080)
	view.world_3d = root.world_3d
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	layer.add_child(box)
	root.add_child(layer)
	var camera: Camera3D = Camera3D.new()
	view.add_child(camera)
	camera.make_current()
	return camera


func _title(text: String) -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 60
	var label: Label = Label.new()
	label.text = text
	label.position = Vector2(24, 16)
	label.add_theme_font_size_override(&"font_size", 40)
	label.add_theme_constant_override(&"outline_size", 10)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(label)
	_label = label
	root.add_child(layer)


var _beside: Vector3 = Vector3.ZERO
var _eye: Camera3D
var _shift: float = 0.0
var _still: Vector3 = Vector3.ZERO
var _still_at: Vector3 = Vector3.ZERO


func _aim() -> void:
	if _hero == null:
		return
	var eye: Camera3D = _main.get("camera") as Camera3D
	_game.global_transform = eye.global_transform
	_game.fov = eye.fov * 0.85
	var at: Vector3 = _hero.get_global_transform_interpolated().origin
	var ahead: Vector3 = -(_hero.get("visual") as Node3D).global_basis.z
	var right: Vector3 = ahead.cross(Vector3.UP)
	_front.fov = 46.0
	if _is_close:
		_game.fov = 46.0
		_game.look_at_from_position(at + ahead * 3.1 + right * 2.0 * _side + Vector3.UP * 1.5, at + ahead * 0.35 + Vector3.UP * 1.0)
		_front.look_at_from_position(at + ahead * 0.5 + right * 3.4 * _side + Vector3.UP * 1.4, at + ahead * 0.45 + Vector3.UP * 1.0)
		return
	if _beside != Vector3.ZERO:
		_front.fov = 40.0
		_front.look_at_from_position(at + _beside, at + Vector3(_beside.x, 0.0, _beside.z).cross(Vector3.UP).normalized() * _shift + Vector3.UP * 1.0)
		if _eye != null:
			_front.look_at_from_position(at + _beside, at + Vector3.UP * 1.3)
			_eye.global_transform = _front.global_transform
		return
	if _still != Vector3.ZERO:
		_front.look_at_from_position(_still, _still_at)
		return
	if _is_behind:
		_front.look_at_from_position(at - ahead * 1.9 - right * 1.1 + Vector3.UP * 1.9, at + Vector3.UP * 1.35)
		return
	_front.look_at_from_position(at + ahead * 2.6 + right * 6.4 * _side + Vector3.UP * 1.9, at + ahead * 1.3 + Vector3.UP * 1.35)


func _go(ticks: int, yaw: float = -90.0, push: float = 0.0) -> void:
	for i: int in ticks:
		paused = false
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(yaw))
		if push > 0.0:
			Input.action_press(&"move_forward", push)
		else:
			Input.action_release(&"move_forward")
		await physics_frame
		_tick += 1
		if _every > 0 and _tick % _every == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/captures/sf_%s_%02d.png" % [_name, _shot])
			_shot += 1


func _part(name: String, every: int, stills: bool) -> void:
	_name = name
	_shot = 0
	_tick = 0
	_every = every if stills else 0


func _tap(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _go(1)


func _run() -> void:
	seed(5)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.get_node("World/Arena").set("spawns_waves", false)
	_main.set("starts_in_menu", false)
	root.add_child(_main)
	(_main.get_node("GUI") as CanvasLayer).visible = false
	var only: int = -2
	var stills: bool = OS.get_cmdline_user_args().has("stills")
	_game = _view(0, 1160)
	_front = _view(1160, 760)
	root.disable_3d = true
	_title(OS.get_cmdline_user_args()[0])
	process_frame.connect(_aim)
	_hero = _main.get("player") as Node3D
	_hero.global_position = START
	_hero.reset_physics_interpolation()
	(_hero.get("visual") as Node3D).rotation.y = -PI / 2.0
	await _go(20)
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("only="):
			only = int(option.trim_prefix("only=")) - 1
		elif option.begins_with("dress="):
			(_hero.get("visual") as Node3D).call("dress", option.trim_prefix("dress="))
		elif option.begins_with("class="):
			_hero.call("become", root.get_node("Session").get("CLASSES")[int(option.trim_prefix("class="))])
			await _go(10)
	if not _hero.get("is_armed"):
		_hero.call("_toggle_stance")
	await _go(40)
	if OS.get_cmdline_user_args().has("show"):
		await _show()
		quit()
		return
	if OS.get_cmdline_user_args().has("one"):
		await _one()
		quit()
		return
	if OS.get_cmdline_user_args().has("hair"):
		await _hair()
		quit()
		return
	if OS.get_cmdline_user_args().has("ninja"):
		await _ninja(only)
		quit()
		return
	if OS.get_cmdline_user_args().has("boxer"):
		await _boxer()
		quit()
		return
	if OS.get_cmdline_user_args().has("broken"):
		await _broken()
		quit()
		return
	if OS.get_cmdline_user_args().has("kit"):
		await _kit(only)
		quit()
		return
	if OS.get_cmdline_user_args().has("first"):
		await _first()
		quit()
		return
	if OS.get_cmdline_user_args().has("news"):
		await _news()
		quit()
		return
	if OS.get_cmdline_user_args().has("drink"):
		await _drink()
		quit()
		return
	if OS.get_cmdline_user_args().has("rest"):
		await _rest()
		quit()
		return
	if OS.get_cmdline_user_args().has("combo"):
		await _combo(stills)
	if OS.get_cmdline_user_args().has("dodge"):
		await _dodges(stills)
	var skills: Array = _hero.get("hero").call("skills")
	for i: int in skills.size():
		if only != -2 and i != only:
			continue
		_label.text = "%d  %s" % [i + 1, tr(_hero.get("hero").call("key_of", i))]
		for turn: int in 2:
			_side = 1.0 if turn == 0 else -1.0
			await _enemies(3 if i != 2 else 1, 3.4 if i != 3 else 5.0)
			if i == 2 and turn == 1:
				await _enemies(1, 3.0, "guardian")
			await _go(16)
			_part("%d%s" % [i + 1, "ab"[turn]], 3, stills)
			(_hero.get("skill_ticks") as Array).fill(0)
			await _tap([&"spin", &"skill_2", &"skill_3", &"skill_4"][i])
			await _go(skills[i].startup_ticks + 100)
			_every = 0
			await _go(30)
	quit()


func _dodges(stills: bool) -> void:
	_label.text = "Esquiva"
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		await _enemies(1, 2.4)
		_part("d%s" % "ab"[turn], 3, stills)
		await _go(40)
		Input.action_press(&"move_right" if turn == 0 else &"move_forward")
		await _tap(&"dodge")
		await _go(27)
		Input.action_release(&"move_right")
		Input.action_release(&"move_forward")
		_every = 0
		await _go(60)


func _show() -> void:
	var title: String = _label.text
	_hero.call("_toggle_stance")
	await _go(110)
	_hero.call("_toggle_stance")
	await _go(110)
	_label.text = title + "  corrida"
	_hero.global_position = START - Vector3(6.0, 0.0, 0.0)
	_hero.reset_physics_interpolation()
	await _go(95, -90.0, 1.0)
	await _go(50)
	if _hero.get("hero").get("darts") or _hero.get("hero").get("haunts"):
		await _dashes(title)
	_label.text = title + "  combo"
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		await _dummies(2.3)
		for repeat: int in 2:
			for blow: int in (_hero.get("hero").get("combo") as Array).size():
				await _tap(&"attack")
				await _go(30)
			await _go(26)
		await _go(30)
	_label.text = "%s  %s" % [title, tr(_hero.get("hero").call("key_of", 0))]
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		await _dummies(2.6)
		(_hero.get("skill_ticks") as Array).fill(0)
		await _tap(&"spin")
		await _go(95)


func _dashes(title: String) -> void:
	_label.text = title if title.ends_with("esquiva") else title + "  dash"
	for turn: int in 4:
		_side = 1.0 if turn % 2 == 0 else -1.0
		if turn % 2 == 0:
			_hero.global_position = START
			_hero.reset_physics_interpolation()
			await _go(20)
		var way: StringName = &"move_forward" if turn < 2 else (&"move_right" if turn == 2 else &"move_left")
		Input.action_press(way)
		await _tap(&"dodge")
		await _go(12)
		Input.action_release(way)
		await _go(60)


## Each ability on a group, twice. The third one of the Ceifador needs souls already marked by the first.
func _kit(only: int) -> void:
	var title: String = _label.text
	var skills: Array = _hero.get("hero").call("skills")
	for i: int in skills.size():
		if only != -2 and i != only:
			continue
		for turn: int in 2:
			_side = 1.0 if turn == 0 else -1.0
			await _dummies(5.0 if i == 1 else 3.4, 4)
			(_hero.get("skill_ticks") as Array).fill(0)
			if i == 2:
				_label.text = "%s  %s" % [title, tr(_hero.get("hero").call("key_of", 0))]
				await _tap(&"spin")
				await _go(100)
			_label.text = "%s  %s" % [title, tr(_hero.get("hero").call("key_of", i))]
			await _tap([&"spin", &"skill_2", &"skill_3", &"skill_4"][i])
			await _go(skills[i].total_ticks() + 40)


## Only one picture at a time, over the whole screen: the camera of the game, or one that stands still at the side.
## The ground that stays broken: from close, in the camera of the game and with the time running faster.
func _broken() -> void:
	var title: String = _label.text
	_label.text = title + "  destruição do chão"
	await _screen(false)
	for turn: int in 2:
		if turn == 1:
			await _screen(true)
		_beside = Vector3(2.2, 2.4, 5.2)
		await _enemies(5, 2.4)
		(_main.get_node("World/Arena").get("director") as Node).set("_wait_ticks", 100000)
		(_hero.get("skill_ticks") as Array).fill(0)
		await _tap(&"spin")
		await _go(170)
		await _go(60, -90.0, 0.4)
		_hero.global_position = START
		_hero.reset_physics_interpolation()
		(_hero.get("effects").get("scars") as Node).call("clear")
	await _go(20)
	for spot: Vector3 in [Vector3(0, 0, 0), Vector3(0, 0, 5.0), Vector3(5.5, 0, 2.5)] as Array[Vector3]:
		_hero.global_position = START + spot
		_hero.reset_physics_interpolation()
		(_hero.get("skill_ticks") as Array).fill(0)
		await _go(12)
		await _tap(&"spin")
		await _go(75)
	await _go(100)


## The blows from close, from the side, and then in the camera of the game.
func _boxer() -> void:
	var title: String = _label.text
	await _screen(false)
	for turn: int in 2:
		_beside = Vector3(0.6, 0.55, 3.6) if turn == 0 else Vector3(-2.4, 0.7, -3.0)
		_shift = -0.8 if turn == 0 else 0.7
		_label.text = title + "  parado e combo"
		await _dummies(2.2, 1)
		await _go(100 if turn == 0 else 30)
		for repeat: int in 2:
			for blow: int in 4:
				await _tap(&"attack")
				await _go(29)
			await _go(40)
			await _dummies(2.2, 1)
			await _go(20)
	_label.text = title + "  correr, esquiva e combo"
	_beside = Vector3(0.8, 0.8, 4.6)
	_shift = 0.0
	await _dummies(30.0, 1)
	for repeat: int in 2:
		_hero.global_position = START - Vector3(7.0, 0.0, 0.0)
		_hero.reset_physics_interpolation()
		await _go(30)
		await _go(28, -90.0, 1.0)
		await _tap(&"dodge")
		await _go(34, -90.0, 1.0)
		for blow: int in 2:
			await _tap(&"attack")
			await _go(26)
		await _go(45)
	_beside = Vector3.ZERO
	_label.text = title + "  no jogo"
	await _screen(true)
	await _enemies(5, 3.2)
	for repeat: int in 3:
		for blow: int in 4:
			await _tap(&"attack")
			await _go(22)
	await _go(60)


func _screen(is_game: bool, from: Vector3 = Vector3.ZERO, at: Vector3 = Vector3.ZERO) -> void:
	for camera: Camera3D in [_game, _front] as Array[Camera3D]:
		var view: SubViewport = camera.get_parent()
		var box: SubViewportContainer = view.get_parent()
		box.visible = (camera == _game) == is_game
		box.position = Vector2.ZERO
		box.size = Vector2(1920, 1080)
		view.size = Vector2i(1920, 1080)
	_still = from
	_still_at = at


func _ninja(only: int) -> void:
	var title: String = _label.text
	if only in [-2, 0]:
		_label.text = "%s  %s" % [title, tr(_hero.get("hero").call("key_of", 0))]
		for turn: int in 3:
			await _screen(true)
			await _enemies(4 if turn < 2 else 1, 3.6, "" if turn < 2 else "guardian")
			(_main.get_node("World/Arena").get("director") as Node).set("_wait_ticks", 100000)
			(_hero.get("skill_ticks") as Array).fill(0)
			await _tap(&"spin")
			await _go(230)
	if only in [-2, 1]:
		_label.text = "%s  %s" % [title, tr(_hero.get("hero").call("key_of", 1))]
		for turn: int in 2:
			await _screen(true)
			await _enemies(3 if turn == 0 else 1, 4.2, "" if turn == 0 else "guardian")
			await _go(20)
			(_hero.get("skill_ticks") as Array).fill(0)
			await _tap(&"skill_2")
			await _go(50)
			# round them, while they look for her where she was
			await _go(28, -10.0, 1.0)
			await _go(36, -90.0, 1.0)
			await _go(16, -150.0, 1.0)
			await _go(60, 110.0)
			while _hero.global_position.distance_to(_pack[0].global_position) > 2.2 and _hero.get("veil_ticks") > 0:
				var gap: Vector3 = _pack[0].global_position - _hero.global_position
				await _go(1, rad_to_deg(atan2(-gap.x, -gap.z)), 0.7)
			await _tap(&"attack")
			await _go(100, 100.0)
	if only in [-2, 3]:
		_label.text = "%s  %s" % [title, tr(_hero.get("hero").call("key_of", 3))]
		await _screen(true)
		await _enemies(5, 4.6)
		(_hero.get("skill_ticks") as Array).fill(0)
		await _tap(&"skill_4")
		await _go(70)
		await _go(40, -20.0, 1.0)
		await _go(50, 60.0, 1.0)
		for blow: int in 7:
			var near: Array = _pack.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and enemy.call("is_alive"))
			if near.is_empty():
				break
			near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(_hero.global_position) < b.global_position.distance_to(_hero.global_position))
			for step: int in 40:
				var gap: Vector3 = (near[0] as Node3D).global_position - _hero.global_position
				if gap.length() < 2.0:
					break
				await _go(1, rad_to_deg(atan2(-gap.x, -gap.z)), 1.0)
			await _tap(&"attack")
			await _go(24, rad_to_deg((_main.get("camera_rig") as Node).get("_yaw")))
		await _go(140, -90.0)
	if only in [-2, 2]:
		_label.text = "%s  %s" % [title, tr(_hero.get("hero").call("key_of", 2))]
		for turn: int in 3:
			await _screen(true)
			await _enemies(3 if turn != 1 else 1, 6.0, "" if turn != 1 else "guardian")
			(_main.get_node("World/Arena").get("director") as Node).set("_wait_ticks", 100000)
			(_hero.get("skill_ticks") as Array).fill(0)
			await _tap(&"skill_3")
			await _go(62)
			await _tap(&"skill_3")
			await _go(110)


## The pose, the pace, the dash and the first blow.
func _hair() -> void:
	_is_behind = true
	_label.text += "  cabelo"
	await _go(80)
	await _go(110, -90.0, 1.0)
	await _go(70, 90.0, 1.0)
	await _go(50)
	await _tap(&"attack")
	await _go(100)


## Everything that a new class does without its abilities.
func _first() -> void:
	var title: String = _label.text
	_is_close = true
	_side = -1.0
	_label.text = title + "  parada"
	await _go(150)
	_label.text = title + "  andando"
	await _go(130, -90.0, 0.4)
	await _go(45)
	_label.text = title + "  cajado nas costas"
	_hero.call("_toggle_stance")
	await _go(110)
	await _go(80, 90.0, 0.4)
	_hero.call("_toggle_stance")
	await _go(70)
	_label.text = title + "  correndo"
	_hero.global_position = START - Vector3(6.0, 0.0, 0.0)
	_hero.reset_physics_interpolation()
	await _go(95, -90.0, 1.0)
	await _go(50)
	await _dashes(title + "  esquiva")
	_label.text = title + "  golpes"
	for turn: int in 2:
		_side = -1.0 if turn == 0 else 1.0
		_hero.global_position = START
		_hero.reset_physics_interpolation()
		await _go(20)
		for blow: int in (_hero.get("hero").get("combo") as Array).size():
			await _tap(&"attack")
			await _go(28)
		await _go(50)
	_is_close = false
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		await _dummies(2.2)
		for repeat: int in 2:
			for blow: int in (_hero.get("hero").get("combo") as Array).size():
				await _tap(&"attack")
				await _go(28)
			await _go(40)
		await _go(20)


func _news() -> void:
	var title: String = _label.text
	_label.text = title + "  parado"
	await _go(200)
	_label.text = title + "  andar, correr e parar"
	await _go(70, -90.0, 0.4)
	await _go(60, 90.0, 1.0)
	await _go(60)
	await _dashes(title)
	_label.text = title + "  primeiro golpe"
	for turn: int in 3:
		_side = 1.0 if turn % 2 == 0 else -1.0
		await _dummies(2.3, 1)
		await _go(10)
		_pack[0].set_physics_process(true)
		await _tap(&"attack")
		await _go(110)


func _one() -> void:
	_label.text += "  primeiro golpe"
	for turn: int in 4:
		_side = 1.0 if turn % 2 == 0 else -1.0
		await _dummies(2.3, 1)
		# he stands still on the ground and only wakes up to be struck
		await _go(10)
		_pack[0].set_physics_process(true)
		await _tap(&"attack")
		await _go(80)


func _rest() -> void:
	var title: String = _label.text
	_label.text = title + "  parado"
	await _go(420)
	_label.text = title + "  andar, correr e parar"
	await _go(70, -90.0, 0.4)
	await _go(50)
	await _go(50, 90.0, 1.0)
	await _go(60)
	_label.text = title + "  golpe saindo do ombro"
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		await _dummies(2.3, 1)
		await _go(10)
		_pack[0].set_physics_process(true)
		await _tap(&"attack")
		await _go(150)
	for i: int in [1, 2, 3]:
		_label.text = title + "  habilidade %d saindo do ombro" % (i + 1)
		await _dummies(2.3, 1)
		await _go(100 if i == 1 else 30)
		_pack[0].set_physics_process(true)
		await _tap(StringName("skill_%d" % (i + 1)))
		await _go(130)


## Three that stand and take it.
func _dummies(away: float, amount: int = 3) -> void:
	await _enemies(amount, away)
	for enemy: Node in _pack:
		(enemy.get("health") as Node).call("setup", 99999)
	(_main.get_node("World/Arena").get("director") as Node).set("_wait_ticks", 100000)


func _combo(stills: bool) -> void:
	_label.text = "Combo"
	for turn: int in 2:
		_side = 1.0 if turn == 0 else -1.0
		await _enemies(1, 2.2, "guardian" if turn == 1 else "")
		_part("0%s" % "ab"[turn], 3, stills)
		for blow: int in 4:
			await _tap(&"attack")
			await _go(17)
		_every = 0
		await _go(60)


## Fresh ones ahead of the hero, who goes back to his place.
func _enemies(amount: int, away: float, kind: String = "") -> void:
	for old: Node in _pack:
		if is_instance_valid(old):
			old.queue_free()
	_pack.clear()
	_hero.global_position = START
	(_hero.get("visual") as Node3D).rotation.y = -PI / 2.0
	_hero.reset_physics_interpolation()
	var arena: Node = _main.get_node("World/Arena")
	var scene: PackedScene = load("res://scenes/enemies/thief.tscn") if kind == "" else load("res://scenes/enemies/%s.tscn" % kind)
	for i: int in amount:
		var enemy: Node3D = scene.instantiate()
		enemy.call("setup", _hero, arena.get("director"), arena.get("effects"), 1.0, 0.0)
		enemy.position = START + Vector3(away + absf(i - (amount - 1) * 0.5) * 0.4, 0.0, (i - (amount - 1) * 0.5) * 1.5)
		arena.get_node("Enemies").add_child(enemy)
		_pack.append(enemy)
	if OS.get_cmdline_user_args().has("one") or OS.get_cmdline_user_args().has("rest") or OS.get_cmdline_user_args().has("news"):
		for tick: int in 50:
			await _go(1)
			for enemy: CharacterBody3D in _pack:
				if enemy.is_on_floor():
					enemy.set_physics_process(false)
		return
	await _go(50)


func _thirst() -> void:
	(_hero.get("health") as Node).set("health", 90)
	_hero.set("potion_ticks", 0)


## One camera at a time, over the whole picture, and the lights that face the eye face this one.
func _alone(camera: Camera3D) -> void:
	for one: Camera3D in [_game, _front]:
		var view: SubViewport = one.get_parent() as SubViewport
		(view.get_parent() as Control).visible = one == camera
		view.size = Vector2i(1920, 1080)
		(view.get_parent() as Control).position = Vector2.ZERO
	if camera == _front:
		_eye = Camera3D.new()
		root.add_child(_eye)
		_eye.make_current()
	elif _eye != null:
		_eye.queue_free()
		_eye = null
		(_main.get("camera") as Camera3D).make_current()


func _drink() -> void:
	_hero.call("set_armed", true)
	_beside = Vector3(2.6, 1.8, -2.4)
	_alone(_front)
	await _go(30)
	_thirst()
	await _tap(&"potion")
	await _go(85)
	_alone(_game)
	_thirst()
	await _go(25, -90.0, 1.0)
	await _tap(&"potion")
	await _go(75, -90.0, 1.0)
	await _go(25)
	_thirst()
	await _tap(&"potion")
	await _go(16)
	await _tap(&"attack")
	await _go(70)
