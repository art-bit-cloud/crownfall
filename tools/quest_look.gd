extends Node
## Pictures of the quests of the bishop: the board, the four places, his terrace and the crown. Nothing is saved.
## Usage: tools/small.sh -s res://tools/play.gd -- quest_look <tag> --film
## Pictures: build/captures/quest_<tag>_<name>.jpg

var _main: Main
var _tag: String


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_fps = 30
	get_tree().create_timer(170.0).timeout.connect(get_tree().quit)
	_tag = OS.get_cmdline_user_args()[1]
	Session.store.folder = "user://look_saves"
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.5)
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.campaign.light(Campaign.FIRST_KING)
	Session.level = 5
	_main._begin()
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving and not _main._curtain.visible)
	Session.quest.done = 1
	_main.player.respawn(_main.square.spot_point(&"board"))
	await _wait(1.0)
	_main._use_spot()
	await _wait(1.6)
	await _shot("board")
	_main.screens.close_all()
	Session.quest.done = 0
	for step: Array in [[0, 4, "bells", 3.6], [1, 8, "candles", 3.0], [2, 0, "wax", 5.0], [3, 9, "guard", 3.2]]:
		Session.quest.step = QuestLine.index_of(StringName(step[2]))
		_main._go_hunting()
		await _until(func() -> bool: return not _main._is_moving)
		var home: Vector2 = Expedition.PACKS[step[1]][0]
		_main.field.prepare(home)
		_main.player.respawn(_main.field.ground_point(home.x - 5.5, home.y) + Vector3.UP * 0.1)
		_main.player.health.setup(10000000)
		_main.camera_rig.look_to_open(Vector3.RIGHT, -14.0)
		if step[2] == "wax":
			await _wait(1.0)
			(_main.expedition.sites[0] as PilgrimSite)._gone = 800
		await _wait(step[3])
		await _shot(step[2])
		if step[2] == "guard":
			for foe: Enemy in _main.expedition.sites[9].foes:
				foe.perish()
			await _wait(2.5)
			var way: Vector2 = Expedition.PASSAGE + Vector2(0.0, -9.0)
			_main.player.respawn(_main.field.ground_point(way.x, way.y) + Vector3.UP * 0.1)
			_main.camera_rig.look_to_open(Vector3.BACK, Main.FIELD_PITCH)
			await _wait(1.2)
			await _shot("passage")
			_main._go_to_bishop()
		else:
			_main._go_home()
		await _until(func() -> bool: return not _main._is_moving)
	_main.player.health.setup(10000000)
	await _shot("valley")
	_main.bishop_fight.bishop.is_awake = true
	await _wait(3.5)
	await _shot("bishop")
	_main.bishop_fight.bishop.health.damage(10000000)
	await _wait(2.5)
	await _shot("fallen")
	_main.camera_rig.look_to(Vector3.BACK, -14.0)
	await _wait(0.5)
	await _shot("way_back")
	_main._go_home()
	await _until(func() -> bool: return Campaign.BISHOP in Session.campaign.crown)
	await _wait(1.4)
	await _shot("crown")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/quest_%s_%s.jpg" % [_tag, title], 0.9)
