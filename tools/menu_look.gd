extends Node
## Pictures of the menu on the blade, with a saved match of its own. The saves of the player are never touched.
## Usage: BIG=1 tools/small.sh -s res://tools/play.gd -- menu_look <tag> [classes] [pages] [new] [fade] [worn] [bench]      Pictures in build/captures/menu_<tag>_*.png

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
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await get_tree().create_timer(3.0).timeout
	while get_viewport().gui_disable_input:
		await get_tree().process_frame
	await get_tree().create_timer(1.5).timeout
	await _shoot("main")
	if words.has("pages"):
		for page: StringName in [&"hero", &"options", &"quit"]:
			_main.main_menu._turn_to(page)
			if page == &"hero":
				for i: int in 3:
					await get_tree().create_timer(0.08).timeout
					await _shoot("turn_%d" % i)
			await get_tree().create_timer(1.0).timeout
			await _shoot(page)
	if words.has("classes"):
		for hero: HeroClass in Session.CLASSES:
			_save(String(hero.id))
			if words.has("worn"):
				# hats and masks on all of them, and each pair of wings in turn
				var i: int = Session.CLASSES.find(hero)
				Session.hat = load("res://data/gear/%s.tres" % ["mage_hat", "jester_mask"][i % 2])
				Session.wings = load("res://data/gear/wings_%s.tres" % ["fallen", "bone", "crystal"][i % 3])
			_main.main_menu.opened()
			_main.main_menu.first_focus().grab_focus()
			await get_tree().create_timer(1.5).timeout
			await _shoot(String(hero.id))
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


func _bench() -> void:
	var start: int = Time.get_ticks_usec()
	for i: int in 600:
		await get_tree().process_frame
	print("MENU_BENCH mean %.2f ms" % ((Time.get_ticks_usec() - start) / 600000.0))


func _shoot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/menu_%s_%s.png" % [_tag, what])


func _clean() -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
