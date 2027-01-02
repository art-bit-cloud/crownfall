extends TestCase
## The menu cut in the blade: its pages, and the keys, the controller and the mouse on it. Options go to a file of their own.

const FILE: String = "user://test_title_options.cfg"
const SAVES: String = "user://test_title_saves"

var _file: String
var _folder: String
var _kept: Array = []
var _main: Main


func _begin(has_save: bool) -> void:
	_file = Settings.file
	_folder = Session.store.folder
	_kept = [Settings.volume, Settings.graphics_quality, Settings.effects_quality, Settings.mist, Settings.shake]
	Settings.file = FILE
	Settings.volume = 40
	Settings.shake = 1.0
	_clean()
	Session.store.folder = SAVES
	Session.reset()
	if has_save:
		Session.level = 6
		Session.campaign = Campaign.from_before()
		Session.is_saving = true
		Session.save_now()
		Session.finish_saving()
		Session.is_saving = false
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(_main)
	await wait_ticks(10)


func _end() -> void:
	_main.queue_free()
	await tree.process_frame
	_clean()
	# the store forgets that it saw a newer match
	Session.has_save()
	Settings.volume = _kept[0]
	Settings.graphics_quality = _kept[1]
	Settings.effects_quality = _kept[2]
	Settings.mist = _kept[3]
	Settings.shake = _kept[4]
	Settings.file = _file
	Session.store.folder = _folder
	Session.reset()


func _clean() -> void:
	DirAccess.remove_absolute(FILE)
	DirAccess.make_dir_recursive_absolute(SAVES)
	for file: String in DirAccess.get_files_at(SAVES):
		DirAccess.remove_absolute(SAVES.path_join(file))


func _menu() -> MainMenu:
	return _main.main_menu


func _names() -> Array[StringName]:
	var list: Array[StringName] = []
	for one: BladeWord in _menu()._blade.words():
		list.append(one.text)
	return list


func _chosen() -> StringName:
	var focus: BladeWord = tree.root.gui_get_focus_owner() as BladeWord
	return focus.text if focus != null else &""


## Until the sword stops.
func _rest() -> void:
	for i: int in 240:
		await tree.process_frame
		if not _menu()._blade.is_turning():
			return


func _send(events: Array[InputEvent]) -> void:
	for one: InputEvent in events:
		Input.parse_input_event(one)
		Input.flush_buffered_events()
		await tree.process_frame
		await tree.process_frame


func _key(code: Key) -> void:
	var events: Array[InputEvent] = []
	for is_down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = is_down
		events.append(event)
	await _send(events)


func _pad(button: JoyButton) -> void:
	var events: Array[InputEvent] = []
	for is_down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_down
		events.append(event)
	await _send(events)


func _stick(axis: JoyAxis, value: float) -> void:
	var events: Array[InputEvent] = []
	for one: float in [value, 0.0]:
		var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = one
		events.append(event)
	await _send(events)


func test_without_a_match_there_is_nothing_to_continue() -> void:
	await _begin(false)
	check(_names() == ([&"NEW_GAME", &"TITLE_OPTIONS", &"QUIT_SHORT"] as Array[StringName]), "words: %s" % [_names()])
	check(_chosen() == &"NEW_GAME", "the new match burns first")
	await _end()


func test_a_match_from_a_newer_version_is_told_and_kept() -> void:
	await _begin(false)
	var path: String = SAVES.path_join("hero.json")
	var text: String = JSON.stringify({"version": SaveStore.VERSION + 1.0, "level": 20.0})
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	_menu().opened()
	await wait_ticks(3)
	check(Session.has_newer_save() and not _names().has(&"CONTINUE"), "it can not go on here")
	check(_menu().word(&"NEW_GAME").about == tr(&"TITLE_NEWER_ABOUT"), "the menu says why")
	_main._ask_new_game()
	await wait_ticks(3)
	check(_main.screens.top() == _main.confirm, "and asks before a match that is not saved")
	_main.confirm._on_yes()
	await wait_ticks(3)
	check(_main.screens.top() == _main.class_screen, "with a yes, the class is chosen")
	Session.is_saving = true
	Session.save_now()
	Session.finish_saving()
	Session.is_saving = false
	check(FileAccess.get_file_as_string(path) == text, "the newer match is as it was")
	await _end()


func test_the_sword_turns_to_the_pages_and_back() -> void:
	await _begin(true)
	check(_names() == ([&"CONTINUE", &"NEW_GAME", &"TITLE_HERO", &"TITLE_OPTIONS", &"QUIT_SHORT"] as Array[StringName]), "words: %s" % [_names()])
	check(_chosen() == &"CONTINUE" and "6" in _menu()._say.text, "the match that waits is told: %s" % _menu()._say.text)
	await _key(KEY_LEFT)
	check(_chosen() == &"QUIT_SHORT", "before the first comes the last")
	await _key(KEY_RIGHT)
	check(_chosen() == &"CONTINUE", "and after the last the first")
	await _key(KEY_UP)
	check(_chosen() == &"CONTINUE", "up goes nowhere")
	await _stick(JOY_AXIS_LEFT_X, 1.0)
	check(_chosen() == &"NEW_GAME", "one push of the stick is one word")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	check(_chosen() == &"TITLE_HERO", "and one tap of the arrow too")
	await _pad(JOY_BUTTON_A)
	await _rest()
	check(_menu().page() == &"hero" and _chosen() == &"TITLE_CLASS", "the page of the hero")
	check(_menu().word(&"TITLE_BODY") != null, "the warrior has a face to choose")
	await _key(KEY_ESCAPE)
	await _rest()
	check(_menu().page() == &"main" and _chosen() == &"CONTINUE", "escape turns it back")
	await _key(KEY_ESCAPE)
	await _rest()
	check(_menu().page() == &"quit" and _chosen() == &"TITLE_STAY", "leaving is asked, and the safe answer burns")
	await _key(KEY_ENTER)
	await _rest()
	check(_menu().page() == &"main", "he stays")
	await _end()


func test_keys_controller_and_mouse_change_the_options() -> void:
	await _begin(true)
	_menu()._turn_to(&"options")
	await _rest()
	check(_chosen() == &"OPTION_SOUND", "the sound comes first")
	await _key(KEY_UP)
	check(Settings.volume == 45, "up gives %d" % Settings.volume)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(Settings.volume == 40, "the arrow down gives %d" % Settings.volume)
	await _stick(JOY_AXIS_LEFT_Y, -1.0)
	check(Settings.volume == 45 and _chosen() == &"OPTION_SOUND", "the stick gives %d and the word stays" % Settings.volume)
	check(_menu().word(&"OPTION_SOUND").value == "45", "the blade shows it")
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	_menu().word(&"OPTION_SOUND")._gui_input(wheel)
	check(Settings.volume == 40, "the wheel gives %d" % Settings.volume)
	Settings.volume = 100
	await _key(KEY_UP)
	check(Settings.volume == 100, "up stops at the end")
	await _key(KEY_ENTER)
	check(Settings.volume == 0, "pressed, it starts again: %d" % Settings.volume)
	_menu().word(&"TITLE_SHAKE").grab_focus()
	await _key(KEY_UP)
	check(Settings.shake == 0.0 and _menu().word(&"TITLE_SHAKE").value == "0%", "the shake after all is none")
	await _key(KEY_DOWN)
	check(Settings.shake == 1.0, "and back")
	await _key(KEY_ESCAPE)
	await _rest()
	_menu().hide()
	var saved: ConfigFile = ConfigFile.new()
	check(saved.load(FILE) == OK and int(saved.get_value("audio", "volume", -1)) == 0, "the choice is on the disk")
	check(not tree.root.disable_3d, "without the menu the world is drawn")
	await _end()


func test_other_screens_give_the_menu_back() -> void:
	await _begin(true)
	_menu()._turn_to(&"hero")
	await _rest()
	await _key(KEY_ENTER)
	await wait_ticks(3)
	check(_main.screens.top() == _main.class_screen and not _main.main_menu.visible, "the classes open")
	check(not tree.root.disable_3d, "and their hero is seen")
	_main._change_class(Session.find_class("ninja"))
	await wait_ticks(3)
	check(_main.screens.top() == _menu() and _menu().page() == &"hero" and _chosen() == &"TITLE_CLASS", "back to the same word")
	check(_menu().word(&"TITLE_CLASS").value == tr(Session.hero.name_key) and Session.hero == Session.find_class("ninja"), "with the new name on it")
	_menu()._turn_to(&"main")
	await _rest()
	_menu().word(&"NEW_GAME").grab_focus()
	await _key(KEY_ENTER)
	await wait_ticks(3)
	check(_main.screens.top() == _main.class_screen, "a new match begins by the class")
	_main.class_screen.go_back()
	await wait_ticks(3)
	check(_chosen() == &"NEW_GAME", "giving up comes back to it")
	await _end()
