extends Node
## Only the second part of the crown, from the terrace of the bishop to the lobby. Nothing is saved.
## Usage: tools/small.sh -s res://tools/play.gd -- crown_second --film
## Pictures: build/captures/crown_second_<n>.jpg

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_fps = 30
	get_tree().create_timer(80.0).timeout.connect(get_tree().quit)
	Session.store.folder = "user://look_saves"
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().create_timer(0.5).timeout
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.campaign.light(Campaign.FIRST_KING)
	_main._begin()
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving and not _main._curtain.visible)
	_tell("lobby")
	_main._go_hunting()
	await _until(func() -> bool: return not _main._is_moving)
	Session.quest.step = QuestLine.index_of(&"bishop")
	_main._go_to_bishop()
	await _until(func() -> bool: return not _main._is_moving)
	Session.campaign.fell(Campaign.BISHOP)
	_main._go_home()
	await _until(func() -> bool: return Campaign.BISHOP in Session.campaign.crown)
	for i: int in 4:
		await get_tree().create_timer(0.9).timeout
		_tell(str(i))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/crown_second_%d.jpg" % i, 0.9)
	get_tree().quit()


func _tell(when: String) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	print("TELL %s hero %s eye %s far %s sees %s square %s shown %s curtain %s %s air %s" % [when, _main.player.global_position, eye.global_position, eye.far, -eye.global_basis.z,
			_main.square.global_position, _main.square.visible, _main._curtain.visible, _main._curtain.modulate.a, (_main.arena.get_node(^"WorldEnvironment") as WorldEnvironment).environment == _main.square.air()])


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame
