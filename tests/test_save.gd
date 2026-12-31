extends TestCase

const FOLDER: String = "user://test_saves"


func _fresh() -> SaveStore:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var store: SaveStore = SaveStore.new()
	store.folder = FOLDER
	return store


func _put(file: String, text: String) -> void:
	var out: FileAccess = FileAccess.open(FOLDER.path_join(file), FileAccess.WRITE)
	out.store_string(text)
	out.close()


func _count(part: String) -> int:
	return Array(DirAccess.get_files_at(FOLDER)).filter(func(file: String) -> bool: return part in file).size()


func test_a_save_comes_back_the_same() -> void:
	var store: SaveStore = _fresh()
	var session: Node = tree.root.get_node("Session")
	session.call("reset")
	session.call("add_gold", 321)
	session.call("add_xp", 5000)
	session.set("wave", 3)
	session.call("choose", Session.CLASSES[1])
	var before: Dictionary = session.call("to_data")
	check(store.write(before.duplicate(true)), "the save was not written")
	session.call("reset")
	session.call("from_data", store.read())
	var after: Dictionary = session.call("to_data")
	for key: String in before:
		if key != "version":
			check(JSON.stringify(before[key]) == JSON.stringify(after.get(key)), "%s changed: %s, %s" % [key, before[key], after.get(key)])
	session.call("reset")
	_fresh()


func test_a_broken_save_is_kept_and_the_one_before_is_used() -> void:
	var store: SaveStore = _fresh()
	store.write({"level": 1.0})
	store.write({"level": 2.0})
	_put("hero.json", "{ broken")
	check(int(store.read().get("level", 0)) == 1, "the older save was not used")
	check(_count("broken") == 1, "the broken file was not kept")
	_put("hero.json", "{ broken again")
	check(store.write({"level": 3.0}), "nothing was written after a broken file")
	check(int(store.read()["level"]) == 3 and _count("broken") >= 1, "the new save is not there")
	_fresh()


func test_a_save_from_a_newer_version_is_not_touched() -> void:
	var store: SaveStore = _fresh()
	var text: String = JSON.stringify({"version": 99.0, "level": 7.0})
	_put("hero.json", text)
	check(not store.write({"level": 1.0}), "it wrote over a newer save")
	check(store.read().is_empty() and store.is_from_the_future, "it read a newer save")
	check(FileAccess.get_file_as_string(FOLDER.path_join("hero.json")) == text, "the newer save changed")
	_fresh()


## A real save of the version 2: five names for each kind, three places and Power that grew on top of itself.
func test_a_save_older_than_the_sets_is_converted() -> void:
	var old: Callable = func(id: String, rarity: float, power: float) -> Dictionary: return {"id": id, "rarity": rarity, "power": power, "look": 2.0}
	Session.reset()
	Session.from_data({"class": "warrior", "level": 10.0, "gold": 7.0,
		"equipped": [old.call("sword_broad", 2.0, 295.0), old.call("armor", 3.0, 330.0), old.call("amulet", 1.0, 264.0)],
		"bag": [old.call("sword_legendary", 3.0, 400.0), old.call("amulet_legendary", 3.0, 340.0), old.call("nothing", 1.0, 5.0)],
		"luck": {"kills": 4.0, "points": 300.0, "owes_epic": true}})
	var worn: Array[ItemInstance] = Session.inventory.equipped
	check(worn[ItemData.Slot.WEAPON].data.id == &"sword_mourning" and worn[ItemData.Slot.WEAPON].power == 170, "the broad epic is now a rare one, with the Power of its level, got %d" % worn[ItemData.Slot.WEAPON].power)
	check(worn[ItemData.Slot.ARMOR].data.id == &"chest_dragon" and worn[ItemData.Slot.ARMOR].rarity == Rarity.EPIC and worn[ItemData.Slot.ARMOR].power == 95, "the legendary armor is the epic chest")
	check(worn[ItemData.Slot.HELM].data.id == &"helm_eagle" and worn[ItemData.Slot.HELM].power == 34 and worn[ItemData.Slot.GLOVES].data.id == &"gloves_eagle", "with a common helm and gloves of the same level")
	check(worn[ItemData.Slot.AMULET] == null and worn[Inventory.SECOND_AMULET] == null and Session.gold == 7 + 12 + 100, "the amulets are gold, got %d" % Session.gold)
	check(Session.inventory.bag.size() == 1 and Session.inventory.bag[0].data.id == &"sword_legendary", "and the bag came too")
	var again: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	var gold: int = Session.gold
	Session.reset()
	Session.from_data(again)
	check(Session.gold == gold and JSON.stringify(Session.to_data()["equipped"]) == JSON.stringify(again["equipped"]).replace(".0", ""), "it is converted only once")
	Session.reset()


func test_the_file_before_the_sets_stays_beside() -> void:
	var store: SaveStore = _fresh()
	_put("hero.json", JSON.stringify({"version": 2.0, "level": 7.0}))
	check(store.write({"level": 8.0}) and _count("hero.v2.json") == 1, "the old file is kept")
	check(int(store.read()["level"]) == 8, "and the new one is used")
	_fresh()


func test_what_is_out_of_place_is_left_out() -> void:
	var item: Callable = func(id: String) -> Dictionary: return {"id": id, "rarity": 3.0, "power": 50.0}
	Session.reset()
	Session.from_data({"equipped": [null, item.call("helm_eagle"), item.call("amulet_sun"), item.call("nothing"), 4.0, item.call("amulet_sun")]})
	var worn: Array[ItemInstance] = Session.inventory.equipped
	check(worn[0].data.id == &"sword_balanced" and worn[1] == null and worn[3] == null and worn[4] == null, "a wrong place stays empty, and there is always a weapon")
	check(worn[2] != null and worn[5] == null, "the same amulet is never worn twice")
	check(Session.sheet().helm_look() == -1 and Session.get_max_health() == 300, "and he can be drawn")
	Session.reset()


func test_an_old_save_or_an_unknown_class_is_a_warrior() -> void:
	for data: Dictionary in [{}, {"class": "nobody"}, {"class": "reaper_of_nothing"}] as Array[Dictionary]:
		Session.reset()
		Session.from_data(data)
		check(Session.hero == Session.CLASSES[0], "%s became %s" % [data, Session.hero.id])
	Session.reset()
