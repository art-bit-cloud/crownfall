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


func name_key() -> StringName:
	return "ITEM_%s_%s_%d" % [ItemData.SLOT_KEYS[data.slot], Rarity.KEYS[rarity], look + 1]


func story_key() -> StringName:
	return "%s_STORY" % name_key()


## The rarity, and how the blade feels when it is not the usual one.
func kind_text() -> String:
	var kind: String = TranslationServer.translate(Rarity.NAMES[rarity])
	var blade: StringName = ItemData.BLADE_NAMES[data.blade] if data.slot == ItemData.Slot.WEAPON else &""
	return kind if blade == &"" else "%s  |  %s" % [kind, TranslationServer.translate(blade)]


func recycle_gold() -> int:
	return Rarity.RECYCLE_GOLD[rarity]
