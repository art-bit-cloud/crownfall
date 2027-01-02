extends Node
## Pictures of what happens between the contracts of the bishop: the church, the inquisitor, the catacombs and the bells. Nothing is saved.
## Usage: tools/small.sh -s res://tools/play.gd -- chapter_two --film [church hunter catacomb bells board]
## Pictures: build/captures/two_<name>.jpg

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	Session.store.folder = "user://look_two"
	var wanted: PackedStringArray = OS.get_cmdline_user_args().slice(2)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.5)
	while _main._curtain.visible:
		await get_tree().process_frame
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign = Campaign.from_before()
	Session.level = 8
	ResourceLoader.load_threaded_request(_main._square_scene())
	for name_of: String in ["church", "hunter", "catacomb", "bells", "board"]:
		if wanted.is_empty() or wanted.has(name_of):
			await call("_" + name_of)
	get_tree().quit()


func _enter(quest: StringName, at: Vector2, way: Vector3, pitch: float = -9.0) -> void:
	Session.quest = QuestLine.from_data({"step": String(quest)})
	if _main.expedition == null and not _main.is_in_square:
		_main._begin(false, false, WorldFires.FIRES[0] + Vector2(2.6, 1.6))
	else:
		if _main.is_in_square:
			_main._leave_square()
		else:
			_main._leave_field()
			await _wait(0.3)
		_main._enter_world(true)
	await _ready_to_play()
	await _wait(0.3)
	_main.player.health.setup(10000000)
	_put(at, way, pitch)


func _put(at: Vector2, way: Vector3, pitch: float = -9.0) -> void:
	_main.field.prepare(at)
	_main.player.respawn(_main.field.ground_point(at.x, at.y) + Vector3.UP * 0.1)
	_main.player.health.setup(10000000)
	_main.expedition.arrive(at)
	_main.camera_rig.look_to_open(way, pitch)


func _church() -> void:
	await _enter(&"bells", Church.AT + Vector2(26.0, 4.0), Vector3.LEFT)
	await _wait(1.0)
	await _shot("church_quiet")
	Session.quest.done = 3
	_main.expedition._call_event()
	_put(Church.AT + Vector2(20.0, 3.0), Vector3.LEFT)
	await _wait(3.2)
	await _shot("church_fire")
	_put(Church.AT + Vector2(9.5, 0.0), Vector3.LEFT)
	await _wait(2.0)
	await _shot("church_near")
	var site: ChurchSite = _main.expedition.event
	site._save()
	await _wait(1.0)
	_put(Church.AT + Vector2(18.0, 2.0), Vector3.LEFT)
	await _wait(3.0)
	await _shot("church_saved")


func _hunter() -> void:
	for meeting: int in 3:
		await _enter(&"inquisitor", Vector2(-14.0, 745.0), Vector3.BACK)
		Session.quest.done = meeting
		_main.player.has_controls = true
		await _wait(0.5)
		(_main.expedition.event as HunterSite)._left = 3
		await _wait(3.4 if meeting < 2 else 5.0)
		var body: Enemy = (_main.expedition.event as HunterSite).hunter
		print("hunter %s life %s" % [body, body.health.health if body != null else -1])
		await _shot("hunter_%d" % (meeting + 1))
		if meeting == 0 and body != null:
			body.health.damage(body.health.health)
			await _wait(0.5)
			print("after: done %d awake %s" % [Session.quest.done, _main.expedition.event.is_awake])
			await _shot("hunter_leaves")


func _catacomb() -> void:
	await _enter(&"wax", Expedition.CATACOMB + Vector2(0.0, -12.0), Vector3.BACK)
	Session.quest.done = 1
	_main.expedition._call_event()
	await _wait(1.6)
	await _shot("descent")
	_main._go_to_catacomb()
	await _ready_to_play()
	await _wait(0.8)
	await _shot("cata_enter")
	await _wait(2.5)
	await _shot("cata_enter_2")
	var walk: CatacombWalk = _main.catacomb_walk
	for room: int in 3:
		_main.player.respawn(_main.catacomb.to_global(Vector3(0.0, 0.1, Catacomb.ROOMS[room].x + 8.4)))
		_main.player.health.setup(10000000)
		_main.camera_rig.look_to_open(Vector3.FORWARD, CatacombWalk.VIEW)
		await _wait(3.4 if room != 1 else 4.4)
		await _shot("cata_%d" % (room + 1))
		walk.site._finish()
		for foe: Node in get_tree().get_nodes_in_group(&"enemies"):
			(foe as Enemy).perish()
		await _wait(0.6)
	_main.player.respawn(_main.catacomb.to_global(Catacomb.CHEST + Vector3(-2.0, 0.1, 9.0)))
	_main.camera_rig.look_to_open(Vector3.FORWARD, CatacombWalk.VIEW)
	await _wait(1.0)
	await _shot("cata_end")
	print("won %s quest %s done %s" % [walk.is_won, Session.quest.id(), Session.quest.is_done()])
	_main._go_home()
	await _ready_to_play()
	print("home %s, catacomb %s" % [_main.is_in_square, _main.catacomb])


func _bells() -> void:
	await _enter(&"guard", Expedition.PACKS[9][0] + Vector2(3.0, -3.0), Vector3.BACK)
	# his pack is down, as when the hero beats it
	(_main.expedition.sites[9] as QuestSite)._finish()
	_main.arena.clear_enemies()
	for i: int in 4:
		await _wait([1.9, 2.6, 2.6, 1.6][i])
		await _shot("bells_%d" % (i + 1))
	await _wait(4.0)
	print("after the bells: controls %s, moving %s" % [_main.player.has_controls, _main._is_moving])
	await _shot("bells_after")


func _board() -> void:
	Session.quest = QuestLine.from_data({"step": "church", "done": 1})
	if not _main.is_in_square:
		if _main.expedition != null:
			_main._go_home()
		else:
			_main._begin()
		await _wait(0.2)
		await _ready_to_play()
	_main.player.respawn(_main.square.spot_point(&"board"))
	await _wait(1.0)
	_main._use_spot()
	await _wait(1.6)
	await _shot("board")
	_main.screens.close_all()


func _ready_to_play() -> void:
	await _wait(1.3)
	while _main._is_moving or _main._curtain.visible or not (_main.is_in_square or _main.expedition != null or _main.catacomb != null):
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/two_%s.jpg" % title, 0.9)
