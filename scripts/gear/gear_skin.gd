class_name GearSkin
extends RefCounted
## A look put over an equipped piece. The body shows the skin, and the numbers stay the ones of the piece.
## A new one is a line in ARMORS or WEAPONS, its names in ui/text.csv (SKIN_<ID> and SKIN_<ID>_ABOUT) and its picture (tools/skin_icons.gd).

const ICONS: String = "res://assets/icons/skins/"
## Armors: the class and the rarity whose look it has. The piece itself shows this same look when nothing is over it.
## The warrior has a set of plates for each one (BodyLook.SETS). The others keep their body, dyed as DYES says.
const ARMORS: Dictionary[StringName, Array] = {
	&"warrior_eagle": [&"warrior", Rarity.COMMON],
	&"warrior_steel": [&"warrior", Rarity.RARE],
	&"warrior_dragon": [&"warrior", Rarity.EPIC],
	&"fighter_road": [&"fighter", Rarity.COMMON],
	&"fighter_wolf": [&"fighter", Rarity.RARE],
	&"fighter_lion": [&"fighter", Rarity.EPIC],
	&"ninja_night": [&"ninja", Rarity.COMMON],
	&"ninja_moon": [&"ninja", Rarity.RARE],
	&"ninja_blood": [&"ninja", Rarity.EPIC],
	&"reaper_abyss": [&"reaper", Rarity.COMMON],
	&"reaper_frost": [&"reaper", Rarity.RARE],
	&"reaper_eclipse": [&"reaper", Rarity.EPIC],
	&"necromancer_grave": [&"necromancer", Rarity.COMMON],
	&"necromancer_plague": [&"necromancer", Rarity.RARE],
	&"necromancer_king": [&"necromancer", Rarity.EPIC],
	&"algoz_shadow": [&"algoz", Rarity.COMMON],
	&"algoz_verdict": [&"algoz", Rarity.RARE],
	&"algoz_scaffold": [&"algoz", Rarity.EPIC],
	&"bellringer_chapel": [&"bellringer", Rarity.COMMON],
	&"bellringer_vigil": [&"bellringer", Rarity.RARE],
	&"bellringer_dawn": [&"bellringer", Rarity.EPIC],
	&"crow_mage_ash": [&"crow_mage", Rarity.COMMON],
	&"crow_mage_storm": [&"crow_mage", Rarity.RARE],
	&"crow_mage_ember": [&"crow_mage", Rarity.EPIC],
	&"riok_penitent": [&"riok", Rarity.COMMON],
	&"riok_abyss": [&"riok", Rarity.RARE],
	&"riok_ember": [&"riok", Rarity.EPIC],
}
## Armors that are another body, with the bones and the clips of the class (art/class_skins.py): the class and the file. No loot teaches them.
const BODIES: Dictionary[StringName, Array] = {
	&"fighter_bear": [&"fighter", "res://assets/models/fighter_v2.glb"],
	# The first Ninja, from before the one of the class was made again.
	&"ninja_first": [&"ninja", "res://assets/models/ninja.glb"],
	&"reaper_faceless": [&"reaper", "res://assets/models/reaper_v3.glb"],
	&"necromancer_buried": [&"necromancer", "res://assets/models/necromancer_v2.glb"],
	&"algoz_judge": [&"algoz", "res://assets/models/algoz_v3.glb"],
	&"bellringer_halo": [&"bellringer", "res://assets/models/bellringer_v2.glb"],
}
## Weapons: the class, then the equipment or the item that is seen in the hand. Neither of them: bare hands.
const WEAPONS: Dictionary[StringName, Array] = {
	&"ruin": [&"warrior", &"ruin", &""],
	&"sword_balanced": [&"warrior", &"", &"sword_balanced"],
	&"sword_light": [&"warrior", &"", &"sword_light"],
	&"sword_broad": [&"warrior", &"", &"sword_broad"],
	&"sword_legendary": [&"warrior", &"", &"sword_legendary"],
	&"fighter_bare": [&"fighter", &"", &""],
	# The prize of the mages of the smoke (MageErrand): who has it is in Session.gifts, and the name and the picture are the ones of the equipment.
	&"warrior_joint": [&"warrior", &"joint_sword", &""],
	&"fighter_joint": [&"fighter", &"joint_fists", &""],
	&"ninja_joint": [&"ninja", &"joint_twins", &""],
	&"reaper_joint": [&"reaper", &"joint_scythe", &""],
	&"necromancer_joint": [&"necromancer", &"joint_staff", &""],
	&"algoz_joint": [&"algoz", &"joint_fists", &""],
	&"bellringer_joint": [&"bellringer", &"joint_bellstaff", &""],
	&"crow_mage_joint": [&"crow_mage", &"joint_staff", &""],
	&"riok_joint": [&"riok", &"joint_fists", &""],
}
## Everybody has them from the start.
const FREE: Array[StringName] = [&"ruin", &"fighter_bare"]
## Cloth and leather, then metal, then what else changes in the paint (armour.gdshaderinc), if anything. Who is not here wears the colors of the model.
const DYES: Dictionary[StringName, Array] = {
	&"fighter_wolf": [Color(0.50, 0.58, 0.70), Color(0.62, 0.72, 0.86)],
	&"fighter_lion": [Color(0.62, 0.24, 0.17), Color(0.95, 0.68, 0.28)],
	&"ninja_moon": [Color(0.32, 0.44, 0.74), Color(0.72, 0.80, 0.95)],
	&"ninja_blood": [Color(0.66, 0.17, 0.15), Color(0.95, 0.68, 0.28)],
	&"reaper_frost": [Color(0.30, 0.62, 0.95), Color(0.72, 0.82, 0.95)],
	&"reaper_eclipse": [Color(0.90, 0.14, 0.08), Color(0.95, 0.62, 0.26)],
	&"necromancer_plague": [Color(0.42, 0.56, 0.30), Color(0.62, 0.72, 0.50)],
	&"necromancer_king": [Color(0.48, 0.30, 0.66), Color(0.95, 0.70, 0.32)],
	&"algoz_verdict": [Color(0.66, 0.05, 0.07), Color(0.31, 0.33, 0.38), {&"dull_cloth": 1.0, &"gilded": 1.0, &"keeps_gold": 1.0, &"dye_share": 0.88}],
	&"algoz_scaffold": [Color(0.54, 0.24, 0.20), Color(0.62, 0.36, 0.28)],
	&"bellringer_vigil": [Color(0.36, 0.46, 0.68), Color(0.74, 0.80, 0.92)],
	&"bellringer_dawn": [Color(0.62, 0.24, 0.18), Color(0.98, 0.72, 0.32)],
	&"crow_mage_storm": [Color(0.40, 0.44, 0.66), Color(0.72, 0.80, 0.95)],
	&"crow_mage_ember": [Color(0.66, 0.17, 0.13), Color(0.95, 0.62, 0.28)],
	# His hair and the folds of his skin are grey: only what is darker than them, the skirt and the four arms, takes the dye.
	&"riok_abyss": [Color(0.24, 0.38, 0.62), Color(0.72, 0.80, 0.95), {&"dyed_tones": Vector2(0.03, 0.09)}],
	&"riok_ember": [Color(0.62, 0.18, 0.12), Color(0.95, 0.62, 0.28), {&"dyed_tones": Vector2(0.03, 0.09)}],
}

static var _all: Dictionary[StringName, GearSkin] = {}

var id: StringName
var hero: StringName
var slot: ItemData.Slot
## Armors only: the look of which rarity.
var rarity: int = -1
var gear_id: StringName
var item_id: StringName
## Armors only: the file of another body. Empty: the body of the class.
var body_path: String = ""


## Null for a name that does not exist.
static func find(wanted: StringName) -> GearSkin:
	return _known().get(wanted)


static func of(p_hero: HeroClass, p_slot: ItemData.Slot) -> Array[GearSkin]:
	var found: Array[GearSkin] = []
	for skin: GearSkin in _known().values():
		if skin.hero == p_hero.id and skin.slot == p_slot:
			found.append(skin)
	return found


## What an item teaches to who finds it. The pieces are the same for every class, so the chest of a set teaches one look to each.
static func taught_by(item: ItemInstance) -> Array[GearSkin]:
	var found: Array[GearSkin] = []
	for skin: GearSkin in _known().values():
		if skin.slot == item.data.slot and (skin.rarity == item.data.body_look() if skin.slot == ItemData.Slot.ARMOR else skin.item_id != &"" and skin.item_scene() == item.data.scene):
			found.append(skin)
	return found


## The dyes of a class with an armor of this look, or none.
static func dyes_of(p_hero: StringName, look: int) -> Array:
	for name: StringName in ARMORS:
		if ARMORS[name][0] == p_hero and ARMORS[name][1] == look:
			return DYES.get(name, [])
	return []


static func _known() -> Dictionary[StringName, GearSkin]:
	if _all.is_empty():
		for name: StringName in WEAPONS:
			var skin: GearSkin = _make(name, WEAPONS[name][0], ItemData.Slot.WEAPON)
			skin.gear_id = WEAPONS[name][1]
			skin.item_id = WEAPONS[name][2]
		for name: StringName in ARMORS:
			_make(name, ARMORS[name][0], ItemData.Slot.ARMOR).rarity = ARMORS[name][1]
		for name: StringName in BODIES:
			var skin: GearSkin = _make(name, BODIES[name][0], ItemData.Slot.ARMOR)
			# They wear their own colors, as the first look of the class.
			skin.rarity = Rarity.COMMON
			skin.body_path = BODIES[name][1]
	return _all


static func _make(name: StringName, p_hero: StringName, p_slot: ItemData.Slot) -> GearSkin:
	var skin: GearSkin = GearSkin.new()
	skin.id = name
	skin.hero = p_hero
	skin.slot = p_slot
	_all[name] = skin
	return skin


## The look that the class is born with, and the ones of nobody's loot.
func is_free() -> bool:
	return id in FREE or rarity == Rarity.COMMON


func gear() -> GearData:
	return Session.GEAR.find(gear_id)


## The prize that opens it, or none.
func gift() -> StringName:
	return gear().gift if gear_id != &"" else &""


## What is in the hand when it is not an equipment. Null: nothing.
func item_scene() -> PackedScene:
	var data: ItemData = Session.CATALOG.find(item_id)
	return data.scene if data != null else null


func icon() -> Texture2D:
	return gear().icon if gear_id != &"" else load("%s%s.png" % [ICONS, id]) as Texture2D


func name_key() -> StringName:
	return gear().name_key if gift() != &"" else StringName("SKIN_" + String(id).to_upper())


func about_key() -> StringName:
	return gear().about_key if gift() != &"" else StringName("SKIN_%s_ABOUT" % String(id).to_upper())


## How to get it, for who does not have it yet.
func hint() -> String:
	if slot == ItemData.Slot.WEAPON:
		return TranslationServer.translate(&"SKIN_FIND_WEAPON")
	return TranslationServer.translate(&"SKIN_FIND_ARMOR") % TranslationServer.translate(ItemInstance.new(Session.CATALOG.piece(ItemData.SET_LOOKS.find(rarity), slot), rarity, 1).name_key())
