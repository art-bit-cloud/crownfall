extends Node
## The title as the player sees it, with a saved match of its own. The saves of the player are never touched.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1920x1080 -s res://tools/play.gd -- title_look <tag> [class] [bench | film]
## film: with --write-movie and --fixed-fps 60, ten seconds.

const FOLDER: String = "user://title_saves"


func _ready() -> void:
	get_tree().create_timer(120.0).timeout.connect(get_tree().quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	Session.choose(Session.find_class(words[2] if words.size() > 2 else "warrior"))
	Session.level = 6
	Session.is_saving = true
	Session.save_now()
	Session.is_saving = false
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().create_timer(2.5).timeout
	main.main_menu.word(&"NEW_GAME").grab_focus()
	await get_tree().create_timer(1.0).timeout
	if words.has("bench"):
		var times: PackedFloat32Array = []
		var before: int = Time.get_ticks_usec()
		for i: int in 900:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			times.append((now - before) / 1000.0)
			before = now
		times.sort()
		var sum: float = 0.0
		for time: float in times:
			sum += time
		print("TITLE_BENCH mean %.2f ms, 95%% %.2f ms, worst %.2f ms, triangles %d, draws %d" % [sum / times.size(), times[855], times[899], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	elif words.has("film"):
		await get_tree().create_timer(10.0).timeout
	get_viewport().get_texture().get_image().save_png("res://build/captures/title_%s.png" % words[1])
	get_tree().quit()
