extends TestCase
## The title: its scene, its pages, and the keys, the controller and the mouse on it. Options go to a file of their own.

const FILE: String = "user://test_title_options.cfg"
const SAVES: String = "user://test_title_saves"

var _file: String
var _folder: String
var _kept: Array = []
var _main: Main


func _begin(has_save: bool) -> void:
	_file = Settings.file
	_folder = Session.store.folder
	_kept = [Settings.volume, Settings.graphics_quality, Settings.effects_quality, Settings.mist, Settings.shake, Settings.menu_fps, Engine.max_fps]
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
	Settings.volume = _kept[0]
	Settings.graphics_quality = _kept[1]
	Settings.effects_quality = _kept[2]
	Settings.mist = _kept[3]
	Settings.shake = _kept[4]
	Settings.menu_fps = _kept[5]
	Engine.max_fps = _kept[6]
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
	for one: TitleWord in _menu()._list.words():
		list.append(one.text)
	return list


func _chosen() -> StringName:
	var focus: TitleWord = tree.root.gui_get_focus_owner() as TitleWord
	return focus.text if focus != null else &""


## Until the new page is there.
func _rest() -> void:
	for i: int in 240:
		await tree.process_frame
		if not _menu()._list.is_turning():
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
	check(_names() == ([&"CONTINUE", &"NEW_GAME", &"TITLE_HERO", &"TITLE_OPTIONS", &"QUIT_SHORT"] as Array[StringName]), "words: %s" % [_names()])
	check(_menu().word(&"CONTINUE").disabled and _menu().word(&"TITLE_HERO").disabled, "nothing to go on with, and no hero to change")
	check(_chosen() == &"NEW_GAME", "the new match is chosen first")
	check(_menu()._say.text == "" and _menu().view.world.kings == 0, "and nothing is told of a match that is not there")
	await _key(KEY_DOWN)
	check(_chosen() == &"TITLE_OPTIONS", "who cannot be chosen is jumped: %s" % _chosen())
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	check(_chosen() == &"NEW_GAME", "and so at the turn: %s" % _chosen())
	await _end()


func test_the_pages_and_the_way_back() -> void:
	await _begin(true)
	check(_names() == ([&"CONTINUE", &"NEW_GAME", &"TITLE_HERO", &"TITLE_OPTIONS", &"QUIT_SHORT"] as Array[StringName]), "words: %s" % [_names()])
	check(_chosen() == &"CONTINUE" and "6" in _menu()._say.text, "the match that waits is told: %s" % _menu()._say.text)
	check(_menu().view.world.kings == 1 and _menu().view.world.visual != null, "the scene shows it: %d kings" % _menu().view.world.kings)
	await _key(KEY_UP)
	check(_chosen() == &"QUIT_SHORT", "before the first comes the last")
	await _key(KEY_DOWN)
	check(_chosen() == &"CONTINUE", "and after the last the first")
	await _key(KEY_RIGHT)
	check(_chosen() == &"CONTINUE", "the sides go nowhere")
	await _stick(JOY_AXIS_LEFT_Y, 1.0)
	check(_chosen() == &"NEW_GAME", "one push of the stick is one word")
	await _pad(JOY_BUTTON_DPAD_DOWN)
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
	await _key(KEY_RIGHT)
	check(Settings.volume == 45, "right gives %d" % Settings.volume)
	await _pad(JOY_BUTTON_DPAD_LEFT)
	check(Settings.volume == 40, "the left arrow gives %d" % Settings.volume)
	await _stick(JOY_AXIS_LEFT_X, 1.0)
	check(Settings.volume == 45 and _chosen() == &"OPTION_SOUND", "the stick gives %d and the word stays" % Settings.volume)
	check(_menu().word(&"OPTION_SOUND").value == "45", "the word shows it")
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	_menu().word(&"OPTION_SOUND")._gui_input(wheel)
	check(Settings.volume == 40, "the wheel gives %d" % Settings.volume)
	Settings.volume = 100
	await _key(KEY_RIGHT)
	check(Settings.volume == 100, "it stops at the end")
	await _key(KEY_ENTER)
	check(Settings.volume == 0, "pressed, it starts again: %d" % Settings.volume)
	_menu().word(&"TITLE_SHAKE").grab_focus()
	await _key(KEY_RIGHT)
	check(Settings.shake == 0.0 and _menu().word(&"TITLE_SHAKE").value == "0%", "the shake after all is none")
	await _key(KEY_LEFT)
	check(Settings.shake == 1.0, "and back")
	Settings.menu_fps = 60
	_menu().word(&"TITLE_RATE").grab_focus()
	await _key(KEY_LEFT)
	check(Settings.menu_fps == 30 and Engine.max_fps == 30, "the title draws %d by second" % Engine.max_fps)
	await _key(KEY_ESCAPE)
	await _rest()
	_menu().close_view()
	check(Engine.max_fps == _kept[6], "the match has the limit it had: %d" % Engine.max_fps)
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
	check(_menu().view != null and _menu().view.is_visible_in_tree(), "over the scene of the title")
	check(_menu().view.world._goes_near, "and it comes near")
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


func test_the_weapon_rests_in_the_hand_of_each_class() -> void:
	await _begin(true)
	for hero: HeroClass in Session.CLASSES:
		Session.choose(hero)
		_menu().opened()
		await wait_ticks(3)
		var visual: CharacterVisual = _menu().view.world.visual
		if TitlePose.RESTS.has(hero.id):
			var rest: Array = TitlePose.RESTS[hero.id]
			# where the weapon is after the arm was moved, in the space of the model
			var grip: Vector3 = visual.skeleton_place().affine_inverse() * visual._held[0].holder.global_position
			check(absf(grip.x - float(rest[1].x)) < 0.06 and grip.y > float(rest[2]) - 0.05 and grip.y < float(rest[3]) + 0.05, "%s holds at %s" % [hero.id, grip])
	await _end()


func test_a_new_match_begins_from_the_title() -> void:
	await _begin(false)
	check(_main.field == null, "no land is loaded for the title")
	_main._begin_new(Session.find_class("warrior"))
	for i: int in 1200:
		await tree.process_frame
		if _main.is_playing and _main.field != null and not _main._waiting.visible:
			break
	check(_main.field != null and _main.is_playing and _menu().view == null, "the field and the match are there, and the scene of the title is gone")
	check(_main.player.visible and _main.player.process_mode == Node.PROCESS_MODE_INHERIT, "and the hero is in it")
	await _end()
