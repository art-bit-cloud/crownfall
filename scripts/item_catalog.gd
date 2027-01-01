class_name ItemCatalog
extends Resource
## Explicit list: scanning folders fails in the exported game.

@export var items: Array[ItemData]


func find(id: StringName) -> ItemData:
	for item: ItemData in items:
		if item.id == id:
			return item
	return null


## What can have this rarity in a slot.
func options(slot: ItemData.Slot, rarity: int) -> Array[ItemData]:
	return items.filter(func(item: ItemData) -> bool: return item.slot == slot and item.lowest <= rarity and rarity <= item.highest)


func piece(armor_set: int, slot: ItemData.Slot) -> ItemData:
	for item: ItemData in items:
		if item.armor_set == armor_set and item.slot == slot:
			return item
	return null
