class_name AttackData
extends Resource
## Timing in ticks of 1/60 s. For the player, damage multiplies Attack; for enemies it is the damage.

## ARC: in front or all around. LEAP: jumps on a marked spot. LANE: runs along a marked lane. SHOT: throws. LASH: a chain that flies ahead and pulls.
enum Shape { ARC, LEAP, LANE, SHOT, LASH }

## What the blow of the player draws in the air. SLASH: the arc of a blade. PUNCH: the air pushed by a fist. QUAKE: the floor breaks.
## CRASH: a blade that ends on the floor. CROSS: two arcs at once. BOLT: energy from the point of the staff.
enum Trail { SLASH, PUNCH, QUAKE, CRASH, CROSS, BOLT }

@export var animation: StringName
@export var startup_ticks: int = 8
@export var active_ticks: int = 3
@export var recovery_ticks: int = 14
## Recovery tick from which the next action or movement may start. -1 means never.
@export var chain_from: int = -1
@export var damage: float = 1.0
@export var radius: float = 2.5
@export var arc_deg: float = 120.0
@export var knockback: float = 3.0
@export var hit_stop: int = 2
@export var cooldown_ticks: int = 0
@export var trail: Trail = Trail.SLASH
## Director slots used by an enemy attack.
@export var cost: int = 1
## Distance at which an enemy starts the attack.
@export var max_range: float = 1.5
@export var heavy: bool = false
@export var shape: Shape = Shape.ARC
## An enemy closer than this does not start the attack.
@export var min_range: float = 0.0
## Length of the lane, or how far the shot flies.
@export var reach: float = 0.0
@export var shot_speed: float = 9.0
## Share of the warning in which the enemy still turns to the player.
@export_range(0.0, 1.0) var aim_share: float = 0.5
## Only after half of the health is gone.
@export var when_angry: bool = false


func total_ticks() -> int:
	return startup_ticks + active_ticks + recovery_ticks
