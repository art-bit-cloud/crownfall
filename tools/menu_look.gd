extends Node
## Pictures of the title (the ruin over the valley), with a saved match of its own. The saves of the player are never touched.
## Usage: BIG=1 tools/small.sh -s res://tools/play.gd -- menu_look <tag> [classes [silver] [worn]] [pages] [screens] [new] [play] [fade] [bench] [enter]      Pictures in build/captures/menu_<tag>_*.png

const FOLDER: String = "user://menu_saves"

var _tag: String
var _main: Main


func _ready() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[1]
	Session.store.folder = FOLDER
	Settings.file = "user://menu_options.cfg"
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_clean()
	if not words.has("new"):
		_save("warrior")
	var begun: int = Time.get_ticks_msec()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await get_tree().create_timer(0.3).timeout
	while get_viewport().gui_disable_input:
		await get_tree().process_frame
	print("MENU_READY after %.1f s" % ((Time.get_ticks_msec() - begun) * 0.001))
	await get_tree().create_timer(1.5).timeout
	await _shoot("main")
	if not words.has("new"):
		_main.main_menu.word(&"NEW_GAME").grab_focus()
		await get_tree().create_timer(0.5).timeout
		await _shoot("new_game")
		_main.main_menu.word(&"CONTINUE").grab_focus()
	if words.has("pages"):
		for page: StringName in [&"hero", &"options", &"quit"]:
			_main.main_menu._turn_to(page)
			if page == &"hero":
				for i: int in 3:
					await get_tree().create_timer(0.08).timeout
					await _shoot("turn_%d" % i)
			await get_tree().create_timer(1.0).timeout
			await _shoot(page)
	if words.has("screens"):
		for i: int in 2:
			_main.main_menu._turn_to(&"hero")
			await get_tree().create_timer(0.6).timeout
			if i == 0:
				_main._ask_other_class()
			else:
				_main._ask_other_body()
			await get_tree().create_timer(1.8).timeout
			await _shoot(["class", "body"][i])
			_main.screens.top().go_back()
			await get_tree().create_timer(0.5).timeout
		_main.main_menu.opened()
		await get_tree().create_timer(1.8).timeout
		await _shoot("again")
	if words.has("classes"):
		for hero: HeroClass in Session.CLASSES:
			_save(String(hero.id))
			if words.has("silver") and hero.id == &"warrior":
				Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(&"warrior_silver"))
			if words.has("worn"):
				# hats and masks on all of them, and each pair of wings in turn
				var i: int = Session.CLASSES.find(hero)
				Session.hat = load("res://data/gear/%s.tres" % ["mage_hat", "jester_mask"][i % 2])
				Session.wings = load("res://data/gear/wings_%s.tres" % ["fallen", "bone", "crystal"][i % 3])
			_main.main_menu.opened()
			_main.main_menu.first_focus().grab_focus()
			await get_tree().create_timer(1.5).timeout
			await _shoot(String(hero.id))
	if words.has("play"):
		await _play()
	if words.has("bench"):
		await _bench()
	if words.has("fade"):
		_main.main_menu.opened()
		_main.main_menu.first_focus().grab_focus()
		await get_tree().create_timer(0.5).timeout
		_main._continue()
		for i: int in 4:
			await get_tree().create_timer(0.07).timeout
			await _shoot("fade_%d" % i)
	if words.has("enter"):
		_main._continue()
		while not _main.is_playing or _main._waiting.visible or _main._curtain.visible:
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		await _shoot("match")
		print("MENU_MATCH max_fps %d, world drawn %s" % [Engine.max_fps, not get_tree().root.disable_3d])
	_clean()
	get_tree().quit()


func _save(hero: String) -> void:
	Session.reset()
	Session.choose(Session.find_class(hero))
	Session.level = 14
	Session.campaign = Campaign.from_before()
	Session.campaign.fell(Campaign.BISHOP)
	Session.campaign.fell(Campaign.JESTER)
	Session.is_saving = true
	Session.save_now()
	Session.finish_saving()
	Session.is_saving = false


## What a player does in it, for a film: looks, goes down the words, sees the hero and the options, and comes back.
func _play() -> void:
	var menu: MainMenu = _main.main_menu
	await get_tree().create_timer(4.0).timeout
	for word: StringName in [&"NEW_GAME", &"TITLE_HERO"]:
		menu.word(word).grab_focus()
		await get_tree().create_timer(0.9).timeout
	menu._turn_to(&"hero")
	await get_tree().create_timer(3.4).timeout
	menu._turn_to(&"main")
	await get_tree().create_timer(2.2).timeout
	menu._turn_to(&"options")
	await get_tree().create_timer(1.8).timeout
	menu._turn_to(&"main")
	await get_tree().create_timer(3.0).timeout
	_main._continue()
	await get_tree().create_timer(1.1).timeout


## Milliseconds of each picture by quality, with no limit, and what the card does for the scene alone.
func _bench() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var before: int = Settings.graphics_quality
	for level: int in 4:
		Settings.graphics_quality = level
		Settings.effects_quality = level
		Settings.graphics_changed.emit()
		Engine.max_fps = 0
		await get_tree().create_timer(1.5).timeout
		var room: RID = _main.main_menu.view.get_child(0).get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(room, true)
		var start: int = Time.get_ticks_usec()
		var worst: float = 0.0
		var card: float = 0.0
		var last: int = start
		for i: int in 400:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			worst = maxf(worst, (now - last) * 0.001)
			last = now
			card += RenderingServer.viewport_get_measured_render_time_gpu(room)
		print("MENU_BENCH quality %d: mean %.2f ms, worst %.2f ms, card %.2f ms, video memory %d MB" % [level, (last - start) / 400000.0, worst, card / 400.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	Settings.graphics_quality = before


func _shoot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/menu_%s_%s.png" % [_tag, what])


func _clean() -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
