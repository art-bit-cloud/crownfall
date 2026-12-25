class_name AttackData
extends Resource
## Timing in ticks of 1/60 s. For the player, damage multiplies Attack; for enemies it is the damage.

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
## Director slots used by an enemy attack.
@export var cost: int = 1
## Distance at which an enemy starts the attack.
@export var max_range: float = 1.5
@export var heavy: bool = false


func total_ticks() -> int:
	return startup_ticks + active_ticks + recovery_ticks
