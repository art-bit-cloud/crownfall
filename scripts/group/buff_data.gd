class_name BuffData
extends Resource
## What a blow gives to whoever used it and to the allies around. Times in ticks of 1/60 s.

## GUARD takes the damage. MIGHT hits harder. HASTE recharges and walks faster. MEND heals at once. WARD does not let anybody die.
enum Kind { GUARD, MIGHT, HASTE, MEND, WARD }

@export var kind: Kind = Kind.GUARD
@export var name_key: StringName
@export var icon: Texture2D
@export var look: BuffStyle
## Share of the full health for GUARD and MEND, and of the damage for MIGHT.
@export_range(0.0, 1.0) var amount: float = 0.15
## Only HASTE: share of speed gained on the ground. The amount is the share gained in the recharge.
@export_range(0.0, 1.0) var pace: float = 0.0
## Zero happens at once.
@export var ticks: int = 300
## After it ends, no other of the same kind is accepted for this long.
@export var rest_ticks: int = 0
## Only MEND: the most that somebody gets in the window, whoever gives it.
@export_range(0.0, 1.0) var most_in_window: float = 1.0
@export var window_ticks: int = 0
