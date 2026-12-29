class_name Temper
extends Resource
## How clever a kind of enemy is. Every number of the fight of the mind is here, one file for each race in data/tempers.
## Whoever has none (EnemyData.temper) fights as before.

## Ticks between what the player does and the answer. Lower is harder.
@export var reaction_ticks: int = 10
## Speed when it has a turn to attack, times the speed of the kind.
@export var hurry: float = 1.2

@export_group("Parry")
## Common blows in a row, without an ability between them, that it takes before it may raise the guard.
@export var parry_after: int = 2
## Chance of raising the guard at each one of these blows, and when the player starts a blow close by.
@export_range(0.0, 1.0) var parry_chance: float = 0.0
@export_range(0.0, 1.0) var parry_ready_chance: float = 0.0
## The guard is up for this long, with the light on the edges. Abilities and blows from behind go through it.
@export var guard_ticks: int = 48
@export var guard_arc_deg: float = 150.0
@export var parry_cooldown: int = 330
## What it does after a blow on its guard. Null only pushes the player away.
@export var counter: AttackData

@export_group("Roll")
## Chance of rolling out of an ability that starts close by.
@export_range(0.0, 1.0) var roll_chance: float = 0.0
## Quicker than the guard: some abilities count after 8 ticks.
@export var roll_reaction: int = 5
@export var roll_ticks: int = 40
## Metres of the way at each tick, measured in the clip (art/paths.py writes it).
@export var roll_path: PackedFloat32Array = []
## Ticks of the roll in which nothing hurts it, from the third one.
@export var roll_safe_ticks: int = 16
@export var roll_cooldown: int = 260

@export_group("Pack")
## Chance of running to who drinks a potion or is on the floor.
@export_range(0.0, 1.0) var punish_chance: float = 0.0
## Steps back after its own attack, in ticks.
@export var retreat_ticks: int = 0
## How far it steps in and out while it waits, in metres.
@export var prowl: float = 0.0
