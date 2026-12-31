extends TestCase
## Dragão das Cinzas: over the head of a sword while it flies, down after the pass, brought down by who hurts it up there,
## and its fire burns who stays, not who leaves.

var _arena: Arena


func _open() -> Dragon:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)
	_arena.player.health.setup(1000000)
	var dragon: Dragon = _arena.spawn_enemy(Vector3(0.0, 0.05, -5.0), Arena.DRAGON) as Dragon
	await wait_ticks(2)
	return dragon


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	await tree.process_frame


func _until(limit: int, done: Callable) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await wait_ticks(1)
	return done.call()


func _hit(dragon: Dragon, damage: int) -> void:
	dragon.hurtbox.take(Hit.new(damage, Vector3.FORWARD, 2.0))


func test_the_turn_of_the_flight() -> void:
	var dragon: Dragon = await _open()
	check(dragon.is_flying(), "it comes flying")
	await wait_ticks(60)
	var space: PhysicsDirectSpaceState3D = _arena.get_world_3d().direct_space_state
	var under: Vector3 = dragon.floor_under(dragon.global_position)
	check(dragon.global_position.y - under.y > 6.0, "high")
	check(HitQuery.find(space, under, Vector3.FORWARD, 3.0, 360.0, HitQuery.ENEMY_HURTBOX_MASK).is_empty(), "no sword reaches it there")
	var before: int = _arena.player.health.health
	check(await _until(400, func() -> bool: return dragon.flight == Dragon.Flight.PASS), "it passes")
	var low: float = INF
	while dragon.flight == Dragon.Flight.PASS:
		# over the walls of the arena there is no floor to measure from
		low = minf(low, dragon.global_position.y - _arena.player.global_position.y)
		await wait_ticks(1)
	check(low > 1.0 and low < 4.0, "low, and never into the ground: %.1f" % low)
	check(_arena.player.health.health < before, "the fire burns who stays there")
	check(await _until(600, func() -> bool: return dragon.flight == Dragon.Flight.NONE), "then it comes down")
	check(absf(dragon.global_position.y - dragon.floor_under(dragon.global_position + Vector3.UP).y) < 0.3, "to the ground")
	check(dragon.collision_layer != 0, "and there it is a body")
	var whole: int = dragon.health.health
	_hit(dragon, 100)
	check(dragon.health.health == whole - 100, "a sword hurts it")
	check(await _until(900, func() -> bool: return dragon.flight == Dragon.Flight.LEAVE), "and it leaves again")
	check(await _until(120, func() -> bool: return dragon.flight == Dragon.Flight.ROUND), "to the air")
	await _close()


func test_who_hurts_it_up_there_brings_it_down() -> void:
	var dragon: Dragon = await _open()
	await wait_ticks(40)
	_hit(dragon, 60)
	check(dragon.flight == Dragon.Flight.ROUND, "a little is not enough")
	_hit(dragon, roundi(dragon.health.max_health * Dragon.FALLS_AT))
	check(dragon.flight == Dragon.Flight.FALL, "it falls")
	check(await _until(200, func() -> bool: return dragon.flight == Dragon.Flight.LIE), "to the ground")
	var where: Vector3 = dragon.global_position
	await wait_ticks(100)
	check(dragon.global_position.distance_to(where) < 1.5 and dragon.hurtbox.global_position.y - where.y < 0.5, "and lies there, within reach")
	check(await _until(400, func() -> bool: return dragon.flight == Dragon.Flight.NONE), "then it stands")
	await _close()


func test_the_fire_spares_who_leaves() -> void:
	var dragon: Dragon = await _open()
	check(await _until(400, func() -> bool: return dragon.flight == Dragon.Flight.PASS), "it passes")
	# the light in the chest is the warning
	await wait_ticks(20)
	check(dragon._chest.light_energy > 0.5, "the chest burns before")
	var side: Vector3 = (dragon._curve[4] - dragon._curve[3]).cross(Vector3.UP).normalized()
	_arena.player.global_position += side * 6.0
	var before: int = _arena.player.health.health
	await _until(300, func() -> bool: return dragon.flight != Dragon.Flight.PASS)
	check(_arena.player.health.health == before, "who left is whole")
	await _close()


func test_it_dies_in_the_air_and_on_the_ground() -> void:
	for in_air: bool in [true, false]:
		var dragon: Dragon = await _open()
		await wait_ticks(30)
		if not in_air:
			dragon._fly(Dragon.Flight.FALL)
			await _until(700, func() -> bool: return dragon.flight == Dragon.Flight.NONE)
		_hit(dragon, dragon.health.max_health * 2)
		check(not dragon.is_alive(), "dead")
		await wait_ticks(100)
		check(dragon.global_position.y - dragon.floor_under(dragon.global_position + Vector3.UP).y < 0.4, "and on the ground")
		var id: int = dragon.get_instance_id()
		check(await _until(300, func() -> bool: return not is_instance_id_valid(id)), "and then gone")
		await _close()


func test_in_a_battle_it_fights_the_others() -> void:
	var dragon: Dragon = await _open()
	_arena.player.global_position = Vector3(0.0, 0.05, 9.0)
	var mages: Array[Enemy] = []
	for i: int in 3:
		var mage: SmokeMage = _arena.spawn_enemy(Vector3(-3.0 + 3.0 * i, 0.05, -9.0), Arena.MAGE, 1.0, 1.0, false) as SmokeMage
		mage.side = 2
		mage.rival_harm = 0.45
		mage.befriend()
		mages.append(mage)
	dragon.side = 1
	dragon.rival_harm = 0.5
	await wait_ticks(Enemy.SPAWN_TICKS)
	var whole: int = 0
	for mage: Enemy in mages:
		mage.fight(dragon, _arena.director)
		whole += mage.health.health
	var turns: EncounterDirector = EncounterDirector.new()
	tree.root.add_child(turns)
	dragon.fight(mages[1], turns)
	var hero: int = _arena.player.health.health
	var was_down: bool = false
	for i: int in 2200:
		await wait_ticks(1)
		was_down = was_down or dragon.flight == Dragon.Flight.LIE
	var left: int = 0
	for mage: Variant in mages:
		left += (mage as Enemy).health.health if is_instance_valid(mage) else 0
	print("DRAGON_BATTLE dragon %d of %d, mages %d of %d, fell %s, hero lost %d" % [dragon.health.health, dragon.health.max_health, left, whole, was_down, hero - _arena.player.health.health])
	check(dragon.health.health < dragon.health.max_health, "the mages reach it")
	check(left < whole, "and it burns them")
	await _close()
	turns.queue_free()


func test_the_stone_of_the_cyclops_brings_it_down() -> void:
	var dragon: Dragon = await _open()
	var giant: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -8.0), Arena.CYCLOPS, 1.0, 1.0, false)
	giant.side = 2
	dragon.side = 1
	giant.rival_harm = 0.5
	giant.fight(dragon, _arena.director)
	await wait_ticks(Enemy.SPAWN_TICKS + 2)
	var fell: bool = false
	for i: int in 5:
		if not dragon.is_flying():
			break
		giant._attack = giant.data.attacks[4]
		giant._change_state(Enemy.State.ATTACK)
		dragon._limit = 100000
		fell = await _until(giant._attack.total_ticks() + 60, func() -> bool: return dragon.flight == Dragon.Flight.FALL)
		if fell:
			break
	check(fell, "one of them reaches it")
	await _close()


func test_the_feet_stay_where_they_step() -> void:
	var dragon: Dragon = await _open()
	dragon._fly(Dragon.Flight.FALL)
	await _until(700, func() -> bool: return dragon.flight == Dragon.Flight.NONE)
	var walked: int = 0
	var slid: float = 0.0
	var off: float = 0.0
	var before: Array[Vector3] = [Vector3.INF, Vector3.INF]
	await wait_ticks(20)
	for i: int in 420:
		dragon._limit = 100000
		# it goes after who walks around it
		_arena.player.global_position = dragon.middle + Vector3(cos(i * 0.012), 0.0, sin(i * 0.012)) * 7.0
		await wait_ticks(1)
		if dragon.flight != Dragon.Flight.NONE:
			break
		walked += 1 if dragon.visual.current_clip() == "walk" else 0
		for k: int in 2:
			var foot: DragonBody.Foot = dragon._body.feet[k]
			var is_held: bool = foot.is_down and foot.step < 0.0
			if is_held and before[k] != Vector3.INF:
				slid = maxf(slid, Vector2(foot.now.x - before[k].x, foot.now.z - before[k].z).length())
				off = maxf(off, absf(foot.now.y - foot.rest_height - dragon.floor_under(foot.now + Vector3.UP * 0.5).y))
			before[k] = foot.now if is_held else Vector3.INF
	print("DRAGON_FEET walked %d ticks, slid %.3f m in a tick, %.3f m off the ground" % [walked, slid, off])
	check(walked > 40, "it walks: %d" % walked)
	check(slid < 0.02, "a foot on the ground does not slide: %.3f" % slid)
	check(off < 0.08, "nor goes into it, nor over it: %.3f" % off)
	await _close()
