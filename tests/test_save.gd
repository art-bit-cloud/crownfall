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


func test_an_old_save_or_an_unknown_class_is_a_warrior() -> void:
	for data: Dictionary in [{}, {"class": "nobody"}, {"class": "reaper_of_nothing"}] as Array[Dictionary]:
		Session.reset()
		Session.from_data(data)
		check(Session.hero == Session.CLASSES[0], "%s became %s" % [data, Session.hero.id])
	Session.reset()
