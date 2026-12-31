extends Node
## Pictures of the open world under each weather, and what each one costs to draw.
## Usage: tools/small.sh -s res://tools/play.gd -- weather_look <tag> --mundo --film [view=camp ...] [kind=2 ...]

const VIEWS: Dictionary[String, Array] = {"camp": [Vector2(-30, 626), Vector2(-20, 645)], "ford": [Vector2(9, 700), Vector2(12, 730)], "ruin": [Vector2(20, 838), Vector2(40, 862)], "entry": [Vector2(-3, 545), Vector2(-24, 590)]}


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(85.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var world: OpenWorld = main.field
	main.expedition.beaten.fill(true)
	main.is_playing = false
	main._update_mouse()
	world.weather.is_held = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var views: Array = _asked(words, "view=")
	var kinds: Array = _asked(words, "kind=")
	for view: String in VIEWS:
		if not views.is_empty() and not view in views:
			continue
		var from: Vector2 = VIEWS[view][0]
		var ahead: Vector2 = (VIEWS[view][1] - from).normalized()
		world.prepare(from)
		main._put_hero(world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3(ahead.x, 0.0, ahead.y), false)
		main.camera.make_current()
		for kind: int in Weather.NAMES.size():
			if not kinds.is_empty() and not str(kind) in kinds:
				continue
			world.weather.be(kind)
			world._deep = -1.0
			world.weather._next_bolt = 1000.0
			for i: int in 70:
				await get_tree().process_frame
			var card: float = 0.0
			for i: int in 40:
				await get_tree().process_frame
				card += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) / 40.0
			print("WEATHER %s %s %.2f ms" % [view, Weather.NAMES[kind], card])
			await _shoot(words[1], view, Weather.NAMES[kind])
			if kind == Weather.Kind.STORM:
				world.weather._chance.seed = 5
				world.weather.strike()
				print("BOLT ", get_viewport().get_camera_3d().unproject_position(world.weather._bolt.global_position + Vector3.UP * 100.0))
				while world.weather.flash < 0.9:
					await get_tree().process_frame
				await _shoot(words[1], view, "raio")
	print("WEATHER_LOOK done")
	get_tree().quit()


func _shoot(tag: String, view: String, title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/weather_%s_%s_%s.jpg" % [tag, view, title], 0.92)


func _asked(words: PackedStringArray, start: String) -> Array:
	return Array(words).filter(func(word: String) -> bool: return word.begins_with(start)).map(func(word: String) -> String: return word.trim_prefix(start))
