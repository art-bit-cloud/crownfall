extends Node
## Pictures of the first look at Midland, at the beginning of a new match.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1280x720 -s res://tools/play.gd -- midland_look <tag> [class] [film | skip]

const FOLDER: String = "user://midland_saves"
const MOMENTS: Array[float] = [1.2, 3.8, 5.0, 6.6, 9.8, 11.6, 12.8, 14.9]


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(80.0).timeout.connect(func() -> void: print("MIDLAND_FAIL time"); get_tree().quit(1))
	var words: PackedStringArray = OS.get_cmdline_user_args()
	Session.store.folder = FOLDER
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(1.0).timeout
	main._begin_new(Session.find_class(words[2] if words.size() > 2 else "warrior"), BodyLook.new())
	while main.journey == null or main.journey.intro == null or not main.journey.intro.is_running:
		await get_tree().process_frame
	print("MIDLAND_START frame %d" % Engine.get_frames_drawn())
	var intro: MidlandScene = main.journey.intro
	if words.has("skip"):
		await get_tree().create_timer(2.0).timeout
		intro.skip()
	for moment: float in MOMENTS:
		while is_instance_valid(intro) and not intro.is_done and intro.clock < moment:
			await get_tree().process_frame
		if words.has("film") or words.has("skip"):
			continue
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/midland_%s_%04.1f.jpg" % [words[1], moment], 0.9)
	while is_instance_valid(intro):
		await get_tree().process_frame
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/midland_%s_end.jpg" % words[1], 0.9)
	print("MIDLAND_OK controls %s, hud %s, seen %s, black %.1f" % [main.player.has_controls, main.hud.visible, Session.campaign.seen, main._bars.black])
	get_tree().quit()
