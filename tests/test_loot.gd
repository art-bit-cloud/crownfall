extends TestCase

const CATALOG: ItemCatalog = preload("res://data/item_catalog.tres")
const COMMON: DropTable = preload("res://data/loot/common.tres")
const ELITE: DropTable = preload("res://data/loot/elite.tres")
const BOSS: DropTable = preload("res://data/loot/boss.tres")
const CHEST: DropTable = preload("res://data/loot/chest.tres")
const FOLLOWERS: Array[StringName] = [&"thief", &"ember", &"devourer"]
const BOSSES: Array[StringName] = [&"overseer", &"guardian", &"chainer", &"king"]


func _item(slot: int, power: int, rarity: int = 0) -> ItemInstance:
	return ItemInstance.new(CATALOG.options(slot, rarity)[0], rarity, power)


func _of(id: StringName, power: int, rarity: int = 0) -> ItemInstance:
	return ItemInstance.new(CATALOG.find(id), rarity, power)


func test_tables_match_the_gdd() -> void:
	check(Formulas.item_power(10, Rarity.EPIC, 1.0) == 190 and Formulas.item_power(20, Rarity.COMMON, 1.0) == 176, "an epic lasts some ten levels")
	check(Formulas.item_power(30, Rarity.EPIC, 1.0) == 302, "epic at level 30")
	check_near(Formulas.danger_health(5), 3.99, 0.01, "danger 5 health")
	check(Formulas.forge_cost(3) == 219, "fourth forge")
	var whole: int = 0
	for slot: ItemData.Slot in ItemData.PIECES:
		whole += ItemInstance.make(CATALOG.piece(ItemData.ArmorSet.EAGLE, slot), Rarity.COMMON, 1).power
	check(whole == 100, "the three pieces make one armor, got %d" % whole)


func test_the_list_is_the_approved_one() -> void:
	check(CATALOG.items.size() == 23, "23 items")
	for rarity: int in 4:
		check(not CATALOG.options(ItemData.Slot.WEAPON, rarity).is_empty() and CATALOG.options(ItemData.Slot.AMULET, rarity).size() == 2, "something of rarity %d to fall" % rarity)
	for armor_set: int in 3:
		for slot: ItemData.Slot in ItemData.PIECES:
			check(CATALOG.piece(armor_set, slot).lowest == armor_set, "the first rarity of the set %d" % armor_set)


## The green arrow never lies: any better item, with any blade, makes the hero stronger.
func test_better_power_is_always_stronger() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var wrong: int = 0
	for i: int in 2000:
		var inventory: Inventory = Inventory.new()
		for slot: int in [0, 1, 3, 4]:
			inventory.equipped[slot] = _item(slot, rng.randi_range(90, 500))
		var before: Array[float] = _strength(inventory)
		var item: ItemInstance = _item([0, 1, 3, 4][rng.randi_range(0, 3)], rng.randi_range(90, 600))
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
	return [Formulas.attack(5, inventory.equipped_power(0), 0), float(Formulas.max_health(5, inventory.armor_power(), 0))]


func test_what_is_of_no_use_becomes_gold() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.equipped[0] = _of(&"sword_balanced", 100)
	check(inventory.add(_of(&"sword_light", 100, Rarity.UNCOMMON)) == 12, "a plain weapon that is not better gives the gold of its rarity")
	var good: ItemInstance = _of(&"sword_light", 120, Rarity.UNCOMMON)
	var better: ItemInstance = _of(&"sword_broad", 150, Rarity.UNCOMMON)
	check(inventory.add(good) == 0 and inventory.add(better) == 0, "better ones are kept")
	check(inventory.equip(better) == 17, "the old one and the now useless 120 give 5 and 12")
	check(inventory.bag.is_empty() and inventory.equipped[0] == better, "bag cleaned")
	check(inventory.equip(better) == 0, "equipping twice gives nothing")
	check(inventory.add(_of(&"sword_rose", 1, Rarity.RARE)) == 0 and inventory.bag.size() == 1, "one with an effect stays, even weaker")
	check(inventory.add(_of(&"sword_rose", 1, Rarity.RARE)) == 30, "but not twice")


func test_pieces_of_another_set_come_and_go() -> void:
	var inventory: Inventory = Inventory.new()
	var eagle: ItemInstance = _of(&"helm_eagle", 40, Rarity.RARE)
	var steel: ItemInstance = _of(&"helm_steel", 30, Rarity.UNCOMMON)
	inventory.equipped[ItemData.Slot.HELM] = eagle
	check(inventory.add(steel) == 0 and not inventory.has_better(), "kept, and it is not called better")
	check(inventory.equip(steel) == 0 and inventory.equipped[ItemData.Slot.HELM] == steel and inventory.bag == [eagle], "what he takes off goes to the bag")
	check(inventory.add(_of(&"helm_steel", 28, Rarity.UNCOMMON)) == 12, "a weaker one of the same is gold")
	var strong: ItemInstance = _of(&"helm_eagle", 60, Rarity.EPIC)
	check(inventory.add(strong) == 30 and inventory.bag == [strong], "a stronger one takes the place of the one in the bag")


func test_two_amulets_and_never_the_same() -> void:
	var inventory: Inventory = Inventory.new()
	for id: StringName in [&"amulet_knot", &"amulet_sun", &"amulet_vow"]:
		inventory.add(_of(id, 0, 3))
	check(inventory.add(_of(&"amulet_sun", 0, 3)) == 100, "the same one again is gold")
	inventory.equip_best()
	var worn: Array = [inventory.equipped[ItemData.Slot.AMULET].data.id, inventory.equipped[Inventory.SECOND_AMULET].data.id]
	check(worn == [&"amulet_sun", &"amulet_vow"], "the two rarest, got %s" % [worn])
	check(inventory.best_for(ItemData.Slot.AMULET) == null and inventory.bag.size() == 1, "with both places full, he is the one who chooses")
	inventory.equip(inventory.bag[0])
	check(inventory.equipped[Inventory.SECOND_AMULET].data.id == &"amulet_knot" and inventory.bag[0].data.id == &"amulet_vow", "it takes the place of the lowest one")
	check(inventory.equipped_power(ItemData.Slot.AMULET) == 0, "and has no Power")


func test_a_full_bag_recycles_the_weakest() -> void:
	var inventory: Inventory = Inventory.new()
	var weakest: ItemInstance = _of(&"helm_eagle", 1)
	inventory.equipped[ItemData.Slot.HELM] = _of(&"helm_steel", 90, 1)
	inventory.add(weakest)
	for data: ItemData in CATALOG.items:
		if data != weakest.data and data.id != &"helm_steel" and inventory.bag.size() < Inventory.BAG_SIZE:
			inventory.add(ItemInstance.new(data, data.highest, 100 + inventory.bag.size()))
	check(inventory.bag.size() == Inventory.BAG_SIZE, "full")
	check(inventory.add(_of(&"amulet_silence", 0, 3)) == 5 and not inventory.bag.has(weakest), "the weakest goes")
	check(inventory.bag.size() == Inventory.BAG_SIZE, "and it is never over the limit")


func test_who_drops_what() -> void:
	for id: StringName in FOLLOWERS:
		check((load("res://data/enemies/%s.tres" % id) as EnemyData).drops == COMMON, "%s has the common table" % id)
	var roller: LootRoller = LootRoller.new(CATALOG)
	roller.rng.seed = 5
	var inventory: Inventory = Inventory.new()
	var fallen: Dictionary[DropTable, int] = {COMMON: 0, ELITE: 0, BOSS: 0, CHEST: 0}
	var pieces: int = 0
	for table: DropTable in fallen:
		for i: int in 2000:
			for item: ItemInstance in roller.roll(table, 5, inventory):
				if item.data.armor_set >= 0:
					pieces += 1
				else:
					fallen[table] += 1
	check(fallen[COMMON] == 0, "common enemies never drop items")
	check_near(fallen[ELITE] / 2000.0, 0.25, 0.04, "a leader")
	check_near(fallen[BOSS] / 2000.0, 0.35, 0.04, "the other item of a boss")
	check(fallen[CHEST] == 2000 and pieces == 2000, "a chest always has one, and a boss always one piece")


## The rule for tables with a chance, which no enemy uses today.
func test_three_victories_close_a_set() -> void:
	for seed_value: int in 100:
		var roller: LootRoller = LootRoller.new(CATALOG)
		roller.rng.seed = seed_value
		var inventory: Inventory = Inventory.new()
		var table: DropTable = BOSS.duplicate()
		table.armor_set = seed_value % 3
		for i: int in 3:
			inventory.add(roller.roll(table, 5, inventory)[0])
		for slot: ItemData.Slot in ItemData.PIECES:
			var piece: ItemInstance = inventory.owned(CATALOG.piece(table.armor_set, slot).id)
			check(piece != null and piece.rarity >= piece.data.lowest and piece.rarity > Rarity.COMMON, "set %d closed" % table.armor_set)


func test_the_ninth_piece_is_epic() -> void:
	var roller: LootRoller = LootRoller.new(CATALOG)
	var poor: DropTable = BOSS.duplicate()
	poor.weights = [0.0, 100.0, 0.0, 0.0]
	poor.item_chance = 0.0
	var inventory: Inventory = Inventory.new()
	for i: int in 9:
		check((roller.roll(poor, 5, inventory)[0].rarity == Rarity.EPIC) == (i == 8), "piece %d" % (i + 1))
	var kept: LootRoller = LootRoller.new(CATALOG)
	roller.dry_pieces = 5
	kept.from_data(roller.to_data())
	check(kept.dry_pieces == 5, "the luck goes to the save")


func test_rarity_weights() -> void:
	var roller: LootRoller = LootRoller.new(CATALOG)
	roller.rng.seed = 11
	var counts: Array[int] = [0, 0, 0, 0]
	for i: int in 20000:
		counts[roller.roll(CHEST, 1, Inventory.new())[0].rarity] += 1
	for rarity: int in 4:
		check_near(counts[rarity] / 200.0, CHEST.weights[rarity], 1.0, "weight of rarity %d" % rarity)


func test_session_levels_and_collects() -> void:
	Session.reset()
	Session.add_xp(Formulas.xp_to_next(1) + Formulas.xp_to_next(2))
	check(Session.level == 3 and Session.xp == 0, "level 3 with what the first two ask")
	for level: int in range(3, Formulas.MAX_LEVEL):
		Session.add_xp(Formulas.xp_to_next(level))
	check(Session.level == Formulas.MAX_LEVEL and Session.gold == 0, "the last level")
	Session.add_xp(2 * Formulas.xp_to_next(Formulas.MAX_LEVEL))
	check(Session.level == Formulas.MAX_LEVEL and Session.gold == 2 * Session.BONUS_GOLD, "after it, gold for each full bar")
	Session.gold = 0
	Session.collect(_item(0, 50))
	check(Session.gold == 5 and Session.inventory.bag.is_empty(), "weak item becomes gold")
	Session.collect(_item(1, 130))
	Session.equip_best()
	check(Session.get_max_health() == 400 + 40 * (Formulas.MAX_LEVEL - 1) + 25 + 130 + 25, "the three pieces become health")
	Session.reset()


func test_every_item_has_its_own_name_and_story() -> void:
	Session.reset()
	var seen: Dictionary[String, bool] = {}
	for data: ItemData in CATALOG.items:
		var item: ItemInstance = ItemInstance.new(data, data.lowest, 100)
		for key: StringName in [item.name_key(), item.story_key()]:
			var text: String = TranslationServer.translate(key)
			check(text != String(key), "%s is written" % key)
			seen[text] = true
		check(ItemArt.of(item) != null, "%s has a picture" % data.id)
	check(seen.size() == 46, "23 names and 23 stories, got %d" % seen.size())
	for pair: Array in [[&"sword_rose", "Rosa do Cadafalso"], [&"sword_mourning", "Luto das Pontes"], [&"sword_legendary", "Juramento de Cinzamar"], [&"amulet_heart", "Coração de Varda"], [&"amulet_silence", "O Silêncio dos Herdeiros"], [&"amulet_seal", "Selo do Despenseiro"]]:
		check(tr(ItemInstance.new(CATALOG.find(pair[0]), 0, 1).name_key()) == pair[1], "%s is %s" % pair)


func test_every_weapon_of_every_class_has_a_name() -> void:
	for hero: HeroClass in Session.CLASSES:
		if not hero.is_ready:
			continue
		Session.choose(hero)
		for data: ItemData in CATALOG.items:
			var item: ItemInstance = ItemInstance.new(data, data.lowest, 100)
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
