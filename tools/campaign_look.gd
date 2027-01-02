extends Node
## The campaign as the player sees it: the goal in the lobby, the relic of the merchant, the world that goes up with the hero, and a saved
## match that goes on from the last fire. Saves apart. It also says in words what it finds.
## Usage: tools/small.sh -s res://tools/play.gd -- campaign_look --film
## Pictures: build/captures/campaign_<name>.jpg

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(85.0).timeout.connect(get_tree().quit)
	Session.store.folder = "user://look_campaign"
	await _open()
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign = Campaign.from_before()
	_main._begin()
	await _ready_to_play()
	await _wait(1.5)
	await _shot("lobby")
	Session.level = 9
	Session.add_gold(4000)
	_main.player.respawn(_main.square.spot_point(&"merchant"))
	_main.camera_rig.look_to_open(-_main.square.spot_view(&"merchant"), Main.FIELD_PITCH)
	await _wait(1.0)
	_main._use_spot()
	await _wait(1.4)
	_main.market_screen.rows[4].grab_focus()
	_main.market_screen.rows[4].pressed.emit()
	await _wait(0.4)
	await _shot("relic")
	_main.screens.close_all()
	_main.player.respawn(_main.square.spot_point(&"forge"))
	_main.camera_rig.look_to_open(-_main.square.spot_view(&"forge"), Main.FIELD_PITCH)
	await _wait(1.0)
	_main._use_spot()
	await _wait(1.4)
	await _shot("forge")
	_main.screens.close_all()
	_main._go_hunting()
	await _ready_to_play()
	var world: OpenWorld = _main.field
	var fire: Vector2 = WorldFires.FIRES[0] + Vector2(2.6, 1.6)
	world.prepare(fire)
	_main.player.respawn(world.ground_point(fire.x, fire.y) + Vector3.UP * 0.1)
	await _wait(2.0)
	Session.add_xp(Formulas.xp_to_next(Session.level) - Session.xp)
	await _wait(0.7)
	await _shot("level_up")
	print("level %d, world %d, rest_at %s" % [Session.level, WorldLevel.now(), Session.campaign.rest_at])
	Session.save_now()
	Session.finish_saving()
	_main.queue_free()
	await _wait(0.6)
	await _open()
	_main._continue()
	await _ready_to_play()
	await _wait(1.5)
	await _shot("continued")
	var here: Vector3 = _main.field.to_local(_main.player.global_position)
	print("in the world: %s, %.1f m from the fire, level %d" % [_main.expedition != null, Vector2(here.x, here.z).distance_to(fire), Session.level])
	_main._go_home()
	await _ready_to_play()
	print("home: %s, rest_at %s" % [_main.is_in_square, Session.campaign.rest_at])
	get_tree().quit()


func _open() -> void:
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.8)


func _ready_to_play() -> void:
	await get_tree().process_frame
	while _main._is_moving or _main._curtain.visible or not (_main.is_in_square or _main.expedition != null):
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/campaign_%s.jpg" % title, 0.9)
