class_name ItemInstance
extends RefCounted
## A rolled item. The .tres in data stays read-only.

const LOOKS: int = 5

var data: ItemData
var rarity: int
var power: int
## Which of the names of its slot and rarity it has. Only the text changes.
var look: int


func _init(p_data: ItemData, p_rarity: int, p_power: int, p_look: int = 0) -> void:
	data = p_data
	rarity = p_rarity
	power = p_power
	look = p_look


func to_data() -> Dictionary:
	return {"id": String(data.id), "rarity": rarity, "power": power, "look": look}


## Null when the save asks for something that does not exist.
static func from_data(saved: Variant, catalog: ItemCatalog) -> ItemInstance:
	if not saved is Dictionary:
		return null
	var kind: ItemData = catalog.find(StringName(str((saved as Dictionary).get("id", ""))))
	if kind == null:
		return null
	return ItemInstance.new(kind, clampi(int(saved.get("rarity", 0)), 0, Rarity.LEGENDARY), maxi(int(saved.get("power", 1)), 1), clampi(int(saved.get("look", 0)), 0, LOOKS - 1))


func name_key() -> StringName:
	return "ITEM_%s_%s_%d" % [ItemData.weapon_word if data.slot == ItemData.Slot.WEAPON else ItemData.SLOT_KEYS[data.slot], Rarity.KEYS[rarity], look + 1]


func story_key() -> StringName:
	return "%s_STORY" % name_key()


## The rarity, and how the blade feels when it is not the usual one.
func kind_text() -> String:
	var kind: String = TranslationServer.translate(Rarity.NAMES[rarity])
	var blade: StringName = ItemData.BLADE_NAMES[data.blade] if data.slot == ItemData.Slot.WEAPON else &""
	return kind if blade == &"" else "%s  |  %s" % [kind, TranslationServer.translate(blade)]


func recycle_gold() -> int:
	return Rarity.RECYCLE_GOLD[rarity]
