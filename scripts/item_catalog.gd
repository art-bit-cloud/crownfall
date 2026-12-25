class_name ItemCatalog
extends Resource
## Explicit list: scanning folders fails in the exported game.

@export var items: Array[ItemData]


func find(id: StringName) -> ItemData:
	for item: ItemData in items:
		if item.id == id:
			return item
	return null


func options(slot: ItemData.Slot, legendary: bool) -> Array[ItemData]:
	return items.filter(func(item: ItemData) -> bool: return item.slot == slot and item.legendary == legendary)
