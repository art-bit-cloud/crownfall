class_name HeroSheet
extends RefCounted
## Everything that is needed to show a hero: class, look, level and equipment. It knows nothing about the scene or about who plays,
## and turns into plain data, so that the hero of another person can be drawn from it.

var hero: HeroClass
var level: int = 1
var max_health: int = 1
var body_look: BodyLook = BodyLook.new()
var weapon: ItemInstance
var armor: ItemInstance
## Null: an item, or nothing (weapon_scene).
var weapon_look: GearData
## What is over each piece. Null: the piece itself is seen.
var weapon_skin: GearSkin
var armor_skin: GearSkin
## The wings that are seen.
var wings: GearData
var hat: GearData
var shows_gear_effects: bool = true


func armor_rarity() -> int:
	return armor.rarity if armor != null else -1


## Another skin over a piece, only on this sheet. Null takes off the one of the slot.
func put_on(slot: ItemData.Slot, skin: GearSkin) -> void:
	if slot == ItemData.Slot.ARMOR:
		armor_skin = skin
		return
	weapon_skin = skin
	if skin != null:
		weapon_look = skin.gear()
	else:
		weapon_look = null if hero.shows_weapon or hero.looks.is_empty() else hero.looks[0]


## The rarity whose look is on the body: the one of the skin, or of the armor.
func armor_look() -> int:
	return armor_skin.rarity if armor_skin != null else armor_rarity()


## The file of the body: the one of the class, or of a skin that is another body.
func body_path() -> String:
	return armor_skin.body_path if armor_skin != null and armor_skin.body_path != "" else hero.model_path


## The item in the hand, when there is no weapon_look. Null: nothing.
func weapon_scene() -> PackedScene:
	if weapon_skin != null:
		return weapon_skin.item_scene()
	return weapon.data.scene if hero.shows_weapon and weapon != null else null


func to_data() -> Dictionary:
	return {
		"class": String(hero.id), "level": level, "max_health": max_health, "body": body_look.to_data(),
		"weapon": weapon.to_data() if weapon != null else null, "armor": armor.to_data() if armor != null else null,
		"weapon_look": String(weapon_look.id) if weapon_look != null else "", "wings": String(wings.id) if wings != null else "",
		"hat": String(hat.id) if hat != null else "",
		"weapon_skin": String(weapon_skin.id) if weapon_skin != null else "", "armor_skin": String(armor_skin.id) if armor_skin != null else "",
		"gear_effects": shows_gear_effects,
	}


## Whatever is missing or unknown gets the value of a new hero.
static func from_data(data: Dictionary) -> HeroSheet:
	var sheet: HeroSheet = HeroSheet.new()
	sheet.hero = Session.find_class(str(data.get("class", "")))
	sheet.level = clampi(int(data.get("level", 1)), 1, Formulas.MAX_LEVEL)
	sheet.max_health = maxi(int(data.get("max_health", 1)), 1)
	sheet.body_look = BodyLook.from_data(data.get("body"))
	sheet.weapon = ItemInstance.from_data(data.get("weapon"), Session.CATALOG)
	sheet.armor = ItemInstance.from_data(data.get("armor"), Session.CATALOG)
	sheet.weapon_look = Session.GEAR.find(StringName(str(data.get("weapon_look", ""))))
	sheet.weapon_skin = _skin(data, "weapon_skin", sheet.hero, ItemData.Slot.WEAPON)
	sheet.armor_skin = _skin(data, "armor_skin", sheet.hero, ItemData.Slot.ARMOR)
	sheet.wings = Session.GEAR.find(StringName(str(data.get("wings", ""))))
	sheet.hat = Session.GEAR.find(StringName(str(data.get("hat", ""))))
	if sheet.hat != null and sheet.hat.kind != GearData.Kind.HAT:
		sheet.hat = null
	sheet.shows_gear_effects = data.get("gear_effects", true) == true
	return sheet


static func _skin(data: Dictionary, key: String, p_hero: HeroClass, slot: ItemData.Slot) -> GearSkin:
	var skin: GearSkin = GearSkin.find(StringName(str(data.get(key, ""))))
	return skin if skin != null and skin.hero == p_hero.id and skin.slot == slot else null
