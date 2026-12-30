extends TestCase
## The match writes the save away from the picture. Nothing may be lost for that.

const FOLDER: String = "user://test_saves_later"


func test_the_newest_one_is_always_on_the_disk() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	Session.is_saving = true
	for i: int in 12:
		Session.add_gold(10)
		Session.save_now()
		if i % 3 == 0:
			await tree.process_frame
	Session.is_saving = false
	Session.finish_saving()
	check(int(Session.store.read().get("gold", 0)) == Session.gold, "the last one was written")
	Session.is_saving = true
	Session.add_gold(5)
	Session.save_now()
	Session.is_saving = false
	var wanted: int = Session.gold
	Session.load_save()
	check(Session.gold == wanted, "who reads right after finds it, got %d of %d" % [Session.gold, wanted])
	Session.store.folder = "user://saves"
	Session.reset()
