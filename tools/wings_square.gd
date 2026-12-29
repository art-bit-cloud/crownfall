extends "res://tools/square_film.gd"
## The wings on every class in the square, from behind: standing, running, and the Algoz in the middle of his dodge.
## Usage: godot --path . --windowed --fixed-fps 60 -s res://tools/play.gd -- wings_square <tag> [wings_fallen]
## Pictures: build/captures/square_<tag>_<number>_<class>_<wings>_<moment>.jpg


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(1.0)
	_main._begin_new(Session.CLASSES[0], BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	_main.hud.hide()
	var eye: Camera3D = Camera3D.new()
	eye.fov = 34.0
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_main.add_child(eye)
	eye.make_current()
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		if args.size() > 2 and args[2] != String(pair.id):
			continue
		for hero: HeroClass in Session.CLASSES:
			var title: String = "%s_%s_" % [hero.id, pair.id]
			Session.choose(hero)
			Session.wear_wings(pair)
			_main.player.become(hero)
			for armed: bool in [true, false]:
				_main._put_hero(_main.square.spawn_point(), Vector3.FORWARD, armed)
				await _wait(1.0)
				_watch(eye)
				await _take(title + ("armed" if armed else "calm"))
			_main._put_hero(_main.square.spawn_point() + Vector3(0.0, 0.0, 3.5), Vector3.FORWARD, true)
			Input.action_press(&"move_forward")
			await _wait(0.6)
			_watch(eye)
			await _take(title + "run")
			if hero.melts:
				_main.player.input.is_peaceful = false
				Input.action_press(&"dodge")
				await get_tree().physics_frame
				Input.action_release(&"dodge")
				for tick: int in 30:
					await get_tree().physics_frame
					if tick in [2, 9, 18, 28]:
						_watch(eye)
						print("MELT %s tick %d: body seen %s, wings seen %s" % [pair.id, tick, _main.player.visual.visible, _main.player.visual._wings.is_visible_in_tree()])
						await _take(title + "dodge%d" % tick)
				_main.player.input.is_peaceful = true
			Input.action_release(&"move_forward")
	get_tree().quit()


func _watch(eye: Camera3D) -> void:
	var middle: Vector3 = _main.player.global_position + Vector3.UP * 1.2
	eye.look_at_from_position(middle + Vector3(1.3, 0.7, 4.6), middle)
