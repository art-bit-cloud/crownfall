class_name Hurtbox
extends Area3D
## Receives hits for its owner. Emits hit_taken before the damage, so the owner knows the
## direction of the blow when it dies.

signal hit_taken(hit: Hit)

@export var health: HealthComponent
@export var body_radius: float = 0.4

var invulnerable: bool = false


## Returns false when the hit was ignored.
func take(hit: Hit) -> bool:
	if invulnerable or health.is_dead():
		return false
	hit_taken.emit(hit)
	health.damage(hit.damage)
	return true
