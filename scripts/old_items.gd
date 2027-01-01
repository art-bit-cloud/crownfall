class_name OldItems
extends RefCounted
## Items of a save older than the sets (version 2 or less) turned into the ones of today. An item of then says which of five names it had.

const POWER_GROWTH: float = 1.10
const HIGHEST_LEVEL: int = 40


static func is_old(saved: Variant) -> bool:
	return saved is Dictionary and (saved as Dictionary).has("look")


## The level of the Power of then.
static func level_of(saved: Dictionary) -> int:
	var plain: float = maxf(float(saved.get("power", 1)), 1.0) / (100.0 * Formulas.RARITY_MULT[_rarity(saved)])
	return clampi(1 + roundi(log(plain) / log(POWER_GROWTH)), 1, HIGHEST_LEVEL)


## Null for an amulet, which turns into gold, and for something unknown.
static func convert(saved: Dictionary, catalog: ItemCatalog) -> ItemInstance:
	var id: String = str(saved.get("id", ""))
	var rarity: int = _rarity(saved)
	var now: StringName = &""
	if id.begins_with("sword"):
		var is_light: bool = id != "sword_broad"
		now = [&"sword_balanced", &"sword_light" if is_light else &"sword_broad", &"sword_rose" if is_light else &"sword_mourning", &"sword_legendary"][rarity]
	elif id.begins_with("armor"):
		# The set that this rarity showed on the body.
		now = [&"chest_eagle", &"chest_eagle", &"chest_steel", &"chest_dragon"][rarity]
	return ItemInstance.make(catalog.find(now), rarity, level_of(saved)) if now != &"" else null


static func gold_of(saved: Dictionary) -> int:
	return Rarity.RECYCLE_GOLD[_rarity(saved)] if str(saved.get("id", "")).begins_with("amulet") else 0


static func _rarity(saved: Dictionary) -> int:
	return clampi(int(saved.get("rarity", 0)), 0, Rarity.EPIC)
