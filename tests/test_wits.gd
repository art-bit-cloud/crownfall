extends TestCase
## Parry, roll and the way the pack closes around the player.

var _arena: Arena


func _open() -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	EnemyWits._guard_wait_until = 0
	EnemyWits._roll_wait_until = 0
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


func _skeleton(where: Vector3, changes: Dictionary = {}) -> Enemy:
	var enemy: Enemy = _arena.spawn_enemy(where)
	enemy.health.setup(100000)
	var temper: Temper = enemy._wits.temper.duplicate()
	for name: String in changes:
		temper.set(name, changes[name])
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = temper
	enemy._wits.temper = temper
	await wait_ticks(Enemy.SPAWN_TICKS + 2)
	return enemy


func _blow(enemy: Enemy, skill: bool = false) -> bool:
	var way: Vector3 = enemy.global_position - _arena.player.global_position
	way.y = 0.0
	return enemy.hurtbox.take(Hit.new(10, way.normalized(), 0.5, false, false, skill))


func test_repeated_blows_meet_a_guard_and_a_counter() -> void:
	await _open()
	var enemy: Enemy = await _skeleton(Vector3(0.0, 0.05, -1.8), {"parry_chance": 1.0, "parry_ready_chance": 0.0})
	check(_blow(enemy), "the first blow lands")
	await wait_ticks(4)
	_blow(enemy)
	check(enemy.state == Enemy.State.GUARD, "the second one makes it raise the guard")
	await wait_ticks(4)
	var before: int = enemy.health.health
	check(not _blow(enemy) and enemy.health.health == before, "the third one stops on it")
	check(enemy.state == Enemy.State.ATTACK and enemy._attack == enemy.data.temper.counter, "strikes back")
	check(enemy._warning != null, "with a warning on the floor")
	await wait_ticks(120)
	check(enemy._wits._guard_wait > 0, "waits before another guard")
	await _close()


func test_an_ability_and_the_back_go_through_the_guard() -> void:
	await _open()
	var enemy: Enemy = await _skeleton(Vector3(0.0, 0.05, -1.8))
	enemy._face(enemy._toward_player(), TAU)
	enemy._change_state(Enemy.State.GUARD)
	check(_blow(enemy, true), "an ability lands")
	enemy._change_state(Enemy.State.GUARD)
	enemy._face(-enemy._toward_player(), TAU)
	check(_blow(enemy), "a blow on the back lands")
	await _close()


func test_guard_ends_by_itself() -> void:
	await _open()
	var enemy: Enemy = await _skeleton(Vector3(0.0, 0.05, -2.5))
	enemy._change_state(Enemy.State.GUARD)
	await wait_ticks(enemy.data.temper.guard_ticks + 2)
	check(enemy.state != Enemy.State.GUARD, "lowers it")
	check(not enemy.hurtbox.invulnerable, "and can be hurt")
	await _close()


func test_rolls_out_of_an_ability() -> void:
	await _open()
	var enemy: Enemy = await _skeleton(Vector3(0.0, 0.05, -2.4), {"roll_chance": 1.0, "roll_reaction": 3})
	enemy._give_slot_back()
	enemy._change_state(Enemy.State.CHASE)
	var from: Vector3 = enemy.global_position
	_arena.player._start_attack(_arena.player.hero.skill, Vector3.FORWARD)
	var rolled: bool = false
	for i: int in 24:
		await wait_ticks(1)
		rolled = rolled or enemy.state == Enemy.State.ROLL
	check(rolled, "rolls")
	await wait_ticks(40)
	check(enemy.global_position.distance_to(from) > 1.8, "goes away: %.1f m" % enemy.global_position.distance_to(from))
	check(not enemy.hurtbox.invulnerable, "can be hurt after it")
	await _close()


func test_one_guard_at_a_time_in_the_pack() -> void:
	await _open()
	var pack: Array[Enemy] = []
	for i: int in 3:
		pack.append(await _skeleton(Vector3(i - 1.0, 0.05, -1.8), {"parry_chance": 1.0}))
	for turn: int in 2:
		for enemy: Enemy in pack:
			_blow(enemy)
		await wait_ticks(2)
	var up: int = 0
	for enemy: Enemy in pack:
		up += 1 if enemy.state == Enemy.State.GUARD else 0
	check(up == 1, "%d on guard" % up)
	await _close()


func test_the_pack_closes_around_the_player() -> void:
	await _open()
	for i: int in 5:
		var enemy: Enemy = await _skeleton(Vector3(-1.0 + i * 0.5, 0.05, -6.0))
		enemy.seat = -PI / 2.0 + i * 0.05
	_arena.director.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_ticks(420)
	var angles: Array[float] = []
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		var away: Vector3 = (node as Node3D).global_position - _arena.player.global_position
		angles.append(atan2(away.z, away.x))
	angles.sort()
	var widest: float = TAU - (angles[-1] - angles[0])
	for i: int in angles.size() - 1:
		widest = maxf(widest, angles[i + 1] - angles[i])
	check(widest < 3.6, "the widest gap is %.1f rad" % widest)
	await _close()
