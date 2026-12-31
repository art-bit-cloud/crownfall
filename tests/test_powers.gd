extends TestCase
## What the weapons, the sets and the amulets of docs/ITENS.md do in the fight.

const SLAM: StringName = &"skill_2"
const IMPALE: StringName = &"skill_3"
const CROWN: StringName = &"skill_4"

var _arena: Arena
var _hero: Player


func _open(worn: Array[StringName], armor_set: int = -1) -> void:
	Session.reset()
	Session.choose(Session.CLASSES[0])
	for id: StringName in worn:
		_wear(id)
	if armor_set >= 0:
		_wear_set(armor_set, 3)
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)
	_hero = _arena.player


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func _wear(id: StringName) -> void:
	var data: ItemData = Session.CATALOG.find(id)
	var item: ItemInstance = ItemInstance.new(data, data.highest, 100 if data.slot == ItemData.Slot.WEAPON else 0)
	var place: int = data.slot
	if data.slot == ItemData.Slot.AMULET and Session.inventory.equipped[place] != null:
		place = Inventory.SECOND_AMULET
	Session.inventory.equipped[place] = item


func _wear_set(armor_set: int, pieces: int) -> void:
	for i: int in ItemData.PIECES.size():
		var from: int = armor_set if i < pieces else (armor_set + 1) % 3
		var slot: ItemData.Slot = ItemData.PIECES[i]
		Session.inventory.equipped[slot] = ItemInstance.new(Session.CATALOG.piece(from, slot), Rarity.EPIC, 50)


func _enemy(where: Vector3, life: int = 1000000) -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = null
	enemy.setup(_hero, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(life)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	return enemy


func _press(action: StringName) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)


func _lost(enemy: Enemy) -> int:
	return enemy.health.max_health - enemy.health.health


## A blow by itself, without its movement.
func _blow(attack: AttackData, enemy: Enemy) -> int:
	var before: int = enemy.health.health
	_hero._attack = attack
	_hero._target = enemy
	_hero.blow_count += 1
	_hero._team.begin()
	_hero.gear.began(attack)
	_hero._land(enemy.hurtbox, attack, Vector3.FORWARD, 1.0, 0)
	return before - enemy.health.health


func test_the_thorn_waits_for_an_ability() -> void:
	await _open([GearPowers.ROSE])
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.0))
	var near: Enemy = _enemy(Vector3(1.6, 0.05, -2.8))
	var far: Enemy = _enemy(Vector3(0.0, 0.05, -9.0))
	_blow(_hero.hero.combo[0], enemy)
	check(_hero.gear._thorns.is_empty(), "only the third blow plants it")
	_blow(_hero.hero.combo[2], enemy)
	check(_hero.gear._thorns.size() == 1, "planted")
	await wait_ticks(20)
	check(_lost(near) == 0, "it only waits")
	_blow(_hero.hero.skills()[0], enemy)
	check_near(_lost(near), Session.get_attack() * GearPowers.THORN_DAMAGE, 1.0, "the burst reaches who is near")
	check(_lost(far) == 0 and _hero.gear._thorns.is_empty(), "nobody far, and only once")
	_blow(_hero.hero.combo[2], enemy)
	await wait_ticks(RoseThorn.LASTS + 30)
	check(not is_instance_valid(_hero.gear._thorns[0]), "it goes away after five seconds")
	await _close()


func test_the_ground_splits_ahead() -> void:
	await _open([GearPowers.MOURNING])
	var ahead: Enemy = _enemy(Vector3(0.0, 0.05, -5.6))
	var aside: Enemy = _enemy(Vector3(3.0, 0.05, -5.0))
	var beyond: Enemy = _enemy(Vector3(0.0, 0.05, -10.5))
	_hero.gear.came_out(_hero.hero.combo[1], Vector3.FORWARD)
	await wait_ticks(20)
	check(_lost(ahead) == 0, "the second blow does not")
	_hero.gear.came_out(_hero.hero.combo[2], Vector3.FORWARD)
	await wait_ticks(20)
	check_near(_lost(ahead), Session.get_attack() * GearPowers.SPLIT_DAMAGE, 1.0, "who is in the way, once")
	check(_lost(aside) == 0 and _lost(beyond) == 0, "nobody else")
	await _close()


func test_the_oath_lights_with_three_abilities() -> void:
	await _open([GearPowers.OATH])
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -5.5))
	var skills: Array[AttackData] = _hero.hero.skills()
	_hero.gear.began(skills[0])
	_hero.gear.began(skills[0])
	_hero.gear.began(skills[1])
	check(_hero.gear.oath == 0, "two different ones are not enough")
	_hero.gear.began(skills[2])
	check(_hero.gear.oath == 3, "the third lights it")
	for i: int in 4:
		_hero.gear.came_out(_hero.hero.combo[0], Vector3.FORWARD)
		await wait_ticks(30)
	check_near(_lost(enemy), Session.get_attack() * GearPowers.ASH_DAMAGE * 3.0, 3.0, "three cuts and no more")
	_hero.gear.began(skills[0])
	await wait_ticks(GearPowers.OATH_TICKS + 5)
	_hero.gear.began(skills[1])
	_hero.gear.began(skills[2])
	check(_hero.gear.oath == 0, "too late after twelve seconds")
	await _close()


func test_the_eagle() -> void:
	await _open([], ItemData.ArmorSet.EAGLE)
	var blow: AttackData = _hero.hero.combo[0]
	check_near(_hero.gear.power(blow), 1.0, 0.001, "nothing without the dodge")
	_hero.gear.dodged()
	_hero.gear.began(blow)
	check_near(_hero.gear.power(blow), 1.25, 0.001, "the first blow after it")
	_hero.gear.began(blow)
	check_near(_hero.gear.power(blow), 1.0, 0.001, "only the first")
	_hero.gear.dodged()
	await wait_ticks(Player.DODGE_TICKS + GearPowers.FRESH_TICKS + 2)
	_hero.gear.began(blow)
	check_near(_hero.gear.power(blow), 1.0, 0.001, "and only soon")
	var held: Enemy = _enemy(Vector3(0.0, 0.05, -2.2))
	var behind: Array[Enemy] = []
	for x: float in [-0.5, 0.5]:
		behind.append(_enemy(Vector3(x, 0.05, -5.8)))
		behind.back().set_physics_process(false)
	await _press(IMPALE)
	var opened: Dictionary[Enemy, bool] = {}
	for i: int in 140:
		await wait_ticks(1)
		for enemy: Enemy in behind:
			if enemy.breach.is_open():
				opened[enemy] = true
	check(_lost(held) > 0, "it was thrown")
	check(opened.size() == 2, "the body opens a breach in who it touches")
	await _close()


## Each piece takes its part of the blow, together with the attributes and up to a limit.
func test_the_sets_take_a_part_of_the_blow() -> void:
	await _open([], ItemData.ArmorSet.EAGLE)
	for case: Array in [[ItemData.ArmorSet.EAGLE, 0.0], [ItemData.ArmorSet.DRAGON, 0.06], [ItemData.ArmorSet.STEEL, 0.18]]:
		_wear_set(case[0], 3)
		check_near(Session.get_resist(), case[1], 0.0001, "set %d" % case[0])
		_hero.health.setup(10000)
		_hero.hurtbox.invulnerable = false
		_hero.hurtbox.take(Hit.new(1000, Vector3.BACK, 0.0))
		check_near(10000 - _hero.health.health, 1000.0 * (1.0 - case[1]), 1.0, "what it feels with set %d" % case[0])
	var piece: ItemData = Session.CATALOG.piece(ItemData.ArmorSet.STEEL, ItemData.Slot.HELM)
	check_near(ItemInstance.new(piece, Rarity.UNCOMMON, 10).resist() + ItemInstance.new(piece, Rarity.RARE, 10).resist(), 0.09, 0.0001, "by its rarity")
	Session.build.points[Build.Stat.LIFE] = 30
	check_near(Session.get_resist(), 0.28, 0.0001, "with the attributes")
	check_near(Session.get_resist(false), 0.10, 0.0001, "who does not wear it has only the attributes")
	await _close()


func test_the_steel_takes_the_blows() -> void:
	await _open([], ItemData.ArmorSet.STEEL)
	var with_set: int = Session.get_max_health()
	_wear_set(ItemData.ArmorSet.STEEL, 1)
	check_near(float(with_set) / Session.get_max_health(), 1.1, 0.01, "a tenth more health")
	_wear_set(ItemData.ArmorSet.STEEL, 3)
	_hero.health.setup(1000)
	await _press(SLAM)
	await wait_ticks(3)
	for i: int in 3:
		_hero.hurtbox.invulnerable = false
		_hero.hurtbox.take(Hit.new(100, Vector3.BACK, 2.0, true))
		await wait_ticks(GearPowers.SLAM_SAFE_TICKS + 1)
	check(_hero.state == Player.State.ATTACK, "heavy blows do not stop it")
	check(_hero.health.health == 877, "its Resistance (18%%), and then half of the damage: %d" % _hero.health.health)
	check_near(_hero.gear.more_damage(GearPowers.SLAM), 3.0, 0.001, "each one goes into the strike")
	await wait_ticks(90)
	_hero.hurtbox.invulnerable = false
	_hero.hurtbox.take(Hit.new(100, Vector3.BACK, 2.0, true))
	check(_hero.state == Player.State.KNOCKDOWN and _hero.health.health == 795, "outside of it, only the Resistance")
	await _close()


func test_the_dragon_leaves_embers() -> void:
	await _open([], ItemData.ArmorSet.DRAGON)
	check_near(_hero.gear.power(_hero.hero.skills()[0]), 1.1, 0.001, "abilities are harder")
	check_near(_hero.gear.power(_hero.hero.combo[0]), 1.0, 0.001, "the combo is not")
	var enemy: Enemy = _enemy(_hero.global_position + Vector3.FORWARD * 1.2 + Vector3.FORWARD.rotated(Vector3.UP, TAU * 0.1) * 3.5)
	_hero.gear.came_out(GearPowers.CROWN, Vector3.FORWARD)
	enemy.set_physics_process(false)
	await wait_ticks(50)
	check(_lost(enemy) == 0, "they wait a second")
	await wait_ticks(20)
	check_near(_lost(enemy), Session.get_attack() * 1.5, 1.0, "and explode once for each enemy")
	await _close()


func test_pieces_of_other_sets_give_nothing() -> void:
	await _open([])
	_wear_set(ItemData.ArmorSet.DRAGON, 2)
	check(_hero.gear.has_two(ItemData.ArmorSet.DRAGON) and not _hero.gear.has_three(ItemData.ArmorSet.DRAGON), "two of three")
	_wear_set(ItemData.ArmorSet.DRAGON, 3)
	check(_hero.gear.has_three(ItemData.ArmorSet.DRAGON), "all of them")
	_wear(GearPowers.ROSE)
	_hero.become(Session.CLASSES[1])
	check(_hero.gear.has_two(ItemData.ArmorSet.DRAGON) and not _hero.gear.has_three(ItemData.ArmorSet.DRAGON), "the third piece is of the warrior")
	check(not _hero.gear.holds_sword(GearPowers.ROSE), "and so are the weapons")
	await _close()


func test_the_amulets_of_the_breach() -> void:
	await _open([GearPowers.KNOT, GearPowers.SUN])
	var first: Enemy = _enemy(Vector3(0.0, 0.05, -2.0))
	var second: Enemy = _enemy(Vector3(2.0, 0.05, -4.0))
	var third: Enemy = _enemy(Vector3(-3.5, 0.05, -5.0))
	_blow(GearPowers.SLAM, first)
	check(first.breach.ticks == 420 and is_equal_approx(first.breach.part(), 1.0), "seven seconds")
	_blow(GearPowers.CROWN, first)
	check(not first.breach.is_open() and second.breach.is_open() and not third.breach.is_open(), "it passes to the nearest")
	_blow(GearPowers.CROWN, second)
	check(not second.breach.is_open() and not third.breach.is_open(), "and then waits")
	await _close()


func test_the_amulets_of_the_critical() -> void:
	await _open([GearPowers.TEAR, GearPowers.HEART])
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.0))
	check_near(_hero.gear.crit(enemy), 0.25, 0.001, "the first blow")
	_hero.gear.landed(enemy, _hero.hero.combo[0], true, false, 0)
	check_near(_hero.gear.crit(enemy), 0.0, 0.001, "not the second")
	check(_hero.gear.marked == enemy, "a critical marks")
	check(_hero.gear.is_certain(enemy, GearPowers.SLAM) and not _hero.gear.is_certain(enemy, _hero.hero.combo[0]), "for an ability")
	_hero.gear.landed(enemy, GearPowers.SLAM, true, false, 0)
	check(_hero.gear.marked == null, "once, and it waits to mark again")
	await wait_ticks(GearPowers.MARK_WAIT + 2)
	_hero.gear.landed(enemy, _hero.hero.combo[0], true, false, 0)
	check(_hero.gear.marked == enemy, "marked again")
	await wait_ticks(GearPowers.MARK_TICKS + 2)
	check(_hero.gear.marked == null, "for four seconds")
	await _close()


func test_the_critical_has_a_ceiling() -> void:
	await _open([GearPowers.TEAR])
	Session.level = 30
	Session.build.points[Build.Stat.STRENGTH] = 30
	check(Player.CRIT_CHANCE + Session.build.crit(false, false, false) + GearPowers.TEAR_CRIT <= Player.CRIT_MOST + 0.001 and is_equal_approx(Player.CRIT_MOST, 0.5), "half of the blows at most")
	await _close()


func test_the_amulets_of_life() -> void:
	await _open([GearPowers.MEDAL, GearPowers.SILENCE])
	check_near(_hero.gear.orb_heal(), 0.22, 0.001, "the orb heals more")
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.0))
	_hero.health.setup(1000)
	_blow(_hero.hero.combo[0], enemy)
	_hero.health.health = 400
	_blow(_hero.hero.combo[0], enemy)
	_hero._land(enemy.hurtbox, _hero.hero.combo[0], Vector3.FORWARD, 1.0, 1)
	check(_hero.health.health == 407, "seven in a thousand, once for each blow: %d" % _hero.health.health)
	_blow(GearPowers.SLAM, enemy)
	check(_hero.health.health == 407, "abilities do not heal")
	await _close()


func test_the_amulets_of_the_shield() -> void:
	await _open([GearPowers.SEAL, GearPowers.VOW])
	check_near(_hero.gear.power(_hero.hero.combo[0]), 1.0, 0.001, "nothing without the shield")
	_hero.health.setup(1000)
	_hero.health.health = 500
	_hero._drink()
	check(_hero.status.has(BuffData.Kind.GUARD), "the potion raises it")
	check_near(_hero.gear.power(_hero.hero.combo[0]), 1.15, 0.001, "and the blows are harder")
	var hit: Hit = Hit.new(10, Vector3.BACK, 2.0, true)
	hit.is_common = true
	_hero.hurtbox.invulnerable = false
	_hero.hurtbox.take(hit)
	check(_hero.state != Player.State.KNOCKDOWN, "a common blow does not take him down")
	_hero._hurt_safe = 0
	_hero.hurtbox.invulnerable = false
	_hero.hurtbox.take(Hit.new(10, Vector3.BACK, 2.0, true))
	check(_hero.state == Player.State.KNOCKDOWN, "the one of a boss does")
	await _close()
