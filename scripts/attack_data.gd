class_name AttackData
extends Resource
## Timing in ticks of 1/60 s. For the player, damage multiplies Attack; for enemies it is the damage.

## ARC: in front or all around. LEAP: jumps on a marked spot. LANE: runs along a marked lane. SHOT: throws. LASH: a chain that flies ahead and pulls.
## GRAB: holds the player from behind, and another one of the kind comes to bite (Grapple).
enum Shape { ARC, LEAP, LANE, SHOT, LASH, GRAB }

## What the blow of the player draws in the air. SLASH: the arc of a blade. PUNCH: the air pushed by a fist. QUAKE: the floor breaks.
## CRASH: a blade that ends on the floor. CROSS: two arcs at once. BOLT: energy from the point of the staff.
## RAZOR and RAZOR_CROSS: the thin line of a katana, one or two that cross. NONE: only the picture below. REAP: the dark crescent of the great scythe. FELL: the same from the top to the floor, that breaks.
enum Trail { SLASH, PUNCH, QUAKE, CRASH, CROSS, BOLT, NONE, REAP, FELL, RAZOR, RAZOR_CROSS }

## Where the picture of the class appears when the blow starts to count.
enum Place { NOWHERE, FRONT, HANDS, SELF_FLOOR, TARGET, TARGET_FLOOR, LEFT_HAND }

## What an ability does to the breach of whoever it hits. See Breach.
enum BreachUse { NONE, OPENS, CLOSES }

@export var animation: StringName
@export var startup_ticks: int = 8
@export var active_ticks: int = 3
@export var recovery_ticks: int = 14
## Recovery tick from which the next action or movement may start. -1 means never.
@export var chain_from: int = -1
## Moment of the clip, from 0 to 1, that has to be on screen when the blow counts. Zero plays the clip at an even pace.
@export_range(0.0, 1.0) var contact: float = 0.0
@export var damage: float = 1.0
@export var radius: float = 2.5
@export var arc_deg: float = 120.0
@export var knockback: float = 3.0
@export var hit_stop: int = 2
@export var cooldown_ticks: int = 0
@export var trail: Trail = Trail.SLASH
## Radius of the ground that stays broken where the blow falls. Zero leaves it whole.
@export var scar: float = 0.0
## How long that ground stays hot, and what each ally who steps on it gets.
@export var scar_ticks: int = 0
@export var scar_gives: BuffData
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
## The player aims at this distance and does not step to the target. Zero is a blow of the hand.
@export var aim_range: float = 0.0
## It also goes up to who flies.
@export var reaches_sky: bool = false
## The blow happens around the target, not around the player.
@export var at_target: bool = false
## Souls that leave the point of the staff and look for a target. They carry the damage, except in an ability with a circle.
@export var shots: int = 0
## Metres ahead at each tick of the clip, for an enemy whose movement carries the body (art/paths.py writes it). The feet stay on the ground.
## The floor shakes when it counts, whatever the radius.
@export var quakes: bool = false
## What comes out of the mouth while the blow counts, up to the radius.
@export var spews: bool = false
@export var path: PackedFloat32Array = []
@export_subgroup("Grab")
## The bite of the one that comes to the front, and the weaker one of who holds when nobody comes. They count at startup_ticks.
@export var pair_bite: AttackData
@export var own_bite: AttackData
## Longest wait for the other one, and how far it may be when it is called.
@export var hold_ticks: int = 80
@export var call_range: float = 7.0
## Nobody of the pack grabs again before this long.
@export var pack_wait: int = 480
## Ticks in which the ones who held and bit step back and do not strike, so that he can leave.
@export var sated_ticks: int = 110
@export_group("Picture")
## Names in FxCatalog.
@export var fx_cast: StringName
@export var fx_place: Place = Place.NOWHERE
@export var fx_size: float = 0.0
## Over whoever was hit.
@export var fx_hit: StringName
@export var fx_hit_size: float = 0.0
@export_group("Force")
## Speed that a common body gets when it goes limp, in metres per second. Negative pulls.
@export var launch: float = 2.5
## Upwards. Negative crushes against the floor.
@export var lift: float = 1.4
## How much of the way goes to the right of who strikes. Negative is the left.
@export_range(-2.0, 2.0) var side: float = 0.0
## Turn around itself, in radians per second.
@export var twist: float = 0.0
## Turn over the way of the blow, in radians per second.
@export var tumble: float = 2.0
## Taken from the posture of who is hit.
@export var poise: float = 12.0
## Part of the body that is struck, from the feet to the top.
@export_range(0.0, 1.0) var strike_height: float = 0.65
## Pushes away from the center of the blow.
@export var is_radial: bool = false
@export_group("Ability")
## The attribute of the magic makes it stronger, even in the hands of who also strikes with the body.
@export var is_magic: bool = false
## Whoever is hit stays dizzy for this long. The big ones shake it off sooner.
@export var stun_ticks: int = 0
## The body only loses its footing for that time, without the stars over the head.
@export var is_starless: bool = false
## Centre of the blow, in metres ahead of the player.
@export var ahead: float = 0.0
## How far the player may go during the blow, and the tick in which he leaves. He stops at stand_off from the target; below zero he goes the whole way.
@export var travel: float = 0.0
@export var travel_from: int = 0
@export var stand_off: float = 1.6
## Nothing hurts the player until the blow is done, and he cannot roll out of it.
@export var is_safe: bool = false
## Without the mark of the class on the ground.
@export var is_quiet: bool = false
## Most bodies that it may hit. Zero has no limit.
@export var most_targets: int = 0
## The steel goes through and lifts whoever is light enough: this clip takes the place of the other one, with its own recovery.
@export var held_animation: StringName
@export var held_recovery_ticks: int = 0
## Second blow on the same body: ticks after the first one, when it is held in the air and when it is too heavy for that.
@export var follow: AttackData
@export var follow_held_ticks: int = 0
@export var follow_ticks: int = 0
## Way back that pulls the weapon out of the heavy ones, from and until these ticks.
@export var step_back: float = 0.0
@export var back_from: int = 0
@export var back_until: int = 0
@export_subgroup("Vanish")
## The hero is nowhere between these two ticks: nobody sees him and nothing hurts him. Zero never vanishes.
@export var vanish_from: int = 0
@export var vanish_until: int = 0
## Where he comes back, in metres past the target, looking at it again. Negative stops before it.
@export var crosses: float = 0.0
## How far he goes when there is nobody.
@export var crosses_empty: float = 3.0
## Whoever is held flies in an arc until the second blow: metres ahead and height of the top. Zero stays on the blade.
@export var toss_reach: float = 0.0
@export var toss_height: float = 0.0
## What the same key does while the first part of the ability allows it.
@export var second: AttackData
## Ticks that he takes to get there, when he stays unseen for longer than the way. Zero takes the whole time.
@export var enters_in: int = 0
@export_subgroup("")
## Light from the sky when the blow lands.
@export var calls_thunder: bool = false
## A script of the class Rite, that does the blow by itself from the first tick that counts. The hero does not strike.
## It is a path because the rites know the hero, and the hero knows the classes with their attacks.
@export_file("*.gd") var rite: String = ""
## The rite starts in this tick of the attack instead, and strikes when startup_ticks have passed. Zero waits for the first tick that counts.
@export var rite_from: int = 0
@export_group("Team")
@export var breach: BreachUse = BreachUse.NONE
## Goes to the hero and to the allies around when the blow hits somebody.
@export var gives: BuffData
@export_group("")
## Only after half of the health is gone.
@export var when_angry: bool = false


func total_ticks() -> int:
	return startup_ticks + active_ticks + recovery_ticks
