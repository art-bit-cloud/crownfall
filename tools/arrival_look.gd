extends Node
## The arrival at the castle alone. Pictures of chosen seconds, or the whole scene for a film.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1920x1080 -s res://tools/play.gd -- arrival_look <tag> [class] [film | fight | skip]
## film: with --write-movie and --fixed-fps 60. fight: goes on until the guard falls and the hero enters.

const FOLDER: String = "user://journey_saves"
const MOMENTS: Array[float] = [13.0, 14.0, 15.0, 15.8, 15.95, 16.3, 16.8, 17.3, 17.9, 18.4, 19.0, 19.6, 20.5, 21.6, 22.4, 23.1]

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	for action: StringName in InputMap.get_actions():
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
	Settings.set_process_input(false)
	get_tree().create_timer(300.0).timeout.connect(func() -> void: print("ARRIVAL_FAIL time"); get_tree().quit(1))
	var words: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main._begin_new(Session.find_class(words[2] if words.size() > 2 else "warrior"), BodyLook.new())
	while _main.journey == null or _main._curtain.visible:
		await get_tree().process_frame
	_main.is_playing = false
	_main._update_mouse()
	var story: Arrival = _main.journey.arrival
	_main.player.respawn(story._ground(0.0, Arrival.HERO_FROM + 3.0))
	_main.camera_rig.look_to(-story._castle.global_basis.z, Main.FIELD_PITCH)
	await get_tree().create_timer(0.4).timeout
	Input.action_press(&"move_forward")
	while not story.is_running:
		await get_tree().process_frame
	Input.action_release(&"move_forward")
	print("ARRIVAL_START frame %d" % Engine.get_frames_drawn())
	if words.has("skip"):
		await get_tree().create_timer(3.0).timeout
		story.skip()
	for i: int in MOMENTS.size():
		while story.clock < MOMENTS[i] and not story.is_done:
			await get_tree().process_frame
		if story.is_done:
			break
		if not words.has("film"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://build/captures/arrival_%s_%d.jpg" % [words[1], i], 0.92)
	while not story.is_done:
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/arrival_%s_end.jpg" % words[1], 0.92)
	print("ARRIVAL_END frame %d, controls %s, armed %s, guard %s, hero %s" % [Engine.get_frames_drawn(), _main.player.has_controls, _main.player.is_armed, story.guard.global_position - _main.player.global_position, _main.player.state])
	if words.has("fight") or words.has("film"):
		var from: int = Time.get_ticks_msec()
		var blows: Array[StringName] = [&"attack", &"attack", &"spin", &"attack", &"skill_2", &"attack", &"skill_3", &"skill_4"]
		var falls: int = 0
		for i: int in 26 if words.has("film") else 400:
			if story.is_beaten():
				break
			if words.has("quick") and i == 10:
				story.guard.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
			if _main.player.is_dead():
				falls += 1
				while _main.player.is_dead():
					await get_tree().process_frame
			var way: Vector3 = story.guard.global_position - _main.player.global_position
			_main.camera_rig.look_to(Vector3(way.x, 0.0, way.z).normalized(), Main.FIELD_PITCH)
			if way.length() > 3.0:
				Input.action_press(&"move_forward")
				await get_tree().create_timer(0.3).timeout
				Input.action_release(&"move_forward")
				continue
			Input.action_press(blows[i % blows.size()])
			await get_tree().create_timer(0.1).timeout
			Input.action_release(blows[i % blows.size()])
			await get_tree().create_timer(0.55).timeout
		print("ARRIVAL_FIGHT beaten %s in %.1f s, %d falls" % [story.is_beaten(), (Time.get_ticks_msec() - from) / 1000.0, falls])
		if words.has("film"):
			get_tree().quit()
			return
		await get_tree().create_timer(4.6).timeout
		_main.player.respawn(story._ground(0.0, 30.0))
		_main.camera_rig.look_to(-story._castle.global_basis.z, Main.FIELD_PITCH)
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/arrival_%s_open.jpg" % words[1], 0.92)
		for i: int in 600:
			Input.action_press(&"move_forward")
			await get_tree().process_frame
			if _main.is_in_square:
				break
		Input.action_release(&"move_forward")
		print("ARRIVAL_SQUARE %s" % _main.is_in_square)
	get_tree().quit()
