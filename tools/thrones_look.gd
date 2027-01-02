extends Node
## The Room of the Seven Thrones in the real game, from the crown of the lobby to the rematches, with pictures and the time of each frame.
## Usage: tools/small.sh -s res://tools/play.gd -- thrones_look [room] [king_1] [king_2] [king_3]
## Without words, everything. Pictures: build/captures/thrones_<view>.jpg. It uses a save of its own.

const FOLDER: String = "user://look_thrones"

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(95.0).timeout.connect(get_tree().quit)
	var words: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	Session.level = 12
	Session.campaign = Campaign.from_before()
	Session.campaign.fell(Campaign.BISHOP)
	Session.campaign.light(Campaign.BISHOP)
	if words.has("king_3"):
		Session.campaign.fell(Campaign.JESTER)
		Session.campaign.light(Campaign.JESTER)
	Session.quest.step = QuestLine.STEPS.size()
	Session.store.write(Session.to_data())
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await get_tree().create_timer(1.0).timeout
	_main._continue()
	await _free()
	_main.player.respawn(_main.square.spot_point(&"crown"))
	_main.camera_rig.look_to(Vector3.FORWARD, -9.0)
	if words.is_empty() or words.has("room"):
		await _weigh("lobby")
		await _shot("0_lobby")
	var from: int = Time.get_ticks_msec()
	_main._go_to_thrones()
	await _free()
	print("THRONES opened in %d ms" % (Time.get_ticks_msec() - from))
	if words.is_empty() or words.has("room"):
		await _shot("1_enter")
		await _weigh("thrones")
		for king: int in 7:
			_stand(king)
			await _shot("2_near_%d" % (king + 1))
		_stand(0)
		await get_tree().create_timer(0.3).timeout
		_main._use_throne()
		await _shot("3_ask")
		_main.screens.close_all()
	for king: StringName in [Campaign.FIRST_KING, Campaign.BISHOP, Campaign.JESTER]:
		if not words.has(String(king)):
			continue
		_main._go_to_rematch(king)
		await _free()
		await _shot("4_%s" % king)
		if king == Campaign.FIRST_KING:
			_main.player.respawn(_main.court.to_global(Vector3(8.5, 0.1, 12.2)))
			_main.camera_rig.look_to(Vector3(0.8, 0.0, -0.5).normalized(), -9.0)
			await _shot("4_gate")
		_main.screens.open(_main.pause_menu)
		await _shot("4_pause")
		_main.screens.close_all()
		_main._go_home()
		await _free()
		await _shot("5_back_%s" % king)
	get_tree().quit()


func _free() -> void:
	await get_tree().create_timer(0.3).timeout
	while _main._curtain.visible or _main._is_moving or not _main.is_playing:
		await get_tree().process_frame


func _stand(king: int) -> void:
	var room: ThroneRoom = _main.thrones
	_main.player.respawn(room.to_global(room.place_of(king, 7.3) + Vector3.UP * 0.1))
	_main.player.visual.rotation.y = ViewMath.facing_yaw(room.place_of(king, 1.0))
	_main.camera_rig.look_to(room.place_of(king, 1.0), ThroneRoom.PITCH)


func _weigh(what: String) -> void:
	await get_tree().create_timer(1.0).timeout
	var view: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var gpu: float = 0.0
	var cpu: float = 0.0
	for i: int in 120:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
	print("THRONES %s: placa %.2f ms, processador %.2f ms, %d desenhos" % [what, gpu / 120.0, cpu / 120.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _shot(view: String) -> void:
	await get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/thrones_%s.jpg" % view, 0.92)
