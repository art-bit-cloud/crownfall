class_name EnemyData
extends Resource

## Which blows interrupt this enemy.
enum Stagger { ALWAYS, SKILL, NEVER }

@export var max_health: int = 300
@export var speed: float = 4.0
## Distance kept while waiting for an attack slot.
@export var preferred_range: float = 3.4
@export var xp: int = 10
## The first one that fits the distance is used.
@export var attacks: Array[AttackData]
@export var stagger: Stagger = Stagger.ALWAYS
## Shoots from afar: it does not walk into the pack.
@export var is_ranged: bool = false
## Gold outline and a health bar over the head.
@export var is_elite: bool = false
@export var height: float = 1.9
@export var drops: DropTable
