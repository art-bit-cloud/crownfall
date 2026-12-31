class_name AnimalData
extends EnemyData

## HUNTER goes after the hero it sees. SHY runs from him. PROVOKED minds its own life until somebody strikes it or one of its herd.
enum Nature { HUNTER, SHY, PROVOKED }
enum Meal { GRASS, ROOTS, MEAT }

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

@export_group("Meal")
@export var meal: Meal = Meal.GRASS
## Moments of the clip of eating, from 0 to 1. art/animals.py prints them.
@export var tears: PackedFloat32Array
@export var chews: PackedFloat32Array
## From the bone of the head to the mouth, in metres.
@export var muzzle: float = 0.3
@export var sound_tear: StringName = &"graze_tear"
@export var sound_chew: StringName = &"graze_chew"
## Its voice, now and then with a bite. Empty: it eats in silence.
@export var sound_murmur: StringName = &""
@export var meal_pitch: float = 1.0
