extends TestCase
## Breaches and buffs: the rules by themselves, and then the blows of the Guerreiro and of the Algoz.

const GUARD: BuffData = preload("res://data/buffs/guard.tres")
const MIGHT: BuffData = preload("res://data/buffs/might.tres")
const HASTE: BuffData = preload("res://data/buffs/haste.tres")
const MEND: BuffData = preload("res://data/buffs/mend.tres")

var _arena: Arena


func _status(where: Vector3 = Vector3.ZERO) -> StatusComponent:
	var body: Node3D = Node3D.new()
	var health: HealthComponent = HealthComponent.new()
	var status: StatusComponent = StatusComponent.new()
	status.health = health
	# The tests count the ticks themselves.
	status.set_physics_process(false)
	body.add_child(health)
	body.add_child(status)
	tree.root.add_child(body)
	body.global_position = where
	health.setup(1000)
	return status


func _pass_ticks(what: Object, ticks: int) -> void:
	for i: int in ticks:
		what.call(&"advance")


func _open(hero: int = 0) -> void:
	Session.reset()
	Session.choose(Session.CLASSES[hero])
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	await tree.process_frame
	Session.reset()


func _enemy(where: Vector3, scene: PackedScene = Arena.THIEF, life: int = 1000000) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(life)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	return enemy


func _ally(where: Vector3) -> AllyHero:
	var ally: AllyHero = AllyHero.make(Session.CLASSES[5], _arena.player, _arena.effects)
	ally.opens = false
	ally.position = where
	_arena.add_child(ally)
	return ally


func _use(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)
	await wait_ticks(ticks)


func test_a_breach_lasts_five_seconds_and_opening_again_renews_it() -> void:
	var who: StatusComponent = _status()
	var other: StatusComponent = _status()
	var breach: Breach = Breach.new()
	check(breach.open(who, 1) and breach.is_open(), "open")
	_pass_ticks(breach, 299)
	check(breach.is_open(), "still open")
	breach.open(other, 2)
	check(breach.ticks == 300 and breach.author == who, "the whole time again, of the same author")
	_pass_ticks(breach, 300)
	check(not breach.is_open(), "over")
	check(breach.open(who, 3), "an end by time does not make it wait")
	breach.free()
	who.body().free()
	other.body().free()


func test_closing_pays_more_with_an_ally_and_then_it_rests() -> void:
	var who: StatusComponent = _status()
	var other: StatusComponent = _status()
	var breach: Breach = Breach.new()
	check_near(breach.bonus(who, 9), 1.0, 0.001, "nothing to close")
	breach.open(who, 1)
	check_near(breach.bonus(who, 1), 1.0, 0.001, "not the ability that opened it")
	check(not breach.close(who, 1) and breach.is_open(), "and it stays open")
	check_near(breach.bonus(who, 2), 1.25, 0.001, "alone")
	check_near(breach.bonus(other, 3), 1.5, 0.001, "of an ally")
	check(breach.close(other, 3), "two heroes")
	check(not breach.open(who, 4), "it does not accept another one")
	_pass_ticks(breach, 239)
	check(not breach.open(who, 5), "for four seconds")
	_pass_ticks(breach, 1)
	check(breach.open(who, 6), "and then it does")
	breach.free()
	who.body().free()
	other.body().free()


func test_the_guard_takes_the_damage_first_and_then_waits() -> void:
	var who: StatusComponent = _status()
	var broken: Array[bool] = []
	who.ended.connect(func(_buff: BuffData, is_broken: bool) -> void: broken.append(is_broken))
	check(who.take(GUARD, who), "accepted")
	check_near(who.shield_part(), 0.15, 0.001, "15% of the health")
	who.health.damage(100)
	check(who.health.health == 1000 and who.has(BuffData.Kind.GUARD), "the body has nothing")
	who.take(GUARD, who)
	check_near(who.shield_part(), 0.15, 0.001, "again: never more than one")
	who.health.damage(200)
	check(who.health.health == 950, "the rest goes through, got %d" % who.health.health)
	check(broken == [true], "broken once")
	check(not who.take(GUARD, who), "waits")
	_pass_ticks(who, 599)
	check(not who.take(GUARD, who), "for ten seconds")
	_pass_ticks(who, 1)
	check(who.take(GUARD, who), "and accepts")
	_pass_ticks(who, 300)
	check(not who.has(BuffData.Kind.GUARD) and broken == [true, false], "five seconds, over by time")
	who.body().free()


func test_the_same_buff_never_adds_up() -> void:
	var who: StatusComponent = _status()
	var weak: BuffData = MIGHT.duplicate()
	weak.amount = 0.05
	who.take(MIGHT, who)
	_pass_ticks(who, 200)
	who.take(weak, who)
	check_near(who.power(), 1.15, 0.001, "the strongest stays")
	check(who.slot_of(BuffData.Kind.MIGHT).ticks == 480, "with the whole time")
	_pass_ticks(who, 480)
	check_near(who.power(), 1.0, 0.001, "over")
	who.body().free()


func test_haste_recharges_a_fifth_faster() -> void:
	var who: StatusComponent = _status()
	who.take(HASTE, who)
	check_near(who.pace(), 1.1, 0.001, "walks faster")
	var lost: int = 0
	for i: int in 300:
		lost += who.recharge()
	check(lost == 360, "300 ticks are worth 360, got %d" % lost)
	_pass_ticks(who, 360)
	check(who.pace() == 1.0 and who.recharge() == 1, "over")
	who.body().free()


func test_mending_has_a_ceiling() -> void:
	var who: StatusComponent = _status()
	who.health.damage(900)
	who.take(MEND, who)
	check(who.health.health == 220, "12%%, got %d" % who.health.health)
	who.take(MEND, who)
	who.take(MEND, who)
	check(who.health.health == 400, "30%% at most, got %d" % who.health.health)
	check(not who.take(MEND, who), "nothing more")
	_pass_ticks(who, 1200)
	check(who.take(MEND, who), "after twenty seconds")
	who.body().free()


func test_a_buff_goes_to_the_living_allies_around() -> void:
	var who: StatusComponent = _status()
	var near: StatusComponent = _status(Vector3(11.0, 0.0, 0.0))
	var far: StatusComponent = _status(Vector3(13.0, 0.0, 0.0))
	var fallen: StatusComponent = _status(Vector3(2.0, 0.0, 0.0))
	fallen.health.damage(1000)
	who.share(GUARD)
	check(who.has(BuffData.Kind.GUARD) and near.has(BuffData.Kind.GUARD), "the two")
	check(not far.has(BuffData.Kind.GUARD) and not fallen.has(BuffData.Kind.GUARD), "not the others")
	for one: StatusComponent in [who, near, far, fallen]:
		one.body().free()


func test_which_abilities_open_and_close() -> void:
	var opens: Array[StringName] = [&"stun_slam", &"impale", &"algoz_absent", &"algoz_gates"]
	var closes: Array[StringName] = [&"spin", &"crown_fall", &"algoz_return_end", &"algoz_sentence"]
	for name: StringName in opens + closes:
		var attack: AttackData = load("res://data/attacks/%s.tres" % name)
		check(attack.breach == (AttackData.BreachUse.OPENS if name in opens else AttackData.BreachUse.CLOSES), name)
		check((attack.gives == GUARD) == (name in [&"impale", &"algoz_gates"]), "guard of %s" % name)
	for hero: HeroClass in Session.CLASSES:
		for blow: AttackData in hero.combo:
			check(blow.breach == AttackData.BreachUse.NONE and blow.gives == null, "a common blow does neither")


func test_the_warrior_opens_and_closes_alone() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.2), Arena.GUARDIAN)
	var hits: Array[Hit] = []
	enemy.hurtbox.hit_taken.connect(func(hit: Hit) -> void: hits.append(hit))
	await _use(&"skill_2", 75)
	check(enemy.breach.is_open() and enemy.breach.author == _arena.player.status, "the slam opens it")
	hits.clear()
	await _use(&"spin", 30)
	check(not enemy.breach.is_open() and enemy.breach.rest_ticks > 0, "the spin closes it")
	var plain: float = Session.get_attack() * 2.0 * (2.0 if hits[0].critical else 1.0)
	check_near(hits[0].damage, plain * 1.25, 1.0, "a quarter more")
	await _close()


func test_impale_guards_both_and_misses_give_nothing() -> void:
	await _open()
	var ally: AllyHero = _ally(Vector3(3.0, 0.1, 2.0))
	await _use(&"skill_3", 70)
	check(not _arena.player.status.has(BuffData.Kind.GUARD), "nobody was hit")
	_arena.player.skill_ticks.fill(0)
	var enemy: Enemy = _enemy(_arena.player.global_position + Vector3(0.0, 0.0, -2.2), Arena.KING)
	await _use(&"skill_3", 40)
	check(_arena.player.status.has(BuffData.Kind.GUARD) and ally.status.has(BuffData.Kind.GUARD), "the hero and the ally")
	check(enemy.breach.is_open() and enemy.state != Enemy.State.HELD, "the boss too, and it stays on the ground")
	await _close()


func test_closing_the_breach_of_an_ally_shortens_the_recharges_of_both() -> void:
	await _open()
	var player: Player = _arena.player
	var ally: AllyHero = _ally(Vector3(4.0, 0.1, 3.0))
	var first: Enemy = _enemy(Vector3(-1.2, 0.05, -1.8), Arena.GUARDIAN)
	var second: Enemy = _enemy(Vector3(1.2, 0.05, -1.8), Arena.GUARDIAN)
	first.breach.open(ally.status, Breach.next_cast())
	second.breach.open(ally.status, Breach.next_cast())
	player.skill_ticks[3] = 2000
	ally.skill_ticks[3] = 1000
	await _use(&"spin", 25)
	check(not first.breach.is_open() and not second.breach.is_open(), "both are closed")
	check_near(player.skill_ticks[3], 1700, 30, "15%% once, not once for each")
	check_near(ally.skill_ticks[3], 850, 30, "and the ally")
	await _close()


func test_the_algoz_opens_guards_and_closes() -> void:
	await _open(5)
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.0), Arena.GUARDIAN)
	await _use(&"skill_2", 60)
	check(enemy.breach.is_open() and _arena.player.status.has(BuffData.Kind.GUARD), "the gates open and guard")
	await _use(&"skill_3", 90)
	check(not enemy.breach.is_open() and enemy.breach.rest_ticks > 0, "the way back closes")
	enemy.breach.rest_ticks = 0
	await _use(&"spin", 70)
	check(enemy.breach.is_open(), "the absent step opens")
	await _use(&"skill_4", 110)
	check(not enemy.breach.is_open(), "the sentence closes")
	await _close()


func test_the_gates_push_three_metres_at_most() -> void:
	await _open(5)
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.0))
	var from: Vector3 = enemy.global_position
	await _use(&"skill_2", 24)
	enemy.set(&"player", _arena.player)
	var far: float = 0.0
	for i: int in 70:
		await wait_ticks(1)
		far = maxf(far, Vector2(enemy.global_position.x - from.x, enemy.global_position.z - from.z).length())
	print("gates: %.2f m" % far)
	check(far > 0.8 and far <= 3.1, "got %.2f m" % far)
	await _close()


## A common enemy stays within reach of whoever closes it.
func test_the_absent_step_does_not_throw_far() -> void:
	await _open(5)
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.4))
	enemy.health.setup(4000)
	var from: Vector3 = enemy.global_position
	await _use(&"spin", 24)
	enemy.set(&"player", _arena.player)
	var far: float = 0.0
	for i: int in 80:
		await wait_ticks(1)
		far = maxf(far, Vector2(enemy.global_position.x - from.x, enemy.global_position.z - from.z).length())
	print("absent step: %.2f m" % far)
	check(enemy.breach.is_open(), "opened")
	check(far > 0.8 and far <= 2.8, "got %.2f m" % far)
	await _close()


func test_a_blow_that_kills_still_closes() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -1.8), Arena.THIEF, 20)
	var closed: Array[bool] = []
	enemy.breach.open(_arena.player.status, Breach.next_cast())
	enemy.breach.closed.connect(func(is_duo: bool, _by: StatusComponent) -> void: closed.append(is_duo))
	await _use(&"spin", 20)
	check(not enemy.is_alive() and closed == [false], "closed by the last blow")
	await _close()


func test_the_strength_shines_and_leaves_nothing_behind() -> void:
	await _open()
	var hero: Player = _arena.player
	var count: Callable = func() -> int: return hero.visual.find_children("*", "MeshInstance3D", true, false).size()
	var before: int = count.call()
	hero.status.take(MIGHT, hero.status)
	await wait_ticks(20)
	check(count.call() > before, "the arms and the weapon have a hot copy")
	# Again: the time starts again, without a second copy.
	var once: int = count.call()
	hero.status.take(MIGHT, hero.status)
	await wait_ticks(5)
	check(count.call() == once, "the same strength twice has one light")
	hero.status.clear()
	await wait_ticks(60)
	check(count.call() == before, "nothing stays when it ends")
	await _close()


func test_haste_and_healing_leave_nothing_behind() -> void:
	await _open()
	var hero: Player = _arena.player
	var before: int = _arena.effects.get_child_count()
	hero.status.take(HASTE, hero.status)
	hero.health.health = 100
	hero.status.take(MEND, hero.status)
	check(hero.health.health > 100, "healed at once, before the picture")
	hero.velocity = Vector3.RIGHT * 6.0
	await wait_ticks(20)
	check(_arena.effects.get_child_count() > before, "threads of light")
	hero.status.clear()
	await wait_ticks(130)
	check(not (hero.get_node(^"BuffLook").get(&"_haste") as HasteLook).visible, "the wind went away")
	check(_arena.effects.get_child_count() <= before, "nothing stays in the air")
	await _close()


func test_the_stone_of_the_lutador_opens_the_breach_from_far() -> void:
	await _open(1)
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -7.0))
	enemy.set_physics_process(false)
	await _use(&"skill_2", 40)
	check(not enemy.breach.is_open(), "the stone is still in his hands")
	check(_arena.effects.scars.open.size() == 1, "the hole where it came from")
	await wait_ticks(50)
	check(enemy.breach.is_open() and enemy.health.health < enemy.health.max_health, "it arrives and leaves the enemy open")
	await _close()


func test_the_rush_of_the_lutador_carries_them_and_guards_the_group() -> void:
	await _open(1)
	var ally: AllyHero = _ally(Vector3(3.0, 0.1, 1.0))
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -3.0))
	var from: Vector3 = _arena.player.global_position
	await _use(&"skill_3", 75)
	check(_arena.player.global_position.distance_to(from) > 5.0, "he went through, got %.1f" % _arena.player.global_position.distance_to(from))
	check(enemy.global_position.z < -6.0, "and took the enemy along, got %.1f" % enemy.global_position.z)
	check(_arena.player.status.has(BuffData.Kind.GUARD) and ally.status.has(BuffData.Kind.GUARD), "a guard for the two")
	await _close()


func test_the_war_cry_helps_the_group_even_without_enemies() -> void:
	await _open(1)
	var ally: AllyHero = _ally(Vector3(3.0, 0.1, 1.0))
	await _use(&"skill_4", 50)
	for status: StatusComponent in [_arena.player.status, ally.status]:
		check(status.power() > 1.25 and status.pace() > 1.05, "stronger and faster, got %.2f %.2f" % [status.power(), status.pace()])
	await _close()


func test_the_war_cry_strikes_in_its_tick_and_leaves_nothing_behind() -> void:
	await _open(1)
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.5))
	var before: int = enemy.health.health
	var attack: AttackData = _arena.player.hero.skills()[3]
	await _use(&"skill_4", attack.startup_ticks - 4)
	check(enemy.health.health == before, "the preparation does not hurt")
	check(_bursts() == 1, "and it is already seen")
	await wait_ticks(8)
	check(enemy.health.health < before, "the blow came")
	await wait_ticks(300)
	check(_bursts() == 0, "the picture ended, got %d" % _bursts())
	await _close()


func test_a_war_cry_that_was_stopped_neither_strikes_nor_stays() -> void:
	await _open(1)
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.5))
	var before: int = enemy.health.health
	await _use(&"skill_4", 18)
	check(_bursts() == 1, "it began")
	_arena.player.respawn(_arena.player.global_position)
	await wait_ticks(60)
	check(enemy.health.health == before and _bursts() == 0, "no blow and no picture")
	check(is_equal_approx(_arena.player.status.power(), 1.0), "nor strength")
	await _close()


func _bursts() -> int:
	return _arena.effects.get_children().filter(func(node: Node) -> bool: return node is GroundBurst).size()


func test_the_broken_ground_of_the_lutador_gives_might_to_who_steps_on_it() -> void:
	await _open(1)
	var ally: AllyHero = _ally(Vector3(8.0, 0.1, 5.0))
	_enemy(Vector3(0.0, 0.05, -1.8))
	await _use(&"spin", 80)
	check(_arena.player.status.power() > 1.05, "he stands on it")
	check(is_equal_approx(ally.status.power(), 1.0), "the ally is far")
	ally.global_position = _arena.player.global_position + Vector3(0.6, 0.0, 0.6)
	await wait_ticks(12)
	check(ally.status.power() > 1.05, "the ally stepped on it")
	await _close()


func test_a_blow_much_bigger_swallows_the_small_hole() -> void:
	await _open(1)
	var scars: GroundScars = _arena.effects.scars
	scars.break_at(_arena.player.global_position, 1.1)
	scars.break_at(_arena.player.global_position, 3.4)
	check(scars.open.size() == 2 and scars.open[0].closing > 0.0 and scars.open[1].radius == 3.4, "the small one leaves, the big one stays")
	await _close()


func test_the_list_of_the_trial_names_the_keys_of_both_classes() -> void:
	for index: int in GroupTrial.HEROES:
		var text: String = GroupTrial.use_of(Session.CLASSES[index])
		check(not "%" in text and not "{" in text and not "?" in text, "every key has its name: " + text)
