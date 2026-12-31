class_name ItemInstance
extends RefCounted
## An item of the hero. The .tres in data stays read-only.

var data: ItemData
var rarity: int
var power: int


func _init(p_data: ItemData, p_rarity: int, p_power: int) -> void:
	data = p_data
	rarity = clampi(p_rarity, data.lowest, data.highest)
	power = p_power if data.slot != ItemData.Slot.AMULET else 0


## With the Power of a level.
static func make(p_data: ItemData, p_rarity: int, level: int, quality: float = 1.0) -> ItemInstance:
	return ItemInstance.new(p_data, p_rarity, Formulas.item_power(level, clampi(p_rarity, p_data.lowest, p_data.highest), quality, ItemData.SHARE[p_data.slot]))


func to_data() -> Dictionary:
	return {"id": String(data.id), "rarity": rarity, "power": power}


## Null when the save asks for something that does not exist.
static func from_data(saved: Variant, catalog: ItemCatalog) -> ItemInstance:
	if not saved is Dictionary:
		return null
	var kind: ItemData = catalog.find(StringName(str((saved as Dictionary).get("id", ""))))
	if kind == null:
		return null
	return ItemInstance.new(kind, int(saved.get("rarity", 0)), maxi(int(saved.get("power", 1)), 1))


## Only its Power counts: with less than the one in use, it is worth nothing.
func is_plain() -> bool:
	return data.slot == ItemData.Slot.WEAPON and rarity < Rarity.RARE


func name_key() -> StringName:
	if data.armor_set >= 0:
		return StringName("ITEM_" + String(data.id).to_upper())
	return "ITEM_%s_%s_%d" % [ItemData.weapon_word if data.slot == ItemData.Slot.WEAPON else ItemData.SLOT_KEYS[data.slot], Rarity.KEYS[rarity], data.look]


func story_key() -> StringName:
	return "%s_STORY" % name_key()


## The rarity, and how the blade feels when it is not the usual one.
func kind_text() -> String:
	var kind: String = TranslationServer.translate(Rarity.NAMES[rarity])
	var blade: StringName = ItemData.BLADE_NAMES[data.blade] if data.slot == ItemData.Slot.WEAPON else &""
	return kind if blade == &"" else "%s  |  %s" % [kind, TranslationServer.translate(blade)]


## The part of a blow that it takes away.
func resist() -> float:
	return ItemData.SET_RESIST[data.armor_set][rarity] if data.armor_set >= 0 else 0.0


## The Power that the smith gives back to it, at the level of the hero. Never less than what it has.
func revived_power(level: int) -> int:
	return maxi(Formulas.item_power(level, rarity, 1.0, ItemData.SHARE[data.slot]), power)


func recycle_gold() -> int:
	return Rarity.RECYCLE_GOLD[rarity]
