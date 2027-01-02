extends TestCase
## Levels of the open world: what an enemy is worth, how strong it is, and that no item falls.


func test_the_way_to_the_top_grows() -> void:
	check(Formulas.MAX_LEVEL == 30 and Formulas.xp_to_next(1) == 40, "thirty levels, and the first one is quick")
	for level: int in range(1, Formulas.MAX_LEVEL - 1):
		check(Formulas.xp_to_next(level + 1) > Formulas.xp_to_next(level), "level %d asks more than the last one" % (level + 1))


func test_the_rarer_the_better() -> void:
	for rank: int in range(1, 4):
		check(MobRank.WEIGHTS[rank] < MobRank.WEIGHTS[rank - 1], "rarer")
		check(MobRank.XP[rank] / MobRank.HEALTH[rank] > MobRank.XP[rank - 1] / MobRank.HEALTH[rank - 1], "more experience for each point of health")
		check(MobRank.GOLD[rank] / MobRank.HEALTH[rank] > MobRank.GOLD[rank - 1] / MobRank.HEALTH[rank - 1], "and more gold")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var counts: Array[int] = [0, 0, 0, 0]
	for i: int in 20000:
		counts[MobRank.roll(rng)] += 1
	for rank: int in 4:
		check_near(counts[rank] / 200.0, MobRank.WEIGHTS[rank], 1.0, "weight of rank %d" % rank)


func test_weak_ones_stop_paying() -> void:
	var fair: int = Formulas.wild_xp(100, MobRank.COMMON, 5, 5)
	check(Formulas.wild_xp(100, MobRank.COMMON, 5, 7) == fair, "two levels below still pay everything")
	check(Formulas.wild_xp(100, MobRank.COMMON, 5, 9) < fair * 0.7, "four below pay much less")
	check(Formulas.wild_xp(100, MobRank.COMMON, 5, 20) <= fair * 0.06, "far below, almost nothing")
	check(Formulas.wild_xp(1, MobRank.COMMON, 1, 30) == 1, "but never zero")
	check(Formulas.wild_xp(100, MobRank.COMMON, 5, 3) > fair, "a stronger one pays more")
	check(Formulas.level_edge(5, 5) == 1.0 and Formulas.level_edge(5, 9) < 1.0 and Formulas.level_edge(9, 5) > 1.0, "the level counts in the fight")


func test_the_parts_of_the_world() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for pack: Array in Expedition.PACKS:
		var base: int = WorldAreas.at(pack[0])["level"]
		for i: int in 40:
			var level: int = WorldAreas.roll_level(pack[0], rng)
			check(level >= base and level <= base + WorldAreas.SPREAD, "a level of its part")
	check(WorldAreas.roll_level(Vector2(0.0, 600.0), rng, 0, 20) >= 19, "never far behind the hero")
	check(WorldAreas.roll_level(Vector2(0.0, 600.0), rng, 10, 5) >= 13, "nor below what the story asks")
	check(WorldAreas.roll_level(Vector2(0.0, 600.0), rng, 0, 30) <= 30, "and never beyond the last level")
	check(WorldLevel.of(6, 4) == 6 and WorldLevel.of(6, 9) == 9 and WorldLevel.of(44, 9) == 30, "the world follows the one that is higher")


func test_a_wild_one_gives_experience_and_coins_only() -> void:
	Session.reset()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	await wait_ticks(5)
	for rank: int in 4:
		var enemy: Enemy = arena.spawn_wild(Vector3(0.0, 0.05, -6.0), Arena.THIEF, 3, rank)
		check(enemy.health.max_health == roundi(enemy.data.max_health * Formulas.wild_health(3) * MobRank.HEALTH[rank]), "its health")
		await wait_ticks(60)
		var total: int = _all_xp()
		var due: int = Formulas.wild_xp(enemy.data.xp, rank, 3, Session.level)
		var gold: int = Formulas.wild_gold(enemy.data.drops.gold, rank, 3)
		for old: Node in arena._pickups.get_children():
			old.free()
		enemy.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
		var falls: Array[Node] = []
		for i: int in 200:
			await wait_ticks(1)
			falls = arena._pickups.get_children()
			if not falls.is_empty():
				break
		check(_all_xp() - total == due, "%d of experience, got %d" % [due, _all_xp() - total])
		var coins: int = 0
		for pickup: Node in falls:
			check((pickup as Pickup).kind != Pickup.Kind.ITEM, "no item falls")
			if (pickup as Pickup).kind == Pickup.Kind.GOLD:
				coins += (pickup as Pickup).amount
		check(coins == gold, "%d of gold, got %d" % [gold, coins])
	arena.queue_free()
	await wait_ticks(2)
	Session.reset()


func _all_xp() -> int:
	var total: int = Session.xp
	for level: int in range(1, Session.level):
		total += Formulas.xp_to_next(level)
	return total
