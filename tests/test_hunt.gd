extends TestCase
## The hunt of a match: the server owns the enemies, and each computer shows them and feels only the blows on its own hero.

const STUB: GDScript = preload("res://tests/net_stub.gd")
const SPOT: Vector3 = Vector3(0.5, 0.05, 27.0)

var _host: HuntHost
var _net: Node
var _time: float = 0.0


func _open() -> void:
	Session.reset()
	_net = STUB.new()
	tree.root.add_child(_net)
	_host = HuntHost.new()
	_host.net = _net
	# The packs come when the test asks for them.
	_host._wait_ticks = 1000000
	tree.root.add_child(_host)
	_net.add(1, "Ana", Session.sheet(Session.CLASSES[0]))
	_net.add(2, "Bia", Session.sheet(Session.CLASSES[4]))
	await wait_ticks(4)


func _close() -> void:
	_host.queue_free()
	_net.queue_free()
	await tree.process_frame


## Both send where they are during these ticks. A place at infinity sends nothing.
func _stand(ticks: int, ana: Vector3, bia: Vector3 = Vector3.INF, life_of_ana: float = 1.0) -> void:
	for i: int in ticks:
		_time += 1.0 / 60.0
		if i % 3 == 0:
			_net.guest_moved.emit(1, PackedFloat32Array([_time, ana.x, ana.y, ana.z, 0, 0, 1, 0, life_of_ana]))
			if bia.is_finite():
				_net.guest_moved.emit(2, PackedFloat32Array([_time, bia.x, bia.y, bia.z, 0, 0, 1, 0, 1]))
		await wait_ticks(1)


func _blow(enemy: Enemy, damage: int, stun: int = 0, force: float = 4.0) -> PackedFloat32Array:
	var attack: AttackData = AttackData.new()
	attack.stun_ticks = stun
	attack.poise = force
	var hit: Hit = Hit.new(damage, Vector3.FORWARD, 3.0, false, false, stun > 0).strike_from(attack, enemy.global_position + Vector3.BACK)
	return FoeNews.from_hit(enemy.get(&"number"), hit, false, enemy.global_position)


func _kinds(number: int) -> Array:
	return _net.told.get(number, []).map(func(news: Array) -> int: return news[0])


func test_a_blow_in_numbers() -> void:
	var attack: AttackData = load("res://data/classes/warrior.tres").skill
	var hit: Hit = Hit.new(123, Vector3(0.6, 0.0, -0.8), 5.5, true, true, true).strike_from(attack, Vector3(1, 2, 3), 0.5)
	hit.shoves = true
	var blow: PackedFloat32Array = FoeNews.from_hit(7, hit, true, Vector3.ZERO)
	check(FoeNews.is_good_blow(blow) and int(blow[0]) == 7 and int(blow[2]) & FoeNews.PARRIED != 0, "it travels")
	var back: Hit = FoeNews.to_hit(blow)
	check(back.damage == 123 and back.heavy and back.critical and back.skill and back.shoves, "the same blow")
	check(back.direction.is_equal_approx(hit.direction) and back.origin.is_equal_approx(hit.origin) and is_equal_approx(back.poise(), hit.poise()), "the same force")
	check(back.attack.stun_ticks == attack.stun_ticks and back.attack.breach == attack.breach, "and what it does")
	for change: Array in [[1, NAN], [1, -5.0], [1, 1e9], [2, 999.0], [3, 50.0], [6, 1e6], [19, 9.0]]:
		var bad: PackedFloat32Array = blow.duplicate()
		bad[change[0]] = change[1]
		check(not FoeNews.is_good_blow(bad), "refuses %s" % [change])
	check(not FoeNews.is_good_blow(PackedFloat32Array([1, 2])), "too short")


func test_who_is_here_and_who_is_chased() -> void:
	await _open()
	await _stand(6, Vector3(0, 0, 1008))
	check(_host.heroes.is_empty(), "in the square nobody hunts")
	await _stand(6, SPOT)
	check(_host.heroes.size() == 1 and _kinds(1) == [FoeNews.Kind.WAVE], "through the portal she hears which pack it is")
	var enemy: RuledEnemy = _host._bring(SPOT + Vector3(0, 0, -6), 0, 0.0)
	var alone: int = enemy.health.max_health
	check(enemy.player == _host.heroes[1], "it chases who is there")
	await _stand(50, SPOT)
	await _stand(150, SPOT + Vector3(0, 0, 8), SPOT + Vector3(0, 0, -3))
	check(_kinds(2).count(FoeNews.Kind.BORN) == 1, "who comes later sees who was already there")
	check(enemy.player == _host.heroes[2], "and is chased when nearer")
	var tough: RuledEnemy = _host._bring(SPOT + Vector3(0, 0, -9), 0, 0.0)
	check(absf(tough.health.max_health / float(alone) - 1.0 - HuntHost.TOUGHNESS) < 0.01, "for two they last more")
	await _stand(200, SPOT + Vector3(-60, 0, -27), SPOT + Vector3(-60, 0, -27))
	check(Kingdom.STAGES[0]["wakes"].grow(HuntHost.GIVES_UP).has_point(Vector2(enemy.global_position.x, enemy.global_position.z)) and enemy.has_lost_player(), "nobody is followed out of the place")
	await _stand(20, SPOT + Vector3(0, 0, 8), SPOT)
	_net.guests.erase(2)
	_net.guest_left.emit(2)
	check(enemy.player == _host.heroes[1] and tough.player == _host.heroes[1], "when she leaves they look for the other one")
	await _stand(6, Vector3(0, 0, 1008))
	check(_host.heroes.is_empty() and _host.enemies.is_empty(), "with nobody there the pack goes away")
	await _close()


func test_the_fallen_is_left_alone() -> void:
	await _open()
	await _stand(6, SPOT, SPOT + Vector3(6, 0, 0))
	var enemy: RuledEnemy = _host._bring(SPOT + Vector3(-2, 0, 0), 0, 0.0)
	enemy._change_state(Enemy.State.CHASE)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	await _stand(40, SPOT, SPOT + Vector3(6, 0, 0), 0.0)
	check(_host.heroes[1].is_dead(), "the server knows that she fell")
	check(enemy.player == _host.heroes[2], "and they go to who stands")
	await _stand(40, SPOT, SPOT + Vector3(6, 0, 0), 0.5)
	check(not _host.heroes[1].is_dead() and enemy.player == _host.heroes[1], "she is back")
	await _close()


func test_the_life_belongs_to_the_server() -> void:
	await _open()
	await _stand(6, SPOT, SPOT + Vector3(1, 0, 0))
	var enemy: RuledEnemy = _host._bring(SPOT + Vector3(0, 0, -2), 0, 0.0)
	await _stand(3, SPOT, SPOT + Vector3(1, 0, 0))
	_net.told.clear()
	var before: int = enemy.health.health
	_net.blow_claimed.emit(1, _blow(enemy, 40))
	await _stand(3, SPOT, SPOT + Vector3(1, 0, 0))
	check(enemy.health.health == before - 40, "the blow counts once")
	check(not _kinds(1).has(FoeNews.Kind.STRUCK) and _kinds(2).count(FoeNews.Kind.STRUCK) == 1, "only the others are told of it")
	_net.blow_claimed.emit(3, _blow(enemy, 40))
	var far: PackedFloat32Array = _blow(enemy, 40)
	far[0] = 999
	_net.blow_claimed.emit(1, far)
	check(enemy.health.health == before - 40, "from nobody or on nobody it is nothing")
	await _stand(6, SPOT + Vector3(0, 0, -70), SPOT + Vector3(1, 0, 0))
	_net.blow_claimed.emit(1, _blow(enemy, 40))
	check(enemy.health.health == before - 40, "from too far neither")
	_net.blow_claimed.emit(2, _blow(enemy, 100000))
	await _stand(3, SPOT, SPOT + Vector3(1, 0, 0))
	check(not enemy.is_alive() and _host.alive() == 0, "and it falls once for everybody")
	check(_net.told[1].filter(func(news: Array) -> bool: return news[0] == FoeNews.Kind.ACT and news[3] == Enemy.State.DEAD).size() == 1, "all of them hear it")
	await _close()


func test_one_pack_after_the_other() -> void:
	await _open()
	await _stand(6, SPOT)
	_host._wait_ticks = 0
	await _stand(20, SPOT)
	var count: int = _host.alive()
	check(count >= 6 and _net.told[1].has([FoeNews.Kind.WAVE, 1, true]), "the first pack comes: %d" % count)
	for enemy: RuledEnemy in _host.enemies.values():
		check(enemy.global_position.distance_to(SPOT) > 2.5, "nobody is born on top of her")
		_net.blow_claimed.emit(1, _blow(enemy, 100000))
	await _stand(6, SPOT)
	check(_host.wave == 2 and _net.told[1].has([FoeNews.Kind.WAVE, 1, false]) and _net.told[1].has([FoeNews.Kind.WAVE, 2, false]), "it is over and the next one waits")
	_host.wave = 7
	_host._go_on()
	check(_host.wave == 10, "without the boss and the trail: %d" % _host.wave)
	await _close()


## Every kind does the same in the server and in the computer of a player, and only the hero of that computer is hurt.
func test_every_kind_is_the_same_on_both_sides() -> void:
	await _open()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	arena.position = Vector3(0, 60, 0)
	tree.root.add_child(arena)
	await _stand(6, SPOT)
	for kind: int in HuntHost.KINDS.size():
		_net.told.clear()
		var real: RuledEnemy = _host._bring(SPOT + Vector3(0, 0, -5.0 if kind == HuntHost.KINDS.find(Arena.EMBER) else -1.6), kind, 0.0)
		var tag: String = real.name
		await _stand(1, SPOT)
		var born: Array = _net.told[1].filter(func(news: Array) -> bool: return news[0] == FoeNews.Kind.BORN)[0]
		var seen: GuestEnemy = GuestEnemy.make(HuntHost.KINDS[kind], born)
		seen.setup(arena.player, arena.director, arena.effects, 1.0, born[8])
		# The two bodies are in the same place here: they do not push each other.
		seen.collision_layer = 0
		arena.take_guest(seen)
		seen.set_meta(&"told", 1)
		var claims: Array[PackedFloat32Array] = []
		seen.struck.connect(func(hit: Hit, is_parried: bool) -> void: claims.append(FoeNews.from_hit(seen.number, hit, is_parried, SPOT)))
		check(seen.health.max_health == real.health.max_health, "%s: the same life" % tag)
		var did: Array[Enemy.State] = []
		var shown: Array[Enemy.State] = []
		for tick: int in 520:
			_net.told[1] = []
			await _stand(1, SPOT)
			for news: Array in _net.told[1]:
				if news[0] == FoeNews.Kind.ACT:
					did.append(news[3])
					seen.hear_act(news)
			if _net.moved.has(1) and seen.is_alive():
				seen.hear(_net.moved[1][0], _net.moved[1][1].slice(1, 4)[0] * Vector3.RIGHT + _net.moved[1][1][2] * Vector3.UP + _net.moved[1][1][3] * Vector3.BACK, _net.moved[1][1][4], int(_net.moved[1][1][5]))
			if shown.is_empty() or shown.back() != seen.state:
				shown.append(seen.state)
			if tick == 150:
				var before: int = seen.health.health
				seen.hurtbox.invulnerable = false
				seen.hurtbox.guard = Callable()
				seen.hurtbox.take(FoeNews.to_hit(_blow(seen, 7)))
				check(claims.size() == 1 and seen.health.health == before, "%s: here a blow is only told" % tag)
				_net.blow_claimed.emit(1, claims[0])
			elif tick == 170:
				check(seen.health.health == real.health.health and real.health.health < real.health.max_health, "%s: the same life after it" % tag)
				_net.blow_claimed.emit(1, _blow(real, 1, 60))
			elif tick == 300:
				_net.blow_claimed.emit(1, _blow(real, 1, 0, 900.0))
			elif tick == 500:
				_net.blow_claimed.emit(1, _blow(real, 100000))
			if tick > 60 and tick < 500 and seen.state != Enemy.State.DOWN and real.state != Enemy.State.DOWN and seen._gap.is_zero_approx():
				check(seen.global_position.distance_to(real.global_position) < 2.2, "%s: near the real one at %d: %.2f" % [tag, tick, seen.global_position.distance_to(real.global_position)])
		check(did.has(Enemy.State.ATTACK) and shown.has(Enemy.State.ATTACK), "%s: it strikes on both sides, %s and %s" % [tag, did, shown])
		check(shown.has(Enemy.State.HURT) == did.has(Enemy.State.HURT), "%s: it feels on both sides" % tag)
		check(did.has(Enemy.State.DOWN) == shown.has(Enemy.State.DOWN), "%s: it falls on both sides" % tag)
		check(not real.is_alive() and not seen.is_alive(), "%s: it dies on both sides" % tag)
		check(seen.health.health == 0, "%s: with no life left" % tag)
		real.queue_free()
		seen.queue_free()
		await _stand(3, SPOT)
	arena.queue_free()
	await _close()


## An attack that the server tells hurts the hero of this computer once, and a dodge in his own time saves him.
func test_the_blow_is_felt_where_it_is_seen() -> void:
	Session.reset()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	await wait_ticks(4)
	var where: Vector3 = arena.player.global_position + Vector3(0, 0, -1.3)
	var guest: GuestHero = GuestHero.make("Bia", Session.sheet(Session.CLASSES[4]), arena.effects)
	arena.add_child(guest)
	guest.hear(PackedFloat32Array([0, where.x, where.y, where.z + 1.0, 0, 0, 1, 0, 1]))
	var enemy: GuestEnemy = GuestEnemy.make(Arena.THIEF, [FoeNews.Kind.BORN, 1, 0, 0, where, PI, 300, 300, 1.0, false])
	enemy.setup(arena.player, arena.director, arena.effects, 1.0, 1.0)
	arena.take_guest(enemy)
	var times: Array[int] = [0]
	arena.player.was_hit.connect(func(_heavy: bool) -> void: times[0] += 1)
	for round_of: int in 2:
		var is_dodging: bool = round_of == 1
		var clip: StringName = StringName("%s_0_0" % enemy.data.attacks[0].animation)
		enemy.hear(round_of * 10.0 + 1.0, where, PI, 300)
		enemy.hear_act([FoeNews.Kind.ACT, 1, round_of * 10.0, Enemy.State.ATTACK, 0, clip, arena.player.global_position])
		for tick: int in enemy.data.attacks[0].total_ticks() + 10:
			arena.player.hurtbox.invulnerable = is_dodging
			if is_dodging:
				arena.player._hurt_safe = 2
			await wait_ticks(1)
		check(times[0] == 1, "round %d: struck %d" % [round_of, times[0]])
	check(guest.health.health == guest.health.max_health, "who is of another computer feels it there")
	arena.queue_free()
	await tree.process_frame
