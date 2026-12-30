extends TestCase
## Capataz das Correntes: sequences, guard, steps, anger and the resistance to dizziness.

var _arena: Arena


func _open() -> Chainer:
	Session.reset()
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(2)
	_arena.player.health.setup(1000000)
	var boss: Chainer = _arena.spawn_enemy(Vector3(0.0, 0.05, -2.6), Arena.CHAINER) as Chainer
	boss.guard_chance = 0.0
	boss.step_chance = 0.0
	return boss


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	await wait_ticks(2)


func _wait_state(boss: Enemy, wanted: Enemy.State, limit: int) -> bool:
	for i: int in limit:
		if boss.state == wanted:
			return true
		await wait_ticks(1)
	return false




func test_body_has_every_clip() -> void:
	var boss: Chainer = await _open()
	for clip: StringName in [&"idle", &"walk", &"guard", &"parry", &"step_l", &"step_r", &"roar", &"arrive", &"hurt", &"broken", &"death"]:
		check(boss.visual.has_clip(clip), "clip %s" % clip)
	var blows: Array[AttackData] = boss.data.attacks.duplicate()
	blows.append_array([boss.counter, boss.stamp])
	for attack: AttackData in blows:
		var next: AttackData = attack
		while next != null:
			check(boss.visual.has_clip(next.animation), "clip %s" % next.animation)
			check(next.startup_ticks >= 26, "%s warns" % next.animation)
			next = next.follow
	await _close()


func test_blows_come_in_sequence() -> void:
	var boss: Chainer = await _open()
	boss.more_blows = Vector2i(2, 2)
	check(await _wait_state(boss, Enemy.State.ATTACK, 300), "attacks")
	var seen: Array[StringName] = []
	for i: int in 260:
		if boss.state == Enemy.State.ATTACK and (seen.is_empty() or seen[-1] != boss._attack.animation):
			seen.append(boss._attack.animation)
		if boss.state != Enemy.State.ATTACK:
			break
		_arena.player.global_position = boss.global_position + boss.get_facing() * 2.2
		await wait_ticks(1)
	check(seen == ([&"lash", &"lash_back", &"slam"] as Array[StringName]), "sequence %s" % [seen])
	check(boss._rest > 0, "rests after it")
	check(_arena.director.used() == 0, "slot returned")
	await _close()


func test_guard_stops_blows_and_answers() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	boss._begin(Chainer.Act.GUARD)
	var ahead: Vector3 = boss.get_facing()
	var before: int = boss.health.health
	boss.hurtbox.take(Hit.new(100, -ahead, 1.0))
	check(before - boss.health.health == 15, "the chain takes most of it")
	check(boss.act() == Chainer.Act.PARRY, "parries")
	_arena.player.global_position = boss.global_position + ahead * 2.0
	check(await _wait_state(boss, Enemy.State.ATTACK, 40) and boss._attack.animation == &"kick", "answers with the kick")
	await _close()


func test_ability_breaks_the_guard() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	boss._begin(Chainer.Act.GUARD)
	var before: int = boss.health.health
	boss.hurtbox.take(Hit.new(100, -boss.get_facing(), 1.0, false, false, true))
	check(before - boss.health.health == 100, "all of the damage")
	check(boss.state == Enemy.State.HURT and boss.act() == Chainer.Act.NONE, "the guard is gone")
	await _close()


func test_dizziness_wears_out() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	var times: Array[int] = []
	for i: int in 4:
		boss.stun(100)
		times.append(boss._hurt_ticks if boss.state == Enemy.State.HURT else 0)
		boss._change_state(Enemy.State.CHASE)
	check(times[0] > times[1] and times[1] > times[2] and times[3] == 0, "each one shorter %s" % [times])
	await _close()


func test_roars_once_and_gets_faster() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	boss.hurtbox.take(Hit.new(boss.health.max_health / 2 + 1, Vector3.FORWARD, 1.0))
	await wait_ticks(2)
	check(boss.state == Enemy.State.ROAR and boss.is_angry, "roars")
	check(await _wait_state(boss, Enemy.State.CHASE, 200), "comes back")
	check(not boss.hurtbox.invulnerable, "can be hurt again")
	var plain: AttackData = boss.data.attacks[1]
	boss._attack = plain
	boss._change_state(Enemy.State.ATTACK)
	check(boss._attack.startup_ticks < plain.startup_ticks, "shorter warning")
	check(boss._cooldowns.has(plain), "same cooldown")
	await _close()


func test_steps_aside_without_leaving_the_fight() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	var from: Vector3 = boss.global_position
	boss._side = 1.0
	boss._begin(Chainer.Act.STEP)
	await wait_ticks(Chainer.STEP_TICKS + 1)
	var way: float = from.distance_to(boss.global_position)
	check(way > 1.0 and way < 3.0, "%.1f m" % way)
	check(boss.act() == Chainer.Act.NONE, "goes on")
	await _close()


func test_arrives_and_fights() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	boss.arrive()
	await wait_ticks(20)
	check(boss.state == Enemy.State.ROAR and boss.visual.current_clip() == "arrive", "walks in")
	check(await _wait_state(boss, Enemy.State.CHASE, Chainer.ARRIVE_TICKS + 10), "then fights")
	await _close()


func test_falls_limp_with_the_new_bones() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	boss.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 2.0))
	await wait_ticks(boss.data.impact.limp_from_ticks + 100)
	# The physics lets go of the body as soon as it lies still, so what counts is that it fell and where it is.
	check(boss._ragdoll_began, "limp")
	var hips: Vector3 = boss.visual.bone_point(&"hips")
	check(hips.distance_to(boss.global_position) < 4.0 and hips.y < 1.2, "lies near, at %v" % hips)
	await _close()


func test_loses_who_is_hidden() -> void:
	var boss: Chainer = await _open()
	await _wait_state(boss, Enemy.State.CHASE, 120)
	boss.guard_chance = 1.0
	boss.more_blows = Vector2i(2, 2)
	boss.blind(400, _arena.player.global_position)
	var struck: bool = false
	for i: int in 150:
		await wait_ticks(1)
		struck = struck or boss.state == Enemy.State.ATTACK or boss.act() != Chainer.Act.NONE
	check(not struck, "neither strikes nor guards")
	check(boss.global_position.distance_to(_arena.player.global_position) < 8.0, "looks around the last place")
	await _close()
