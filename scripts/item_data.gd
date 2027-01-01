class_name ItemData
extends Resource
## A kind of item (docs/ITENS.md). Weapons and amulets have one rarity, and the pieces of armor have several.

## The numbers are the ones of the places in the save: a new one goes to the end. ARMOR is the chest.
## 5 is the place of the second amulet (Inventory.SECOND_AMULET), so no slot has it.
enum Slot { WEAPON, ARMOR, AMULET, HELM, GLOVES, MANTLE = 6 }
enum Blade { BALANCED, LIGHT, BROAD }
enum ArmorSet { EAGLE, STEEL, DRAGON }

const SLOT_KEYS: Array[String] = ["WEAPON", "ARMOR", "AMULET", "HELM", "GLOVES", "AMULET", "MANTLE"]
const BLADE_NAMES: Array[StringName] = [&"", &"BLADE_LIGHT", &"BLADE_BROAD"]
const SLOT_NAMES: Array[StringName] = [&"SLOT_WEAPON", &"SLOT_ARMOR", &"SLOT_AMULET", &"SLOT_HELM", &"SLOT_GLOVES", &"SLOT_AMULET", &"SLOT_MANTLE"]
## How much of the Power of its level each piece has. The three pieces of armor make one. An amulet has none, and neither has a mantle.
const SHARE: Array[float] = [1.0, 0.5, 0.0, 0.25, 0.25, 0.0, 0.0]
## The slots of a set.
const PIECES: Array[Slot] = [Slot.HELM, Slot.ARMOR, Slot.GLOVES]
## The look of each set on the body, by the rarity that BodyLook and GearSkin know it by.
const SET_LOOKS: Array[int] = [Rarity.COMMON, Rarity.RARE, Rarity.EPIC]
# Damage makes up for the speed, so Power never lies.
const BLADE_SPEED: Array[float] = [1.0, 1.2, 0.85]
const BLADE_REACH: Array[float] = [1.0, 0.95, 1.2]
const BLADE_DAMAGE: Array[float] = [1.0, 0.83, 1.18]

## Weapons change their names with the class of the hero. Session keeps it.
static var weapon_word: String = "WEAPON"
## The pieces of the sets have a name, a story and a picture for each class. Session keeps it.
static var hero_word: String = ""

@export var id: StringName
@export var slot: Slot
@export var blade: Blade
@export var lowest: int = 0
@export var highest: int = 3
## Below zero, of no set.
@export var armor_set: int = -1
## Weapons and amulets: which of the names of its rarity it has.
@export_range(1, 5) var look: int = 1
@export var scene: PackedScene


func has_power() -> bool:
	return SHARE[slot] > 0.0


func get_speed() -> float:
	return BLADE_SPEED[blade]


func get_reach() -> float:
	return BLADE_REACH[blade]


func get_damage() -> float:
	return BLADE_DAMAGE[blade]


## What a piece of armor shows on the body. Without a set, -1.
func body_look() -> int:
	return SET_LOOKS[armor_set] if armor_set >= 0 else -1
