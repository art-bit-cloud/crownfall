class_name ImpactProfile
extends Resource
## How a body answers to force: what throws it, what breaks its posture and how it gets up. The mass is in EnemyData.

## Share of the force that is lost. Zero takes it all.
@export_range(0.0, 0.95) var impact_resistance: float = 0.0
## A broken posture only puts it on the floor when the blow is stronger than this, in metres per second.
@export var knockdown_resistance: float = 0.0
## Never falls while alive: a broken posture only makes it stop for longer.
@export var can_be_downed: bool = true
## Fastest it can be thrown, in metres per second.
@export var max_impulse: float = 12.0
@export var ragdoll_multiplier: float = 1.0
## Time on the floor after the body stops.
@export var recovery_ticks: int = 25
## What the posture can take before it breaks. Blows take AttackData.poise from it.
@export var poise: float = 55.0
@export var poise_back_per_second: float = 40.0
## Without being hit for this long, the posture comes back.
@export var poise_wait_ticks: int = 110
## After getting up, nothing takes it down again for this long.
@export var immune_ticks: int = 150
## Stopped by a broken posture, when it does not fall.
@export var broken_ticks: int = 40
## The own death of the big ones: ticks of the clip before the body goes limp. Zero goes limp at once.
@export var limp_from_ticks: int = 0
