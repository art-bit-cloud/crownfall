class_name ItemData
extends Resource

enum Slot { WEAPON, ARMOR, AMULET }
enum Blade { BALANCED, LIGHT, BROAD }

const SLOT_KEYS: Array[String] = ["WEAPON", "ARMOR", "AMULET"]
const BLADE_NAMES: Array[StringName] = [&"", &"BLADE_LIGHT", &"BLADE_BROAD"]
const SLOT_NAMES: Array[StringName] = [&"SLOT_WEAPON", &"SLOT_ARMOR", &"SLOT_AMULET"]
# Damage makes up for the speed, so Power never lies.
const BLADE_SPEED: Array[float] = [1.0, 1.2, 0.85]
const BLADE_REACH: Array[float] = [1.0, 0.95, 1.2]
const BLADE_DAMAGE: Array[float] = [1.0, 0.83, 1.18]

## Weapons change their names with the class of the hero. Session keeps it.
static var weapon_word: String = "WEAPON"

@export var id: StringName
@export var slot: Slot
@export var blade: Blade
@export var legendary: bool = false
@export var scene: PackedScene


func get_speed() -> float:
	return BLADE_SPEED[blade]


func get_reach() -> float:
	return BLADE_REACH[blade]


func get_damage() -> float:
	return BLADE_DAMAGE[blade]
