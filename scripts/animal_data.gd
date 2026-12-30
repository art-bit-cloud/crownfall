class_name AnimalData
extends EnemyData

## HUNTER goes after the hero it sees. SHY runs from him. PROVOKED minds its own life until somebody strikes it or one of its herd.
enum Nature { HUNTER, SHY, PROVOKED }

@export var nature: Nature = Nature.HUNTER
@export var run_speed: float = 7.0
## Speed of the feet in the clip of running, in metres per second. The one of walking is clip_walk_speed.
@export var clip_run_speed: float = 7.0
## How near the hero has to be to be noticed.
@export var notice: float = 13.0
## Farther than this from its place, or from who scared it, it calms down.
@export var forget: float = 38.0
@export var roam_radius: float = 9.0
## How fast the body turns, in radians per second.
@export var turn: float = 4.5
## Ticks running away from the hero after a blow of its own.
@export var break_ticks: int = 70
