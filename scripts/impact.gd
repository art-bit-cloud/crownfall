class_name Impact
extends RefCounted
## How much a blow is felt. Pause, shake, push, lean and the flight of the body all come from here, so that they agree.

const MAX_STOP: int = 5
const LIGHT: int = 2

var stop_ticks: int
var shake: float
## Metres per second given to who was hit.
var push: float
## Radians that the body bends away from the blow.
var lean: float


## mass: 1 is a common skeleton.
static func of(attack: AttackData, mass: float, critical: bool, killed: bool) -> Impact:
	var feel: GameFeel = GameFeel.now()
	var impact: Impact = Impact.new()
	var wanted: int = attack.hit_stop + (2 if critical else 0) + (1 if killed else 0)
	if wanted <= LIGHT:
		impact.stop_ticks = GameFeel.ticks(feel.light_ms) if wanted > 0 else 0
	else:
		impact.stop_ticks = clampi(wanted, GameFeel.ticks(feel.heavy_ms_min), GameFeel.ticks(feel.critical_ms_max if critical else feel.heavy_ms_max))
	impact.shake = (0.015 * mini(wanted, 8) + (0.05 if attack.hit_stop > 2 else 0.0) + (0.04 if critical else 0.0)) * feel.shake
	impact.push = push_of(attack.knockback, mass)
	impact.lean = lean_of(attack.knockback, mass, critical)
	return impact


static func push_of(knockback: float, mass: float) -> float:
	return knockback / sqrt(maxf(mass, 0.2))


static func lean_of(knockback: float, mass: float, critical: bool) -> float:
	return clampf((0.10 + absf(knockback) * 0.035) * (1.5 if critical else 1.0) / maxf(mass, 0.5), 0.02, 0.5)


## Speed of the whole body when it goes limp.
static func throw_of(hit: Hit, target: Vector3, mass: float, profile: ImpactProfile) -> Vector3:
	var out: float = hit.attack.launch if hit.attack != null else 1.5 + absf(hit.knockback) * 0.4
	var up: float = hit.attack.lift if hit.attack != null else 1.4
	var speed: Vector3 = hit.way(target) * out
	speed.y = up
	speed *= _share(hit, mass, profile)
	return speed.limit_length(profile.max_impulse)


## Turn of the whole body, in radians per second: over the way of the blow and around itself.
static func turn_of(hit: Hit, target: Vector3, mass: float, profile: ImpactProfile) -> Vector3:
	var tumble: float = hit.attack.tumble if hit.attack != null else 2.0
	var twist: float = hit.attack.twist if hit.attack != null else 0.0
	return ((Vector3.UP.cross(hit.way(target)) * tumble + Vector3.UP * twist) * _share(hit, mass, profile)).limit_length(9.0)


static func _share(hit: Hit, mass: float, profile: ImpactProfile) -> float:
	return profile.ragdoll_multiplier * GameFeel.now().throw_scale * (1.0 - profile.impact_resistance) \
			* (1.2 if hit.critical else 1.0) * lerpf(0.5, 1.0, clampf(hit.power, 0.0, 1.0)) / sqrt(maxf(mass, 0.2))
