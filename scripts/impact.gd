class_name Impact
extends RefCounted
## How much a blow is felt. Pause, shake, push and the lean of the body all come from here, so that they agree.

const MAX_STOP: int = 8

var stop_ticks: int
var shake: float
## Metres per second given to who was hit.
var push: float
## Radians that the body bends away from the blow.
var lean: float


## mass: 1 is a common skeleton.
static func of(attack: AttackData, mass: float, critical: bool, killed: bool) -> Impact:
	var impact: Impact = Impact.new()
	impact.stop_ticks = mini(attack.hit_stop + (2 if critical else 0) + (1 if killed else 0), MAX_STOP)
	impact.shake = 0.015 * impact.stop_ticks + (0.05 if attack.hit_stop > 2 else 0.0) + (0.04 if critical else 0.0)
	impact.push = push_of(attack.knockback, mass)
	impact.lean = lean_of(attack.knockback, mass, critical)
	return impact


static func push_of(knockback: float, mass: float) -> float:
	return knockback / sqrt(maxf(mass, 0.2))


static func lean_of(knockback: float, mass: float, critical: bool) -> float:
	return clampf((0.10 + absf(knockback) * 0.035) * (1.5 if critical else 1.0) / maxf(mass, 0.5), 0.02, 0.5)
