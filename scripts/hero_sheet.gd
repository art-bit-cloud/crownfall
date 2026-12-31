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
## Null: the item itself, or nothing.
var weapon_look: GearData
## The wings that are seen.
var wings: GearData
var hat: GearData
var shows_gear_effects: bool = true


func armor_rarity() -> int:
	return armor.rarity if armor != null else -1


func to_data() -> Dictionary:
	return {
		"class": String(hero.id), "level": level, "max_health": max_health, "body": body_look.to_data(),
		"weapon": weapon.to_data() if weapon != null else null, "armor": armor.to_data() if armor != null else null,
		"weapon_look": String(weapon_look.id) if weapon_look != null else "", "wings": String(wings.id) if wings != null else "",
		"hat": String(hat.id) if hat != null else "",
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
	sheet.wings = Session.GEAR.find(StringName(str(data.get("wings", ""))))
	sheet.hat = Session.GEAR.find(StringName(str(data.get("hat", ""))))
	if sheet.hat != null and sheet.hat.kind != GearData.Kind.HAT:
		sheet.hat = null
	sheet.shows_gear_effects = data.get("gear_effects", true) == true
	return sheet
