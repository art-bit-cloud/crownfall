class_name ItemArt
extends RefCounted
## The picture of an item. Few have a drawing of their own: the others show their kind, and the weapon the one of the class.

const OWN: Dictionary[StringName, Texture2D] = {
	&"ITEM_WEAPON_EPIC_3": preload("res://assets/ui/inventory/weapon_epic_3.png"),
	&"ITEM_ARMOR_COMMON_5": preload("res://assets/ui/inventory/armor_common_5.png"),
	&"ITEM_AMULET_COMMON_5": preload("res://assets/ui/inventory/amulet_common_5.png"),
	&"ITEM_AMULET_EPIC_5": preload("res://assets/ui/inventory/amulet_epic_5.png"),
}
const KINDS: Array[Texture2D] = [preload("res://assets/ui/icons/sword.png"), preload("res://assets/ui/icons/armor.png"), preload("res://assets/ui/icons/amulet.png")]


static func of(item: ItemInstance) -> Texture2D:
	if OWN.has(item.name_key()):
		return OWN[item.name_key()]
	if item.data.slot == ItemData.Slot.WEAPON and ItemData.weapon_word != "WEAPON" and not Session.hero.looks.is_empty():
		return Session.hero.looks[0].icon
	return KINDS[item.data.slot]


## The drawings made for this screen already come with their dark ground.
static func has_ground(item: ItemInstance) -> bool:
	return OWN.has(item.name_key())
