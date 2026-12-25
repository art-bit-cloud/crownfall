extends TestCase

var _arena: Arena


func _open() -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	Input.action_release(&"dodge")
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	await tree.process_frame


func _wait_for(enemy: Enemy, state: Enemy.State, limit: int) -> bool:
	for i: int in limit:
		if enemy.state == state:
			return true
		await wait_ticks(1)
	return false


func test_ember_hits_from_afar_and_a_dodge_lets_it_pass() -> void:
	await _open()
	var ember: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -7.0), Arena.EMBER)
	var took: Array[int] = []
	_arena.player.hurtbox.hit_taken.connect(func(hit: Hit) -> void: took.append(hit.damage))
	for i: int in 260:
		await wait_ticks(1)
		if not took.is_empty():
			break
	check(took.size() == 1 and took[0] == 45, "one ember of 45")
	check(ember.global_position.distance_to(_arena.player.global_position) > 5.0, "stayed away")
	took.clear()
	var dodged: bool = false
	for i: int in 260:
		await wait_ticks(1)
		for node: Node in tree.get_nodes_in_group(&"shots"):
			if not dodged and (node as Node3D).global_position.distance_to(_arena.player.global_position) < 2.2:
				dodged = true
				Input.action_press(&"dodge")
		if dodged and tree.get_nodes_in_group(&"shots").is_empty():
			break
	check(dodged and took.is_empty(), "the dodge avoids the ember")
	await _close()


func test_only_an_ability_interrupts_the_overseer() -> void:
	await _open()
	var elite: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -1.8), Arena.OVERSEER)
	check(await _wait_for(elite, Enemy.State.ATTACK, 300), "attacks")
	elite.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0))
	check(elite.state == Enemy.State.ATTACK, "a common blow does not interrupt")
	elite.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0, false, false, true))
	check(elite.state == Enemy.State.HURT, "an ability interrupts")
	check(_arena.director.used() == 0, "slot returned")
	await _close()


func test_overseer_leaps_to_the_marked_spot() -> void:
	await _open()
	var elite: Enemy = _arena.spawn_enemy(Vector3(0.0, 0.05, -4.5), Arena.OVERSEER)
	check(await _wait_for(elite, Enemy.State.ATTACK, 300), "attacks")
	check(elite._attack.shape == AttackData.Shape.LEAP, "leaps from afar")
	var spot: Vector3 = elite._landing
	_arena.player.global_position = Vector3(5.0, 0.05, 5.0)
	await wait_ticks(elite._attack.startup_ticks + 2)
	check(Vector2(elite.global_position.x - spot.x, elite.global_position.z - spot.z).length() < 0.6, "lands on the mark")
	await _close()


func test_king_changes_once_calls_help_and_pays() -> void:
	await _open()
	_arena.player.health.setup(1000000)
	var king: King = _arena.spawn_enemy(Vector3(0.0, 0.05, -6.0), Arena.KING) as King
	king.called_help.connect(_arena._spawn_minions.bind(king))
	await wait_ticks(60)
	king.health.damage(king.health.max_health / 2)
	check(king.state == Enemy.State.ROAR and king.hurtbox.invulnerable, "roars and cannot be hurt")
	await wait_ticks(King.ROAR_TICKS + 2)
	check(king.is_angry and not king.hurtbox.invulnerable, "second phase")
	check(_arena.alive_enemies() == 1 + Arena.MINIONS, "five helpers, got %d" % (_arena.alive_enemies() - 1))
	king.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0, false, false, true))
	check(king.state != Enemy.State.HURT, "never interrupted")
	king.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
	check(_arena.alive_enemies() == 0, "the helpers fall with it")
	check(Session.boss_wins == 1 and _arena.director.used() == 0, "victory counted")
	var items: int = 0
	var legendary: int = 0
	for node: Node in _arena.find_children("*", "", true, false):
		if node is Pickup and (node as Pickup).item != null:
			items += 1
			legendary += int((node as Pickup).item.rarity == Rarity.LEGENDARY)
			check((node as Pickup).item.rarity >= Rarity.RARE, "rare or better")
	check(items == 3 and legendary >= 1, "three items, one legendary, got %d and %d" % [items, legendary])
	await _close()


func test_king_never_repeats_three_times() -> void:
	await _open()
	var king: King = _arena.spawn_enemy(Vector3(0.0, 0.05, -3.0), Arena.KING) as King
	king.set_physics_process(false)
	king.is_angry = true
	for i: int in 200:
		var next: AttackData = king._pick(2.0)
		check(king._recent.count(next) < 2, "no third time")
		king._recent.append(next)
		if king._recent.size() > 2:
			king._recent.pop_front()
	await _close()


func test_packs() -> void:
	check(Arena.pack(1).count(Arena.EMBER) == 0, "the first pack is simple")
	check(Arena.pack(2).count(Arena.EMBER) == 2, "one in three throws")
	check(Arena.pack(3).count(Arena.OVERSEER) == 1, "elite in the third pack")
	check(Arena.pack(8).size() == 1 and Arena.pack(8)[0] == Arena.KING, "the boss closes the danger")
	for number: int in range(1, 60):
		check(Arena.pack(number).count(Arena.EMBER) <= Arena.MAX_EMBERS, "at most three throwers")
