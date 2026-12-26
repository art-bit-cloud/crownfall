extends Node
## Autoload. Progress of the hero, and when it goes to the disk.

signal stats_changed
signal xp_changed
signal gold_changed
signal leveled_up(level: int)
signal item_found(item: ItemInstance, gain: int)
signal item_recycled(gold: int)
signal bonus_item_earned

## A change waits a little, so that a pack of coins is one write. Farming never writes more often than the second number.
const SAVE_WAIT: float = 2.0
const SAVE_GAP: float = 10.0
const CATALOG: ItemCatalog = preload("res://data/item_catalog.tres")
const CLASSES: Array[HeroClass] = [
	preload("res://data/classes/warrior.tres"),
	preload("res://data/classes/fighter.tres"),
	preload("res://data/classes/ninja.tres"),
	preload("res://data/classes/reaper.tres"),
]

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
var store: SaveStore = SaveStore.new()
## Only a real match writes. Tests and tools never do.
var is_saving: bool = false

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


func _process(delta: float) -> void:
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
	store.write(to_data())


func has_save() -> bool:
	return not store.read().is_empty()


## False when there is nothing good to load. The hero stays new then.
func load_save() -> bool:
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
	if data.get("luck") is Dictionary:
		roller.from_data(data["luck"])
	stats_changed.emit()
	xp_changed.emit()
	gold_changed.emit()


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
			bonus_item_earned.emit()
	xp_changed.emit()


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


func roll_bonus_item() -> ItemInstance:
	return roller.roll_item(Formulas.item_level(level, danger), inventory)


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
