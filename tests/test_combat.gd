extends TestCase

var _arena: Arena


func _open() -> Arena:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)
	return _arena


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	for action: StringName in [&"attack", &"spin", &"dodge", &"potion", &"stance", &"move_right"]:
		Input.action_release(action)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame


func _dummy(where: Vector3, max_health: int = 100000) -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 1.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.set_physics_process(false)
	enemy.health.setup(max_health)
	return enemy


func _press(action: StringName) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)


func _count_hits(enemy: Enemy) -> Array[int]:
	var hits: Array[int] = [0]
	enemy.hurtbox.hit_taken.connect(func(_hit: Hit) -> void: hits[0] += 1)
	return hits


func test_each_swing_hits_each_target_once() -> void:
	await _open()
	var front: Array[Array] = []
	for x: float in [-0.9, 0.0, 0.9]:
		front.append(_count_hits(_dummy(Vector3(x, 0.0, -1.6))))
	var behind: Array[int] = _count_hits(_dummy(Vector3(0.0, 0.0, 2.0)))
	await wait_ticks(2)
	await _press(&"attack")
	await wait_ticks(50)
	for hits: Array in front:
		check(hits[0] == 1, "one hit per target, got %d" % hits[0])
	check(behind[0] == 0, "nobody behind is hit")
	await _close()


func test_spin_hits_forty_targets_around() -> void:
	await _open()
	var all: Array[Array] = []
	for i: int in 40:
		var ring: float = 1.5 if i % 2 == 0 else 2.8
		all.append(_count_hits(_dummy(Vector3(ring, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 40.0))))
	await wait_ticks(2)
	await _press(&"spin")
	await wait_ticks(40)
	var total: int = 0
	for hits: Array in all:
		total += 1 if hits[0] == 1 else 0
	check(total == 40, "40 of 40 hit once, got %d" % total)
	await _close()


func test_walls_block_the_blow() -> void:
	await _open()
	# Pillar from x -7.8 to -6.2.
	_arena.player.global_position = Vector3(-5.6, 0.05, -7.0)
	var enemy: Enemy = _dummy(Vector3(-8.4, 0.0, -7.0))
	var hits: Array[int] = _count_hits(enemy)
	await wait_ticks(3)
	await _press(&"spin")
	await wait_ticks(40)
	check(hits[0] == 0, "pillar protects")
	enemy.global_position = Vector3(-3.0, 0.0, -7.0)
	_arena.player.spin_ticks = 0
	await wait_ticks(3)
	await _press(&"spin")
	await wait_ticks(40)
	check(hits[0] == 1, "same distance without the pillar hits")
	await _close()


func test_combo_takes_76_ticks_with_impact() -> void:
	await _open()
	var enemy: Enemy = _dummy(Vector3(0.0, 0.0, -1.5))
	var ticks: Array[int] = []
	enemy.hurtbox.hit_taken.connect(func(_hit: Hit) -> void: ticks.append(Engine.get_physics_frames()))
	Input.action_press(&"attack")
	await wait_ticks(250)
	Input.action_release(&"attack")
	check(ticks.size() >= 7, "holding attack repeats the combo")
	if ticks.size() >= 7:
		# 78 without luck. A critical hit stops time for 2 more ticks on each of the first two blows and 1 more on the third.
		var length: int = ticks[3] - ticks[0]
		check(length >= 76 and length <= 83, "combo length 76 to 83, got %d" % length)
	await _close()


func test_dodge_distance_and_safe_ticks() -> void:
	await _open()
	var player: Player = _arena.player
	await wait_ticks(5)
	var start: Vector3 = player.global_position
	Input.action_press(&"move_right")
	Input.action_press(&"dodge")
	var safe: int = 0
	var began: bool = false
	for i: int in 40:
		await wait_ticks(1)
		began = began or player.state == Player.State.DODGE
		if player.is_invulnerable():
			safe += 1
		if began and player.state != Player.State.DODGE:
			break
	check(safe == Player.DODGE_SAFE_TICKS, "18 safe ticks, got %d" % safe)
	check_near(player.global_position.x - start.x, Player.DODGE_DISTANCE, 0.35, "dodge distance")
	await _close()


func test_dodge_cancels_an_attack_and_buffer_waits() -> void:
	await _open()
	await _press(&"attack")
	await wait_ticks(3)
	check(_arena.player.state == Player.State.ATTACK, "attacking")
	await _press(&"dodge")
	await wait_ticks(2)
	check(_arena.player.state == Player.State.DODGE, "dodge cancels")
	await wait_ticks(16)
	await _press(&"attack")
	await wait_ticks(9)
	check(_arena.player.state == Player.State.ATTACK, "attack pressed during the dodge comes out")
	await _close()


func test_damage_safe_time_potion_and_death_once() -> void:
	await _open()
	var player: Player = _arena.player
	var deaths: Array[int] = [0]
	player.died.connect(func() -> void: deaths[0] += 1)
	check(player.hurtbox.take(Hit.new(300, Vector3.RIGHT, 1.0)), "first hit lands")
	check(not player.hurtbox.take(Hit.new(300, Vector3.RIGHT, 1.0)), "second hit in the same tick is ignored")
	check(player.health.health == 100, "damage applied once")
	await _press(&"potion")
	await wait_ticks(2)
	check(player.health.health == 300, "potion heals half")
	await wait_ticks(25)
	player.hurtbox.take(Hit.new(9999, Vector3.RIGHT, 1.0))
	player.hurtbox.take(Hit.new(9999, Vector3.RIGHT, 1.0))
	check(deaths[0] == 1 and player.is_dead(), "dies once")
	await wait_ticks(Arena.RESPAWN_TICKS + 5)
	check(not player.is_dead() and player.health.health == 400, "comes back whole within 3 s")
	await _close()


func test_enemy_warns_then_hits_and_can_be_interrupted() -> void:
	await _open()
	var enemy: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -1.4))
	var took: Array[int] = []
	_arena.player.hurtbox.hit_taken.connect(func(hit: Hit) -> void: took.append(hit.damage))
	var warned: int = 0
	for i: int in 200:
		await wait_ticks(1)
		if enemy.state == Enemy.State.ATTACK and took.is_empty():
			warned += 1
		if not took.is_empty():
			break
	# It chooses between its blows: the quickest one warns for 34 ticks and none of them passes 100.
	check(warned >= 34, "at least 34 ticks of warning, got %d" % warned)
	check(took.size() == 1 and took[0] >= 68 and took[0] <= 100, "one blow, got %s" % str(took))
	for i: int in 400:
		await wait_ticks(1)
		if enemy.state == Enemy.State.ATTACK and enemy._state_ticks < 5:
			break
	check(_arena.director.used() == 1, "slot in use while attacking")
	enemy.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0))
	check(enemy.state == Enemy.State.HURT and _arena.director.used() == 0, "interrupted and slot returned")
	await _close()


func test_a_blow_near_the_end_of_the_warning_does_not_stop_the_enemy() -> void:
	await _open()
	var enemy: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -1.4))
	for i: int in 200:
		await wait_ticks(1)
		if enemy.state == Enemy.State.ATTACK and enemy._state_ticks > enemy._attack.startup_ticks * Enemy.COMMITTED + 1:
			break
	enemy.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0))
	check(enemy.state == Enemy.State.ATTACK, "a common blow is too late")
	enemy.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0, false, false, true))
	check(enemy.state == Enemy.State.HURT, "an ability still interrupts")
	await _close()


func test_no_slot_is_lost_in_100_deaths_while_attacking() -> void:
	await _open()
	var drops: Array[int] = [0]
	for i: int in 100:
		var enemy: Enemy = _dummy(Vector3(0.0, 0.05, -1.4), 10)
		enemy.died.connect(func(_enemy: Enemy) -> void: drops[0] += 1)
		_arena.director._wait_ticks = 0
		check(_arena.director.request(enemy, 1), "slot available on death %d" % i)
		enemy._change_state(Enemy.State.ATTACK)
		enemy.hurtbox.take(Hit.new(10, Vector3.FORWARD, 1.0))
		enemy.hurtbox.take(Hit.new(10, Vector3.FORWARD, 1.0))
		enemy.queue_free()
	check(_arena.director.used() == 0, "all slots returned")
	check(drops[0] == 100, "died exactly once each, got %d" % drops[0])
	await _close()


func test_director_limits_attackers() -> void:
	await _open()
	for i: int in 10:
		_arena.spawn_enemy(Vector3(3.0, 0.05, 0.0).rotated(Vector3.UP, TAU * i / 10.0))
	_arena.player.health.setup(1000000)
	var most: int = 0
	for i: int in 400:
		await wait_ticks(1)
		var attacking: int = 0
		for node: Node in tree.get_nodes_in_group(&"enemies"):
			var enemy: Enemy = node as Enemy
			if enemy.state == Enemy.State.ATTACK and enemy._state_ticks <= enemy._attack.startup_ticks:
				attacking += 1
		most = maxi(most, attacking)
	check(most >= 2 and most <= EncounterDirector.CAPACITY, "between 2 and 3 attack together, got %d" % most)
	await _close()


func test_enemies_walk_around_pillars() -> void:
	await _open()
	_arena.player.global_position = Vector3(-7.0, 0.05, -4.5)
	_arena.player.health.setup(1000000)
	var enemy: Enemy = _arena.spawn_enemy(Vector3(-7.0, 0.05, -11.0))
	await wait_ticks(300)
	check(enemy.global_position.distance_to(_arena.player.global_position) < 4.5,
			"reached the player, distance %.1f" % enemy.global_position.distance_to(_arena.player.global_position))
	await _close()


func test_aim_assist() -> void:
	var offsets: Array[Vector3] = [Vector3(0, 0, -4), Vector3(2, 0, -2), Vector3(0, 0, 1)]
	check(AimAssist.pick(Vector3.FORWARD, offsets, -1) == 0, "prefers the pointed one")
	check(AimAssist.pick(Vector3.ZERO, offsets, -1) == 2, "without direction, the nearest")
	check(AimAssist.pick(Vector3.LEFT, offsets, -1) == -1, "nobody within 60 degrees")
	var near_tie: Array[Vector3] = [Vector3(0.1, 0, -2), Vector3(-0.2, 0, -2)]
	check(AimAssist.pick(Vector3.FORWARD, near_tie, 1) == 1, "keeps the current target on a near tie")
	check_near(AimAssist.lunge_distance(4.5), 2.0, 0.001, "lunge limit")
	check_near(AimAssist.lunge_distance(2.0), 0.5, 0.001, "stops at 1.5 m")
	check_near(AimAssist.lunge_distance(-1.0), 0.4, 0.001, "no target")


func test_mashing_a_cooling_spin_does_not_stop_the_attack() -> void:
	await _open()
	_dummy(Vector3(0, 0.05, -1.5))
	_arena.player.spin_ticks = 200
	Input.action_press(&"attack")
	await wait_ticks(2)
	for i: int in 12:
		await _press(&"spin")
		await wait_ticks(4)
	check(_arena.player.spin_ticks > 0, "spin stays on cooldown")
	check(_arena.player.state == Player.State.ATTACK and _arena.player._combo_index != 1, "the combo goes on")
	await _close()


func test_walk_key_walks() -> void:
	await _open()
	Input.action_press(&"move_right")
	await wait_ticks(20)
	check_near(_arena.player.velocity.length(), _arena.player.speed, 0.1, "runs")
	Input.action_press(&"walk")
	await wait_ticks(20)
	check_near(_arena.player.velocity.length(), _arena.player.speed * Player.WALK_FACTOR, 0.1, "walks")
	Input.action_release(&"walk")
	await _close()


func test_stance_key_puts_the_sword_away_and_an_attack_draws_it() -> void:
	await _open()
	var player: Player = _arena.player
	var holder: BoneAttachment3D = player.visual._weapon as BoneAttachment3D
	check(player.is_armed and holder.bone_name == CharacterVisual.HAND, "starts with the sword in the hand")
	await _press(&"stance")
	await wait_ticks(1)
	check(not player.is_armed, "relaxed")
	await wait_ticks(Player.SHEATHE_TICKS + 1)
	check(holder.bone_name == "spine", "sword on the back")
	Session.stats_changed.emit()
	check((player.visual._weapon as BoneAttachment3D).bone_name == "spine", "another sword also goes to the back")
	await _press(&"stance")
	await wait_ticks(Player.DRAW_TICKS + 2)
	check(player.is_armed and (player.visual._weapon as BoneAttachment3D).bone_name == CharacterVisual.HAND, "drawn again")
	await _press(&"stance")
	await wait_ticks(Player.SHEATHE_TICKS + 2)
	await _press(&"attack")
	await wait_ticks(1)
	check(player.state == Player.State.ATTACK and player.is_armed, "the attack comes at once")
	check((player.visual._weapon as BoneAttachment3D).bone_name == CharacterVisual.HAND, "with the sword in the hand")
	await _close()


func test_an_ability_asked_during_a_blow_comes_out_after_it() -> void:
	for asked_at: int in [3, 10, 16]:
		await _open()
		var player: Player = _arena.player
		_dummy(Vector3(0, 0.05, -1.5))
		player._start_attack(player.hero.combo[2], Vector3.ZERO)
		await wait_ticks(asked_at)
		await _press(&"spin")
		await _press(&"attack")
		check(player.is_using(player.hero.combo[2]), "the blow is not cut")
		var came: bool = false
		for i: int in 50:
			await wait_ticks(1)
			came = came or player.is_using(player.hero.skills()[0])
		check(came, "Q asked at tick %d comes out, even with a click after it" % asked_at)
		await _close()


func test_the_dodge_ends_the_pause_of_the_blow() -> void:
	await _open()
	await _press(&"attack")
	await wait_ticks(3)
	HitStop.request(30)
	await wait_ticks(2)
	check(HitStop.is_active(), "paused")
	await _press(&"dodge")
	await wait_ticks(1)
	check(_arena.player.state == Player.State.DODGE and not HitStop.is_active(), "the dodge comes out at once")
	_arena.player._dodge_cooldown = 40
	HitStop.request(5)
	await wait_ticks(2)
	await _press(&"dodge")
	check(HitStop.is_active(), "a dodge that is not ready does not end it")
	await _close()
