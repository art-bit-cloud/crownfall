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
