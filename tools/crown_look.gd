extends Node
## The scene of the crown and of the crows, from the dungeon's end. Usage: tools/small.sh -s res://tools/play.gd -- crown_look <tag> [film]

const FOLDER: String = "user://crown_saves"
const MOMENTS: Array[float] = [2.6, 5.4, 7.2, 8.4, 9.8, 12.2, 14.4, 15.8, 17.6, 19.8, 21.0, 22.8, 24.6]


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(95.0).timeout.connect(func() -> void: print("CROWN_FAIL time"); get_tree().quit(1))
	var words: PackedStringArray = OS.get_cmdline_user_args()
	Session.store.folder = FOLDER
	DirAccess.make_dir_recursive_absolute(FOLDER)
	Session.reset()
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.campaign.go_to(&"hunt")
	Session.store.write(Session.to_data())
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(1.0).timeout
	main._continue()
	while main.crown_scene == null or not main.crown_scene.is_running:
		await get_tree().process_frame
	print("CROWN_START frame %d" % Engine.get_frames_drawn())
	var story: CrownScene = main.crown_scene
	var slowest: float = 0.0
	for moment: float in MOMENTS:
		while is_instance_valid(story) and not story.is_done and story.clock < moment:
			await get_tree().process_frame
			slowest = maxf(slowest, get_process_delta_time())
		if not words.has("film"):
			await _shoot("%s_%04.1f" % [words[1], moment])
	while is_instance_valid(story):
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	if not words.has("film"):
		await _shoot(words[1] + "_end")
	print("CROWN_OK slowest %.0f ms, controls %s, crown %s" % [slowest * 1000.0, main.player.has_controls, Session.campaign.crown])
	Session.finish_saving()
	get_tree().quit()


func _shoot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/crown_%s.jpg" % title, 0.9)
