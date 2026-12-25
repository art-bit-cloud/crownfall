class_name EnemyData
extends Resource

@export var max_health: int = 300
@export var speed: float = 4.0
## Distance kept while waiting for an attack slot.
@export var preferred_range: float = 3.4
@export var xp: int = 10
@export var attack: AttackData
@export var drops: DropTable
