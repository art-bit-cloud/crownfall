extends Node
## The wings in a fight, as the camera of the game sees them, and what they cost to the graphics card: with none, calm and awake.
## The window is small and the picture is made with 1920 x 1080 points.
## It is day in the open world.
## Usage: tools/film.sh -- wings_fight [class] --mundo --film     Pictures: build/captures/wings_fight_<wings>_<state>.jpg

const FRAMES: int = 150

var _main: Main


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	get_tree().create_timer(120.0).timeout.connect(get_tree().quit.bind(1))
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	get_window().unfocusable = true
	Settings.set_process_input(false)
	var found: Array = Session.CLASSES.filter(func(one: HeroClass) -> bool: return args.has(String(one.id)))
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _frames(2)
	if not found.is_empty():
		Session.choose(found[0])
	var world: OpenWorld = _main.field
	_main.expedition.beaten.fill(true)
	world.prepare(Vector2(-3.0, 545.0))
	_main._put_hero(world.ground_point(-3.0, 545.0) + Vector3.UP * 0.05, Vector3(-0.42, 0.0, 0.91).normalized(), true)
	var hero: Player = _main.player
	var root: Viewport = get_tree().root
	root.scaling_3d_scale = 1920.0 / root.get_visible_rect().size.x if root.get_visible_rect().size.x < 1900.0 else 2.0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await _frames(60)
	for i: int in 4:
		var enemy: Enemy = Arena.THIEF.instantiate()
		enemy.setup(hero, _main.arena.director, _main.arena.effects, 1.0, 1.0)
		var side: Vector3 = Vector3(-0.91, 0.0, -0.42)
		var spot: Vector3 = Vector3(-3.0, 0.0, 545.0) + Vector3(-0.42, 0.0, 0.91) * (2.4 + 1.6 * (i % 2)) + side * (1.5 * i - 2.2)
		_main.arena.add_child(enemy)
		enemy.global_position = world.ground_point(spot.x, spot.z)
		enemy.reset_physics_interpolation()
		# he would rise from the ground by himself, but he stands still here
		enemy.visual.position.y = 0.0
		enemy.look_at(Vector3(hero.global_position.x, enemy.global_position.y, hero.global_position.z))
		enemy.set_physics_process(false)
		enemy.health.setup(100000000)
	await _frames(30)
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		print("ENEMY ", enemy.name, " ", (enemy as Node3D).global_position - hero.global_position, " seen ", (enemy as Node3D).is_visible_in_tree())
	while _main._curtain.visible:
		await get_tree().process_frame
	await _frames(60)
	await _measure("none", "still")
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		Session.wear_wings(pair)
		await _frames(60)
		await _measure(pair.id, "calm")
		hero.wing_powers.charge = WingPowers.BLOWS
		hero.wing_powers.landed(true)
		await _frames(50)
		await _measure(pair.id, "awake")
		hero.wing_powers.awake_ticks = WingPowers.AWAKE_TICKS
		Input.action_press(&"attack")
		await _frames(2)
		Input.action_release(&"attack")
		await _frames(14)
		_take(pair.id, "blow")
		await _frames(50)
		hero.wing_powers.forget()
		# again after each pair: another program may weigh on the card in the middle
		Session.wear_wings(null)
		await _frames(60)
		await _measure("none", "after_" + String(pair.id))
	get_tree().quit()


func _measure(wings: StringName, state: String) -> void:
	var rid: RID = get_tree().root.get_viewport_rid()
	var spent: Array[float] = []
	for i: int in FRAMES:
		await get_tree().process_frame
		spent.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	spent.sort()
	print("COST %s %s: gpu %.2f ms, worst %.2f ms" % [wings, state, spent[FRAMES / 2], spent[int(FRAMES * 0.98)]])
	_take(wings, state)


func _take(wings: StringName, state: String) -> void:
	get_tree().root.get_texture().get_image().save_jpg("res://build/captures/wings_fight_%s_%s.jpg" % [wings, state], 0.9)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
