extends TestCase
## The Bispo de Cera and the Duelista de Espelhos in their own place: marks, wax, prayer, mirror, copies, the change and the end.

var _lab: BossLab
var _boss: GrandBoss
var _hero: Player
var _took: Array[int] = []


func _open(who: StringName) -> void:
	seed(7)
	Session.reset()
	Settings.using_controller = false
	_lab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	_lab.which = who
	tree.root.add_child(_lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hero = _lab.player
	_hero.has_controls = false
	_hero.health.setup(1000000)
	_took.clear()
	_hero.hurtbox.hit_taken.connect(func(hit: Hit) -> void: _took.append(hit.damage))
	_begin()
	await wait_ticks(4)


func _begin() -> void:
	_boss = _lab.boss
	_boss.is_awake = true
	_boss.rests = 1000000


func _close() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_lab.free()
	await tree.process_frame


## The boss looks along -Z from the middle.
func _place(hero: Vector3) -> void:
	HitStop.clear()
	_boss.clean()
	_boss.global_position = Vector3(0.0, 0.05, 0.0)
	_boss._was = _boss.global_position
	_boss.visual.rotation.y = 0.0
	_hero.respawn(hero + Vector3.UP * 0.05)
	_hero.health.setup(1000000)
	_hero.hurtbox.invulnerable = false
	_hero._hurt_safe = 0
	await wait_ticks(2)
	_took.clear()


func _strike(path: String) -> BossAttack:
	var attack: BossAttack = load("res://data/attacks/%s.tres" % path)
	_boss.strike_with(attack)
	_boss.rests = 1000000
	return attack


func _finish(limit: int = 600) -> void:
	for i: int in limit:
		if _boss.state == Enemy.State.CHASE:
			return
		await wait_ticks(1)


func _change() -> void:
	_boss.health.damage(_boss.health.health - _boss.health.max_health / 2)
	await wait_ticks(3)
	await _finish()
	_boss.rests = 1000000


func test_every_blow_is_announced_and_has_its_clip() -> void:
	for who: String in ["wax_bishop", "mirror_duelist"]:
		var data: EnemyData = load("res://data/enemies/%s.tres" % who)
		var book: Dictionary = BossClips.ALL[&"bishop" if who == "wax_bishop" else &"duelist"]
		for attack: AttackData in data.attacks:
			check(attack is BossAttack and (attack as BossAttack).kind != &"", "%s: the blow has a kind" % attack.animation)
			check(book.has(attack.animation), "%s has a clip" % attack.animation)
			check(attack.startup_ticks >= 22, "%s warns before (%d)" % [attack.animation, attack.startup_ticks])


func test_bishop_blows_hurt_in_the_mark_only() -> void:
	await _open(&"bishop")
	for case: Array in [["bishop_slam", Vector3(0.0, 0.0, -2.6), Vector3(0.0, 0.0, 3.5)], ["bishop_sweep", Vector3(0.0, 0.0, -2.6), Vector3(0.0, 0.0, 3.0)]]:
		for inside: bool in [true, false]:
			await _place(Vector3(0.0, 0.0, -2.8))
			var attack: BossAttack = _strike(case[0])
			await wait_ticks(floori(attack.startup_ticks * attack.aim_share) + 1)
			_hero.global_position = case[1 if inside else 2]
			var before: int = -1
			for i: int in attack.total_ticks():
				if before < 0 and not _took.is_empty():
					before = _boss._state_ticks
				if _boss.state != Enemy.State.ATTACK or _boss._state_ticks > attack.startup_ticks + attack.active_ticks:
					break
				await wait_ticks(1)
			check(_took.is_empty() != inside, "%s inside=%s took %s" % [case[0], inside, _took])
			check(not inside or before >= attack.startup_ticks, "%s never hurts before its time (%d)" % [case[0], before])
			await _finish()
	await _close()


func test_wax_holds_the_feet_and_a_dodge_frees() -> void:
	await _open(&"bishop")
	await _place(Vector3(0.0, 0.0, -7.0))
	(_boss as WaxBishop).pool(_hero.global_position, 2.1, 400)
	await wait_ticks(70)
	check(_hero.mire < 1.0, "wax slows")
	check(_hero.health.health == 1000000 - 16, "it burns in doses (%d)" % (1000000 - _hero.health.health))
	_hero._change_state(Player.State.DODGE)
	await wait_ticks(2)
	check(not _hero.is_stuck(), "a dodge frees")
	await _close()


func test_the_long_arm_pulls_to_him() -> void:
	await _open(&"bishop")
	await _place(Vector3(0.0, 0.0, -6.0))
	_strike("bishop_grab")
	await _finish()
	await wait_ticks(40)
	check(_took.size() == 2, "the grip and the pull (%s)" % [_took])
	check(_boss._far_from(_hero) < 3.6, "pulled near him (%.1f)" % _boss._far_from(_hero))
	await _close()


func test_prayer_heals_until_the_candles_break() -> void:
	await _open(&"bishop")
	await _place(Vector3(0.0, 0.0, -9.0))
	_boss.health.damage(roundi(_boss.health.max_health * 0.3))
	var low: int = _boss.health.health
	var attack: BossAttack = _strike("bishop_pray")
	await wait_ticks(attack.startup_ticks + 70)
	check(_boss.health.health > low, "the candles heal")
	var bishop: WaxBishop = _boss
	check(bishop._burning() == 3, "three candles (%d)" % bishop._burning())
	for candle: WaxCandle in bishop._candles.duplicate():
		candle.hurtbox.take(Hit.new(100000, Vector3.FORWARD, 0.0))
	HitStop.clear()
	await wait_ticks(6)
	check(_boss.state == Enemy.State.HURT, "without candles he is open")
	await _close()


func test_mirror_sends_back_only_what_comes_from_ahead() -> void:
	await _open(&"duelist")
	await _place(Vector3(0.0, 0.0, -2.4))
	var full: int = _boss.health.health
	_strike("duelist_guard")
	await wait_ticks(40)
	check(not _boss.hurtbox.take(Hit.new(100, Vector3(0.0, 0.0, 1.0), 0.0)), "the front is a mirror")
	HitStop.clear()
	await wait_ticks(3)
	check(_boss.health.health == full, "the guarded blow takes nothing")
	check(_took.size() == 1 and _took[0] <= 70, "and comes back smaller (%s)" % [_took])
	check(_boss.hurtbox.take(Hit.new(100, Vector3(0.0, 0.0, -1.0), 0.0)), "the back is open")
	HitStop.clear()
	await wait_ticks(3)
	check(_boss.state == Enemy.State.HURT, "from behind the mirror breaks")
	await _close()


func test_the_change_comes_once_at_half_and_cannot_be_hurt() -> void:
	for who: StringName in [&"bishop", &"duelist"]:
		await _open(who)
		await _place(Vector3(0.0, 0.0, -9.0))
		var changes: Array[int] = [0]
		_boss.changed_part.connect(func() -> void: changes[0] += 1)
		_boss.health.damage(_boss.health.max_health / 2)
		await wait_ticks(6)
		check(_boss.state == Enemy.State.ROAR, "%s changes at half" % who)
		check(not _boss.hurtbox.take(Hit.new(500, Vector3.FORWARD, 0.0)), "%s cannot be hurt in the change" % who)
		await _finish()
		check(_boss.is_second and changes[0] == 1, "%s is in the second part" % who)
		_boss.health.damage(10)
		await wait_ticks(4)
		check(_boss.state != Enemy.State.ROAR, "%s does not change again" % who)
		await _close()


func test_copies_have_no_image_and_break_with_the_real_one() -> void:
	await _open(&"duelist")
	await _place(Vector3(0.0, 0.0, -3.0))
	await _change()
	await wait_ticks(30)
	var real: MirrorDuelist = _boss
	check(real.copies.size() == 3, "three copies (%d)" % real.copies.size())
	for copy: MirrorDuelist in real.copies:
		check(copy.find_children("*", "FloorMirror", true, false).is_empty(), "a copy has no image")
	var whole: int = real.health.health
	real.copies[0].hurtbox.take(Hit.new(5, Vector3.FORWARD, 0.0))
	HitStop.clear()
	await wait_ticks(4)
	check(real.copies.size() == 2 and real.health.health == whole, "a copy breaks with one blow and costs her nothing")
	real.hurtbox.take(Hit.new(50, Vector3.FORWARD, 0.0))
	HitStop.clear()
	await wait_ticks(4)
	check(real.copies.is_empty() and real.state == Enemy.State.HURT, "finding the real one breaks them all")
	await _close()


func test_each_boss_dies_once_and_leaves_nothing() -> void:
	for who: StringName in [&"bishop", &"duelist"]:
		await _open(who)
		await _place(Vector3(0.0, 0.0, -9.0))
		await _change()
		await wait_ticks(20)
		var ends: Array[int] = [0]
		_boss.died.connect(func(_one: Enemy) -> void: ends[0] += 1)
		_boss.health.damage(_boss.health.health)
		await wait_ticks(5)
		check(ends[0] == 1, "%s dies once (%d)" % [who, ends[0]])
		for i: int in 900:
			if not is_instance_valid(_boss):
				break
			await wait_ticks(1)
		check(not is_instance_valid(_boss), "%s goes away" % who)
		check(tree.get_nodes_in_group(&"enemies").is_empty(), "%s leaves nobody" % who)
		await _close()


func test_the_veil_of_the_ninja_hides_her_from_the_bosses() -> void:
	for who: StringName in [&"bishop", &"duelist"]:
		await _open(who)
		await _place(Vector3(0.0, 0.0, -3.0))
		_hero.last_seen = _hero.global_position
		_hero.veil_ticks = 200
		_boss.rests = 0
		await wait_ticks(90)
		check(_boss.has_lost_player() and _boss.state == Enemy.State.CHASE and _took.is_empty(), "%s strikes nobody" % who)
		_hero.veil_ticks = 0
		_boss.rests = 0
		var struck: bool = false
		for i: int in 240:
			await wait_ticks(1)
			struck = struck or _boss.state == Enemy.State.ATTACK
		check(struck, "%s strikes who is seen again" % who)
		await _close()


func test_the_wide_places_have_an_end() -> void:
	for who: StringName in [&"bishop", &"duelist"] as Array[StringName]:
		await _open(who)
		_hero.add_collision_exception_with(_boss)
		_boss.add_collision_exception_with(_hero)
		for body: CharacterBody3D in [_hero, _boss] as Array[CharacterBody3D]:
			for i: int in 48:
				body.global_position = Vector3(0.0, 0.3, 0.0)
				body.move_and_collide(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 48.0) * 60.0)
				var out: float = Vector2(body.global_position.x, body.global_position.z).length()
				check(out > 10.0 and out < 15.2, "%s: %s stops at the edge (%.1f)" % [who, body.name, out])
		await _close()
