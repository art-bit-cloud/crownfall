class_name Hurtbox
extends Area3D
## Receives hits for its owner. Emits hit_taken before the damage, so the owner knows the
## direction of the blow when it dies.

signal hit_taken(hit: Hit)
## A blow that would have counted found nobody to hurt.
signal slipped(hit: Hit)

@export var health: HealthComponent
@export var body_radius: float = 0.4

var invulnerable: bool = false
## Who may stop a blow before it counts. It gets the Hit and says true when it was stopped.
var guard: Callable


## Returns false when the hit was ignored.
func take(hit: Hit) -> bool:
	if health.is_dead():
		return false
	if invulnerable:
		slipped.emit(hit)
		return false
	if guard.is_valid() and guard.call(hit):
		return false
	hit_taken.emit(hit)
	health.damage(hit.damage)
	return true
