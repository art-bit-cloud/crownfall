class_name EnemyData
extends Resource

## Which blows interrupt this enemy.
enum Stagger { ALWAYS, SKILL, NEVER }

@export var max_health: int = 300
@export var speed: float = 4.0
## Speeds of the feet in the clips of walking ahead and to the side, in metres per second.
@export var clip_walk_speed: float = 4.0
@export var clip_side_speed: float = 2.4
## Distance kept while waiting for an attack slot.
@export var preferred_range: float = 3.4
@export var xp: int = 10
## The first one that fits the distance is used.
@export var attacks: Array[AttackData]
## Any attack that fits the distance, not the same one twice in a row, in place of the first one.
@export var varies: bool = false
## Parry, roll and punish. Null does none of it.
@export var temper: Temper
@export var stagger: Stagger = Stagger.ALWAYS
## Shoots from afar: it does not walk into the pack.
@export var is_ranged: bool = false
## Gold outline and a health bar over the head.
@export var is_elite: bool = false
## Without the gold on the edges of a leader: a dark cloth would turn into gold.
@export var has_gold_rim: bool = true
## Too heavy to be thrown: it loses the legs and falls where it stands.
@export var is_colossal: bool = false
@export var height: float = 1.9
## 1 is a common skeleton. The heavier, the less it is pushed and bent.
@export var mass: float = 1.0
## Resistance to blows, posture and how it gets up.
@export var impact: ImpactProfile = ImpactProfile.new()
## Falls limp in place of flying.
@export var is_limp: bool = true
@export var drops: DropTable
## Who speaks on the screen, KING or OVERSEER. Empty is silent.
@export var voice: String = ""
@export_group("Sounds")
@export var sound_windup: StringName = &"skeleton_windup"
@export var sound_swing: StringName = &"enemy_swing"
@export var sound_slam: StringName = &"brute_slam"
@export var sound_hurt: StringName = &"skeleton_hurt"
@export var sound_death: StringName = &"enemy_death"
## Only who is heavy makes noise when it walks.
@export var sound_step: StringName = &""
@export var step_pitch: float = 1.0
## The sword rings on metal.
@export var is_armored: bool = false
