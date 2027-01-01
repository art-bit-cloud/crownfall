class_name ItemArt
extends RefCounted
## The picture of an item. Few have a drawing of their own: the others show their model or their kind, and the weapon the one of the class.

const OWN: Dictionary[StringName, Texture2D] = {
	&"ITEM_AMULET_EPIC_5": preload("res://assets/ui/inventory/amulet_epic_5.png"),
}
const KINDS: Array[Texture2D] = [
	preload("res://assets/ui/icons/sword.png"), preload("res://assets/ui/icons/armor.png"), preload("res://assets/ui/icons/amulet.png"),
	preload("res://assets/ui/icons/helmet.png"), preload("res://assets/ui/icons/armor.png"),
]
## Drawn from the models by tools/skin_icons.gd: the swords of the warrior, and the pieces of the sets.
const SWORDS: String = "res://assets/icons/skins/%s.png"
const PIECES: String = "res://assets/icons/pieces/%s.png"

## Whoever only draws a picture does not keep it, and a picture that nobody keeps turns into a white square.
static var _kept: Dictionary[String, Texture2D] = {}


static func of(item: ItemInstance) -> Texture2D:
	if OWN.has(item.name_key()):
		return OWN[item.name_key()]
	if item.data.slot == ItemData.Slot.MANTLE:
		return Session.GEAR.find(item.data.id).icon
	if item.data.slot == ItemData.Slot.WEAPON and ItemData.weapon_word != "WEAPON" and not Session.hero.looks.is_empty():
		return Session.hero.looks[0].icon
	if item.data.slot == ItemData.Slot.WEAPON:
		for skin: GearSkin in GearSkin.of(Session.CLASSES[0], ItemData.Slot.WEAPON):
			if skin.item_id != &"" and skin.item_scene() == item.data.scene:
				return _keep(SWORDS % skin.id)
	var own: String = "%s/%s" % [ItemData.hero_word.to_lower(), item.data.id]
	if item.data.armor_set >= 0 and ResourceLoader.exists(PIECES % own):
		return _keep(PIECES % own)
	if item.data.armor_set >= 0 and ResourceLoader.exists(PIECES % item.data.id):
		return _keep(PIECES % item.data.id)
	return KINDS[item.data.slot]


static func _keep(path: String) -> Texture2D:
	if not _kept.has(path):
		_kept[path] = load(path) as Texture2D
	return _kept[path]


## The drawings made for this screen already come with their dark ground.
static func has_ground(item: ItemInstance) -> bool:
	return OWN.has(item.name_key())
