extends TestCase
## Beside the fire: how a level comes, what each attribute does in the fight, the mana, and the fires where it all happens.


func _arena() -> Arena:
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	await wait_ticks(5)
	return arena


func _close(arena: Arena) -> void:
	arena.queue_free()
	await wait_ticks(2)
	Session.reset()


func _put(stat: Build.Stat, points: int) -> void:
	Session.level = 30
	Session.build = Build.new()
	Session.build.points[stat] = points
	Session.stats_changed.emit()


func _hero(id: StringName) -> void:
	Session.reset()
	Session.choose(Session.find_class(String(id)))


func test_a_level_waits_for_the_fire() -> void:
	Session.reset()
	check(Session.choices() == 0 and not Session.improve([1, 1, 1, 0] as Array[int]), "nothing without experience")
	Session.add_xp(Formulas.xp_to_next(1) + Formulas.xp_to_next(2) + 5)
	check(Session.level == 1 and Session.can_rise() and Session.choices() == 3, "the experience waits")
	check(not Session.improve([1, 1, 0, 0] as Array[int]) and not Session.improve([2, 2, 0, 0] as Array[int]) and Session.level == 1, "three at once, no less and no more")
	var health: int = Session.get_max_health()
	var attack: float = Session.get_attack()
	check(Session.improve([2, 1, 0, 0] as Array[int]) and Session.level == 2, "one level")
	check(Session.get_max_health() == health + 20 + 2 * 20 and is_equal_approx(Session.get_attack(), attack + 2.0 + 3.0), "the level and the points count")
	check(Session.improve([0, 0, 0, 3] as Array[int]) and Session.level == 3 and Session.xp == 5 and not Session.can_rise(), "and the next one, with what is left")
	Session.reset()


func test_the_points_come_back_for_gold() -> void:
	Session.reset()
	Session.level = 14
	Session.build.points.assign([39, 0, 0, 0])
	check(not Session.improve([1, 0, 0, 0] as Array[int]), "no level, no improvement")
	check(not Session.take_points_back(), "without gold they stay")
	Session.gold = Session.undo_price() + 7
	check(Session.take_points_back() and Session.gold == 7 and Session.choices() == 39, "with gold they come back")
	check(Session.improve([10, 0, 0, 0] as Array[int]) and Session.choices() == 29 and Session.level == 14, "the ones that wait are chosen in parts")
	check(not Session.improve([31, 0, 0, 0] as Array[int]), "no more than there are")
	Session.level = 30
	check(not Session.improve([31, 0, 0, 0] as Array[int]) and Session.build.points[0] == 10, "an attribute has an end")
	Session.reset()


func test_the_build_is_kept() -> void:
	Session.reset()
	Session.level = 9
	Session.xp = Formulas.xp_to_next(9) + 40
	Session.build.points.assign([3, 0, 15, 0])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	Session.from_data(saved)
	check(Session.build.points == ([3, 0, 15, 0] as Array[int]) and Session.xp == Formulas.xp_to_next(9) + 40, "the same points, and the experience that waits")
	saved.erase("stats")
	saved["build"] = [3.0, 0.0, 5.0, 0.0]
	Session.from_data(saved)
	check(Session.level == 9 and Session.build.spent() == 0 and Session.choices() == 24, "an older match has all of them to choose")
	check(Build.from_data([10.0, 10.0, 10.0, 10.0], 9).spent() == 0, "more than the level gives comes back")
	check(Build.from_data(["a", {}, 2.0, -4.0], 9).points == ([0, 0, 2, 0] as Array[int]), "what makes no sense is left out")
	Session.reset()


func test_the_screen_tells_before_it_happens() -> void:
	for id: StringName in [&"warrior", &"crow_mage", &"reaper"]:
		_hero(id)
		Session.add_xp(Formulas.xp_to_next(1))
		var told: Dictionary = Session.preview([1, 1, 1, 0] as Array[int], true)
		check(Session.level == 1 and Session.build.spent() == 0, "%s: nothing changes" % id)
		Session.improve([1, 1, 1, 0] as Array[int])
		check(told == Session.preview([0, 0, 0, 0] as Array[int], false), "%s: and it was the truth" % id)
		check(told.has("HARM_MAGIC") == (id == &"reaper"), "%s: two kinds of damage only for who has both" % id)
	Session.reset()


func test_what_multiplies_a_blow() -> void:
	var build: Build = Build.new()
	check(build.power(true, true, 1.0) == 1.0 and build.crit(false, true, false) == 0.0 and build.wait(false) == 1.0, "nothing without points")
	build.points.assign([0, 20, 20, 40])
	check_near(build.power(false, false, 0.4), 1.0, 0.001, "nothing without its moment")
	check_near(build.power(true, false, 0.4), 1.3, 0.001, "the last blow")
	check_near(build.power(false, true, 0.4), 1.5, 0.001, "after an ability")
	check_near(build.power(false, false, 0.6), 1.2, 0.001, "with more than half")
	build.points[Build.Stat.STRENGTH] = 40
	check_near(build.power(true, false, 0.4), 1.6, 0.001, "the last blow, at the end of the strength")
	check_near(build.crit(false, false, true), 0.15, 0.001, "the critical of the body")
	check_near(build.crit(true, true, true), 0.05, 0.001, "the critical of the magic")
	check_near(build.crit(false, true, false), 0.20, 0.001, "the abilities of who has no mana")
	check_near(build.wait(true), 0.8, 0.001, "the wait with mana")
	check_near(build.wait(false), 0.64, 0.001, "and without it")
	check_near(build.effect(), 1.2, 0.001, "the effects")


func test_life_holds_the_last_blow_once() -> void:
	Session.reset()
	var arena: Arena = await _arena()
	var player: Player = arena.player
	_put(Build.Stat.LIFE, 40)
	await wait_ticks(2)
	for turn: int in 2:
		player.health.setup(Session.get_max_health())
		_hit(player, 1000000)
		check(not player.is_dead() and absi(player.health.health - roundi(player.health.max_health * 0.2)) <= 1, "a fifth of the life stays, got %d" % player.health.health)
		if turn == 0:
			player.rest()
			check(player.health.health == player.health.max_health, "the fire heals")
	_hit(player, 1000000)
	check(player.is_dead(), "only once from fire to fire")
	await _close(arena)


func _hit(player: Player, damage: int) -> void:
	player.hurtbox.invulnerable = false
	player.hurtbox.take(Hit.new(damage, Vector3.FORWARD, 1.0))


func test_life_takes_less_and_answers() -> void:
	Session.reset()
	var arena: Arena = await _arena()
	var player: Player = arena.player
	_put(Build.Stat.LIFE, 30)
	player.health.setup(10000)
	_hit(player, 1000)
	check(player.health.health == 9100, "a tenth less, got %d" % player.health.health)
	var enemy: Enemy = arena.spawn_enemy(arena.to_local(player.global_position) + Vector3(0.0, 0.05, -2.0))
	await wait_ticks(2)
	enemy.health.setup(1000000)
	player._land(enemy.hurtbox, player.hero.combo[0], Vector3.FORWARD, 1.0, 0)
	check(player.health.health == 9400, "a third comes back with the answer, got %d" % player.health.health)
	player._land(enemy.hurtbox, player.hero.combo[0], Vector3.FORWARD, 1.0, 0)
	check(player.health.health == 9400, "and only once")
	player.health.setup(1000)
	player.health.damage(800)
	player._drink()
	check(player.health.health == 800, "the potion heals 60%%, got %d" % player.health.health)
	await _close(arena)


func test_the_screen_says_its_keys() -> void:
	for action: StringName in [&"ui_left", &"ui_right", &"ui_cancel"]:
		check(not Settings.prompt(action).is_empty() and Settings.prompt(action) != "?", "the key of %s has a name" % action)


func test_strength_throws_who_dies() -> void:
	Session.reset()
	var arena: Arena = await _arena()
	var player: Player = arena.player
	_put(Build.Stat.STRENGTH, 40)
	var here: Vector3 = arena.to_local(player.global_position)
	var first: Enemy = arena.spawn_enemy(here + Vector3(0.0, 0.05, -2.0))
	var behind: Enemy = arena.spawn_enemy(here + Vector3(0.2, 0.05, -4.2))
	var beside: Enemy = arena.spawn_enemy(here + Vector3(3.0, 0.05, -1.4))
	await wait_ticks(2)
	for enemy: Enemy in [behind, beside]:
		enemy.health.setup(100000)
	first.health.setup(1)
	player._land(first.hurtbox, player.hero.combo.back(), Vector3.FORWARD, 1.0, 0)
	check(not first.is_alive() and behind.health.health < 100000 and beside.health.health == 100000, "only who is behind is hurt")
	await _close(arena)


func test_mana_is_spent_and_comes_back() -> void:
	_hero(&"crow_mage")
	var arena: Arena = await _arena()
	var player: Player = arena.player
	check(player.get_max_mana() == 100 and player.mana == 100.0, "a hundred without points")
	for i: int in 4:
		player.mana = 100.0
		player._pay(i)
		check(player.mana == 100.0 - Build.MANA_COSTS[i] and player.skill_ticks[i] > 0, "ability %d asks its mana and waits" % i)
	player.skill_ticks.fill(0)
	player.mana = 24.0
	check(not player.can_pay(0), "not enough")
	await wait_ticks(120)
	check_near(player.mana, 26.0, 0.2, "one in a hundred each second")
	check(player.can_pay(0) and not player.can_pay(1), "enough again")
	var enemy: Enemy = arena.spawn_enemy(arena.to_local(player.global_position) + Vector3(0.0, 0.05, -2.0))
	await wait_ticks(2)
	enemy.health.setup(1000000)
	var before: float = player.mana
	player.blow_count += 1
	player._land(enemy.hurtbox, player.hero.combo[0], Vector3.FORWARD, 1.0, 0)
	player._land(enemy.hurtbox, player.hero.combo[0], Vector3.FORWARD, 1.0, 1)
	check_near(player.mana - before, 3.0, 0.01, "a common blow gives three, once")
	player._land(enemy.hurtbox, player.hero.skill, Vector3.FORWARD, 1.0, 0)
	check_near(player.mana - before, 3.0, 0.01, "an ability gives none")
	player.rest()
	check(player.mana == 100.0, "the fire fills it")
	_put(Build.Stat.STATUS, 20)
	player.mana = 10.0
	player.state = Player.State.DODGE
	player._state_ticks = 3
	player._has_slipped = false
	player.hurtbox.invulnerable = true
	for i: int in 2:
		player.hurtbox.take(Hit.new(50, Vector3.FORWARD, 1.0))
	check_near(player.mana, 25.0, 0.2, "a dodge at the last moment gives fifteen, once")
	await _close(arena)


func test_the_fourth_ability_is_free() -> void:
	_hero(&"crow_mage")
	var arena: Arena = await _arena()
	var player: Player = arena.player
	_put(Build.Stat.MAGIC, 40)
	for i: int in 4:
		player.mana = 100.0
		player._pay(0)
	check(player.mana == 100.0 and player.skill_ticks[0] == roundi(player.hero.skill.cooldown_ticks * 0.5), "no mana, half of the wait")
	player.mana = 100.0
	player._pay(3)
	player._pay(0)
	check(player.mana == 0.0 and player.skill_ticks[0] == player.hero.skill.cooldown_ticks, "the next one pays again")
	await _close(arena)


func test_who_has_only_the_body_has_no_mana() -> void:
	for id: StringName in [&"warrior", &"fighter", &"algoz"]:
		_hero(id)
		var arena: Arena = await _arena()
		var player: Player = arena.player
		check(not player.hero.has_mana and player.hero.skills().all(func(attack: AttackData) -> bool: return not attack.is_magic), "%s: only the body" % id)
		player.mana = 0.0
		check(range(4).all(func(i: int) -> bool: return player.can_pay(i)), "%s: the abilities ask nothing" % id)
		_put(Build.Stat.STATUS, 20)
		player._pay(1)
		check(player.skill_ticks[1] == roundi(player.hero.skills()[1].cooldown_ticks * 0.9), "%s: a shorter wait" % id)
		player.skill_ticks.assign([600, 600, 600, 600])
		var enemy: Enemy = arena.spawn_enemy(arena.to_local(player.global_position) + Vector3(0.0, 0.05, -2.0))
		await wait_ticks(1)
		enemy.health.setup(1000000)
		var before: Array[int] = player.skill_ticks.duplicate()
		player.blow_count += 1
		player._land(enemy.hurtbox, player.hero.combo.back(), Vector3.FORWARD, 1.0, 0)
		check(before[0] - player.skill_ticks[0] == 30 and player.skill_ticks[3] == before[3], "%s: the last blow brings the first three sooner" % id)
		await _close(arena)
	for id: StringName in [&"ninja", &"reaper", &"necromancer", &"bellringer", &"crow_mage"]:
		check(Session.find_class(String(id)).has_mana, "%s has mana" % id)


## Real game: he walks to each fire, stands there, rests and opens the attributes.
func test_the_fires_of_the_world() -> void:
	Session.reset()
	Session.is_saving = false
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(5)
	main._enter_world(false)
	await wait_ticks(5)
	var world: OpenWorld = main.field
	var marks: Array = main.expedition.map.marks.filter(func(mark: Dictionary) -> bool: return mark["kind"] == MiniMap.Kind.FIRE)
	check(marks.map(func(mark: Dictionary) -> Vector2: return mark["at"]) == Array(WorldFires.FIRES), "each fire is on the map")
	for i: int in WorldFires.FIRES.size():
		var place: Vector2 = WorldFires.FIRES[i]
		for pack: Array in Expedition.PACKS:
			check(place.distance_to(pack[0]) > float(pack[1]) + Expedition.CAMP_REACH + 4.0, "whoever rests at fire %d wakes no pack" % i)
		world.prepare(place)
		main.player.respawn(world.ground_point(place.x + 3.0, place.y) + Vector3.UP * 0.1)
		await wait_ticks(30)
		check(main.expedition.fire == i and main.player.is_on_floor(), "stands beside fire %d" % i)
		check(absf(main.player.global_position.y - world.ground_point(place.x + 3.0, place.y).y) < 0.6, "and does not fall there, %d" % i)
		# where he stands up again after a fall
		main.player.respawn(world.ground_point(main.expedition._safe.x, main.expedition._safe.y) + Vector3.UP * 0.1)
		await wait_ticks(30)
		check(main.expedition.fire == i and main.player.is_on_floor(), "stands up again beside fire %d" % i)
	main.player.health.damage(100)
	main.player.potion_ticks = 500
	var press: InputEventAction = InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	main._unhandled_input(press)
	check(main.screens.top() == main.build_screen, "the attributes open")
	check(main.player.health.health == main.player.health.max_health and main.player.potion_ticks == 0, "healed, with a potion")
	main.screens.close_all()
	tree.paused = false
	main.queue_free()
	await wait_ticks(3)
	Session.reset()
