extends TestCase
## What the open world hides: five places in each way out, the duel of the grave, the bell that is worth more at each toll,
## the chests and the Scavenger.

const AT: Vector2 = Vector2(52.0, 559.0)


func _open() -> Main:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	main.start_world()
	main.expedition.herds.set_physics_process(false)
	main.expedition.battles.is_off = true
	await wait_ticks(5)
	return main


func _close(main: Main) -> void:
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.reset()


## Only this one, at a known place.
func _put(main: Main, site: SecretSite) -> void:
	var secrets: Secrets = main.expedition.secrets
	for old: SecretSite in secrets.sites:
		old.queue_free()
	secrets.sites.clear()
	site.settle(main.field as OpenWorld, main.player, main.arena, main.hud, AT)
	site.done.connect(secrets._on_done)
	secrets.add_child(site)
	secrets.sites.append(site)
	(main.field as OpenWorld).prepare(AT)


func _stand(main: Main, at: Vector2) -> void:
	main.player.respawn(main.field.ground_point(at.x, at.y) + Vector3.UP * 0.05)
	# without the moment of safety after standing up
	main.player._hurt_safe = 0


func _until(limit: int, done: Callable) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await wait_ticks(1)
	return done.call()


## Everybody who stands falls to one blow of the hero.
func _fell(foes: Array) -> void:
	for foe: Variant in foes:
		if SecretSite.lives(foe):
			(foe as Enemy).perish()


func test_each_way_out_draws_five_other_places() -> void:
	var seen: Dictionary[Vector2, bool] = {}
	for i: int in 60:
		var drawn: Array[Array] = Secrets.draw()
		var places: Array = drawn.map(func(one: Array) -> Vector2: return one[2])
		check(drawn.size() == 5, "five of them")
		for place: Vector2 in places:
			check(places.count(place) == 1, "each one in its own place")
			seen[place] = true
		check(drawn[0][1] == Secrets.Sign.CROWS and drawn[1][1] == Secrets.Sign.SMOKE and drawn[2][1] == Secrets.Sign.BLOOD, "the signs of the three")
	check(seen.size() == Secrets.PLACES.size(), "all the places are used")
	for place: Vector2 in Secrets.PLACES:
		var others: Array = Expedition.PACKS.map(func(pack: Array) -> Vector2: return pack[0]) + Array(Battles.PLACES) + Herds.PLACES.map(func(herd: Array) -> Vector2: return herd[0])
		others.append_array(Array(MageErrands.HERB_PLACES) + [MageErrands.COAL_PLACE, MageErrands.CIRCLE_PLACE, Expedition.CAMP])
		check(others.all(func(other: Vector2) -> bool: return other.distance_to(place) > 26.0), "far from what already lives there")


func test_nothing_of_it_is_on_the_map() -> void:
	var main: Main = await _open()
	var secrets: Secrets = main.expedition.secrets
	check(secrets.sites.size() == 5, "they are in the world")
	for site: SecretSite in secrets.sites:
		check(not main.expedition.map.marks.any(func(mark: Dictionary) -> bool: return (mark["at"] as Vector2).distance_to(site.at) < 5.0), "no mark")
		check(not main.expedition.map.goals.any(func(goal: Vector2) -> bool: return goal.distance_to(site.at) < 5.0), "no arrow")
		check(secrets._signs.has(site), "but something shows it")
	await _close(main)


func test_the_fallen_hero_fights_alone_and_pays() -> void:
	for id: StringName in FallenHero.CLASSES:
		var main: Main = await _open()
		var tomb: TombSite = TombSite.new()
		tomb.hero = Session.find_class(id)
		_put(main, tomb)
		_stand(main, AT + Vector2(0.0, 2.0))
		main.player.hurtbox.guard = func(_hit: Hit) -> bool: return true
		check(await _until(20, func() -> bool: return main.expedition.secrets.near == &"TOMB_TOUCH"), "the key touches the weapon")
		check(main.arena.alive_enemies() == 0, "nobody before that")
		main.expedition.secrets.use()
		check(await _until(60, func() -> bool: return tomb.fallen != null), "he rises")
		check(tomb.fallen.hero.id == id, "of the class of the weapon")
		var used: Dictionary[AttackData, bool] = {}
		await _until(900, func() -> bool:
			if tomb.fallen.state == Enemy.State.ATTACK:
				used[tomb.fallen._attack] = true
			return used.size() >= 3)
		check(used.size() >= 3, "%s: he strings his blows together (%d)" % [id, used.size()])
		check(main.arena.alive_enemies() == 1, "alone")
		_fell([tomb.fallen])
		check(await _until(30, func() -> bool: return tomb.is_done), "and it is done")
		check(main.arena.get_node(^"Pickups").get_children().any(func(one: Node) -> bool: return (one as Pickup).kind == Pickup.Kind.ITEM), "he leaves an item")
		check(main.expedition.secrets.count == 1, "one was found")
		await _close(main)


func test_who_leaves_the_grave_finds_it_whole() -> void:
	var main: Main = await _open()
	var tomb: TombSite = TombSite.new()
	tomb.hero = Session.find_class(&"warrior")
	_put(main, tomb)
	_stand(main, AT + Vector2(0.0, 2.0))
	await _until(20, func() -> bool: return main.expedition.secrets.near != &"")
	main.expedition.secrets.use()
	await _until(60, func() -> bool: return tomb.fallen != null)
	_stand(main, AT + Vector2(0.0, -65.0))
	check(await _until(20, func() -> bool: return tomb.fallen == null and main.arena.alive_enemies() == 0), "he goes back")
	_stand(main, AT + Vector2(0.0, 2.0))
	check(await _until(20, func() -> bool: return main.expedition.secrets.near == &"TOMB_TOUCH"), "and may be called again")
	await _close(main)


func _toll(main: Main, bell: BellSite) -> void:
	_stand(main, AT + Vector2(0.0, 2.2))
	await _until(20, func() -> bool: return main.expedition.secrets.near in [&"BELL_RING", &"BELL_AGAIN"])
	main.expedition.secrets.use()
	var size: int = BellSite.WAVES[bell.won].size()
	check(await _until(240, func() -> bool: return bell.foes.size() == size), "the wave %d comes whole" % (bell.won + 1))
	_fell(bell.foes)
	var before: int = bell.won
	check(await _until(30, func() -> bool: return bell.won == before + 1), "and falls")


func test_the_bell_pays_more_at_each_toll() -> void:
	for i: int in range(1, BellSite.GOLD.size()):
		check(BellSite.GOLD[i] > BellSite.GOLD[i - 1] and BellSite.RARITIES[i] >= BellSite.RARITIES[i - 1], "worth going on")
	var main: Main = await _open()
	main.player.hurtbox.guard = func(_hit: Hit) -> bool: return true
	var bell: BellSite = BellSite.new()
	_put(main, bell)
	for i: int in BellSite.WAVES.size():
		await _toll(main, bell)
	check(bell.won == BellSite.WAVES.size(), "all of them")
	_stand(main, AT + Vector2(0.0, 2.2))
	await wait_ticks(5)
	check(main.expedition.secrets.near == &"", "no sixth toll")
	_stand(main, AT + BellSite.CHEST_OFF + Vector2(1.4, 0.0))
	check(await _until(20, func() -> bool: return main.expedition.secrets.near == &"BELL_TAKE"), "the chest opens")
	for old: Node in main.arena.get_node(^"Pickups").get_children():
		old.free()
	main.expedition.secrets.use()
	var gold: int = 0
	var items: Array[ItemInstance] = []
	for one: Node in main.arena.get_node(^"Pickups").get_children():
		gold += (one as Pickup).amount if (one as Pickup).kind == Pickup.Kind.GOLD else 0
		if (one as Pickup).kind == Pickup.Kind.ITEM:
			items.append((one as Pickup).item)
	check(gold == BellSite.GOLD[-1], "all of the gold: %d" % gold)
	check(items.size() == 1 and items[0].rarity >= Rarity.EPIC, "and the item")
	check(bell.is_done, "it is silent")
	await _close(main)


func test_who_falls_loses_what_the_bell_owed() -> void:
	var main: Main = await _open()
	main.player.hurtbox.guard = func(_hit: Hit) -> bool: return true
	var bell: BellSite = BellSite.new()
	_put(main, bell)
	await _toll(main, bell)
	check(bell.won == 1, "one wave")
	main.expedition.secrets.gather()
	check(bell.won == 0 and not bell.is_done, "it begins again")
	await wait_ticks(3)
	check(not bell._chest.visible, "without the chest")
	await _close(main)


func test_a_chest_opens_and_a_trap_opens_later() -> void:
	for is_trap: bool in [false, true]:
		var main: Main = await _open()
		main.player.hurtbox.guard = func(_hit: Hit) -> bool: return true
		var chest: ChestSite = ChestSite.new()
		chest.is_trap = is_trap
		_put(main, chest)
		_stand(main, AT + Vector2(0.0, 1.8))
		check(await _until(20, func() -> bool: return main.expedition.secrets.near == &"CHEST_OPEN"), "the key opens it")
		main.expedition.secrets.use()
		check(chest.is_done == not is_trap, "at once only without a trap")
		if is_trap:
			await _until(120, func() -> bool: return chest._to_come.is_empty())
			check(chest.foes.size() >= 3, "they come")
			_fell(chest.foes)
			check(await _until(30, func() -> bool: return chest.is_done), "and then it opens")
		await _close(main)


func _meet(main: Main) -> ScavengerSite:
	var site: ScavengerSite = ScavengerSite.new()
	_put(main, site)
	_stand(main, AT + Vector2(0.0, 30.0))
	await _until(60, func() -> bool: return site.thief != null)
	return site


func test_the_scavenger_steals_and_pays_twice() -> void:
	check(Scavenger.bite_of(0) == 0 and Scavenger.bite_of(5) == 5 and Scavenger.bite_of(100) == 15 and Scavenger.bite_of(100000) == Scavenger.MOST, "never more than there is, nor than the limit")
	var main: Main = await _open()
	Session.gold = 200
	var site: ScavengerSite = await _meet(main)
	check(site.thief != null and site.thief.mood == Scavenger.Mood.EAT, "he eats")
	await wait_ticks(40)
	check(main.arena.alive_enemies() == 1, "alone")
	_stand(main, AT + Vector2(0.0, 8.0))
	check(await _until(400, func() -> bool: return site.thief.loot > 0), "he snatches")
	check(site.thief.loot == 30 and Session.gold == 170, "a part of it: %d" % site.thief.loot)
	var from: Vector3 = site.thief.global_position
	await wait_ticks(90)
	check(site.thief.global_position.distance_to(from) > 3.0, "and runs")
	for old: Node in main.arena.get_node(^"Pickups").get_children():
		old.free()
	_fell([site.thief])
	await wait_ticks(1)
	var gold: int = 0
	for one: Node in main.arena.get_node(^"Pickups").get_children():
		gold += (one as Pickup).amount if (one as Pickup).kind == Pickup.Kind.GOLD else 0
	check(gold == 60 + 5, "twice what he took, and what his kind always leaves: %d" % gold)
	check(await _until(10, func() -> bool: return site.is_done), "found")
	await _close(main)


func test_who_leaves_in_the_chase_keeps_his_gold() -> void:
	var main: Main = await _open()
	Session.gold = 200
	var site: ScavengerSite = await _meet(main)
	_stand(main, AT + Vector2(0.0, 8.0))
	await _until(400, func() -> bool: return site.thief.loot > 0)
	check(Session.gold < 200, "stolen")
	main.expedition.secrets.gather()
	check(Session.gold == 200, "and back")
	await _close(main)


func test_a_roll_keeps_the_purse_and_the_poor_are_attacked() -> void:
	var main: Main = await _open()
	Session.gold = 200
	var site: ScavengerSite = await _meet(main)
	var thief: Scavenger = site.thief
	_stand(main, AT + Vector2(0.0, 8.0))
	await _until(200, func() -> bool: return thief.mood == Scavenger.Mood.SNATCH)
	main.player.state = Player.State.DODGE
	main.player._state_ticks = 4
	check(main.player.is_invulnerable(), "in the middle of a roll")
	thief._snatch()
	check(Session.gold == 200 and thief.loot == 0 and thief.mood == Scavenger.Mood.RUN, "he misses and runs")
	Session.gold = 0
	thief._wake()
	check(thief.mood == Scavenger.Mood.FIGHT, "with nothing to take, he fights")
	await _close(main)


func test_bodies_bring_him() -> void:
	var main: Main = await _open()
	var secrets: Secrets = main.expedition.secrets
	_stand(main, AT)
	Session.gold = 100
	seed(1)
	for i: int in 40:
		secrets.smell(main.field.ground_point(AT.x, AT.y))
	check(secrets._coming > 0.0, "sooner or later he smells them")
	check(await _until(400, func() -> bool: return is_instance_valid(secrets.visitor)), "he comes")
	secrets.smell(Vector3.ZERO)
	check(secrets._coming < 0.0, "only one at a time")
	await _close(main)


func test_nobody_robs_him_at_the_entrance() -> void:
	for i: int in 200:
		var drawn: Array[Array] = Secrets.draw()
		var places: Dictionary = {}
		for one: Array in drawn:
			places[one[2]] = true
			if one[0] == Secrets.Kind.SCAVENGER:
				check((one[2] as Vector2).distance_to(OpenWorld.START) > ScavengerSite.COMES, "the Scavenger is far from %s" % OpenWorld.START)
		check(places.size() == Secrets.DRAWN.size(), "each one has its place")
