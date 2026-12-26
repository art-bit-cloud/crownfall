class_name LootRoller
extends RefCounted
## Rolls drops with the guarantees against bad luck (GDD section 6).

const MAX_DRY_KILLS: int = 8
const MAX_DRY_ITEMS: int = 5
const LEGENDARY_POINTS: int = 700
const FIRST_GIFT_KILL: int = 3
const FIRST_GIFT_POWER: int = 115

var catalog: ItemCatalog
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var kills: int = 0
var dry_kills: int = 0
var dry_items: int = 0
var legendary_points: int = 0
var owes_epic: bool = false


func _init(p_catalog: ItemCatalog) -> void:
	catalog = p_catalog


## The luck owed to the player also goes to the save: closing the game does not reset it.
func to_data() -> Dictionary:
	return {"kills": kills, "dry_kills": dry_kills, "dry_items": dry_items, "points": legendary_points, "owes_epic": owes_epic}


func from_data(saved: Dictionary) -> void:
	kills = maxi(int(saved.get("kills", 0)), 0)
	dry_kills = clampi(int(saved.get("dry_kills", 0)), 0, MAX_DRY_KILLS)
	dry_items = clampi(int(saved.get("dry_items", 0)), 0, MAX_DRY_ITEMS)
	legendary_points = clampi(int(saved.get("points", 0)), 0, LEGENDARY_POINTS)
	owes_epic = bool(saved.get("owes_epic", false))


## Returns the item dropped by a common enemy, or null. With no chance in the table there is no guarantee either: only bosses drop items.
func roll_kill(table: DropTable, level: int, inventory: Inventory) -> ItemInstance:
	kills += 1
	legendary_points += table.legendary_points
	if table.item_chance <= 0.0:
		return null
	dry_kills += 1
	if kills == FIRST_GIFT_KILL:
		dry_kills = 0
		return ItemInstance.new(catalog.find(&"sword_balanced"), Rarity.RARE, FIRST_GIFT_POWER)
	if dry_kills < MAX_DRY_KILLS and rng.randf() >= table.item_chance:
		return null
	dry_kills = 0
	return roll_item(level, inventory)


## The first victory over the boss always gives an epic.
func count_first_boss() -> void:
	owes_epic = true


## Elite and boss: a fixed number of items.
func roll_sure(table: DropTable, level: int, inventory: Inventory) -> Array[ItemInstance]:
	legendary_points += table.legendary_points
	dry_kills = 0
	var items: Array[ItemInstance] = []
	for i: int in table.sure_items:
		items.append(roll_item(level, inventory, table.lowest_rarity))
	return items


func roll_item(level: int, inventory: Inventory, lowest_rarity: int = Rarity.COMMON) -> ItemInstance:
	var slot: int = inventory.weakest_slot() if rng.randf() < 0.5 else rng.randi_range(0, 2)
	var rarity: int = maxi(rng.rand_weighted(PackedFloat32Array(Rarity.WEIGHTS)), lowest_rarity)
	var quality: float = rng.randf_range(0.95, 1.05)
	if owes_epic:
		owes_epic = false
		rarity = maxi(rarity, Rarity.EPIC)
	if legendary_points >= LEGENDARY_POINTS:
		legendary_points = 0
		rarity = Rarity.LEGENDARY
	if dry_items >= MAX_DRY_ITEMS:
		slot = inventory.weakest_slot()
		while rarity < Rarity.RARE and Formulas.item_power(level, rarity, quality) <= inventory.equipped_power(slot):
			rarity += 1
	var options: Array[ItemData] = catalog.options(slot, rarity == Rarity.LEGENDARY)
	var item: ItemInstance = ItemInstance.new(options[rng.randi() % options.size()], rarity,
			Formulas.item_power(level, rarity, quality), rng.randi() % ItemInstance.LOOKS)
	dry_items = 0 if inventory.gain(item) > 0 else dry_items + 1
	return item
