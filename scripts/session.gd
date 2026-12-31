extends Node
## Autoload. Progress of the hero, and when it goes to the disk.

signal stats_changed
signal xp_changed
signal xp_gained(amount: int)
signal gold_changed
signal leveled_up(level: int)
signal item_found(item: ItemInstance, gain: int)
signal item_recycled(gold: int)

## A change waits a little, so that a pack of coins is one write. Farming never writes more often than the second number.
const SAVE_WAIT: float = 2.0
const SAVE_GAP: float = 10.0
const CATALOG: ItemCatalog = preload("res://data/item_catalog.tres")
## For each full bar of experience after the last level. Items only fall from bosses.
const BONUS_GOLD: int = 40
const CLASSES: Array[HeroClass] = [
	preload("res://data/classes/warrior.tres"),
	preload("res://data/classes/fighter.tres"),
	preload("res://data/classes/ninja.tres"),
	preload("res://data/classes/reaper.tres"),
	preload("res://data/classes/necromancer.tres"),
	preload("res://data/classes/algoz.tres"),
	preload("res://data/classes/bellringer.tres"),
]
const GEAR: GearCatalog = preload("res://data/gear/catalog.tres")
## Asks for the equipment without the ones made for the class.
const PLAIN: StringName = &"plain"

var hero: HeroClass = CLASSES[0]
var level: int
var xp: int
var gold: int
var forge: int
var danger: int
var boss_wins: int
var inventory: Inventory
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
## Look of the weapon of each class. Without a choice, the first one of the class.
var looks: Dictionary[StringName, StringName] = {}
var wings: GearData
## Null: his own head.
var hat: GearData
## What was won and stays open: GearData.gift.
var gifts: Array[StringName] = []
## What the mages of the smoke asked of him.
var errand: MageErrand = MageErrand.new()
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
	danger = 1
	boss_wins = 0
	wave = 1
	chest_lap = -1
	campaign = Campaign.new()
	looks = {}
	body_look = BodyLook.new()
	wings = null
	hat = null
	gifts = []
	errand = MageErrand.new()
	hides_wings = false
	shows_gear_effects = true
	inventory = Inventory.new()
	inventory.equipped[ItemData.Slot.WEAPON] = ItemInstance.new(CATALOG.find(&"sword_balanced"), Rarity.COMMON, 100)
	roller = LootRoller.new(CATALOG)
	stats_changed.emit()
	xp_changed.emit()
	gold_changed.emit()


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
		"level": level, "xp": xp, "gold": gold, "forge": forge, "danger": danger, "boss_wins": boss_wins,
		"wave": wave, "chest_lap": chest_lap,
		"equipped": inventory.equipped.map(func(item: ItemInstance) -> Variant: return item.to_data() if item != null else null),
		"bag": inventory.bag.map(func(item: ItemInstance) -> Dictionary: return item.to_data()),
		"luck": roller.to_data(),
		"looks": looks.duplicate(), "wings": String(wings.id) if wings != null else "",
		"hat": String(hat.id) if hat != null else "", "gifts": gifts.map(func(gift: StringName) -> String: return String(gift)), "mages": errand.to_data(),
		"hides_wings": hides_wings, "gear_effects": shows_gear_effects,
		"body": body_look.to_data(),
		"campaign": campaign.to_data(),
	}


## Numbers out of place are brought back to the limits; an unknown item is left out.
func from_data(data: Dictionary) -> void:
	_become(find_class(str(data.get("class", ""))))
	level = clampi(int(data.get("level", 1)), 1, Formulas.MAX_LEVEL)
	xp = clampi(int(data.get("xp", 0)), 0, Formulas.xp_to_next(level) - 1)
	gold = maxi(int(data.get("gold", 0)), 0)
	forge = maxi(int(data.get("forge", 0)), 0)
	danger = maxi(int(data.get("danger", 1)), 1)
	boss_wins = maxi(int(data.get("boss_wins", 0)), 0)
	wave = maxi(int(data.get("wave", 1)), 1)
	chest_lap = int(data.get("chest_lap", -1))
	campaign = Campaign.from_data(data.get("campaign"))
	var equipped: Variant = data.get("equipped")
	if equipped is Array:
		for saved: Variant in equipped:
			var item: ItemInstance = ItemInstance.from_data(saved, CATALOG)
			if item != null:
				inventory.equipped[item.data.slot] = item
	var bag: Variant = data.get("bag")
	if bag is Array:
		for saved: Variant in bag:
			var item: ItemInstance = ItemInstance.from_data(saved, CATALOG)
			if item != null and inventory.gain(item) > 0 and inventory.bag.size() < Inventory.BAG_SIZE:
				inventory.bag.append(item)
	_load_gear(data)
	if data.get("luck") is Dictionary:
		roller.from_data(data["luck"])
	stats_changed.emit()
	xp_changed.emit()
	gold_changed.emit()


## A look or a pair of wings that does not exist is left out.
func _load_gear(data: Dictionary) -> void:
	errand = MageErrand.from_data(data.get("mages"))
	gifts.clear()
	if data.get("gifts") is Array:
		for gift: Variant in data["gifts"]:
			if not gifts.has(StringName(str(gift))):
				gifts.append(StringName(str(gift)))
	var worn: GearData = GEAR.find(StringName(str(data.get("hat", ""))))
	hat = worn if worn != null and worn.kind == GearData.Kind.HAT and is_open(worn) else null
	looks.clear()
	if data.get("looks") is Dictionary:
		for id: Variant in data["looks"]:
			for known: HeroClass in CLASSES:
				if String(known.id) == str(id):
					var look: StringName = StringName(str(data["looks"][id]))
					if (look == PLAIN and known.has_plain_look) or open_looks(known).has(GEAR.find(look)):
						looks[known.id] = look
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
	now.weapon_look = weapon_look(p_hero)
	now.wings = shown_wings()
	now.hat = hat
	now.shows_gear_effects = shows_gear_effects
	return now


## The equipment that the class shows in the hands. Null: the item itself, or nothing.
func weapon_look(p_hero: HeroClass = hero) -> GearData:
	var id: StringName = looks.get(p_hero.id, &"")
	var open: Array[GearData] = open_looks(p_hero)
	if id == PLAIN or open.is_empty():
		return null
	var found: GearData = GEAR.find(id)
	if found != null and open.has(found):
		return found
	# who starts with bare hands does not dress what he won by himself
	return open[0] if open[0].gift == &"" else null


func is_open(gear: GearData) -> bool:
	return gear.gift == &"" or gifts.has(gear.gift)


## The looks of the weapon that he may choose: the ones of the class and the ones that he won.
func open_looks(p_hero: HeroClass = hero) -> Array[GearData]:
	return p_hero.looks.filter(is_open)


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


## Goes to the next look of the class.
func change_look() -> void:
	var ids: Array[StringName] = []
	for look: GearData in open_looks():
		ids.append(look.id)
	if hero.has_plain_look:
		ids.append(PLAIN)
	var now: GearData = weapon_look()
	looks[hero.id] = ids[(ids.find(now.id if now != null else PLAIN) + 1) % ids.size()]
	stats_changed.emit()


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


func get_attack() -> float:
	return Formulas.attack(level, inventory.equipped_power(ItemData.Slot.WEAPON),
			inventory.equipped_power(ItemData.Slot.AMULET), forge)


func get_max_health() -> int:
	return Formulas.max_health(level, inventory.equipped_power(ItemData.Slot.ARMOR),
			inventory.equipped_power(ItemData.Slot.AMULET), forge)


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= Formulas.xp_to_next(level):
		xp -= Formulas.xp_to_next(level)
		if level < Formulas.MAX_LEVEL:
			level += 1
			stats_changed.emit()
			leveled_up.emit(level)
		else:
			add_gold(BONUS_GOLD)
	xp_changed.emit()
	xp_gained.emit(amount)


func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit()


func roll_kill(table: DropTable) -> ItemInstance:
	return roller.roll_kill(table, Formulas.item_level(level, danger), inventory)


## Everything that one enemy drops.
func roll_drops(table: DropTable) -> Array[ItemInstance]:
	if table.sure_items > 0:
		return roller.roll_sure(table, Formulas.item_level(level, danger), inventory)
	var item: ItemInstance = roll_kill(table)
	var items: Array[ItemInstance] = []
	if item != null:
		items.append(item)
	return items


func count_boss_win() -> void:
	if boss_wins == 0:
		roller.count_first_boss()
	boss_wins += 1


func collect(item: ItemInstance) -> void:
	var gain: int = inventory.gain(item)
	var recycled: int = inventory.add(item)
	if gain > 0:
		item_found.emit(item, gain)
	if recycled > 0:
		add_gold(recycled)
		item_recycled.emit(recycled)


func equip(item: ItemInstance) -> void:
	add_gold(inventory.equip(item))
	stats_changed.emit()


func equip_best() -> void:
	add_gold(inventory.equip_best())
	stats_changed.emit()
