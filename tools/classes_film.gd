extends "res://tools/square_film.gd"
## Every class goes the whole way: new match, square, portal, a fight with its four abilities and the dodge, a fall and the square again.
## The match is opened again from the disk after each one. It keeps its own saves.
## Usage: godot --path . --windowed --write-movie build/x.avi --fixed-fps 60 -s res://tools/play.gd -- classes_film <tag> [class=5]


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	Session.store.folder = FOLDER
	seed(7)
	for i: int in Session.CLASSES.size():
		if args.size() < 3 or args[2] == "class=%d" % i:
			await _go(Session.CLASSES[i])
	get_tree().quit()


func _go(hero: HeroClass) -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.reset()
	await _open()
	_main._ask_new_game()
	await _wait(0.6)
	_main.class_screen._options[Session.CLASSES.find(hero)].grab_focus()
	await _wait(0.6)
	await _take("%s_choice" % hero.id)
	_main._begin_new(hero, BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	await _wait(1.0)
	await _take("%s_square" % hero.id)
	_main.player.respawn(_main.square.spot_point(&"portal"))
	await _wait(0.5)
	await _press(&"interact")
	await _until(func() -> bool: return not _main.is_in_square and _main.is_playing and not _main._is_moving)
	await _fight(3.0)
	for action: StringName in [&"spin", &"skill_2", &"skill_3", &"skill_4", &"dodge"] as Array[StringName]:
		_main.player.health.heal(100000)
		await _press(action)
		await _wait(0.45)
		await _take("%s_%s" % [hero.id, action])
		await _fight(1.4)
	var wave: int = _main.arena.wave
	_main.player.health.damage(1000000)
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving)
	await _wait(0.6)
	await _take("%s_back" % hero.id)
	var seen: bool = _main.player.visual.visible and is_zero_approx(_main.player.visual.position.y)
	print("WAY %s: wave %d, level %d, gold %d, seen %s, hidden pieces %d" % [hero.id, wave, Session.level, Session.gold, seen, _main.arena._hidden.size()])
	_main._save_match()
	var level: int = Session.level
	await _close()
	Session.reset()
	await _open()
	print("WAY %s: opened again as %s, level %s" % [hero.id, Session.hero.id, "right" if Session.level == level else "WRONG"])
	await _close()


func _open() -> void:
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(1.0)


func _close() -> void:
	_main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
