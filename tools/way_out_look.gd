extends Node
## The way out of the game, in pictures: the portal of the square, the arrival, the gate, the missions on the small map, and the way back.
## Nothing is saved. Usage: godot --path . --windowed --position 6000,200 --resolution 1920x1080 -s res://tools/play.gd -- way_out_look <tag> --film
## Pictures: build/captures/way_<tag>_<name>.jpg

var _main: Main
var _tag: String


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(80.0).timeout.connect(get_tree().quit)
	_tag = OS.get_cmdline_user_args()[1]
	Session.store.folder = "user://look_saves"
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.5)
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.campaign.light(Campaign.FIRST_KING)
	_main._begin()
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving and not _main._curtain.visible)
	await _wait(5.0)
	var from: int = Time.get_ticks_msec()
	_main._go_hunting()
	await _until(func() -> bool: return not _main._is_moving)
	print("from the portal to the open world: %.2f s" % ((Time.get_ticks_msec() - from) / 1000.0))
	await _wait(3.0)
	await _shot("arrival")
	var world: OpenWorld = _main.field
	_main.player.respawn(world.ground_point(Expedition.GATE.x - 1.0, Expedition.GATE.y + 3.6))
	_main.camera_rig.look_to_open(Vector3.FORWARD, Main.FIELD_PITCH)
	await _wait(1.0)
	await _shot("gate")
	world.prepare(Vector2(-20, 760))
	_main.player.respawn(world.ground_point(-20.0, 763.0))
	_main.player.health.setup(1000000)
	_main.camera_rig.look_to_open(Vector3.BACK, Main.FIELD_PITCH)
	await _wait(1.5)
	await _shot("road")
	_main.player.respawn(world.ground_point(-20.0, 772.0))
	await _wait(1.0)
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		(enemy as Enemy).hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
	await _wait(2.0)
	await _shot("done")
	from = Time.get_ticks_msec()
	_main._go_home()
	await _until(func() -> bool: return not _main._is_moving)
	print("back to the square: %.2f s" % ((Time.get_ticks_msec() - from) / 1000.0))
	await _wait(1.0)
	await _shot("home")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/way_%s_%s.jpg" % [_tag, title], 0.88)
