extends Node
## Pictures of the small map and of the large one, with the first pack awake.
## Usage: tools/small.sh -s res://tools/play.gd -- map_look <tag> --mundo --film

const VIEWS: Dictionary[String, Array] = {"camp": [Vector2(-30, 626), Vector2(-20, 645)], "road": [Vector2(-20, 772), Vector2(-20, 790)], "ruin": [Vector2(20, 838), Vector2(40, 862)]}


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(140.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var tag: String = OS.get_cmdline_user_args()[1]
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	# the pictures are prepared behind the curtain
	while main._curtain.visible:
		await get_tree().process_frame
	var world: OpenWorld = main.field
	world.weather.is_held = true
	# he came by the road
	for z: int in range(500, 830, 20):
		main.expedition.map._middle = Vector2(-5.0, z)
		main.expedition.map._look_around()
	for view: String in VIEWS:
		var from: Vector2 = VIEWS[view][0]
		var ahead: Vector2 = (VIEWS[view][1] - from).normalized()
		world.prepare(from)
		main._put_hero(world.ground_point(from.x, from.y) + Vector3.UP * 0.05, Vector3(ahead.x, 0.0, ahead.y), false)
		main.camera.make_current()
		for i: int in 80:
			await get_tree().process_frame
		await _shoot(tag, view)
	await _weigh(main.expedition.map)
	main.screens.open(main.map_screen.show_map(main.expedition.map))
	for i: int in 30:
		await get_tree().process_frame
	await _shoot(tag, "large")
	print("MAP_LOOK done")
	get_tree().quit()


## What the small map costs: the same view with it and without it, in turns.
func _weigh(map: MiniMap) -> void:
	var root: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(root, true)
	var sums: Array[float] = [0.0, 0.0]
	for turn: int in 6:
		map.visible = turn % 2 == 0
		for i: int in 90:
			await get_tree().process_frame
			if i >= 30:
				sums[turn % 2] += RenderingServer.viewport_get_measured_render_time_gpu(root) / 180.0
	map.show()
	print("MAP_LOOK gpu with %.2f ms, without %.2f ms, window %s" % [sums[0], sums[1], get_window().size])


func _shoot(tag: String, title: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	picture.save_png("res://build/captures/map_%s_%s.png" % [tag, title])
	# the corner, larger
	var part: Vector2i = Vector2i(Vector2(picture.get_size()) * Vector2(0.23, 0.36))
	var corner: Image = picture.get_region(Rect2i(Vector2i(picture.get_width() - part.x, 0), part))
	corner.resize(part.x * 2, part.y * 2, Image.INTERPOLATE_LANCZOS)
	corner.save_png("res://build/captures/map_%s_%s_near.png" % [tag, title])
