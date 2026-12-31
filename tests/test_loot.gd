extends TestCase

const CATALOG: ItemCatalog = preload("res://data/item_catalog.tres")
const COMMON: DropTable = preload("res://data/loot/common.tres")
const ELITE: DropTable = preload("res://data/loot/elite.tres")
const BOSS: DropTable = preload("res://data/loot/boss.tres")
const FOLLOWERS: Array[StringName] = [&"thief", &"ember", &"devourer"]
const BOSSES: Array[StringName] = [&"overseer", &"guardian", &"chainer", &"king"]


func _item(slot: int, power: int, rarity: int = 0) -> ItemInstance:
	return ItemInstance.new(CATALOG.options(slot, false)[0], rarity, power)


func test_tables_match_the_gdd() -> void:
	var total: int = 0
	for level: int in range(1, 10):
		total += Formulas.xp_to_next(level)
	check(total == 1440, "1440 XP to level 10, got %d" % total)
	check(Formulas.item_power(10, Rarity.COMMON, 1.0) == 236, "common at level 10")
	check(Formulas.item_power(5, Rarity.LEGENDARY, 1.0) == 205, "legendary at level 5")
	check_near(Formulas.danger_health(5), 3.99, 0.01, "danger 5 health")
	check(Formulas.forge_cost(3) == 219, "fourth forge")


## The green arrow never lies: any better item, with any blade, makes the hero stronger.
func test_better_power_is_always_stronger() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var wrong: int = 0
	for i: int in 2000:
		var inventory: Inventory = Inventory.new()
		inventory.equipped = [_item(0, rng.randi_range(90, 500)), _item(1, rng.randi_range(90, 500)), _item(2, rng.randi_range(90, 500))]
		var before: Array[float] = _strength(inventory)
		var item: ItemInstance = _item(rng.randi_range(0, 2), rng.randi_range(90, 600))
		if inventory.gain(item) <= 0:
			continue
		inventory.add(item)
		inventory.equip(item)
		var after: Array[float] = _strength(inventory)
		if after[0] < before[0] or after[1] < before[1] or after[0] + after[1] <= before[0] + before[1]:
			wrong += 1
	check(wrong == 0, "%d upgrades made the hero weaker" % wrong)
	for blade: int in 3:
		check_near(ItemData.BLADE_SPEED[blade] * ItemData.BLADE_DAMAGE[blade], 1.0, 0.005, "blade %d damage per second" % blade)


func _strength(inventory: Inventory) -> Array[float]:
	return [Formulas.attack(5, inventory.equipped_power(0), inventory.equipped_power(2), 0),
			float(Formulas.max_health(5, inventory.equipped_power(1), inventory.equipped_power(2), 0))]


func test_worse_or_equal_becomes_gold() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.equipped[0] = _item(0, 100)
	check(inventory.add(_item(0, 100, Rarity.RARE)) == 12, "equal power gives the gold of its rarity")
	check(inventory.bag.is_empty(), "nothing useless in the bag")
	var good: ItemInstance = _item(0, 120)
	var better: ItemInstance = _item(0, 150)
	check(inventory.add(good) == 0 and inventory.add(better) == 0, "better ones are kept")
	check(inventory.equip(better) == 5, "the now useless 120 gives 5, and the old sword goes to the belt")
	check(inventory.belt_of(0).size() == 1, "at hand")
	check(inventory.bag.is_empty() and inventory.equipped[0] == better, "bag cleaned")
	check(inventory.equip(better) == 0, "equipping twice gives nothing")


func test_full_bag_recycles_the_weakest() -> void:
	var inventory: Inventory = Inventory.new()
	for i: int in Inventory.BAG_SIZE:
		inventory.add(_item(1, 100 + i))
	check(inventory.add(_item(1, 500, Rarity.EPIC)) == 5, "weakest goes")
	check(inventory.bag.size() == Inventory.BAG_SIZE and inventory.best_for(1).power == 500, "best stays")
	inventory.equip_best()
	check(inventory.equipped_power(1) == 500 and inventory.bag.is_empty(), "one button solves everything")


func test_only_bosses_drop_items() -> void:
	for id: StringName in FOLLOWERS:
		check((load("res://data/enemies/%s.tres" % id) as EnemyData).drops == COMMON, "%s has the common table" % id)
	for id: StringName in BOSSES:
		check((load("res://data/enemies/%s.tres" % id) as EnemyData).drops.sure_items > 0, "%s always drops an item" % id)
	var roller: LootRoller = LootRoller.new(CATALOG)
	var inventory: Inventory = Inventory.new()
	var fallen: int = 0
	for kill: int in 2000:
		fallen += 1 if roller.roll_kill(COMMON, 5, inventory) != null else 0
	check(fallen == 0, "common enemies never drop items, got %d" % fallen)
	check(roller.roll_sure(ELITE, 5, inventory).size() == 1 and roller.roll_sure(BOSS, 5, inventory).size() == 3, "one from a lesser boss, three from the king")


## The rule for tables with a chance, which no enemy uses today.
func test_guarantees_against_bad_luck() -> void:
	var lucky: DropTable = COMMON.duplicate()
	lucky.item_chance = 0.12
	var worst_dry: int = 0
	var worst_items: int = 0
	var worst_points: int = 0
	for seed_value: int in 200:
		var roller: LootRoller = LootRoller.new(CATALOG)
		roller.rng.seed = seed_value
		var inventory: Inventory = Inventory.new()
		inventory.equipped[0] = _item(0, 100)
		var level: int = 1
		var xp: int = 0
		var dry: int = 0
		var useless: int = 0
		for kill: int in 300:
			xp += 10
			while level < 10 and xp >= Formulas.xp_to_next(level):
				xp -= Formulas.xp_to_next(level)
				level += 1
			var item: ItemInstance = roller.roll_kill(lucky, level, inventory)
			dry += 1
			if kill == LootRoller.FIRST_GIFT_KILL - 1:
				check(item != null and item.power == 115 and item.data.slot == 0, "third kill gives the first better sword")
			if item == null:
				continue
			worst_dry = maxi(worst_dry, dry)
			dry = 0
			if inventory.gain(item) > 0:
				worst_items = maxi(worst_items, useless)
				useless = 0
			else:
				useless += 1
			inventory.add(item)
			inventory.equip_best()
			worst_points = maxi(worst_points, roller.legendary_points)
	check(worst_dry <= 8, "item at the latest on kill 8, got %d" % worst_dry)
	check(worst_points < LootRoller.LEGENDARY_POINTS + LootRoller.MAX_DRY_KILLS, "legendary by points, got %d" % worst_points)
	print("     longest run of items without an upgrade: %d" % worst_items)


func test_rarity_weights() -> void:
	var roller: LootRoller = LootRoller.new(CATALOG)
	roller.rng.seed = 11
	var counts: Array[int] = [0, 0, 0, 0]
	for i: int in 20000:
		roller.dry_items = 0
		counts[roller.roll_item(1, Inventory.new()).rarity] += 1
	for rarity: int in 4:
		check_near(counts[rarity] / 200.0, Rarity.WEIGHTS[rarity], 1.0, "weight of rarity %d" % rarity)


func test_session_levels_and_collects() -> void:
	Session.reset()
	Session.add_xp(110)
	check(Session.level == 3 and Session.xp == 0, "level 3 at 110 XP")
	Session.add_xp(1330 + 500)
	check(Session.level == 10 and Session.gold == 2 * Session.BONUS_GOLD, "after level 10, gold for each 250 XP")
	Session.gold = 0
	Session.collect(_item(0, 50))
	check(Session.gold == 5 and Session.inventory.bag.is_empty(), "weak item becomes gold")
	Session.collect(_item(1, 130))
	Session.equip_best()
	check(Session.get_max_health() == 400 + 360 + 130, "armor becomes health")
	Session.reset()


func test_every_item_has_its_own_name_and_story() -> void:
	var seen: Dictionary[String, bool] = {}
	for slot: int in 3:
		for rarity: int in 4:
			for look: int in ItemInstance.LOOKS:
				var item: ItemInstance = ItemInstance.new(CATALOG.options(slot, rarity == Rarity.LEGENDARY)[0], rarity, 100, look)
				for key: StringName in [item.name_key(), item.story_key()]:
					var text: String = TranslationServer.translate(key)
					check(text != String(key), "%s is written" % key)
					seen[text] = true
	check(seen.size() == 120, "60 names and 60 stories, got %d" % seen.size())


func test_every_weapon_of_every_class_has_a_name() -> void:
	for hero: HeroClass in Session.CLASSES:
		if not hero.is_ready:
			continue
		Session.choose(hero)
		for rarity: int in 4:
			for look: int in ItemInstance.LOOKS:
				var item: ItemInstance = ItemInstance.new(CATALOG.options(ItemData.Slot.WEAPON, rarity == Rarity.LEGENDARY)[0], rarity, 100, look)
				for key: StringName in [item.name_key(), item.story_key()]:
					check(TranslationServer.translate(key) != key, "%s is written" % key)
	Session.reset()


func test_every_line_is_written_and_does_not_repeat() -> void:
	var moments: Dictionary[String, Array] = {"KING": ["ENTRANCE", "TAUNT", "STRONG", "HALF", "VICTORY", "DEATH"], "OVERSEER": ["ENTRANCE", "DEATH"]}
	for voice: String in moments:
		for moment: String in moments[voice]:
			var last: StringName = &""
			for i: int in 40:
				var line: StringName = Speech.pick(voice, moment)
				check(line != last and TranslationServer.translate(line) != line, "%s after %s" % [line, last])
				last = line


func test_the_belt_keeps_three_weapons_and_no_armor() -> void:
	var inventory: Inventory = Inventory.new()
	for power: int in [100, 200, 300, 400]:
		var gold: int = 0
		for slot: int in 2:
			var item: ItemInstance = _item(slot, power)
			inventory.add(item)
			gold += inventory.equip(item)
		check(gold == [0, 5, 5, 10][power / 100 - 1], "%d: the old armor, and the fourth weapon, become gold, got %d" % [power, gold])
	check(inventory.belt_of(0).map(func(item: ItemInstance) -> int: return item.power) == [200, 300], "the weakest one left")
	check(not inventory.swap(1), "there is no other armor")
	check(inventory.swap(0) and inventory.equipped_power(0) == 200, "the next one of the belt")
	check(inventory.add(_item(0, 350)) > 0 and inventory.bag.is_empty(), "a weak weapon in the hand does not make a weak find good")
	inventory.swap(0)
	inventory.swap(0)
	check(inventory.equipped_power(0) == 400 and inventory.belt.size() == 2, "three turns and it is the first again")


func test_the_belt_is_saved() -> void:
	Session.reset()
	var better: ItemInstance = _item(0, 300)
	Session.collect(better)
	Session.equip(better)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	Session.from_data(data)
	check(Session.inventory.equipped_power(0) == 300 and Session.inventory.belt_of(0).size() == 1, "both weapons came back")
	data.erase("belt")
	Session.reset()
	Session.from_data(data)
	check(Session.inventory.belt.is_empty() and Session.inventory.equipped_power(0) == 300, "a save from before the belt still opens")
	Session.reset()
