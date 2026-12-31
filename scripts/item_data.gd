class_name ItemData
extends Resource
## A kind of item (docs/ITENS.md). Weapons and amulets have one rarity, and the pieces of armor have several.

## The numbers are the ones of the places in the save: a new one goes to the end. ARMOR is the chest.
enum Slot { WEAPON, ARMOR, AMULET, HELM, GLOVES }
enum Blade { BALANCED, LIGHT, BROAD }
enum ArmorSet { EAGLE, STEEL, DRAGON }

const SLOT_KEYS: Array[String] = ["WEAPON", "ARMOR", "AMULET", "HELM", "GLOVES"]
const BLADE_NAMES: Array[StringName] = [&"", &"BLADE_LIGHT", &"BLADE_BROAD"]
const SLOT_NAMES: Array[StringName] = [&"SLOT_WEAPON", &"SLOT_ARMOR", &"SLOT_AMULET", &"SLOT_HELM", &"SLOT_GLOVES"]
## How much of the Power of its level each piece has. The three pieces of armor make one. An amulet has none.
const SHARE: Array[float] = [1.0, 0.5, 0.0, 0.25, 0.25]
## The slots of a set.
const PIECES: Array[Slot] = [Slot.HELM, Slot.ARMOR, Slot.GLOVES]
## The part of every blow that each piece of a set takes away, by its rarity. It never grows with the level.
const SET_RESIST: Array[Array] = [[0.0, 0.0, 0.0, 0.0], [0.04, 0.04, 0.05, 0.06], [0.02, 0.02, 0.02, 0.02]]
## The look of each set on the body, by the rarity that BodyLook and GearSkin know it by.
const SET_LOOKS: Array[int] = [Rarity.COMMON, Rarity.RARE, Rarity.EPIC]
# Damage makes up for the speed, so Power never lies.
const BLADE_SPEED: Array[float] = [1.0, 1.2, 0.85]
const BLADE_REACH: Array[float] = [1.0, 0.95, 1.2]
const BLADE_DAMAGE: Array[float] = [1.0, 0.83, 1.18]

## Weapons change their names with the class of the hero. Session keeps it.
static var weapon_word: String = "WEAPON"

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


func get_speed() -> float:
	return BLADE_SPEED[blade]


func get_reach() -> float:
	return BLADE_REACH[blade]


func get_damage() -> float:
	return BLADE_DAMAGE[blade]


## What a piece of armor shows on the body. Without a set, -1.
func body_look() -> int:
	return SET_LOOKS[armor_set] if armor_set >= 0 else -1
