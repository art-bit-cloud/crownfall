extends Node
## Autoload. Progress of the hero. Saving arrives in M5.

signal stats_changed
signal xp_changed
signal gold_changed
signal leveled_up(level: int)
signal item_found(item: ItemInstance, gain: int)
signal item_recycled(gold: int)
signal bonus_item_earned

const CATALOG: ItemCatalog = preload("res://data/item_catalog.tres")

var level: int
var xp: int
var gold: int
var forge: int
var danger: int
var boss_wins: int
var inventory: Inventory
var roller: LootRoller


func _init() -> void:
	reset()


func reset() -> void:
	level = 1
	xp = 0
	gold = 0
	forge = 0
	danger = 1
	boss_wins = 0
	inventory = Inventory.new()
	inventory.equipped[ItemData.Slot.WEAPON] = ItemInstance.new(CATALOG.find(&"sword_balanced"), Rarity.COMMON, 100)
	roller = LootRoller.new(CATALOG)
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


## The first victory over the boss always gives a legendary.
func count_boss_win() -> void:
	if boss_wins == 0:
		roller.legendary_points = LootRoller.LEGENDARY_POINTS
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
