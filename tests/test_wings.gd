extends TestCase
## What the wings give: the bonus of each pair, the charge by blows and the awakening.

const BLOW: AttackData = preload("res://data/attacks/stun_slam.tres")

var _arena: Arena


func _open() -> Player:
	Session.reset()
	Session.choose(Session.find_class("warrior"))
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	await wait_ticks(10)
	return _arena.player


func _close() -> void:
	HitStop.clear()
	_arena.queue_free()
	Session.reset()
	await tree.process_frame


func _pair(id: StringName) -> GearData:
	return Session.GEAR.find(id)


func test_each_pair_has_one_bonus_and_says_it() -> void:
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		check([pair.might, pair.guard, pair.haste].filter(func(one: float) -> bool: return one > 0.0).size() == 1, "%s has one bonus" % pair.id)
		var told: String = GearText.of_wings(pair)
		check(told.contains("%") and not told.contains("WINGS_") and not told.contains("%d"), "%s says: %s" % [pair.id, told])


func test_blows_charge_them_and_full_they_awake() -> void:
	var player: Player = await _open()
	var wings: WingPowers = player.wing_powers
	wings.landed(true)
	check(wings.charge == 0 and wings.might() == 0.0, "with no wings nothing happens")
	Session.wear_wings(_pair(&"wings_fallen"))
	await wait_ticks(2)
	check(is_equal_approx(wings.might(), 0.08) and wings.guard() == 0.0 and wings.haste() == 0.0, "only damage")
	player.blow_count += 1
	wings.landed(false)
	wings.landed(false)
	check(wings.charge == 1, "one blow on many counts once")
	for i: int in WingPowers.BLOWS - 1:
		player.blow_count += 1
		wings.landed(false)
	check(wings.is_awake() and is_equal_approx(wings.might(), 0.16), "awake, twice the bonus")
	check(player.visual._wings.is_awake, "the body shows it")
	player.blow_count += 1
	wings.landed(true)
	check(wings.charge == 0, "awake, they do not charge")
	await wait_ticks(WingPowers.AWAKE_TICKS + 2)
	check(not wings.is_awake() and is_equal_approx(wings.might(), 0.08), "and back to what it was")
	Session.hide_wings(true)
	await wait_ticks(2)
	check(is_equal_approx(wings.might(), 0.08), "hidden, they still count")
	wings.charge = 10
	Session.wear_wings(_pair(&"wings_bone"))
	await wait_ticks(2)
	check(wings.charge == 0 and wings.might() == 0.0 and is_equal_approx(wings.guard(), 0.08), "another pair begins empty")
	player.gear.works = false
	check(wings.guard() == 0.0, "whoever does not use this inventory has no bonus")
	await _close()


func test_the_charge_goes_away_without_a_fight() -> void:
	var player: Player = await _open()
	Session.wear_wings(_pair(&"wings_crystal"))
	await wait_ticks(2)
	player.wing_powers.landed(true)
	check(player.wing_powers.charge == 2, "a death counts twice")
	await wait_ticks(WingPowers.KEEP_TICKS + WingPowers.LOSE_TICKS * 2 + 2)
	check(player.wing_powers.charge == 0, "gone")
	await _close()


func test_bone_softens_and_crystal_recharges() -> void:
	var player: Player = await _open()
	var lost: Array[int] = []
	for pair: GearData in [null, _pair(&"wings_bone")]:
		Session.wear_wings(pair)
		await wait_ticks(2)
		var hit: Hit = Hit.new(100, Vector3.BACK, 0.0)
		player._soften(hit)
		lost.append(hit.damage)
	check(lost == [100, 92], "the bones take 8%%: %s" % str(lost))
	var waited: Array[int] = []
	for pair: GearData in [null, _pair(&"wings_crystal")]:
		Session.wear_wings(pair)
		await wait_ticks(2)
		player.skill_ticks.fill(600)
		await wait_ticks(100)
		waited.append(600 - player.skill_ticks[0])
		check(600 - player.skill_ticks[-1] in [99, 100, 101], "the strongest ability waits the same")
	check(waited[1] - waited[0] in [9, 10, 11], "ten ticks more in a hundred: %s" % str(waited))
	await _close()


func test_fallen_hits_harder() -> void:
	var player: Player = await _open()
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.setup(player, _arena.director, _arena.effects, 1.0, 1.0)
	enemy.position = Vector3(0.0, 0.0, -2.0)
	_arena.get_node("Enemies").add_child(enemy)
	enemy.set_physics_process(false)
	await wait_ticks(2)
	var taken: Array[float] = []
	for pair: GearData in [null, _pair(&"wings_fallen")]:
		Session.wear_wings(pair)
		await wait_ticks(2)
		enemy.health.setup(10000000)
		var sum: int = 0
		seed(5)
		for i: int in 20:
			enemy.hurtbox.invulnerable = false
			var before: int = enemy.health.health
			player._land(enemy.hurtbox, player.hero.combo[0], Vector3.ZERO, 1.0, 9)
			sum += before - enemy.health.health
		taken.append(float(sum))
	check(taken[0] > 0.0 and absf(taken[1] / taken[0] - 1.08) < 0.02, "8%% more: %s" % str(taken))
	await _close()
