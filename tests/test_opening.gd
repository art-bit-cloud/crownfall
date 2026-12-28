extends TestCase
## The opening of a new hero: skipping it or watching it leaves the same world, it is seen only once, and the smith leads to the square.

const FOLDER: String = "user://test_saves"


func _open_game(keeps_save: bool = false) -> Main:
	Opening.is_on = true
	BodyLook.is_choice_open = false
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if not keeps_save:
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await wait_ticks(10)
	return main


func _close(main: Main) -> void:
	Session.is_saving = false
	tree.paused = false
	Input.action_release(Opening.SKIP)
	main.queue_free()
	await tree.process_frame


func _finish() -> void:
	Opening.is_on = false
	BodyLook.is_choice_open = true
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = "user://saves"
	Session.reset()


func _until(done: Callable, ticks: int = 900) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		await wait_ticks(1)
	return false


func _start(main: Main) -> void:
	main._ask_new_game()
	main._on_new_class(Session.CLASSES[0])
	main.name_screen._edit.text = "  Arthur "
	main.name_screen._finish()
	await _until(func() -> bool: return main.opening != null and main.opening._is_running)


func _state(main: Main) -> Dictionary:
	var player: Player = main.player
	return {
		"hero": main.field.to_local(player.global_position).snapped(Vector3.ONE * 0.02), "turn": snappedf(player.visual.rotation.y, 0.01),
		"eye": (main.camera.global_position - player.global_position).snapped(Vector3.ONE * 0.05), "own eye": tree.root.get_camera_3d() == main.camera,
		"armed": player.is_armed, "controls": player.has_controls, "ticks": player.is_physics_processing(), "clip": player.visual.current_clip(),
		"goal": main.hud.goal(), "hud": main.hud.visible, "shown": main.hud._objective.visible, "song": main.opening._score.playing, "main song": main.music.song,
		"hand": player.visual.skeleton().get_bone_pose_scale(player.visual.skeleton().find_bone(&"hand_l")).snapped(Vector3.ONE * 0.01),
		"bodies": player.visual.get_child_count(), "playing": main.is_playing, "seen": Session.opening_seen, "saved": Session.store.read().get("opening_seen"),
		"black": snappedf(main.story.black, 0.1), "bars": main.story.bars, "words": main.story.spoken(), "smith": main.field.dornak.is_steady,
	}


func test_skipping_and_watching_end_the_same() -> void:
	var states: Array[Dictionary] = []
	for way: Array in [[0.5, true], [30.0, true], [56.0, true], [58.8, false]]:
		var main: Main = await _open_game()
		await _start(main)
		check(not main.is_playing and not main.player.has_controls, "the hero is not free while it runs")
		if way[0] > 1.0:
			main.opening.jump(way[0])
			await wait_ticks(5)
		if way[1]:
			Input.action_press(Opening.SKIP)
			await wait_ticks(20)
			check(main.story.hold > 0.1 and not main.opening.is_done, "the hold is shown before it skips")
		check(await _until(func() -> bool: return main.is_playing), "the player gets the hero from %s" % way[0])
		Input.action_release(Opening.SKIP)
		await wait_ticks(70)
		states.append(_state(main))
		await _close(main)
	for i: int in range(1, states.size()):
		for key: String in states[0]:
			check(states[i][key] == states[0][key], "way %d, %s: %s and %s" % [i, key, states[i][key], states[0][key]])
	check(states[0]["goal"] == &"GOAL_SMITH" and states[0]["shown"], "the first objective is seen")
	_finish()


func test_a_short_press_does_not_skip() -> void:
	var main: Main = await _open_game()
	await _start(main)
	Input.action_press(Opening.SKIP)
	await wait_ticks(15)
	Input.action_release(Opening.SKIP)
	await wait_ticks(60)
	check(not main.opening.is_done and main.story.hold == 0.0, "it goes on")
	check(main.name_screen != null and Session.hero_name == "Arthur", "the name was kept")
	await _close(main)
	_finish()


func test_the_smith_leads_to_the_square_and_it_is_seen_once() -> void:
	var main: Main = await _open_game()
	await _start(main)
	main.opening.skip()
	await _until(func() -> bool: return main.is_playing)
	await wait_ticks(60)
	await _close(main)
	# left before the talk: the field again, without the opening
	main = await _open_game(true)
	main._begin()
	check(await _until(func() -> bool: return main.is_playing and not main._curtain.visible), "the match goes on")
	check(main.is_in_field and not main.opening._is_running and main.hud.goal() == &"GOAL_SMITH", "in the field, with nothing to watch")
	main.player.global_position = main.field.dornak.to_global(Vector3(0.3, 0.05, 2.9))
	main.player.reset_physics_interpolation()
	await wait_ticks(4)
	check(main.field.is_near_smith(), "the smith is near")
	await _press(&"interact")
	var talk: SmithTalk = null
	for node: Node in main.field.get_children():
		if node is SmithTalk:
			talk = node
	check(talk != null and not main.player.has_controls, "he listens")
	for i: int in 3:
		check(await _until(func() -> bool: return talk.is_waiting() and main.story.spoken() == String(SmithTalk.LINES[i][0]), 1500), "line %d" % i)
		await wait_ticks(30)
		await _press(&"interact")
	check(await _until(func() -> bool: return main.is_in_square and not main._is_moving), "the square comes after him")
	check(main.field == null and main.player.has_controls and main.hud.goal() == &"" and not main.hud._objective.visible, "nothing of the field is left")
	check(main.player.is_on_floor() and main.player.global_position.distance_to(main.square.spawn_point()) < 0.6, "born where the square says")
	await _close(main)
	main = await _open_game(true)
	main._begin()
	check(await _until(func() -> bool: return main.is_in_square), "after that, always the square")
	await _close(main)
	_finish()


func _press(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_ticks(1)


func test_old_saves_and_other_classes_do_not_get_it() -> void:
	Session.reset()
	check(not Session.opening_seen and not Session.met_dornak, "a new hero has not seen it")
	var data: Dictionary = Session.to_data()
	for key: String in ["opening_seen", "met_dornak", "name"]:
		data.erase(key)
	Session.from_data(data)
	check(Session.opening_seen and Session.met_dornak, "a save from before is not sent back")
	var main: Main = await _open_game()
	main._begin_new(Session.CLASSES[1], null, "Lia")
	check(await _until(func() -> bool: return main.is_in_square), "a class without its awakening starts in the square")
	await _close(main)
	_finish()


func test_names() -> void:
	check(NameScreen.clean("  Ana \n") == "Ana", "no spaces around")
	check(NameScreen.clean("   ") != "", "never empty")
	check(NameScreen.clean("a".repeat(40)).length() == NameScreen.LONGEST, "not too long")


## The sword is stuck in the ground until it is pulled, and the feet that are on the ground do not slide.
func test_the_awakening_holds_what_it_holds() -> void:
	var visual: CharacterVisual = CharacterVisual.new()
	var model: Node = Session.CLASSES[0].model.instantiate()
	model.name = "Model"
	visual.add_child(model)
	tree.root.add_child(visual)
	visual.learn(Session.CLASSES[0].awakening, [&"hips", &"grip_r"])
	var clips: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0]
	clips.play(&"awaken")
	var spots: Dictionary[String, Array] = {"grip_r": [0.0, 27.0], "foot_l": [9.05, 29.3], "foot_r": [12.05, 29.3], "hand_l": [5.95, 7.25]}
	for bone: String in spots:
		var first: Vector3 = Vector3.INF
		var most: float = 0.0
		var t: float = spots[bone][0]
		while t < spots[bone][1]:
			clips.seek(t, true)
			visual.skeleton().force_update_all_bone_transforms()
			var now: Vector3 = visual.bone_point(StringName(bone))
			first = now if first == Vector3.INF else first
			most = maxf(most, now.distance_to(first))
			t += 0.05
		check(most < 0.012, "%s moves %.3f m" % [bone, most])
	visual.free()


## The words of the opening are ready before Main is: they have to know the key by themselves.
func test_the_skip_prompt_names_its_key() -> void:
	if InputMap.has_action(Opening.SKIP):
		InputMap.erase_action(Opening.SKIP)
	var layer: StoryLayer = StoryLayer.new()
	tree.root.add_child(layer)
	await tree.process_frame
	var words: PackedStringArray = []
	for label: Node in layer._hint.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	check(not words.has("?") and words.size() > 0, "the prompt shows a key: %s" % ", ".join(words))
	var before: bool = Settings.using_controller
	Settings.using_controller = true
	check(Settings.prompt(Opening.SKIP) == "A", "the controller shows A")
	Settings.using_controller = before
	layer.queue_free()
	await tree.process_frame
