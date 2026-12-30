extends Node
## One person of a match on the net, playing alone, to look at two windows. Open the server and then this one twice, each with its own APPDATA.
## It takes pictures and writes what it sees.
## The window is small and leaves the focus and the mouse to who uses the computer.
## Open it with tools/net_try.sh. By hand: godot --path . -s res://tools/play.gd -- net_walk <nick> <class 0-6> <seconds> [address]

## Farther than this an enemy is not worth a blow.
const NEAR: float = 9.0
const FOLDER: String = "user://net_saves"

var _main: Main
var _nick: String
var _shot: int = 0
var _held: Array[StringName] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("WATCH") == "":
		get_window().unfocusable = true
	_run.call_deferred()


func _process(_delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_nick = args[1]
	var hero: HeroClass = Session.CLASSES[args[2].to_int()]
	var seconds: float = args[3].to_float()
	# Always with a new hero, of the class that was asked for.
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(1.0)
	_main.screens.open(_main.online_screen)
	_main.online_screen._nick.text = _nick
	_main.online_screen._address.text = args[4] if args.size() > 4 else "127.0.0.1"
	await _wait(0.5)
	_take("screen")
	_main.online_screen._call()
	await _until(func() -> bool: return Net.is_on() or Net.phase == Net.Phase.OFF)
	print("%s inside: %s" % [_nick, Net.is_on()])
	if not Net.is_on():
		await _wait(0.4)
		_take("refused")
		get_tree().quit(1)
		return
	if _main.screens.is_open(_main.class_screen):
		_main._begin_new(hero, BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	print("%s in the square" % _nick)
	# With WATCH, tools/online_local.ps1 has already put it in its place.
	if OS.get_environment("WATCH") == "":
		get_window().position.y += Net.seat * 420
	if OS.get_environment("HUNT") != "":
		await _hunt(seconds)
		return
	var ends: int = Time.get_ticks_msec() + roundi(seconds * 1000.0)
	var step: int = 0
	while Time.get_ticks_msec() < ends:
		# Aside, stop, back, dodge: always in front of the crown.
		_hold([[&"move_left"], [], [&"move_right"], [&"move_right"], [], [&"move_left"]][step % 6])
		if step % 6 in [2, 5]:
			Input.action_press(&"dodge")
		if step % 6 == 4:
			Input.action_press(&"stance")
		await _wait(0.45)
		_take("walk")
		Input.action_release(&"dodge")
		Input.action_release(&"stance")
		await _wait(0.35)
		step += 1
		for number: int in Net.guests:
			var guest: GuestHero = _main._company.hero_of(number)
			print("%s sees %s (%s) at %.1v, state %d, fps %d" % [_nick, guest.nick, guest.hero.id, guest.global_position, guest.state, Engine.get_frames_per_second()])
	_hold([])
	_main._quit()


## Through the portal, and there each one does everything that the class has.
func _hunt(seconds: float) -> void:
	_main._go_hunting()
	await _until(func() -> bool: return not _main.is_in_square and not _main._is_moving)
	print("%s in the hunt at %.1v" % [_nick, _main.player.global_position])
	await _wait(2.0)
	var ends: int = Time.get_ticks_msec() + roundi(seconds * 1000.0)
	var step: int = Net.seat * 2
	# Where the first pack wakes up.
	var home: Vector3 = _main.player.global_position + Vector3(0.0, 0.0, -14.0)
	while Time.get_ticks_msec() < ends:
		if _main.is_in_square:
			# He fell: back through the portal.
			await _wait(1.0)
			if not _main._is_moving:
				_main._go_hunting()
				await _until(func() -> bool: return not _main._is_moving)
			continue
		if _main.player.is_dead():
			_hold([])
			await _wait(0.5)
			_take("down")
			_tell_foes()
			continue
		var fallen: GuestHero = _fallen()
		if fallen != null:
			# First the friend.
			var to_him: Vector3 = fallen.global_position - _main.player.global_position
			if to_him.length() > 1.6:
				_main.camera_rig.look_to_open(Vector3(to_him.x, 0.0, to_him.z).normalized(), -16.0)
				_hold([&"move_forward"])
				await _wait(0.1)
				if to_him.length() < 2.4:
					_hold([])
			else:
				_hold([])
				await _wait(0.3)
				_take("help")
			continue
		if _prey() == null:
			var stage: Dictionary = Kingdom.STAGES[(_main.arena.wave - 1) % Arena.WAVES_PER_DANGER]
			var middle: Vector2 = (stage["spawn"] as Rect2).get_center()
			await _walk_to(home if _main.arena.wave == 1 else Vector3(middle.x, (stage["back"] as Vector3).y, middle.y))
		var action: StringName = [&"attack", &"spin", &"skill_2", &"skill_3", &"skill_4", &"dodge"][step % 6]
		# The other one stays in the picture.
		for number: int in Net.guests:
			var there: Vector3 = _main._company.hero_of(number).global_position - _main.player.global_position
			if _main._company.hero_of(number).visible and there.length() > 0.5:
				_main.camera_rig.look_to_open(Vector3(there.x, 0.0, there.z).normalized(), -16.0)
		var prey: Enemy = _prey()
		if prey != null and prey.global_position.distance_to(_main.player.global_position) > NEAR:
			await _walk_to(prey.global_position)
			continue
		if prey != null:
			var to: Vector3 = prey.global_position - _main.player.global_position
			_main.camera_rig.look_to_open(Vector3(to.x, 0.0, to.z).normalized(), -16.0)
			if to.length() > 2.2:
				_hold([&"move_forward"])
				await _wait(minf((to.length() - 1.8) / 6.0, 0.8))
				_hold([])
		Input.action_press(action)
		await _wait(0.12 if action != &"attack" else 1.2)
		Input.action_release(action)
		for i: int in 3:
			await _wait(0.3)
			_take(action)
			for number: int in Net.guests:
				var guest: GuestHero = _main._company.hero_of(number)
				print("%s sees %s (%s) at %.1v, state %d, blow %s, fps %d" % [_nick, guest.nick, guest.hero.id, guest.global_position, guest.state,
						guest.current_attack().animation if guest.current_attack() != null else &"-", Engine.get_frames_per_second()])
		_tell_foes()
		step += 1
	_main._quit()


func _fallen() -> GuestHero:
	for guest: GuestHero in _main._company.heroes():
		if guest.is_dead() and guest.visible:
			return guest
	return null


func _is_near(enemy: Enemy) -> bool:
	return enemy != null and enemy.global_position.distance_to(_main.player.global_position) < NEAR


func _prey() -> Enemy:
	var best: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy.is_alive() and (best == null or enemy.global_position.distance_to(_main.player.global_position) < best.global_position.distance_to(_main.player.global_position)):
			best = enemy
	return best


## Number, state, life and place of each enemy, to compare with the other window.
func _tell_foes() -> void:
	var all: PackedStringArray = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: GuestEnemy = node as GuestEnemy
		all.append("%d:%s:%d(%.1f,%.1f)" % [enemy.number, Enemy.State.keys()[enemy.state], enemy.health.health, enemy.global_position.x, enemy.global_position.z])
	print("%s foes at %d, pack %d, own life %d: %s" % [_nick, Time.get_unix_time_from_system() * 1000.0, _main.arena.wave, _main.player.health.health, " ".join(all)])


## By the ways of the map. Stops when somebody comes to fight.
func _walk_to(goal: Vector3) -> void:
	var gives_up: int = Time.get_ticks_msec() + 20000
	if goal.distance_to(_main.player.global_position) < 4.0:
		return
	var map: RID = _main.player.get_world_3d().navigation_map
	for point: Vector3 in NavigationServer3D.map_get_path(map, _main.player.global_position, goal, true):
		var way: Vector3 = point - _main.player.global_position
		while Vector2(way.x, way.z).length() > 0.7 and Time.get_ticks_msec() < gives_up and not _is_near(_prey()) and not _main.is_in_square:
			_main.camera_rig.look_to_open(Vector3(way.x, 0.0, way.z).normalized(), -16.0)
			_hold([&"move_forward"])
			await _wait(0.05)
			way = point - _main.player.global_position
	_hold([])


func _hold(actions: Array) -> void:
	for action: StringName in _held:
		Input.action_release(action)
	_held.assign(actions)
	for action: StringName in _held:
		Input.action_press(action)


func _take(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.get_environment("WATCH") != "" and _shot >= 60:
		return
	_shot += 1
	DirAccess.make_dir_recursive_absolute("res://build/net")
	get_viewport().get_texture().get_image().save_png("res://build/net/%s_%02d_%s.png" % [_nick, _shot, what])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame
