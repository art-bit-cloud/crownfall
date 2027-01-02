extends TestCase

const FOLDER: String = "user://test_campaign"


func _store() -> SaveStore:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	var store: SaveStore = SaveStore.new()
	store.folder = FOLDER
	return store


func test_a_new_match_begins_on_the_road_with_all_kings_alive() -> void:
	Session.reset()
	check(Session.campaign.chapter == &"road" and Session.campaign.fallen.is_empty() and Session.campaign.crown.is_empty(), "the new match is not new")


func test_the_campaign_comes_back_the_same() -> void:
	var one: Campaign = Campaign.new()
	one.fell(&"king_1")
	one.fell(&"king_4")
	one.light(&"king_1")
	one.open(&"ring")
	one.see(&"intro")
	one.go_to(&"dungeon")
	var data: Dictionary = JSON.parse_string(JSON.stringify(one.to_data()))
	check(JSON.stringify(Campaign.from_data(data).to_data()) == JSON.stringify(one.to_data()), "it came back as %s" % Campaign.from_data(data).to_data())


func test_a_part_is_only_lit_after_its_king_fell_and_only_once() -> void:
	var one: Campaign = Campaign.new()
	check(not one.light(&"king_2"), "a living king lost his part")
	check(one.fell(&"king_2") and not one.fell(&"king_2"), "a king fell twice")
	check(one.light(&"king_2") and not one.light(&"king_2"), "a part was lit twice")
	check(not one.fell(&"king_8") and not one.fell(&"king_0") and not one.fell(&"somebody"), "somebody who is no king fell")


func test_each_king_has_his_turn() -> void:
	var one: Campaign = Campaign.new()
	check(one.king_now() == Campaign.FIRST_KING and one.standing(Campaign.FIRST_KING) == Campaign.Standing.OPEN, "the first one")
	check(one.standing(Campaign.BISHOP) == Campaign.Standing.UNKNOWN, "nobody knows of the second one yet")
	one.fell(&"king_1", 5)
	check(one.owes_light() and one.standing(&"king_1") == Campaign.Standing.FALLEN and one.standing(Campaign.BISHOP) == Campaign.Standing.OPEN, "the way to the second one")
	one.light(&"king_1")
	check(not one.owes_light(), "his part is lit")
	one.fell(Campaign.BISHOP, 12)
	one.fell(Campaign.JESTER, 15)
	check(one.standing(Campaign.DUELIST) == Campaign.Standing.HEARD and one.standing(Campaign.SWAMP) == Campaign.Standing.UNKNOWN, "the fourth is heard of, and has no way yet")
	var again: Campaign = Campaign.from_data(JSON.parse_string(JSON.stringify(one.to_data())))
	check(again.levels == one.levels and again.levels[Campaign.BISHOP] == 12 and not again.rest_at.is_finite(), "the history stays")
	for number: int in range(4, 8):
		one.fell(StringName("king_%d" % number))
	check(one.king_now() == &"", "nobody is left")


func test_the_goal_follows_the_story() -> void:
	Session.reset()
	Session.campaign = Campaign.from_before()
	check(StoryGoal.chapter() == &"CHAPTER_2" and StoryGoal.at_home().contains(tr(&"QUEST_BELLS")) and StoryGoal.at_home().contains("0/3"), "the contract")
	Session.quest.done = 3
	check(StoryGoal.at_home() == tr(&"GOAL_PRIZE"), "the prize waits")
	Session.quest = QuestLine.from_data({"step": "bishop"})
	check(StoryGoal.at_home() == tr(&"GOAL_BISHOP"), "the bishop waits")
	Session.campaign.fell(Campaign.BISHOP)
	check(StoryGoal.chapter() == &"CHAPTER_3" and StoryGoal.at_home() == tr(&"GOAL_CIRCUS"), "then the circus")
	Session.campaign.fell(Campaign.JESTER)
	check(StoryGoal.chapter() == &"CHAPTER_4" and StoryGoal.at_home() != "", "and then the fourth")
	Session.reset()


func test_only_a_real_fire_is_a_safe_place() -> void:
	Session.reset()
	var fire: Vector2 = WorldFires.FIRES[3] + Vector2(2.6, 1.6)
	check(Expedition.is_safe(fire) and not Expedition.is_safe(Vector2.INF) and not Expedition.is_safe(Vector2(9000.0, 3.0)), "beside a fire")
	var fort: Vector2 = FortPlan.spot(Fort.RISE_AT)
	check(not Expedition.is_safe(fort), "the fort is not his yet")
	Session.forts.append(Fort.ID)
	check(Expedition.is_safe(fort), "and now it is")
	var one: Campaign = Campaign.new()
	one.rest_at = fire
	check(Campaign.from_data(JSON.parse_string(JSON.stringify(one.to_data()))).rest_at.distance_to(fire) < 0.01, "the save keeps it")
	check(not Campaign.from_data({"rest_at": ["x", 2]}).rest_at.is_finite() and not Campaign.from_data({"rest_at": 4}).rest_at.is_finite(), "nonsense is left out")
	Session.reset()


func test_a_match_goes_on_from_the_fire_and_comes_home() -> void:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	Session.reset()
	var fire: Vector2 = WorldFires.FIRES[2] + Vector2(2.6, 1.6)
	Session.campaign.rest_at = fire
	main._enter_world(true, fire)
	main.expedition.wake_at(fire)
	await wait_ticks(5)
	var here: Vector3 = main.field.to_local(main.player.global_position)
	check(Vector2(here.x, here.z).distance_to(fire) < 1.0 and main.expedition.fire == 2, "beside the fire")
	check(Session.campaign.rest_at == fire and main.square == null, "the lobby was not seen in this match")
	ResourceLoader.load_threaded_request(main._square_scene())
	main._go_home()
	for i: int in 900:
		await wait_ticks(1)
		if main.is_in_square and not main._is_moving:
			break
	check(main.is_in_square and main.expedition == null, "he came home")
	check(not Session.campaign.rest_at.is_finite() and main.goals.visible, "and from here on the match goes on in the lobby")
	for file: String in [Main.FIELD, Main.WORLD]:
		if ResourceLoader.load_threaded_get_status(file) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			ResourceLoader.load_threaded_get(file)
	HitStop.clear()
	Engine.time_scale = 1.0
	main.queue_free()
	await wait_ticks(3)
	Session.reset()


func test_nonsense_is_left_out() -> void:
	var one: Campaign = Campaign.from_data({"chapter": "moon", "fallen": ["king_1", "king_99", 4, null], "crown": ["king_1", "king_3"], "seen": "all"})
	check(one.chapter == &"hunt" and one.fallen == [&"king_1"] and one.crown == [&"king_1"] and one.seen.is_empty(), "it kept %s" % one.to_data())


func test_an_old_match_keeps_everything_and_goes_on_from_the_captive_sky() -> void:
	var store: SaveStore = _store()
	var old: String = JSON.stringify({"version": 1.0, "level": 7.0, "gold": 432.0, "wave": 13.0, "danger": 2.0, "boss_wins": 1.0, "class": "ninja"})
	var file: FileAccess = FileAccess.open(FOLDER.path_join("hero.json"), FileAccess.WRITE)
	file.store_string(old)
	file.close()
	Session.reset()
	Session.from_data(store.read())
	check(Session.level == 7 and Session.gold == 432 and Session.wave == 13 and Session.danger == 2 and Session.hero.id == &"ninja", "the hero lost something")
	check(Session.campaign.chapter == &"hunt" and Session.campaign.crown == [&"king_1"], "it was sent back to the beginning")
	check(store.write(Session.to_data()) and store.write(Session.to_data()), "the match was not written")
	check(FileAccess.get_file_as_string(FOLDER.path_join("hero.v1.json")) == old, "the old file was not kept")
	check(store.read().get("campaign") is Dictionary, "the campaign was not written")
	_store()
	Session.reset()
