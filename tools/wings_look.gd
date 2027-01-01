extends "res://tools/square_film.gd"
## The three pairs of wings in the Sky Lobby: calm, running and awake, from behind, and as the camera of the game sees them awake.
## Usage: tools/film.sh -- wings_look <tag> [class] [wings_fallen|all] [bag] (bag: with one pair only, for it stays open)
## Pictures: build/captures/square_<tag>_<number>_<class>_<wings>_<moment>.jpg


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	var who: StringName = StringName(args[2]) if args.size() > 2 else &"warrior"
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit.bind(1))
	DirAccess.make_dir_recursive_absolute(FOLDER)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	get_tree().root.add_child(_main)
	await _wait(1.0)
	_main._begin_new(Session.CLASSES.filter(func(one: HeroClass) -> bool: return one.id == who)[0], BodyLook.new())
	await _until(func() -> bool: return _main.is_in_square and not _main._curtain.visible)
	var players: Camera3D = get_viewport().get_camera_3d()
	var eye: Camera3D = Camera3D.new()
	eye.fov = 34.0
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_main.add_child(eye)
	# without a type: an older game has no wing_powers
	var hero: Variant = _main.player
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		if args.size() > 3 and args[3] != "all" and args[3] != String(pair.id):
			continue
		var title: String = "%s_%s_" % [who, pair.id]
		_main.hud.hide()
		eye.make_current()
		Session.wear_wings(pair)
		_main._put_hero(_main.square.spawn_point(), Vector3.FORWARD, true)
		await _wait(1.0)
		_watch(eye)
		await _take(title + "calm")
		if hero.get(&"wing_powers") != null:
			hero.wing_powers.charge = 23
			hero.wing_powers.landed(true)
			await _wait(1.2)
			_watch(eye)
			await _take(title + "awake")
			players.make_current()
			_main.hud.show()
			await _wait(0.3)
			await _take(title + "game")
			_main.hud.hide()
			eye.make_current()
		Input.action_press(&"move_forward")
		await _wait(0.6)
		_watch(eye)
		await _take(title + "run")
		Input.action_release(&"move_forward")
		await _wait(0.3)
		if args.has("bag"):
			await _bag(pair, title)
	get_tree().quit()


## What the inventory says about them.
func _bag(pair: GearData, title: String) -> void:
	var key: InputEventAction = InputEventAction.new()
	key.action = &"inventory"
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(0.6)
	(_main.inventory_screen._looks.get_node(NodePath(String(pair.id))) as Button).grab_focus()
	await _wait(0.5)
	await _take(title + "bag")
	var up: InputEventAction = key.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(0.1)
	Input.parse_input_event(key.duplicate())
	await _wait(0.1)
	Input.parse_input_event(up.duplicate())
	await _wait(0.5)


func _watch(eye: Camera3D) -> void:
	var middle: Vector3 = _main.player.global_position + Vector3.UP * 1.3
	eye.look_at_from_position(middle + Vector3(1.3, 0.7, 5.2), middle)
