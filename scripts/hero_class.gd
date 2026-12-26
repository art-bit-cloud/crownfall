class_name HeroClass
extends Resource
## A way to play: the body, the blows and the skill. Level, gold and items do not depend on it.

@export var id: StringName
@export var name_key: StringName
@export var about_key: StringName
## Shown in the choice of class, but it cannot be played yet.
@export var is_ready: bool = true
@export var model: PackedScene
@export var combo: Array[AttackData]
@export var skill: AttackData
@export var skill_key: StringName
## Share of the speed while the skill lasts. Zero stands still.
@export var skill_pace: float = 0.0
## The equipped weapon is seen in the hand and on the back.
@export var shows_weapon: bool = true
## Middle part of the text keys of the weapons: ITEM_<word>_RARE_1.
@export var weapon_word: String = "WEAPON"
## What falls on the ground in place of the sword.
@export var drop: PackedScene
## From 1 to 5, only for the screen: damage, speed and reach.
@export var marks: PackedInt32Array = [3, 3, 3]
