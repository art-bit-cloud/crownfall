extends TestCase
## The battles of the open world: the sides strike each other and not their own, the far ones are only numbers, and nobody is paid for watching.

const PLACE: Vector2 = Vector2(-2.0, 562.0)


func _open() -> Main:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	main.start_world()
	main.expedition.herds.set_physics_process(false)
	# the Scavenger may be drawn beside the place of these battles
	main.expedition.secrets.set_physics_process(false)
	main.expedition.battles._wait = INF
	await wait_ticks(10)
	return main


func _close(main: Main) -> void:
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.reset()


func _stand(main: Main, at: Vector2) -> void:
	main.player.respawn(main.field.ground_point(at.x, at.y) + Vector3.UP * 0.05)


func _until(limit: int, done: Callable) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await wait_ticks(1)
	return done.call()


func test_the_far_battle_is_only_numbers() -> void:
	for sides: Array in Battles.SIDES:
		var sum: BattleSum = BattleSum.new()
		for i: int in 2:
			for scene: PackedScene in sides[i]:
				sum.fighters.append(BattleSum.Fighter.new(scene, i + 1, 700.0, 80.0))
		var before: float = sum.strength(1) + sum.strength(2)
		for second: int in 600:
			sum.pass_time(1.0)
			var now: float = sum.strength(1) + sum.strength(2)
			check(now <= before, "nobody heals")
			before = now
		check(not sum.is_decided(), "the hero always finds a fight")
		check(minf(sum.strength(1), sum.strength(2)) <= BattleSum.WEAKEST, "and it did go on")


func test_the_trial_of_the_dragon_always_has_it() -> void:
	for i: int in 40:
		check(Battles.pick_sides(true)[0].has(Arena.DRAGON), "the dragon is there")
	check(Battles.pick_sides(false).size() == 3, "and without the trial any of them")


func test_places_are_far_and_change() -> void:
	var main: Main = await _open()
	var battles: Battles = main.expedition.battles
	for i: int in 200:
		var hero: Vector2 = Vector2(randf_range(-200.0, 200.0), randf_range(520.0, 1000.0))
		var next: Vector2 = battles.pick_place(hero)
		if next == Vector2.INF:
			continue
		check(next != battles.place and next.distance_to(hero) > Battles.NEAREST and next.distance_to(hero) < Battles.FARTHEST, "a good place")
		battles.place = next
	check(battles.place != Vector2.INF, "there was one")
	await _close(main)


func test_sides_fight_and_watching_pays_nothing() -> void:
	seed(5)
	var main: Main = await _open()
	var battles: Battles = main.expedition.battles
	_stand(main, PLACE + Vector2(0.0, -26.0))
	battles.start(PLACE, Battles.SIDES[1])
	check(main.arena.alive_enemies() == 0, "far, it has no bodies")
	await wait_ticks(1)
	var most_at_once: int = 0
	var before: int = main.arena.alive_enemies()
	for i: int in 12:
		await wait_ticks(1)
		most_at_once = maxi(most_at_once, main.arena.alive_enemies() - before)
		before = main.arena.alive_enemies()
	check(battles.alive() == 4 and most_at_once == 1, "four bodies, one in each tick: %d, %d at once" % [battles.alive(), most_at_once])
	var xp: int = Session.xp
	var level: int = Session.level
	var whole: int = main.player.health.health
	var friends_hurt: Array[int] = [0]
	for body: Enemy in battles.bodies:
		body.hurtbox.hit_taken.connect(func(hit: Hit) -> void:
			if hit.source != null and hit.source.side == body.side:
				friends_hurt[0] += 1)
	var from: int = Engine.get_physics_frames()
	var is_over: bool = await _until(60 * 120, func() -> bool: return battles.state == Battles.State.OVER)
	print("     the battle took %.0f s, side %d won with %d" % [(Engine.get_physics_frames() - from) / 60.0, battles.bodies.filter(Battles._lives)[0].side if battles.alive() > 0 else 0, battles.alive()])
	check(is_over, "one side falls")
	check(friends_hurt[0] == 0, "nobody strikes his own")
	check(Session.xp == xp and Session.level == level, "no experience for who watches")
	check(main.arena.get_node(^"Pickups").get_child_count() == 0, "and nothing on the ground")
	check(main.player.health.health == whole, "who stays away is not hurt")
	await _close(main)


func test_who_is_struck_turns_and_pays_a_share() -> void:
	var main: Main = await _open()
	var battles: Battles = main.expedition.battles
	_stand(main, PLACE + Vector2(0.0, -26.0))
	battles.start(PLACE, Battles.SIDES[1])
	await _until(60, func() -> bool: return battles.alive() == 4)
	await wait_ticks(30)
	var bull: Enemy = battles.bodies[0]
	check(bull.has_rival() and bull.rival.side == 2, "it fights the other side")
	bull._change_state(Enemy.State.CHASE)
	bull.hurtbox.take(Hit.new(bull.health.max_health / 4, Vector3.FORWARD, 0.0))
	check(bull.rival == null and bull.director == main.arena.director, "it turns to the hero, with the turns of the hunt")
	var xp: int = Session.xp
	var enemy: Hit = Hit.new(100000000, Vector3.FORWARD, 1.0)
	enemy.source = battles.bodies[1]
	bull.hurtbox.take(enemy)
	var paid: int = Session.xp - xp
	check(paid >= 5 and paid <= 8, "a quarter of its 26 of experience: %d" % paid)
	await _close(main)


func test_it_sleeps_and_wakes_with_the_same_life() -> void:
	var main: Main = await _open()
	var battles: Battles = main.expedition.battles
	_stand(main, PLACE + Vector2(0.0, -26.0))
	battles.start(PLACE, Battles.SIDES[1])
	await _until(60, func() -> bool: return battles.alive() == 4)
	battles.bodies[2].hurtbox.take(Hit.new(battles.bodies[2].health.max_health / 2, Vector3.FORWARD, 0.0))
	var life: float = float(battles.bodies[2].health.health) / battles.bodies[2].health.max_health
	battles.rest()
	check(main.arena.alive_enemies() == 0 and battles.state == Battles.State.FAR, "only numbers again")
	check_near(battles.sum.fighters[2].life, life, 0.01, "the life is kept")
	await _until(60, func() -> bool: return battles.alive() == 4)
	check_near(float(battles.bodies[2].health.health) / battles.bodies[2].health.max_health, life, 0.25, "and comes back")
	battles.gather()
	battles.finish()
	check(main.arena.alive_enemies() == 0 and battles.state == Battles.State.NONE, "nobody is left")
	await _close(main)


func test_searches_are_few_in_a_tick() -> void:
	var main: Main = await _open()
	var map: RID = main.get_world_3d().navigation_map
	var from: Vector3 = main.field.ground_point(-28.0, 625.0)
	var to: Vector3 = main.field.ground_point(-14.0, 650.0)
	check(Ways.around(map, from, to).size() <= 2, "only the pieces around")
	await wait_ticks(1)
	Ways.find(map, from, to)
	check(Ways.has_turn(), "one more may ask")
	Ways.find(map, from, to)
	check(not Ways.has_turn(), "the others wait")
	await wait_ticks(1)
	check(Ways.has_turn(), "until the next tick")
	await _close(main)
