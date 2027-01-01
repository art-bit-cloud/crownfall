class_name BodyLook
extends RefCounted
## Man or woman, the hair, the mask, and whether the helm is seen. Only the warrior is made of pieces that can be exchanged.
## A new look is the man with his helm on, which is also what a save older than this gets.

const MALE: StringName = &"male"
const FEMALE: StringName = &"female"
const SEXES: Array[StringName] = [MALE, FEMALE]
## Each one has a file by sex (art/hairs.py) and a name in the text file: HAIR_ and the id in capitals.
const HAIRS: Array[StringName] = [&"braid", &"ponytail", &"short", &"loose", &"mohawk"]
## They fall over the collar, and have a shorter file for the set whose collar is too high.
const LONG_HAIRS: Array[StringName] = [&"braid", &"loose"]
## They would come out through a hat.
const HIGH_HAIRS: Array[StringName] = [&"mohawk"]
const HIGH_COLLARS: Array[int] = [Rarity.EPIC, SILVER]
## The first one is none. A mask is never seen with the helm. Its name in the text file: MASK_ and the id in capitals.
const MASKS: Array[StringName] = [&"none", &"bone", &"iron", &"scarf"]
const MODELS: String = "res://assets/models/"
## The silver knight is a look of no rarity: only a skin has it (GearSkin.ARMORS).
const SILVER: int = 100
## Sets by the rarity of the armor. Below them the armor is the one of the eagle.
const SETS: Dictionary[int, String] = {Rarity.RARE: "set_steel", Rarity.EPIC: "set_lava", SILVER: "set_silver"}
## Closed from head to feet: one file for both.
const ONE_FILE: Array[int] = [SILVER]

var sex: StringName = MALE
var hair: StringName = HAIRS[0]
var mask: StringName = MASKS[0]
var shows_helm: bool = true


static func make(p_sex: StringName, p_hair: StringName, p_shows_helm: bool, p_mask: StringName = MASKS[0]) -> BodyLook:
	var look: BodyLook = BodyLook.new()
	look.sex = p_sex if SEXES.has(p_sex) else MALE
	look.hair = p_hair if HAIRS.has(p_hair) else HAIRS[0]
	look.shows_helm = p_shows_helm
	look.mask = p_mask if MASKS.has(p_mask) else MASKS[0]
	return look


## Whatever is missing or unknown gets the value of a new look.
static func from_data(data: Variant) -> BodyLook:
	if not data is Dictionary:
		return BodyLook.new()
	return make(StringName(str(data.get("sex", ""))), StringName(str(data.get("hair", ""))), data.get("helm", true) != false, StringName(str(data.get("mask", ""))))


func to_data() -> Dictionary:
	return {"sex": String(sex), "hair": String(hair), "helm": shows_helm, "mask": String(mask)}


func copy() -> BodyLook:
	return make(sex, hair, shows_helm, mask)


func is_same(other: BodyLook) -> bool:
	return other != null and sex == other.sex and hair == other.hair and shows_helm == other.shows_helm and mask == other.mask


## The file of the set for a rarity (-1 without armor).
func set_path(rarity: int) -> String:
	return MODELS + "%s_%s.glb" % [SETS.get(rarity, "set_eagle"), MALE if ONE_FILE.has(rarity) else sex]


func head_path() -> String:
	return MODELS + "body_%s.glb" % sex


func hair_path(rarity: int = -1, under_hat: bool = false) -> String:
	if under_hat and HIGH_HAIRS.has(hair):
		return MODELS + "hair_%s_%s.glb" % [&"short", sex]
	var tail: String = "_short" if LONG_HAIRS.has(hair) and HIGH_COLLARS.has(rarity) else ""
	return MODELS + "hair_%s_%s%s.glb" % [hair, sex, tail]


## Empty without a mask.
func mask_path() -> String:
	return MODELS + "mask_%s_%s.glb" % [mask, sex] if mask != MASKS[0] else ""


static func hair_key(id: StringName) -> StringName:
	return StringName("HAIR_" + String(id).to_upper())


static func mask_key(id: StringName) -> StringName:
	return StringName("MASK_" + String(id).to_upper())
