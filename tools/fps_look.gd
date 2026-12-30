extends Node
## Frame time of each class in the real way of the game: the menu, the choice of the class, the lobby. Usage: tools/film.sh -- fps_look [class ids]
var _main: Main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Session.is_saving = false
	Settings.graphics_quality = 3
	Settings.effects_quality = 3
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	Settings.graphics_changed.emit()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await _measure("menu saved")
	var asked: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	_main.call(&"_ask_new_game")
	for hero: HeroClass in Session.CLASSES:
		if asked.is_empty() or asked.has(hero.id):
			_main.player.become(hero)
			await _measure("menu " + hero.id)
	if asked.size() == 1:
		_main.call(&"_begin_new", Session.find_class(asked[0]))
		await get_tree().create_timer(3.0).timeout
		await _measure("lobby " + asked[0])
	get_tree().quit()


func _measure(title: String) -> void:
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 2500:
		await get_tree().process_frame
	var frames: int = 0
	var card: float = 0.0
	from = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 2500:
		await get_tree().process_frame
		frames += 1
		card += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/fps_%s.jpg" % title.replace(" ", "_"))
	print("FPS %s: %.0f, card %.1f ms, %d draws, %d MB" % [title, frames * 1000.0 / (Time.get_ticks_msec() - from), card / maxi(frames, 1), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
