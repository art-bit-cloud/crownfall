class_name BodyKits
extends RefCounted
## What each class shows for the pieces of each set. The sets are the same items for everybody, and each class has its own plates.
## The chest brings the body, with its bones, its clips and its skirts. The helm and the gloves are pieces cut from any body of the
## same class (art/class_pieces.js). The warrior is not here: his sets have files of their own (BodyLook).

const MODELS: String = "res://assets/models/"
## By the look of the set (ItemData.SET_LOOKS): the body, and the skin whose dyes it wears, if any.
const KITS: Dictionary[StringName, Dictionary] = {
	&"fighter": {Rarity.COMMON: ["fighter", &""], Rarity.RARE: ["fighter_v2", &""], Rarity.EPIC: ["fighter", &"fighter_lion"]},
	&"ninja": {Rarity.COMMON: ["ninja_v2", &""], Rarity.RARE: ["ninja", &""], Rarity.EPIC: ["ninja_v2", &"ninja_blood"]},
	&"reaper": {Rarity.COMMON: ["reaper", &""], Rarity.RARE: ["reaper_v3", &""], Rarity.EPIC: ["reaper", &"reaper_eclipse"]},
	&"necromancer": {Rarity.COMMON: ["necromancer", &""], Rarity.RARE: ["necromancer_v2", &""], Rarity.EPIC: ["necromancer", &"necromancer_king"]},
	&"algoz": {Rarity.COMMON: ["algoz", &""], Rarity.RARE: ["algoz_v3", &""], Rarity.EPIC: ["algoz", &"algoz_scaffold"]},
	&"bellringer": {Rarity.COMMON: ["bellringer", &""], Rarity.RARE: ["bellringer_v2", &""], Rarity.EPIC: ["bellringer", &"bellringer_dawn"]},
	&"crow_mage": {Rarity.COMMON: ["crow_mage", &""], Rarity.RARE: ["crow_mage", &"crow_mage_storm"], Rarity.EPIC: ["crow_mage", &"crow_mage_ember"]},
}


static func has(hero: StringName) -> bool:
	return KITS.has(hero)


## The file of the body that comes with a chest. Without a chest, -1, it is the one of the first set.
static func body_of(hero: StringName, look: int) -> String:
	return MODELS + String(_kit(hero, look)[0]) + ".glb"


## The file with the pieces of the same body.
static func pieces_of(hero: StringName, look: int) -> String:
	return MODELS + String(_kit(hero, look)[0]) + "_pieces.glb"


static func dyes_of(hero: StringName, look: int) -> Array:
	return GearSkin.DYES.get(_kit(hero, look)[1], [])


static func _kit(hero: StringName, look: int) -> Array:
	var kits: Dictionary = KITS[hero]
	return kits.get(look, kits[Rarity.COMMON])
