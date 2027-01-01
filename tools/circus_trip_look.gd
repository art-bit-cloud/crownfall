extends Node
## Pictures of the circus in the game: the dolls that get up in the street, the portal, the ambush in the dark and the fight.
## Usage: tools/film.sh -- circus_trip_look <tag> <portal|doll|ambush|fight|home|king|cannon> --film    They go to build/captures.

var _main: Main
var _tag: String


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	seed(4)
	Session.reset()
	Session.campaign = Campaign.from_before()
	Session.campaign.fell(Campaign.BISHOP)
	Session.campaign.light(Campaign.BISHOP)
	Session.quest.step = QuestLine.STEPS.size()
	Session.level = 14
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	get_tree().root.add_child(_main)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(5)
	match args[2]:
		"portal":
			_main.arena.ends_in_square = true
			ResourceLoader.load_threaded_request(_main._square_scene())
			_main._enter_square()
			_main.is_playing = true
			await _wait(60)
			_main._ask_hunting()
			for i: int in 20:
				await get_tree().process_frame
			await _shot("portal")
		"doll":
			await _enter()
			await _doll()
		"ambush":
			await _enter()
			_main.player.respawn(_main.circus.land.to_global(CircusKingdom.CAROUSEL + Vector3(9.0, 0.05, 1.0)))
			_look(Vector3(-0.5, 0.0, -1.0))
			await _wait(260)
			await _shot("ambush_1")
			for i: int in 5:
				await _wait(50)
				_look(Vector3(-0.5, 0.0, -1.0).rotated(Vector3.UP, 1.3 * (i + 1)))
				await _wait(6)
				await _shot("ambush_%d" % (i + 2))
		"king":
			await _enter()
			await _king_looks(_main.circus.land, _main.circus.land._king, [&"idle", &"hello", &"laugh"])
			await _main._pass_in_circus(_main.circus._go_in)
			_main.circus.tent.show_time = CircusTent.KING - 0.1
			await _wait(8)
			await _king_looks(_main.circus.tent, _main.circus.tent._king, [&"hello"])
		"cannon":
			await _enter()
			await _main._pass_in_circus(_main.circus._go_in)
			_main.circus.tent.skip_show()
			_main.player.respawn(_main.circus.tent.to_global(CircusTrip.FIGHTER))
			_main.circus._call_king()
			var king: JesterKing = _main.circus.king
			king._hello = 0
			king.rests = 100000
			await _wait(30)
			king.strike_with(load("res://data/attacks/jester_cannon.tres") as BossAttack)
			king.rests = 100000
			await _wait(66)
			_look(king.global_position - _main.player.global_position)
			for tick: int in [20, 30, 20, 4, 6, 6, 6, 20]:
				await _wait(tick)
				await _shot("cannon_%d" % king._state_ticks)
		"home":
			_main.arena.ends_in_square = true
			ResourceLoader.load_threaded_request(_main._square_scene())
			_main._enter_square()
			_main.is_playing = true
			await _wait(30)
			await _main._go_to_circus()
			await _shot("came")
			await _main._pass_in_circus(_main.circus._go_in)
			await _shot("came_in")
			_main.circus.tent.skip_show()
			_main.circus._call_king()
			await _wait(30)
			_main.circus.king.health.damage(_main.circus.king.health.max_health)
			await _wait(20)
			_main._go_home()
			while Campaign.JESTER not in Session.campaign.crown:
				await get_tree().physics_frame
			await _wait(70)
			await _shot("crown")
			await _wait(120)
			await _shot("crown_2")
			print("HOME crown ", Session.campaign.crown, " square ", _main.is_in_square, " gifts ", Session.gifts, " circus ", _main.circus)
		"fight":
			await _enter()
			await _main._pass_in_circus(_main.circus._go_in)
			await _shot("inside")
			_main.circus.tent.skip_show()
			_main.player.respawn(_main.circus.tent.to_global(CircusTrip.FIGHTER))
			_main.circus._call_king()
			await _wait(150)
			await _shot("fight")
			_main.circus.king.health.damage(_main.circus.king.health.max_health)
			await _wait(260)
			await _shot("won")
	get_tree().quit()


func _enter() -> void:
	_main.enter_circus()
	_main.player.health.setup(1000000)
	_main.player.has_controls = false
	await _wait(30)
	await _shot("street")


## From near, in the same light.
func _king_looks(place: CircusPlace, king: Node3D, clips: Array) -> void:
	var eye: Camera3D = Camera3D.new()
	eye.fov = 38.0
	add_child(eye)
	king.show()
	for clip: StringName in clips:
		place._king_does(king, clip)
		for i: int in 3:
			await _wait(34)
			king.show()
			var front: Vector3 = king.global_basis.z.normalized()
			eye.global_position = king.global_position + front.rotated(Vector3.UP, 0.4) * 5.0 + Vector3.UP * 1.6
			eye.look_at(king.global_position + Vector3.UP * 1.25)
			eye.make_current()
			await _shot("king_%s_%s_%d" % ["tent" if place is CircusTent else "town", clip, i])
	eye.queue_free()


func _doll() -> void:
	var doll: CircusDoll = _main.circus._dolls[0][0]
	var out: Vector3 = doll.get_facing()
	_main.player.respawn(doll.global_position + out * 4.5)
	_look(-out)
	await _wait(40)
	await _shot("sits")
	_look(out)
	for i: int in 9:
		await _wait(26)
		await _shot("back_%d" % i)
	_main.player.respawn(_main.player.global_position + out * 4.0)
	_look(-out)
	await _wait(30)
	await _shot("still")
	for i: int in 8:
		await _wait(34)
		await _shot("loose_%d" % i)


func _look(way: Vector3) -> void:
	_main.camera_rig.look_to(way.normalized(), CircusTrip.VIEW)
	_main.player.visual.rotation.y = ViewMath.facing_yaw(way.normalized())
	_main.player.has_controls = false


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/trip_%s_%s.jpg" % [_tag, name], 0.9)
