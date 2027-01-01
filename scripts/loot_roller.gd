class_name LootRoller
extends RefCounted
## Rolls what bosses, leaders of packs and chests give (docs/ITENS.md).

## After so many pieces of a boss without an epic, the next one is.
const MAX_DRY_PIECES: int = 8

## How often a found item is a mantle, while one is missing, and how often each rarity of it.
const MANTLE_CHANCE: float = 0.2
const MANTLE_WEIGHTS: Array[float] = [60.0, 60.0, 30.0, 10.0]

var catalog: ItemCatalog
## Only for the classes that wear one (BodyKits.MANTLE_HEROES). Session tells it.
var finds_mantles: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var dry_pieces: int = 0


func _init(p_catalog: ItemCatalog) -> void:
	catalog = p_catalog


## The luck owed to the player also goes to the save: closing the game does not reset it.
func to_data() -> Dictionary:
	return {"dry_pieces": dry_pieces}


func from_data(saved: Dictionary) -> void:
	dry_pieces = clampi(int(saved.get("dry_pieces", 0)), 0, MAX_DRY_PIECES)


func roll(table: DropTable, level: int, inventory: Inventory) -> Array[ItemInstance]:
	var items: Array[ItemInstance] = []
	for i: int in table.set_pieces:
		items.append(_roll_piece(table, level, inventory, items))
	if table.item_chance > 0.0 and rng.randf() < table.item_chance:
		items.append(_roll_other(table, level, inventory))
	return items


func _roll_rarity(table: DropTable) -> int:
	return rng.rand_weighted(table.weights)


func _quality() -> float:
	return rng.randf_range(0.95, 1.05)


## First the pieces that he does not have, and then the one with the lowest rarity.
func _roll_piece(table: DropTable, level: int, inventory: Inventory, given: Array[ItemInstance]) -> ItemInstance:
	var armor_set: int = table.armor_set if table.armor_set >= 0 else _nearest_set(inventory)
	var best: Array[ItemData] = []
	var lowest: int = 99
	for slot: ItemData.Slot in ItemData.PIECES:
		var data: ItemData = catalog.piece(armor_set, slot)
		var mine: ItemInstance = inventory.owned(data.id)
		var rank: int = mine.rarity if mine != null else -1
		if given.any(func(item: ItemInstance) -> bool: return item.data == data):
			rank += 10
		if rank < lowest:
			lowest = rank
			best.clear()
		if rank == lowest:
			best.append(data)
	var rarity: int = Rarity.EPIC if dry_pieces >= MAX_DRY_PIECES else _roll_rarity(table)
	dry_pieces = 0 if rarity == Rarity.EPIC else dry_pieces + 1
	return ItemInstance.make(best[rng.randi() % best.size()], rarity, level, _quality())


## The set that lacks fewer pieces, and does lack some. With all of them closed, any one.
func _nearest_set(inventory: Inventory) -> int:
	var best: Array[int] = []
	var most: int = -1
	for armor_set: int in ItemData.ArmorSet.size():
		var has: int = 0
		for slot: ItemData.Slot in ItemData.PIECES:
			has += int(inventory.owned(catalog.piece(armor_set, slot).id) != null)
		if has == ItemData.PIECES.size() or has < most:
			continue
		if has > most:
			most = has
			best.clear()
		best.append(armor_set)
	return best[rng.randi() % best.size()] if not best.is_empty() else rng.randi() % ItemData.ArmorSet.size()


## A weapon, an amulet or a mantle, and first one that he does not have.
func _roll_other(table: DropTable, level: int, inventory: Inventory) -> ItemInstance:
	if finds_mantles and rng.randf() < MANTLE_CHANCE:
		var mantles: Array[ItemData] = catalog.items.filter(func(data: ItemData) -> bool: return data.slot == ItemData.Slot.MANTLE and inventory.owned(data.id) == null)
		if not mantles.is_empty():
			var found: ItemData = mantles[rng.rand_weighted(PackedFloat32Array(mantles.map(func(data: ItemData) -> float: return MANTLE_WEIGHTS[data.lowest])))]
			return ItemInstance.make(found, found.lowest, level)
	var slot: ItemData.Slot = ItemData.Slot.WEAPON if rng.randf() < 0.5 else ItemData.Slot.AMULET
	var rarity: int = _roll_rarity(table)
	var options: Array[ItemData] = catalog.options(slot, rarity)
	var missing: Array[ItemData] = options.filter(func(data: ItemData) -> bool: return inventory.owned(data.id) == null)
	if not missing.is_empty():
		options = missing
	return ItemInstance.make(options[rng.randi() % options.size()], rarity, level, _quality())
