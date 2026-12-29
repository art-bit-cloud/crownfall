extends Node
## Pictures of the opening at some seconds, as the player sees it, or of the talk with "talk".
## With "film:20-49" the time runs from one second to the other, for --write-movie; the frames where it starts and ends are printed.
## With "bench:21" the frames of the two seconds from there are measured instead.
## A tag that begins with the name of a class (fighter_a) shows that class.
## Usage: godot --path . --windowed --resolution 1600x900 -s res://tools/play.gd -- opening_shots <tag> 3.5 8 21 ... [free:x,y,z>x,y,z,fov]

const FOLDER: String = "user://film_saves"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	for i: int in 30:
		await get_tree().process_frame
	var hero: HeroClass = Session.CLASSES[0]
	for one: HeroClass in Session.CLASSES:
		if args[1].begins_with(one.id):
			hero = one
	main._ask_new_game()
	main._on_new_name("Arthur", BodyLook.new(), hero)
	while main.opening == null or not main.opening._is_running:
		await get_tree().process_frame
	var free: Camera3D = Camera3D.new()
	main.field.add_child(free)
	var number: int = 0
	for i: int in range(2, args.size()):
		if args[i].begins_with("free:"):
			var ends: PackedStringArray = args[i].trim_prefix("free:").split(">")
			var a: PackedFloat64Array = ends[0].split_floats(",")
			var b: PackedFloat64Array = ends[1].split_floats(",")
			free.fov = b[3]
			free.look_at_from_position(main.field.to_global(Vector3(a[0], a[1], a[2])), main.field.to_global(Vector3(b[0], b[1], b[2])))
			free.make_current()
			continue
		if args[i].begins_with("film:"):
			var ends: PackedFloat64Array = args[i].trim_prefix("film:").split_floats("-")
			main.opening.jump(ends[0])
			print("FILM from ", Engine.get_frames_drawn())
			while main.opening.clock < ends[1] and not main.opening.is_done:
				await get_tree().process_frame
			print("FILM to ", Engine.get_frames_drawn())
			continue
		if args[i].begins_with("bench:"):
			await _bench(main, float(args[i].trim_prefix("bench:")))
			continue
		main.opening.jump(float(args[i]) - 0.35)
		while main.opening.clock < float(args[i]) and not main.opening.is_done:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("res://build/captures/open_%s_%d.jpg" % [args[1], number], 0.92)
		number += 1
	get_tree().quit()


func _bench(main: Main, from: float) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main.opening.jump(from)
	for i: int in 20:
		await get_tree().process_frame
	var times: PackedFloat32Array = []
	var last: int = Time.get_ticks_usec()
	while main.opening.clock < from + 2.0:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	var count: int = times.size()
	print("BENCH %.0f s, quality %d, %s: median %.2f ms, p99 %.2f ms, worst %.2f ms, %d draw calls, %.1f M triangles" % [from, Settings.graphics_quality, get_tree().root.size, times[count / 2], times[count * 99 / 100], times[-1], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0])
