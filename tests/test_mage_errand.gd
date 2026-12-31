extends TestCase
## The errand of the mages of the smoke: the offer, the herb, the coal, the circle, the prizes and the save.

var _main: Main


func _open(part: MageErrand.Part) -> MageErrands:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	tree.root.add_child(_main)
	await wait_ticks(2)
	_main.start_world()
	# the match has read the save: only now the part of the test
	Session.errand.part = part
	_main.expedition.errands._prepare()
	await wait_ticks(2)
	_main.player.health.setup(1000000)
	_main.player.hurtbox.invulnerable = true
	_main.expedition.battles._wait = INF
	return _main.expedition.errands


func _close() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_main.queue_free()
	Session.reset()
	await tree.process_frame


func _go(at: Vector2) -> void:
	_main.field.prepare(at)
	_main.player.global_position = _main.field.ground_point(at.x, at.y) + Vector3.UP * 0.1
	_main.player.velocity = Vector3.ZERO
	await wait_ticks(6)


func _kill(bodies: Array) -> void:
	for one: Variant in bodies.duplicate():
		if is_instance_valid(one) and (one as Enemy).is_alive():
			var body: Enemy = one
			body.hurtbox.invulnerable = false
			body.hurtbox.guard = Callable()
			body.hurtbox.take(Hit.new(10000000, Vector3.FORWARD, 1.0))


func test_the_facts_go_in_order_and_are_kept() -> void:
	var errand: MageErrand = MageErrand.new()
	check(not errand.find_herb(0) and not errand.bring_coal() and errand.finish().is_empty(), "nothing counts before the offer")
	errand.offer()
	errand.accept()
	check(not errand.find_herb(1) and not errand.find_herb(1) and errand.herbs.size() == 1, "the same bundle counts once")
	var copy: MageErrand = MageErrand.from_data(JSON.parse_string(JSON.stringify(errand.to_data())))
	check(copy.part == MageErrand.Part.HERBS and copy.herbs.size() == 1 and copy.herbs[0] == 1, "it is read as it was written")
	copy.find_herb(0)
	check(copy.find_herb(2) and copy.part == MageErrand.Part.COAL, "the third one ends the part")
	check(copy.bring_coal() and copy.finish().has(MageErrand.HAT) and copy.finish().is_empty(), "the prize comes once")
	check(MageErrand.from_data(null).part == MageErrand.Part.NONE and MageErrand.from_data({"part": 99, "herbs": "x"}).part == MageErrand.Part.DONE, "bad data does no harm")


func test_the_helm_stays_under_the_hat() -> void:
	Session.reset()
	var warrior: HeroClass = Session.find_class("warrior")
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = warrior.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	tree.root.add_child(visual)
	for look: int in [-1, Rarity.RARE, Rarity.EPIC] as Array[int]:
		var sheet: HeroSheet = Session.sheet(warrior)
		visual.show_sheet(sheet, warrior)
		visual.wear(look)
		var whole: int = _helm_corners(visual)
		sheet.hat = Session.GEAR.find(&"mage_hat")
		visual.show_sheet(sheet, warrior)
		visual.wear(look)
		var kept: int = _helm_corners(visual)
		check(kept > whole / 3 and kept <= whole, "look %d: the helm is still seen, %d of %d" % [look, kept, whole])
		if look == Rarity.EPIC:
			check(kept < whole, "and the horns do not cross the hat")
		sheet.hat = null
		visual.show_sheet(sheet, warrior)
		visual.wear(look)
		check(_helm_corners(visual) == whole, "without the hat, the whole helm again")
	visual.queue_free()
	Session.reset()


## What is drawn of the helms that are seen.
func _helm_corners(visual: CharacterVisual) -> int:
	var sum: int = 0
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if (mesh.name == &"SetHelm" or mesh.name == &"Helm") and mesh.visible:
			for surface: int in mesh.mesh.get_surface_count():
				sum += (mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	return sum


func _joint(hero: HeroClass) -> GearSkin:
	return GearSkin.find(StringName("%s_joint" % hero.id))


func test_the_prizes_are_only_of_who_won_them() -> void:
	Session.reset()
	for hero: HeroClass in Session.CLASSES:
		check(Session.skins_of(ItemData.Slot.WEAPON, hero).all(func(skin: GearSkin) -> bool: return skin.gift() == &""), "%s has not heard of the prize" % hero.id)
		Session.choose(hero)
		Session.wear_skin(ItemData.Slot.WEAPON, _joint(hero))
		check(Session.worn_skin(ItemData.Slot.WEAPON) == null, "%s cannot wear it yet" % hero.id)
	Session.change_hat()
	check(Session.hat == null, "no hat to wear")
	check(Session.weapon_look(Session.find_class("algoz")) == null, "bare hands stay bare")
	Session.win_gift(MageErrand.HAT)
	Session.win_gift(MageErrand.JOINT)
	check(Session.weapon_look(Session.find_class("algoz")) == null, "what was won is not worn by itself")
	Session.change_hat()
	for hero: HeroClass in Session.CLASSES:
		Session.choose(hero)
		check(Session.skins_of(ItemData.Slot.WEAPON).has(_joint(hero)), "%s can choose it" % hero.id)
		Session.wear_skin(ItemData.Slot.WEAPON, _joint(hero))
		var look: GearData = Session.weapon_look()
		check(look != null and look.gift == MageErrand.JOINT and look.fits.any(func(fit: GearFit) -> bool: return fit.hero == hero.id), "%s has it made for him" % hero.id)
		check(Session.hat.fits.any(func(fit: GearFit) -> bool: return fit.hero == hero.id), "and the hat fits %s" % hero.id)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	var worn: StringName = Session.weapon_look().id
	Session.reset()
	check(Session.hat == null and Session.gifts.is_empty(), "a new hero has nothing")
	Session.from_data(data)
	check(Session.hat != null and Session.gifts.size() == 2 and Session.weapon_look().id == worn, "the save keeps what he won and wears")
	data["gifts"] = []
	Session.reset()
	Session.from_data(data)
	check(Session.hat == null and Session.worn_skin(ItemData.Slot.WEAPON) == null and (Session.hero.looks.is_empty() if Session.weapon_look() == null else Session.weapon_look().gift == &""), "without the prize nothing of it is worn")
	Session.reset()


func test_the_offer_comes_from_who_was_helped() -> void:
	var errands: MageErrands = await _open(MageErrand.Part.NONE)
	var battles: Battles = _main.expedition.battles
	await _go(Battles.PLACES[6] + Vector2(7.0, 0.0))
	battles.start(Battles.PLACES[6], Battles.SIDES[4])
	await wait_ticks(30)
	check(battles.state == Battles.State.AWAKE, "they are there")
	battles._hero_helped = true
	_kill(battles.bodies.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not (one as Enemy).is_friend()))
	for i: int in 40:
		await wait_ticks(20)
		if errands.asker != null:
			break
	check(errands.asker != null and Session.errand.part == MageErrand.Part.OFFERED, "one of them stays and asks")
	if errands.asker != null:
		_main.player.global_position = errands.asker.global_position + Vector3(1.8, 0.1, 0.0)
		await wait_ticks(4)
		check(errands.near == &"MAGE_ACCEPT", "the key says yes")
		errands.use()
		check(Session.errand.part == MageErrand.Part.HERBS, "and the first part begins")
		check(errands.missions().size() == 1, "with a line in the list")
	await wait_ticks(300)
	check(battles.alive() == 0, "then he leaves too")
	await _close()


func test_who_walks_away_is_asked_again() -> void:
	var errands: MageErrands = await _open(MageErrand.Part.NONE)
	var mage: SmokeMage = _main.arena.spawn_enemy(_main.player.global_position + Vector3(2.0, 0.0, 0.0), Arena.MAGE, 1.0, 1.0, false)
	mage.befriend()
	errands._on_helped(mage)
	await wait_ticks(3)
	check(errands.near == &"MAGE_ACCEPT", "he waits")
	_main.player.global_position += Vector3(30.0, 0.0, 0.0)
	await wait_ticks(60)
	check(errands.asker == null and errands.near == &"", "and gives up")
	check(Session.errand.part == MageErrand.Part.OFFERED and errands.missions().is_empty(), "nothing was accepted")
	await _close()


func test_the_herb_is_guarded_and_counts() -> void:
	var errands: MageErrands = await _open(MageErrand.Part.HERBS)
	for i: int in MageErrands.HERB_PLACES.size():
		var place: Vector2 = MageErrands.HERB_PLACES[i]
		await _go(place + Vector2(12.0, 0.0))
		check(errands.guards[i].size() == MageErrands.GUARDS[i].size(), "the guards of %d stand" % i)
		await _go(place + Vector2(0.5, 0.0))
		check(not Session.errand.herbs.has(i), "nobody takes it under their eyes")
		_kill(errands.guards[i])
		await wait_ticks(8)
		check(Session.errand.herbs.has(i), "it is his when they fall")
	check(Session.errand.part == MageErrand.Part.COAL, "three of them, and the coal comes next")
	await _close()


func test_the_coal_falls_from_the_cyclops() -> void:
	var errands: MageErrands = await _open(MageErrand.Part.COAL)
	var battles: Battles = _main.expedition.battles
	await wait_ticks(5)
	check(battles.is_awaited and battles.place == MageErrands.COAL_PLACE, "the battle waits for him")
	battles._physics_process(1000.0)
	check(battles.state == Battles.State.FAR and battles.sum.fighters.all(func(one: BattleSum.Fighter) -> bool: return one.life == 1.0), "without going on alone")
	await _go(MageErrands.COAL_PLACE + Vector2(12.0, 0.0))
	await wait_ticks(20)
	var giants: Array = battles.bodies.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one is Cyclops)
	check(giants.size() == 1, "the thief is there")
	_kill(giants)
	await wait_ticks(4)
	check(is_instance_valid(errands.coal), "the coal falls")
	if is_instance_valid(errands.coal):
		_main.player.global_position = errands.coal.global_position
		await wait_ticks(4)
	check(Session.errand.part == MageErrand.Part.CIRCLE, "and he takes it")
	await _close()


func test_the_circle_pays_at_the_end() -> void:
	var errands: MageErrands = await _open(MageErrand.Part.CIRCLE)
	await _go(MageErrands.CIRCLE_PLACE + Vector2(0.0, 3.4))
	await wait_ticks(30)
	check(errands.mages.size() == 3 and errands.near == &"MAGE_CIRCLE", "they wait for him")
	errands.use()
	var most: int = 0
	var blind: bool = false
	for i: int in 200:
		await wait_ticks(20)
		if errands.circle != MageErrands.Circle.WAVES:
			break
		if errands._to_come.is_empty() and not errands.foes.is_empty():
			most = maxi(most, errands.wave)
			await wait_ticks(Enemy.SPAWN_TICKS + 10)
			blind = blind or errands.foes.all(func(one: Variant) -> bool: return is_instance_valid(one) and (one as Enemy).has_rival())
			_kill(errands.foes)
	check(most == MageErrands.WAVES.size() - 1, "all the waves came")
	check(blind, "in the smoke nobody turned to the hero")
	check(errands.circle == MageErrands.Circle.LIT, "it is ready")
	await wait_ticks(300)
	check(Session.errand.part == MageErrand.Part.DONE and Session.gifts.size() == 2, "and he wins both")
	await wait_ticks(300)
	check(errands.circle == MageErrands.Circle.AWAY and not _main.expedition.battles.is_off, "then the wood is quiet again")
	await _close()


func test_a_lost_circle_begins_again() -> void:
	var errands: MageErrands = await _open(MageErrand.Part.CIRCLE)
	await _go(MageErrands.CIRCLE_PLACE + Vector2(0.0, 3.4))
	await wait_ticks(30)
	errands.use()
	await wait_ticks(200)
	_kill(errands.mages)
	await wait_ticks(5)
	check(errands.circle == MageErrands.Circle.LOST and Session.errand.part == MageErrand.Part.CIRCLE, "it is lost, and still asked")
	_kill(errands.foes)
	await wait_ticks(60)
	check(errands.circle == MageErrands.Circle.READY and errands.foes.is_empty() and errands.mages.size() == 3, "and they sit down again: %d, %d foes, %d mages" % [errands.circle, errands.foes.size(), errands.mages.size()])
	await _close()
