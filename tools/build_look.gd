extends Node
## Pictures of a fire of the open world and of the screen where the points of the levels are spent.
## Usage: tools/small.sh -s res://tools/play.gd -- build_look --mundo. Pictures go to build/captures/build_*.png.

var _main: Main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.is_saving = false
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	add_child(_main)
	_run()


func _run() -> void:
	Session.level = 14
	Session.xp = roundi(Formulas.xp_to_next(14) * 1.24)
	Session.gold = 1240
	Session.build.points.assign([12, 14, 4, 9])
	for told: Signal in [Session.stats_changed, Session.xp_changed, Session.gold_changed]:
		told.emit()
	await _ticks(120)
	var world: OpenWorld = _main.field
	var fire: Vector2 = WorldFires.FIRES[3]
	world.prepare(fire)
	_main.player.respawn(world.ground_point(fire.x - 0.6, fire.y - 4.0) + Vector3.UP * 0.1)
	await _ticks(200)
	await _shot("1_fogueira")
	var lens: Camera3D = Camera3D.new()
	lens.fov = 50.0
	add_child(lens)
	_main.player.respawn(world.ground_point(fire.x + 2.6, fire.y + 1.6) + Vector3.UP * 0.1)
	lens.global_position = world.ground_point(fire.x + 1.2, fire.y - 5.2) + Vector3.UP * 1.9
	lens.look_at(world.ground_point(fire.x + 0.3, fire.y) + Vector3.UP * 0.75)
	lens.make_current()
	_main.hud.hide()
	await _ticks(60)
	await _shot("4_perto")
	_main.hud.show()
	lens.queue_free()
	_main.expedition.rest()
	_main.screens.open(_main.build_screen)
	await _ticks(40)
	await _shot("2_pontos")
	_main.screens.close_all()
	var all: Image = Image.create(1600, 1800, false, Image.FORMAT_RGB8)
	for i: int in WorldFires.FIRES.size():
		var place: Vector2 = WorldFires.FIRES[i]
		world.prepare(place)
		_main.player.respawn(world.ground_point(place.x - 1.6, place.y - 5.0) + Vector3.UP * 0.1)
		await _ticks(45)
		await RenderingServer.frame_post_draw
		var picture: Image = get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(800, 450)
		all.blit_rect(picture, Rect2i(0, 0, 800, 450), Vector2i(i % 2 * 800, i / 2 * 450))
	all.save_png("res://build/captures/build_3_oito.png")
	get_tree().quit()


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/build_%s.png" % title)


func _ticks(amount: int) -> void:
	for i: int in amount:
		await get_tree().physics_frame
