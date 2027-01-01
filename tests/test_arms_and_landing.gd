extends TestCase
## The Guerreiro takes and puts away the weapon while he runs, and his knees take a landing. None of it may hold a command.

var _arena: Arena
var _hero: Player


func _open(height: float = 0.0) -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	_hero = _arena.player
	_hero.view_yaw = 0.0
	if height > 0.0:
		# a table of 8 m. Ahead, its edge is 4 m away.
		var table: StaticBody3D = StaticBody3D.new()
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(8.0, height, 8.0)
		shape.shape = box
		table.add_child(shape)
		_arena.add_child(table)
		var at: Vector3 = _hero.global_position
		table.global_position = at + Vector3.UP * height * 0.5
		_hero.global_position = at + Vector3.UP * (height + 0.02)
		_hero.reset_physics_interpolation()
	await wait_ticks(20)


func _close() -> void:
	for key: StringName in [&"move_forward", &"attack", &"dodge", &"stance"]:
		Input.action_release(key)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func _tap(key: StringName) -> void:
	Input.action_press(key)
	await wait_ticks(1)
	Input.action_release(key)


func _pose(type: String) -> Node:
	var found: Array[Node] = _hero.visual.skeleton().find_children("*", type, false, false)
	return found[0] if not found.is_empty() else null


func test_the_steps_go_on_under_the_gesture() -> void:
	await _open()
	_hero.set_armed(true)
	Input.action_press(&"move_forward")
	await wait_ticks(40)
	await _tap(&"stance")
	await wait_ticks(8)
	check(not _hero.is_armed, "the weapon is going away")
	check(_hero.visual.is_gesturing(), "the arms do the gesture")
	check(_hero.visual.current_clip() == "run_relax", "the legs run: %s" % _hero.visual.current_clip())
	check(Vector2(_hero.velocity.x, _hero.velocity.z).length() > _hero.speed * 0.98, "at the same speed")
	check(not _hero.visual._is_sheathed, "the hand did not get to the back yet")
	await wait_ticks(10)
	check(_hero.visual._is_sheathed, "and then the weapon stays there")
	await wait_ticks(30)
	check((_pose("StancePose") as StancePose).share() == 0.0, "the arms are free again")
	await _close()


func test_who_stops_or_leaves_keeps_the_gesture() -> void:
	await _open()
	_hero.set_armed(false)
	await _tap(&"stance")
	await wait_ticks(5)
	check(_hero.visual.current_clip() == "draw", "standing, the whole body does it")
	Input.action_press(&"move_forward")
	await wait_ticks(4)
	check(_hero.visual.is_gesturing() and _hero.visual.current_clip() in ["walk", "run"], "who leaves takes it along")
	await wait_ticks(50)
	await _tap(&"stance")
	await wait_ticks(4)
	Input.action_release(&"move_forward")
	await wait_ticks(4)
	check(_hero.visual.is_gesturing() and _hero.visual.current_clip() not in ["run", "run_relax"], "who stops ends it standing: %s" % _hero.visual.current_clip())
	await _close()


func test_a_blow_and_a_dodge_do_not_wait() -> void:
	for key: StringName in [&"attack", &"dodge"]:
		await _open()
		_hero.set_armed(true)
		Input.action_press(&"move_forward")
		await wait_ticks(40)
		await _tap(&"stance")
		await wait_ticks(5)
		await _tap(key)
		await wait_ticks(1)
		check(_hero.state == (Player.State.ATTACK if key == &"attack" else Player.State.DODGE), "%s leaves at once" % key)
		check(not _hero.visual.is_gesturing(), "and cuts the gesture")
		await _close()


func test_a_fall_bends_the_knees_and_keeps_the_speed() -> void:
	var depths: Array[float] = []
	for height: float in [1.0, 3.0]:
		await _open(height)
		Input.action_press(&"move_forward")
		var fell: bool = false
		var deepest: float = 0.0
		var slowest: float = INF
		var after: int = 0
		for i: int in 150:
			await wait_ticks(1)
			var fall: FallPose = _pose("FallPose") as FallPose
			fell = fell or fall.is_falling()
			if fell and _hero.is_on_floor():
				after += 1
				deepest = maxf(deepest, fall.depth())
				slowest = minf(slowest, Vector2(_hero.velocity.x, _hero.velocity.z).length())
				if after > 40:
					break
		check(fell, "from %.0f m he falls" % height)
		check(slowest > _hero.speed * 0.98, "he lands running (%.2f)" % slowest)
		check((_pose("FallPose") as FallPose).depth() < 0.02, "and is up again")
		depths.append(deepest)
		await _close()
	check(depths[0] > 0.08 and depths[1] > depths[0] + 0.05, "a higher fall bends more (%.2f and %.2f m)" % [depths[0], depths[1]])


func test_a_low_step_is_not_a_fall() -> void:
	await _open(0.28)
	Input.action_press(&"move_forward")
	var fell: bool = false
	for i: int in 80:
		await wait_ticks(1)
		fell = fell or (_pose("FallPose") as FallPose).is_falling()
	check(not fell and _hero.is_on_floor(), "28 cm is a step")
	await _close()


func test_a_blow_leaves_in_the_landing() -> void:
	await _open(2.0)
	Input.action_press(&"move_forward")
	for i: int in 120:
		await wait_ticks(1)
		if (_pose("FallPose") as FallPose).depth() > 0.05:
			break
	await _tap(&"attack")
	await wait_ticks(1)
	check(_hero.state == Player.State.ATTACK, "the landing does not hold him")
	await _close()


func test_a_dodge_over_the_edge_falls() -> void:
	await _open(4.0)
	Input.action_press(&"move_forward")
	var edge: float = _hero.global_position.z - 3.6
	while _hero.global_position.z > edge:
		await wait_ticks(1)
	await _tap(&"dodge")
	while _hero.is_on_floor():
		await wait_ticks(1)
	var from: float = _hero.global_position.y
	await wait_ticks(20)
	check(from - _hero.global_position.y > 0.4, "a third of a second of fall (%.2f m)" % (from - _hero.global_position.y))
	await _close()


func test_only_the_pilot_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.arms_on_the_move == (hero.id == &"warrior") and hero.lands_with_weight == (hero.id == &"warrior"), "%s" % hero.id)
