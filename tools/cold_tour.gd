extends Node
## Plays through the game as on a computer that never opened it, and says in which step the picture stopped. Each slow picture is told by
## HitchLog (--medir). Usage, always by tools/cold.sh: tools/cold.sh <world|still|story|kings|photo> [class=3]
## world: the open world. still: 80 seconds in it without a step. story: title, field, halls, throne, lobby. kings: thrones, bishop, catacomb, circus.

const SLOW_MS: float = 33.0
const MOVES: Array[StringName] = [&"attack", &"attack", &"attack", &"spin", &"skill_2", &"skill_3", &"skill_4", &"potion", &"dodge"]
const PEOPLE: Array[PackedScene] = [Arena.THIEF, Arena.EMBER, Arena.ZOMBIE, Arena.MINOTAUR, Arena.CYCLOPS, Arena.MAGE, Arena.INQUISITOR, Arena.PENITENT, Arena.STUMP, Arena.CROSSBOW, Arena.OVERSEER, Arena.DEVOURER, Arena.GUARDIAN, Arena.CHAINER, Arena.SCAVENGER, Arena.FALLEN]

var _main: Main
var _step: String = ""
var _last: int = 0
var _began: int = 0
var _count: int = 0
var _sum: float = 0.0
var _worst: float = 0.0
var _seen: Dictionary[int, bool] = {}
var _table: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().unfocusable = true
	Settings.set_process_input(false)
	Session.store.folder = "user://cold_tour"
	get_tree().create_timer(400.0).timeout.connect(_end.bind("TOO LONG"))
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var hero: HeroClass = Session.CLASSES[0]
	for word: String in words:
		if word.begins_with("class="):
			hero = Session.CLASSES[int(word.get_slice("=", 1))]
	_say("open")
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = words[1] not in ["world", "still"]
	get_tree().root.add_child(_main)
	await _wait(0.3)
	Session.reset()
	Session.choose(hero)
	match words[1]:
		"world":
			_main.start_world()
			Session.choose(hero)
			_main.player.become(hero)
			await _opened()
			await _world()
		"still":
			# nobody does anything: what the place itself shows with the time
			_main.start_world()
			await _opened()
			_say("still")
			await _wait(80.0)
		"photo":
			# the curtain with its line, the title after it, and the lobby
			while _main._ready_line._share < 0.55:
				await get_tree().process_frame
			await _shot("curtain")
			await _opened()
			await _shot("title")
			_main._begin(false)
			await _opened()
			await _shot("lobby")
		"story":
			await _opened()
			await _story(hero)
		"kings":
			await _opened()
			await _kings()
	_end("DONE")


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var time: float = (now - _last) / 1000.0
	if _main != null and not _main._curtain.visible and (time > 500.0 or Engine.get_process_frames() % 10 == 0):
		_look_around(time > 500.0)
		now = Time.get_ticks_usec()
	if _last > 0 and time > SLOW_MS:
		_count += 1
		_sum += time
		_worst = maxf(_worst, time)
	_last = now
	if _main != null and _main.is_playing:
		_main.player.health.setup(10000000)


## Which shapes are seen now and were not a moment ago: one that was hidden enters no tree when it appears.
func _look_around(tells: bool) -> void:
	var now: Dictionary[int, bool] = {}
	for node: Node in _main.find_children("*", "GeometryInstance3D", true, false):
		if (node as Node3D).is_visible_in_tree() and _is_in_view(node as GeometryInstance3D):
			now[node.get_instance_id()] = true
			if tells and not _seen.has(node.get_instance_id()):
				print("APPEARED ", _main.get_path_to(node), " ", HitchLog._paints_of(node).map(func(paint: Material) -> String: return "-" if paint == null else paint.get_class() if paint is not ShaderMaterial else (paint as ShaderMaterial).shader.resource_path.get_file()))
	_seen = now


func _is_in_view(shape: GeometryInstance3D) -> bool:
	var eye: Camera3D = _main.get_viewport().get_camera_3d()
	if eye == null:
		return false
	var box: AABB = shape.global_transform * shape.get_aabb()
	for plane: Plane in eye.get_frustum():
		if plane.distance_to(box.get_support(-plane.normal)) > 0.0:
			return false
	return true


func _say(next: String) -> void:
	if _step != "":
		_table.append("%-16s %5.1f s, slow pictures %3d, sum %6.0f ms, worst %5.0f ms" % [_step, (Time.get_ticks_msec() - _began) / 1000.0, _count, _sum, _worst])
	_step = next
	_began = Time.get_ticks_msec()
	_count = 0
	_sum = 0.0
	_worst = 0.0
	print("== ", next)


func _end(why: String) -> void:
	_say("")
	print("TOUR ", why)
	for line: String in _table:
		print("TOUR ", line)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Until the curtain is gone.
func _opened() -> void:
	await _wait(0.6)
	while _main._curtain.visible or _main._is_moving:
		await get_tree().process_frame
	_say("arrival")
	await _wait(1.5)


func _moves() -> void:
	_say("abilities")
	var person: HeroInput = _main.player.input
	var hand: Rehearsal.Rehearsed = Rehearsal.Rehearsed.new()
	_main.player.input = hand
	_main.player.has_controls = true
	for move: StringName in MOVES:
		hand.next = move
		await _wait(0.9)
	await _wait(1.5)
	_main.player.input = person


func _fight(scenes: Array[PackedScene]) -> void:
	for i: int in range(0, scenes.size(), 2):
		var some: Array[PackedScene] = scenes.slice(i, i + 2)
		_say("foes " + " ".join(some.map(func(scene: PackedScene) -> String: return scene.resource_path.get_file().get_basename().left(4))))
		var foes: Array[Enemy] = []
		var ahead: Vector3 = _main.player.get_facing()
		for j: int in some.size():
			foes.append(_main.arena.spawn_enemy(_main.player.global_position + ahead.rotated(Vector3.UP, -0.6 + 0.4 * j) * 4.0, some[j], 1000.0))
		await _wait(3.5)
		for foe: Enemy in foes:
			if is_instance_valid(foe):
				foe.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
		await _wait(1.5)


func _screens() -> void:
	for screen: GameScreen in [_main.inventory_screen, _main.pause_menu, _main.build_screen]:
		_say(String(screen.name))
		_main.screens.open(screen)
		await _wait(0.6)
		_main.screens.close_all()
		await _wait(0.3)
		_say(String(screen.name) + " again")
		_main.screens.open(screen)
		await _wait(0.6)
		_main.screens.close_all()
		await _wait(0.3)


func _world() -> void:
	await _moves()
	_say("loot")
	for i: int in 6:
		_main.arena.drop(Pickup.Kind.GOLD if i % 2 == 0 else Pickup.Kind.ORB, _main.player.global_position + Vector3(i - 3, 0.5, 1.5), 5)
	Session.add_xp(5000)
	await _wait(2.0)
	await _fight(PEOPLE)
	await _screens()
	_say("map")
	_main.screens.open(_main.map_screen.show_map(_main.expedition.map))
	await _wait(0.6)
	_main.screens.close_all()
	var world: OpenWorld = _main.field as OpenWorld
	for kind: int in [Weather.Kind.RAIN, Weather.Kind.STORM]:
		_say("weather %d" % kind)
		world.weather.be(kind)
		await _wait(1.0)
		if kind == Weather.Kind.STORM:
			world.weather.strike()
			await _wait(2.0)
	_say("weather clear")
	world.weather.be(Weather.Kind.CLEAR)
	await _wait(1.5)
	_say("fracture")
	world.fracture.hold(1)
	await _wait(1.0)
	_say("fracture breaks")
	world.fracture.hold(2, true)
	await _wait(12.0)
	_say("photo")
	Session.has_camera = true
	_main.photo.open(_main.camera)
	await _wait(1.0)
	_main.photo.call_group()
	await _wait(5.0)
	_main.photo.close()
	# the pieces are asked for by who walks: each stop stands still until they are there
	for spot: Vector2 in [Vector2(-24, 636), Vector2(-20, 812), FortPlan.AT + Vector2(0, 40), Expedition.PASSAGE]:
		_say("at %s" % spot.round())
		world.prepare(spot)
		_main._put_hero(world.ground_point(spot.x, spot.y) + Vector3.UP * 0.05, Vector3.BACK, true)
		await _wait(3.0)


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/cold/%s.jpg" % title, 0.92)


func _story(hero: HeroClass) -> void:
	_say("class screen")
	_main.screens.open(_main.class_screen.ask(hero, func(_hero: HeroClass) -> void: pass))
	await _wait(0.5)
	for other: HeroClass in Session.CLASSES:
		_main.player.become(other)
		await _wait(0.5)
	_main._begin_new(hero)
	_say("curtain field")
	await _opened()
	while _main._bars.bars > 0.0 or not _main.player.has_controls:
		await get_tree().process_frame
	await _moves()
	await _fight([Arena.THIEF, Arena.EMBER, Arena.CHAINER])
	await _screens()
	_say("curtain hall")
	_main._on_arrived()
	await _opened()
	await _moves()
	_say("curtain throne")
	_main._on_hall_passed()
	await _opened()
	_say("first king")
	_main.throne._call_king()
	await _wait(8.0)
	Session.campaign.fell(Campaign.FIRST_KING, 1)
	Session.campaign.see(&"crown_1")
	Session.campaign.light(Campaign.FIRST_KING)
	_say("curtain lobby")
	_main._on_passed()
	await _opened()
	for screen: GameScreen in [_main.forge_screen, _main.market_screen, _main.board_screen, _main.inventory_screen]:
		_say("lobby " + str((screen.get_script() as Script).resource_path.get_file()))
		_main.screens.open(screen)
		await _wait(0.6)
		_main.screens.close_all()
		await _wait(0.3)
	_say("curtain world")
	_main._go_hunting()
	await _opened()


func _kings() -> void:
	Session.campaign = Campaign.from_before()
	for king: StringName in [Campaign.FIRST_KING, Campaign.BISHOP, Campaign.JESTER]:
		Session.campaign.fell(king)
		Session.campaign.light(king)
	_main._begin(false)
	_say("curtain lobby")
	await _opened()
	_main._go_to_thrones()
	_say("curtain thrones")
	await _opened()
	_main._go_to_rematch(Campaign.BISHOP)
	_say("curtain bishop")
	await _opened()
	await _moves()
	await _king(func() -> Enemy: return _main.bishop_fight.bishop)
	_main._go_home()
	_say("curtain back")
	await _opened()
	_main._go_to_rematch(Campaign.JESTER)
	_say("curtain circus")
	await _opened()
	await _moves()
	_main.circus._go_in()
	_say("curtain tent")
	await _opened()
	_say("call jester")
	_main.circus._call_king()
	await _wait(6.0)
	await _king(func() -> Enemy: return _main.circus.king)


## A long fight with both parts, and his fall.
func _king(who: Callable) -> void:
	_say("king first part")
	_main.player.global_position = who.call().global_position + Vector3(0.0, 0.1, 5.0)
	await _wait(14.0)
	var king: Enemy = who.call()
	_say("king second part")
	king.hurtbox.take(Hit.new(int(king.health.health * 0.6), Vector3.FORWARD, 1.0))
	await _wait(14.0)
	_say("king falls")
	if is_instance_valid(king):
		king.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
	await _wait(5.0)
