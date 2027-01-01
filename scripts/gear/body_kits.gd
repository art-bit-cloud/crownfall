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
	&"crow_mage": {Rarity.COMMON: ["crow_mage", &""], Rarity.RARE: ["crow_mage_v2", &""], Rarity.EPIC: ["crow_mage", &"crow_mage_ember"]},
}

## The bodies that came with a cape, a pelt or feathers over the shoulders. Only these change it for another mantle: who has none gets none.
const MANTLED: Array[String] = ["crow_mage", "crow_mage_v2", "reaper_v3", "fighter_v2"]

## The classes that have one of these bodies: only they find a mantle and have a place for it.
const MANTLE_HEROES: Array[StringName] = [&"fighter", &"reaper", &"crow_mage"]


## The pelt of the bear is one with the armor, so another mantle asks for the same armor without it (art/fighter_bare.py).
const BARE: Dictionary[String, String] = {"fighter_v2": "fighter_v2_bare"}


static var _warm: Array[String] = []


static func has(hero: StringName) -> bool:
	return KITS.has(hero)


## The file of the body that comes with a chest. Without a chest, -1, it is the one of the first set.
static func body_of(hero: StringName, look: int) -> String:
	return MODELS + String(_kit(hero, look)[0]) + ".glb"


## The file with the pieces of the same body.
static func pieces_of(hero: StringName, look: int) -> String:
	return MODELS + String(_kit(hero, look)[0]) + "_pieces.glb"


static func has_mantle(body_path: String) -> bool:
	return body_path.get_file().get_basename() in MANTLED


## The same file, or the one of the body without its own mantle when there is one.
static func bare_of(pieces: String) -> String:
	var body: String = pieces.get_file().trim_suffix("_pieces.glb")
	return MODELS + BARE[body] + "_pieces.glb" if BARE.has(body) else pieces


static func dyes_of(hero: StringName, look: int) -> Array:
	return GearSkin.DYES.get(_kit(hero, look)[1], [])


## Loads behind the game what the class may put on, so that a new chest does not stop the picture.
## It stays in memory until another class comes. What is still loading then is let go in the next change, without waiting for it.
static func warm(hero: StringName) -> void:
	var wanted: Array[String] = []
	for look: int in KITS.get(hero, {}):
		for path: String in [body_of(hero, look), pieces_of(hero, look), bare_of(pieces_of(hero, look))]:
			if not wanted.has(path):
				wanted.append(path)
	for path: String in _warm.duplicate():
		if not wanted.has(path) and ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ResourceLoader.load_threaded_get(path)
			_warm.erase(path)
	for path: String in wanted:
		if not _warm.has(path) and ResourceLoader.load_threaded_request(path) == OK:
			_warm.append(path)


static func _kit(hero: StringName, look: int) -> Array:
	var kits: Dictionary = KITS[hero]
	return kits.get(look, kits[Rarity.COMMON])
