extends Node
## Autoload. Progress of the hero, and when it goes to the disk.

signal stats_changed
signal xp_changed
signal xp_gained(amount: int)
signal gold_changed
signal leveled_up(level: int)
signal item_found(item: ItemInstance, gain: int)
signal item_recycled(gold: int)
signal missions_changed
## The next contract of the bishop is on the board.
signal quest_came
signal skin_learned(skin: GearSkin)

## A change waits a little, so that a pack of coins is one write. Farming never writes more often than the second number.
const SAVE_WAIT: float = 2.0
const SAVE_GAP: float = 10.0
const CATALOG: ItemCatalog = preload("res://data/item_catalog.tres")
## For each full bar of experience after the last level.
const BONUS_GOLD: int = 400
## The prices of the forge that a save knows. An older one gets back what the new ones would not have asked.
const FORGE_PRICE: int = 2
const CLASSES: Array[HeroClass] = [
	preload("res://data/classes/warrior.tres"),
	preload("res://data/classes/fighter.tres"),
	preload("res://data/classes/ninja.tres"),
	preload("res://data/classes/reaper.tres"),
	preload("res://data/classes/necromancer.tres"),
	preload("res://data/classes/algoz.tres"),
	preload("res://data/classes/bellringer.tres"),
	preload("res://data/classes/crow_mage.tres"),
]
const GEAR: GearCatalog = preload("res://data/gear/catalog.tres")

var hero: HeroClass = CLASSES[0]
var level: int
var xp: int
var gold: int
var forge: int
## Potions of the merchant, and the tonics of this way out.
var spare_potions: int
var tonics: Array[StringName] = []
var missions: Missions = Missions.new()
## The contracts of the Bispo de Cera.
var quest: QuestLine = QuestLine.new()
var danger: int
var boss_wins: int
var inventory: Inventory
## What he chose beside the fires.
var build: Build = Build.new()
var roller: LootRoller
## The next pack. It is where the player comes back.
var wave: int
## Lap in which the hidden chest was opened.
var chest_lap: int
## The kings, the crown and where the story is.
var campaign: Campaign = Campaign.new()
var store: SaveStore = SaveStore.new()
## Only a real match writes. Tests and tools never do.
var is_saving: bool = false
## What waits to be written, always the newest, and the task that writes. The disk never holds the picture.
var _to_write: Dictionary = {}
var _writing: int = -1
## The skin over each piece, by class and slot (see _place). Without one, the piece itself is seen.
var worn_skins: Dictionary[StringName, StringName] = {}
## The skins that were found. The free ones are not here.
var found_skins: Array[StringName] = []
var wings: GearData
## Null: his own head.
var hat: GearData
## What was won and stays open: GearData.gift.
var gifts: Array[StringName] = []
## What the mages of the smoke asked of him.
var errand: MageErrand = MageErrand.new()
## The forts of the open world that he freed.
var forts: Array[StringName] = []
## Man or woman, hair and helm of the warrior.
var body_look: BodyLook = BodyLook.new()
var hides_wings: bool = false
## Feathers, mist and glints of the equipment.
var shows_gear_effects: bool = true

## The weapon that falls on the ground stays loaded, so that nothing is read from the disk in a fight.
var _kept_drop: PackedScene
var _unsaved: float = -1.0
var _since_save: float = SAVE_GAP


func _init() -> void:
	reset()


func reset() -> void:
	_become(CLASSES[0])
	level = 1
	xp = 0
	gold = 0
	forge = 0
	spare_potions = 0
	tonics = []
	missions = Missions.new()
	quest = QuestLine.new()
	danger = 1
	boss_wins = 0
	wave = 1
	chest_lap = -1
	worn_skins = {}
	found_skins = []
	campaign = Campaign.new()
	body_look = BodyLook.new()
	wings = null
	hat = null
	gifts = []
	errand = MageErrand.new()
	forts = []
	hides_wings = false
	shows_gear_effects = true
	build = Build.new()
	inventory = Inventory.new()
	inventory.equipped[ItemData.Slot.WEAPON] = ItemInstance.make(CATALOG.find(&"sword_balanced"), Rarity.COMMON, 1)
	_learn_from(inventory.equipped[ItemData.Slot.WEAPON], false)
	_fill_armor(1)
	roller = LootRoller.new(CATALOG)
	stats_changed.emit()
	xp_changed.emit()
	gold_changed.emit()


## The first set, in the places of the armor that are empty.
func _fill_armor(p_level: int) -> void:
	for slot: ItemData.Slot in ItemData.PIECES:
		if inventory.equipped[slot] == null:
			inventory.equipped[slot] = ItemInstance.make(CATALOG.piece(ItemData.ArmorSet.EAGLE, slot), Rarity.COMMON, p_level)


## Another body and other blows for the same level and the same items.
func choose(p_hero: HeroClass) -> void:
	_become(p_hero)
	stats_changed.emit()


func _become(p_hero: HeroClass) -> void:
	hero = p_hero
	ItemData.weapon_word = hero.weapon_word
	_kept_drop = hero.drop


## The warrior, when the save is older than the classes or asks for one that is not ready.
static func find_class(id: String) -> HeroClass:
	for known: HeroClass in CLASSES:
		if known.is_ready and String(known.id) == id:
			return known
	return CLASSES[0]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	xp_changed.connect(_note_change)
	gold_changed.connect(_note_change)
	item_found.connect(func(_item: ItemInstance, _gain: int) -> void: _note_change())
	stats_changed.connect(save_now)


func _exit_tree() -> void:
	finish_saving()


func _process(delta: float) -> void:
	_write_next()
	if is_saving and quest.pass_time(delta):
		_note_change()
		quest_came.emit()
	_since_save += delta
	if _unsaved >= 0.0:
		_unsaved += delta
		if _unsaved >= SAVE_WAIT and _since_save >= SAVE_GAP:
			save_now()


func _note_change() -> void:
	if is_saving and _unsaved < 0.0:
		_unsaved = 0.0


func save_now() -> void:
	if not is_saving:
		return
	_unsaved = -1.0
	_since_save = 0.0
	_to_write = to_data()


func _write_next() -> void:
	if _writing >= 0:
		if not WorkerThreadPool.is_task_completed(_writing):
			return
		WorkerThreadPool.wait_for_task_completion(_writing)
		_writing = -1
	if not _to_write.is_empty():
		_writing = WorkerThreadPool.add_task(store.write.bind(_to_write))
		_to_write = {}


## Returns when nothing is left to write. Call it before reading the file and before leaving.
func finish_saving() -> void:
	if _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)
		_writing = -1
	if not _to_write.is_empty():
		store.write(_to_write)
		_to_write = {}


func has_save() -> bool:
	finish_saving()
	return not store.read().is_empty()


## False when there is nothing good to load. The hero stays new then.
func load_save() -> bool:
	finish_saving()
	reset()
	var data: Dictionary = store.read()
	if data.is_empty():
		return false
	from_data(data)
	return true


func to_data() -> Dictionary:
	return {
		"class": String(hero.id),
		"level": level, "xp": xp, "gold": gold, "forge": forge, "forge_price": FORGE_PRICE, "spare_potions": spare_potions,
		"tonics": tonics.map(func(id: StringName) -> String: return String(id)), "missions": missions.to_data(), "quest": quest.to_data(), "danger": danger, "boss_wins": boss_wins,
		"wave": wave, "chest_lap": chest_lap, "stats": build.to_data(),
		"equipped": inventory.equipped.map(func(item: ItemInstance) -> Variant: return item.to_data() if item != null else null),
		"bag": inventory.bag.map(func(item: ItemInstance) -> Dictionary: return item.to_data()),
		"belt": inventory.belt.map(func(item: ItemInstance) -> Dictionary: return item.to_data()),
		"luck": roller.to_data(),
		"hat": String(hat.id) if hat != null else "", "gifts": gifts.map(func(gift: StringName) -> String: return String(gift)), "mages": errand.to_data(),
		"forts": forts.map(func(fort: StringName) -> String: return String(fort)),
		"skins": worn_skins.duplicate(), "found_skins": found_skins.duplicate(), "wings": String(wings.id) if wings != null else "",
		"hides_wings": hides_wings, "gear_effects": shows_gear_effects,
		"body": body_look.to_data(),
		"campaign": campaign.to_data(),
	}


## Numbers out of place are brought back to the limits; an unknown item is left out.
func from_data(data: Dictionary) -> void:
	_become(find_class(str(data.get("class", ""))))
	level = clampi(int(data.get("level", 1)), 1, Formulas.MAX_LEVEL)
	# The points of an older match, in "build", were of other paths: all of them come back to be chosen again.
	build = Build.from_data(data.get("stats"), level)
	xp = maxi(int(data.get("xp", 0)), 0)
	gold = maxi(int(data.get("gold", 0)), 0)
	forge = clampi(int(data.get("forge", 0)), 0, Formulas.forge_limit(level))
	if int(data.get("forge_price", 1)) < FORGE_PRICE:
		gold += Formulas.forge_change(forge)
	spare_potions = clampi(int(data.get("spare_potions", 0)), 0, Market.MOST_POTIONS)
	tonics.clear()
	if data.get("tonics") is Array:
		for word: Variant in data["tonics"]:
			var id: StringName = StringName(str(word))
			if Market.WARES.has(id) and id != Market.POTION and not id in tonics:
				tonics.append(id)
	missions = Missions.from_data(data.get("missions"))
	quest = QuestLine.from_data(data.get("quest"))
	danger = maxi(int(data.get("danger", 1)), 1)
	boss_wins = maxi(int(data.get("boss_wins", 0)), 0)
	wave = maxi(int(data.get("wave", 1)), 1)
	chest_lap = int(data.get("chest_lap", -1))
	campaign = Campaign.from_data(data.get("campaign"))
	_load_items(data.get("equipped"), data.get("belt"), data.get("bag"))
	_load_gear(data)
	if data.get("luck") is Dictionary:
		roller.from_data(data["luck"])
	stats_changed.emit()
	xp_changed.emit()
	gold_changed.emit()


## What is of a save older than the sets is converted, and its amulets turn into gold.
func _load_items(equipped: Variant, belt: Variant, bag: Variant) -> void:
	if equipped is Array:
		var list: Array = equipped
		if list.any(OldItems.is_old) or list.size() < Inventory.PLACES:
			_load_old(list)
		else:
			for place: int in Inventory.PLACES:
				var item: ItemInstance = ItemInstance.from_data(list[place], CATALOG)
				if item != null and (not Inventory.places(item.data.slot).has(place) or (item.data.slot == ItemData.Slot.AMULET and place == Inventory.SECOND_AMULET and inventory.equipped[ItemData.Slot.AMULET] != null and inventory.equipped[ItemData.Slot.AMULET].data == item.data)):
					item = null
				if item != null or place != ItemData.Slot.WEAPON:
					inventory.equipped[place] = item
	for place: Variant in [belt, bag]:
		if not place is Array:
			continue
		for saved: Variant in place:
			if OldItems.is_old(saved):
				gold += OldItems.gold_of(saved)
			var item: ItemInstance = OldItems.convert(saved, CATALOG) if OldItems.is_old(saved) else ItemInstance.from_data(saved, CATALOG)
			if item != null:
				gold += inventory.add(item) if is_same(place, bag) else inventory.hang(item)


func _load_old(list: Array) -> void:
	var armor_level: int = 1
	for slot: ItemData.Slot in ItemData.PIECES:
		inventory.equipped[slot] = null
	for saved: Variant in list:
		var was_old: bool = OldItems.is_old(saved)
		if was_old:
			gold += OldItems.gold_of(saved)
		var item: ItemInstance = OldItems.convert(saved, CATALOG) if was_old else ItemInstance.from_data(saved, CATALOG)
		if item == null:
			continue
		inventory.equipped[item.data.slot] = item
		if was_old and item.data.slot == ItemData.Slot.ARMOR:
			armor_level = OldItems.level_of(saved)
	_fill_armor(armor_level)


## A skin or a pair of wings that does not exist is left out, and so is a skin that was not found.
func _load_gear(data: Dictionary) -> void:
	errand = MageErrand.from_data(data.get("mages"))
	forts.clear()
	if data.get("forts") is Array:
		for saved: Variant in data["forts"]:
			if saved is String and saved != "" and not forts.has(StringName(saved)):
				forts.append(StringName(saved))
	gifts.clear()
	if data.get("gifts") is Array:
		for gift: Variant in data["gifts"]:
			if not gifts.has(StringName(str(gift))):
				gifts.append(StringName(str(gift)))
	var worn: GearData = GEAR.find(StringName(str(data.get("hat", ""))))
	hat = worn if worn != null and worn.kind == GearData.Kind.HAT and is_open(worn) else null
	worn_skins.clear()
	found_skins.clear()
	if data.get("found_skins") is Array:
		for id: Variant in data["found_skins"]:
			var skin: GearSkin = GearSkin.find(StringName(str(id)))
			if skin != null and not has_skin(skin):
				found_skins.append(skin.id)
	# A save older than the skins learns from what he carries.
	for item: ItemInstance in inventory.equipped + inventory.belt + inventory.bag:
		if item != null:
			_learn_from(item, false)
	if data.get("skins") is Dictionary:
		for id: Variant in (data["skins"] as Dictionary).values():
			_put_on(GearSkin.find(StringName(str(id))))
	elif data.get("looks") is Dictionary:
		# Before the skins, only the weapon had a look.
		for hero_id: Variant in data["looks"]:
			var look: String = str(data["looks"][hero_id])
			_put_on(GearSkin.find(&"fighter_bare" if str(hero_id) == "fighter" and look == "plain" else StringName(look)))
	var found: GearData = GEAR.find(StringName(str(data.get("wings", ""))))
	wings = found if found != null and found.kind == GearData.Kind.WINGS else null
	hides_wings = data.get("hides_wings", false) == true
	shows_gear_effects = data.get("gear_effects", true) == true
	body_look = BodyLook.from_data(data.get("body"))


## The hero as the others see him. With another class, as he would be with it.
func sheet(p_hero: HeroClass = hero) -> HeroSheet:
	var now: HeroSheet = HeroSheet.new()
	now.hero = p_hero
	now.level = level
	now.max_health = get_max_health()
	now.body_look = body_look.copy()
	now.weapon = inventory.equipped[ItemData.Slot.WEAPON]
	now.armor = inventory.equipped[ItemData.Slot.ARMOR]
	now.helm = inventory.equipped[ItemData.Slot.HELM]
	now.gloves = inventory.equipped[ItemData.Slot.GLOVES]
	for slot: ItemData.Slot in [ItemData.Slot.WEAPON, ItemData.Slot.ARMOR] as Array[ItemData.Slot]:
		now.put_on(slot, worn_skin(slot, p_hero))
	now.wings = shown_wings()
	now.hat = hat
	now.shows_gear_effects = shows_gear_effects
	return now


## The equipment that the class shows in the hands. Null: an item, or nothing.
func weapon_look(p_hero: HeroClass = hero) -> GearData:
	return sheet(p_hero).weapon_look


func is_open(gear: GearData) -> bool:
	return gear.gift == &"" or gifts.has(gear.gift)


## Something won for good. False when he already had it.
func win_gift(gift: StringName) -> bool:
	if gifts.has(gift):
		return false
	gifts.append(gift)
	stats_changed.emit()
	return true


func wear_hat(p_hat: GearData) -> void:
	hat = p_hat
	stats_changed.emit()


## Off and on again, through all the hats that he won.
func change_hat() -> void:
	var choices: Array[GearData] = [null]
	choices.append_array(GEAR.of_kind(GearData.Kind.HAT).filter(is_open))
	wear_hat(choices[(choices.find(hat) + 1) % choices.size()])


func _place(hero_id: StringName, slot: ItemData.Slot) -> StringName:
	return StringName("%s/%s" % [hero_id, ItemData.SLOT_KEYS[slot]])


## The skin over a piece. Null: the piece itself is seen.
func worn_skin(slot: ItemData.Slot, p_hero: HeroClass = hero) -> GearSkin:
	return GearSkin.find(worn_skins.get(_place(p_hero.id, slot), &""))


func has_skin(skin: GearSkin) -> bool:
	if skin.gift() != &"":
		return gifts.has(skin.gift())
	return skin.is_free() or skin.id in found_skins


## The skins of a slot that he hears about. A prize stays a secret until it is won.
func skins_of(slot: ItemData.Slot, p_hero: HeroClass = hero) -> Array[GearSkin]:
	return GearSkin.of(p_hero, slot).filter(func(skin: GearSkin) -> bool: return skin.gift() == &"" or has_skin(skin))


## Puts a skin over the piece of its slot. Null takes off the one of that slot.
func wear_skin(slot: ItemData.Slot, skin: GearSkin) -> void:
	if skin == null:
		worn_skins.erase(_place(hero.id, slot))
	else:
		_put_on(skin)
	stats_changed.emit()


func _put_on(skin: GearSkin) -> void:
	if skin != null and has_skin(skin):
		worn_skins[_place(skin.hero, skin.slot)] = skin.id


## A skin that comes from a prize, and not from an item. False when he already had it.
func learn_skin(skin: GearSkin) -> bool:
	if has_skin(skin):
		return false
	found_skins.append(skin.id)
	_note_change()
	return true


## Even an item that turns into gold teaches its look. The one of the class of now is told.
func _learn_from(item: ItemInstance, tells: bool = true) -> void:
	for skin: GearSkin in GearSkin.taught_by(item):
		if learn_skin(skin) and tells and skin.hero == hero.id:
			skin_learned.emit(skin)


## Another body, hair or helm. The new look is seen at once.
func take_body_look(look: BodyLook) -> void:
	body_look = look.copy()
	stats_changed.emit()


## The wings that are seen.
func shown_wings() -> GearData:
	return null if hides_wings else wings


func wear_wings(p_wings: GearData) -> void:
	wings = p_wings
	hides_wings = false
	stats_changed.emit()


func hide_wings(hidden: bool) -> void:
	hides_wings = hidden
	stats_changed.emit()


func show_gear_effects(shown: bool) -> void:
	shows_gear_effects = shown
	stats_changed.emit()


## Of the blows of the body, or of the magic. Without an answer, the ones of his class.
func get_attack(is_magic: bool = hero.is_magic) -> float:
	return Formulas.attack(level, inventory.equipped_power(ItemData.Slot.WEAPON), forge, Market.MIGHT if &"might" in tonics else 0.0, build.damage(is_magic))


func get_max_health() -> int:
	var bonus: float = (Market.VIGOR if &"vigor" in tonics else 0.0)
	if inventory.pieces_of(ItemData.ArmorSet.STEEL) >= 2:
		bonus += GearPowers.STEEL_HEALTH
	return Formulas.max_health(level, inventory.armor_power(), forge, bonus, build.health())


## The part of every blow that he does not feel: the set and the attributes together, up to a limit.
func get_resist(with_gear: bool = true) -> float:
	var sum: float = inventory.resist() if with_gear else 0.0
	if build.has(Build.Stat.LIFE, 30):
		sum += Build.SOFTER
	return minf(sum, Formulas.MOST_RESIST)


## He has the experience of the next level. It only comes beside a fire.
func can_rise() -> bool:
	return level < Formulas.MAX_LEVEL and xp >= Formulas.xp_to_next(level)


## What he would be with these improvements, and one more level when he rises. For the screen of the fire: nothing changes.
func preview(picks: Array[int], rises: bool) -> Dictionary:
	var kept: Build = build
	build = Build.new()
	build.points = kept.points.duplicate()
	build.add(picks)
	level += int(rises)
	var made: Dictionary = {"LIFE": get_max_health(), "MANA": build.mana()}
	if hero.is_mixed():
		made["HARM_BODY"] = get_attack(false)
		made["HARM_MAGIC"] = get_attack(true)
	else:
		made["HARM"] = get_attack()
	made["WAIT"] = build.wait(hero.has_mana)
	made["EFFECT"] = build.effect()
	made["CRIT"] = Player.CRIT_CHANCE + build.crit(hero.is_magic, false, hero.has_mana)
	level -= int(rises)
	build = kept
	return made


## How many improvements he may choose now: the ones that wait, or the ones of the next level.
func choices() -> int:
	var waiting: int = build.left(level)
	return waiting if waiting > 0 else (Build.PER_LEVEL if can_rise() else 0)


## Beside the fire. picks: how many for each attribute. The next level asks for all of its improvements at once; the ones that wait may be
## chosen in parts. False, and nothing changes, when it cannot be.
func improve(picks: Array[int]) -> bool:
	var waiting: int = build.left(level)
	var wanted: int = Build.sum(picks)
	var rises: bool = waiting == 0
	if wanted <= 0 or wanted > choices() or (rises and wanted != Build.PER_LEVEL) or not build.add(picks):
		return false
	if rises:
		xp -= Formulas.xp_to_next(level)
		level += 1
	stats_changed.emit()
	if rises:
		xp_changed.emit()
		leveled_up.emit(level)
	return true


func undo_price() -> int:
	return Build.UNDO_GOLD * level


## All the points come back, for some gold.
func take_points_back() -> bool:
	if build.spent() == 0 or gold < undo_price():
		return false
	add_gold(-undo_price())
	build = Build.new()
	stats_changed.emit()
	return true


func add_xp(amount: int) -> void:
	if &"wisdom" in tonics:
		amount = roundi(amount * (1.0 + Market.WISDOM))
	xp += amount
	# The level waits for a fire. After the last one, each full bar is gold.
	while level >= Formulas.MAX_LEVEL and xp >= Formulas.xp_to_next(level):
		xp -= Formulas.xp_to_next(level)
		add_gold(BONUS_GOLD)
	xp_changed.emit()
	xp_gained.emit(amount)


func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit()


## False when he cannot pay. The coins only go away together with what they buy.
func _pay(price: int) -> bool:
	if gold < price:
		return false
	add_gold(-price)
	return true


func can_reinforce() -> bool:
	return forge < Formulas.forge_limit(level) and gold >= Formulas.forge_cost(forge)


## All the equipment gets stronger, also what comes later.
func reinforce() -> bool:
	if not can_reinforce() or not _pay(Formulas.forge_cost(forge)):
		return false
	forge += 1
	stats_changed.emit()
	return true


## Something that he wears is behind his level. An item of almost the same Power is not worth the hammer.
func can_revive(item: ItemInstance) -> bool:
	return item != null and item.data.slot != ItemData.Slot.AMULET and item.revived_power(level) >= item.power * 1.05


## The smith brings an old item to the level of the hero.
func revive(item: ItemInstance) -> bool:
	if not can_revive(item) or not _pay(Formulas.revive_cost(level)):
		return false
	item.power = item.revived_power(level)
	stats_changed.emit()
	return true


## He already has all that he can carry of it.
func is_stocked(ware: StringName) -> bool:
	return spare_potions >= Market.MOST_POTIONS if ware == Market.POTION else ware in tonics


func buy(ware: StringName) -> bool:
	if is_stocked(ware) or not _pay(Market.WARES[ware]["price"]):
		return false
	if ware == Market.POTION:
		spare_potions += 1
	else:
		tonics.append(ware)
	stats_changed.emit()
	return true


## The way out is over: what the tonics gave goes away.
func end_way_out() -> void:
	if tonics.is_empty():
		return
	tonics.clear()
	stats_changed.emit()


func note_mission(id: StringName) -> void:
	if missions.note(id):
		_note_change()
		missions_changed.emit()


func note_quest(id: StringName) -> void:
	if quest.note(id):
		_note_change()
		missions_changed.emit()


## The prize of the contract of the bishop, and the next one comes to the board. Empty when it is not done.
func claim_quest() -> Dictionary:
	var prize: Dictionary = quest.claim(level)
	if not prize.is_empty():
		add_gold(prize["gold"])
		add_xp(prize["xp"])
		missions_changed.emit()
		save_now()
	return prize


## The prize of a mission that is done. Empty when there is none.
func claim_mission(id: StringName) -> Dictionary:
	var prize: Dictionary = missions.claim(id, level)
	if not prize.is_empty():
		add_gold(prize["gold"])
		add_xp(prize["xp"])
		save_now()
		missions_changed.emit()
	return prize


## Everything that one enemy or one chest gives. An enemy with a level gives items of its own.
func roll_drops(table: DropTable, enemy_level: int = 0) -> Array[ItemInstance]:
	roller.luck = QuestLine.DARK_LUCK * quest.dark
	return roller.roll(table, Formulas.spoil_level(level, enemy_level) if enemy_level > 0 else Formulas.item_level(level, danger), inventory)


func count_boss_win() -> void:
	boss_wins += 1


func collect(item: ItemInstance) -> void:
	var gain: int = inventory.gain(item)
	var recycled: int = inventory.add(item)
	if inventory.bag.has(item):
		item_found.emit(item, gain)
	if recycled > 0:
		add_gold(recycled)
		item_recycled.emit(recycled)
	_learn_from(item)


func equip(item: ItemInstance) -> void:
	add_gold(inventory.equip(item))
	stats_changed.emit()


## Another weapon or amulet of the belt, in the middle of the hunt.
func swap(slot: int) -> void:
	if inventory.swap(slot):
		stats_changed.emit()


func equip_best() -> void:
	add_gold(inventory.equip_best())
	stats_changed.emit()
