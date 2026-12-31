extends Node
## The time between two contracts of the bishop: the board that waits, the board when it comes, and the list in the open world. Nothing is saved.
## Usage: tools/small.sh -s res://tools/play.gd -- quest_rest --film
## Pictures: build/captures/rest_<name>.jpg

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_fps = 30
	get_tree().create_timer(75.0).timeout.connect(get_tree().quit)
	Session.store.folder = "user://look_saves"
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.5)
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign = Campaign.from_before()
	Session.level = 5
	_main._begin()
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving and not _main._curtain.visible)
	Session.quest.done = 3
	Session.claim_quest()
	_main.player.respawn(_main.square.spot_point(&"board"))
	await _wait(1.0)
	_main._use_spot()
	await _wait(2.0)
	await _shot("board")
	Session.quest.rest = 0.5
	await _wait(1.5)
	await _shot("board_came")
	_main.screens.close_all()
	Session.quest.rest = 200.0
	_main._go_hunting()
	await _until(func() -> bool: return not _main._is_moving)
	await _wait(3.0)
	await _shot("list")
	Session.quest.rest = 0.2
	await _wait(1.2)
	await _shot("came")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/rest_%s.jpg" % title, 0.9)
