extends Node
## The words of the audit as the player sees them: a match from a newer version, the lessons, the pause, leaving, the end of the story and the
## lines that wait for each other. Saves apart.
## Usage: BIG=1 tools/small.sh -s res://tools/play.gd -- texts_look --film
## Pictures: build/captures/texts_<name>.jpg

const FOLDER: String = "user://look_texts"

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	Session.store.folder = FOLDER
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(FOLDER.path_join("hero.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": SaveStore.VERSION + 1.0, "level": 20.0}))
	file.close()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(2.5)
	while get_viewport().gui_disable_input:
		await get_tree().process_frame
	await _wait(1.0)
	await _shot("menu_newer")
	_main._ask_new_game()
	await _wait(0.5)
	await _shot("ask_newer")
	_main.screens.back()
	DirAccess.remove_absolute(FOLDER.path_join("hero.json"))
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign = Campaign.from_before()
	for king: StringName in [Campaign.BISHOP, Campaign.JESTER]:
		Session.campaign.fell(king)
		Session.campaign.light(king)
	Session.level = 14
	_main._begin()
	await _ready_to_play()
	await _wait(1.5)
	await _shot("lobby_goal")
	_main.hud.show_lesson(Journey.TITLES[Journey.Lesson.EQUIP], [[Settings.prompt(&"equip"), &"LESSON_EQUIP", false]] as Array[Array], &"ABOUT_RARITY", true)
	await _wait(1.0)
	await _shot("rarity")
	_main.hud.show_lesson(Journey.TITLES[Journey.Lesson.DODGE], [[Settings.prompt(&"dodge"), &"LESSON_DODGE", false]] as Array[Array], &"ABOUT_DODGE", true)
	await _wait(1.0)
	await _shot("dodge")
	_main.hud.show_lesson(&"", [] as Array[Array], &"", false)
	_main._go_hunting()
	await _ready_to_play()
	await _wait(4.0)
	await _shot("world_goal")
	_main.screens.open(_main.pause_menu)
	await _wait(0.6)
	await _shot("pause")
	_main.pause_menu._ask_to_leave()
	await _wait(0.5)
	await _shot("leave")
	_main.screens.close_all()
	await _wait(0.3)
	# the prize of a contract that gives a level, as in Expedition._call_event
	Session.add_xp(Formulas.xp_to_next(Session.level) - Session.xp)
	_main.hud.say_text(tr(&"QUEST_CHURCH_CALL"), 6.0, true)
	_main.hud.say_notice(tr(&"CONTRACT_PAID") % [120, 300], true)
	await _wait(1.2)
	await _shot("line_1")
	await _wait(2.4)
	await _shot("line_2")
	get_tree().quit()


func _ready_to_play() -> void:
	await get_tree().process_frame
	while _main._is_moving or _main._curtain.visible or not (_main.is_in_square or _main.expedition != null):
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/texts_%s.jpg" % title, 0.9)
