extends TestCase
## The four of the valley: each one fights in its own way (docs/INIMIGOS.md).

var _arena: Arena


func _open() -> void:
	Session.reset()
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)
	_arena.player.health.setup(1000000)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	await tree.process_frame


func _wait_for(enemy: Enemy, what: Callable, limit: int) -> bool:
	for i: int in limit:
		if not is_instance_valid(enemy):
			return false
		if what.call():
			return true
		await wait_ticks(1)
	return false


func _pools() -> Array[Node]:
	return tree.get_nodes_in_group(WaxPool.GROUP).filter(func(one: Node) -> bool: return not one.is_queued_for_deletion())


func test_every_blow_has_its_clip_in_the_three_ways() -> void:
	await _open()
	for scene: PackedScene in [Arena.INQUISITOR, Arena.PENITENT, Arena.STUMP, Arena.CROSSBOW] as Array[PackedScene]:
		var foe: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -9.0), scene)
		await wait_ticks(2)
		for way: int in Enemy.WAYS:
			for attack: AttackData in foe.data.attacks:
				var clip: StringName = StringName("%s_%d" % [attack.animation, way])
				check(foe.visual.has_clip(clip), "%s has %s" % [foe.name, clip])
			for clip: String in ["idle_%d", "walk_%d", "left_%d", "right_%d", "hurt_0_%d", "hurt_1_%d"]:
				check(foe.visual.has_clip(StringName(clip % way)), "%s has %s" % [foe.name, clip % way])
		foe.queue_free()
		await wait_ticks(2)
	await _close()


func test_the_penitent_melts_where_he_falls() -> void:
	await _open()
	var foe: Penitent = _arena.spawn_enemy(Vector3(0.0, 0.05, -6.0), Arena.PENITENT)
	await wait_ticks(50)
	check(foe.is_lit, "the candles burn")
	foe.hurtbox.take(Hit.new(10, Vector3.FORWARD, 1.0))
	check(foe.is_lit, "a common blow does not put them out")
	foe.hurtbox.take(Hit.new(100000, Vector3.FORWARD, 1.0))
	await wait_ticks(3)
	check(_pools().size() == 1, "a pool of wax where he fell: %d" % _pools().size())
	var pool: WaxPool = _pools()[0]
	_arena.player.global_position = pool.global_position
	var before: int = _arena.player.health.health
	await wait_ticks(90)
	check(_arena.player.health.health < before, "it burns who steps in it")
	_arena.player.global_position = Vector3(8.0, 0.05, 8.0)
	await wait_ticks(WaxPool.GROW_TICKS + Penitent.FALL_HOT + WaxPool.SETTING_TICKS + WaxPool.HARD_TICKS)
	check(_pools().is_empty() and _arena.effects.get_children().filter(func(one: Node) -> bool: return one is WaxSource).is_empty(), "and then nothing is left")
	await _close()


func test_without_flames_there_is_no_wax() -> void:
	await _open()
	var foe: Penitent = _arena.spawn_enemy(Vector3(0.0, 0.05, -6.0), Arena.PENITENT)
	await wait_ticks(50)
	foe.hurtbox.take(Hit.new(10, Vector3.FORWARD, 1.0, false, false, true))
	check(not foe.is_lit, "an ability puts them out")
	check(foe.data.attacks.all(func(attack: AttackData) -> bool: return attack.animation != Penitent.SPIT or not foe._is_ready(attack)), "no more spitting")
	foe.hurtbox.take(Hit.new(100000, Vector3.FORWARD, 1.0))
	await wait_ticks(5)
	check(_pools().is_empty(), "no pool")
	await _close()


func test_the_root_runs_ahead_and_a_step_aside_avoids_it() -> void:
	await _open()
	for aside: bool in [false, true]:
		var took: Array[int] = []
		var heard: Callable = func(hit: Hit) -> void: took.append(hit.damage)
		_arena.player.hurtbox.hit_taken.connect(heard)
		_arena.player.global_position = Vector3(0.0, 0.05, 6.0)
		var foe: Stump = _arena.spawn_enemy(Vector3(0.0, 0.05, 0.0), Arena.STUMP)
		check(await _wait_for(foe, func() -> bool: return foe.state == Enemy.State.ATTACK, 400), "he attacks")
		check(foe._attack.animation == Stump.ROOT, "with the root, from afar: %s" % foe._attack.animation)
		var far: float = foe.global_position.distance_to(_arena.player.global_position)
		check(far > 2.6, "the trunk does not reach: %.1f" % far)
		if aside:
			await wait_ticks(roundi(foe._attack.startup_ticks * foe._attack.aim_share) + 4)
			_arena.player.global_position += foe.get_facing().cross(Vector3.UP) * 2.2
		await wait_ticks(foe._attack.startup_ticks + 34)
		check(took.size() == (0 if aside else 1), "%s: %s" % ["a step aside" if aside else "the root gets him once", took])
		_arena.player.hurtbox.hit_taken.disconnect(heard)
		foe.queue_free()
		await wait_ticks(120)
	check(_arena.effects.get_children().filter(func(one: Node) -> bool: return one is RootLine).is_empty(), "the roots go back")
	await _close()


func test_the_crossbow_shoots_and_gives_ground() -> void:
	await _open()
	var took: Array[int] = []
	_arena.player.hurtbox.hit_taken.connect(func(hit: Hit) -> void: took.append(hit.damage))
	var foe: Crossbow = _arena.spawn_enemy(Vector3(0.0, 0.05, -9.0), Arena.CROSSBOW)
	check(await _wait_for(foe, func() -> bool: return not took.is_empty(), 420), "the bolt gets him")
	check(foe.global_position.distance_to(_arena.player.global_position) > 5.0, "from afar")
	# he comes near: she rolls back
	await _wait_for(foe, func() -> bool: return foe.state != Enemy.State.ATTACK, 200)
	foe._flee_wait = 0
	foe.global_position = Vector3(0.0, 0.05, -2.0)
	_arena.player.global_position = Vector3(0.0, 0.05, 0.8)
	check(await _wait_for(foe, func() -> bool: return foe.state == Enemy.State.ROLL, 60), "she rolls away")
	await _wait_for(foe, func() -> bool: return foe.state != Enemy.State.ROLL, 60)
	var gap: float = foe.global_position.distance_to(_arena.player.global_position)
	check(gap > 4.5, "and is far again: %.1f" % gap)
	await _close()


func test_a_bolt_stays_in_the_wall() -> void:
	await _open()
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 4.0, 0.4)
	shape.shape = box
	wall.add_child(shape)
	_arena.add_child(wall)
	wall.global_position = Vector3(5.0, 1.0, -4.0)
	var attack: AttackData = load("res://data/attacks/crossbow_shot.tres")
	var bolt: BoltShot = BoltShot.new()
	bolt.setup(_arena.player, _arena.effects, Vector3.FORWARD, attack, 100)
	bolt.position = Vector3(5.0, 1.3, 2.0)
	_arena.effects.add_child(bolt)
	await wait_ticks(60)
	check(is_instance_valid(bolt) and not bolt.is_physics_processing() and absf(bolt.global_position.z + 3.8) < 0.7, "stuck")
	await wait_ticks(200)
	check(not is_instance_valid(bolt), "and then gone")
	await _close()
