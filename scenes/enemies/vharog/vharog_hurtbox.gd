class_name VharogHurtbox
extends Hurtbox
## Asks before it takes a blow, so that the guard of the noble stops it before the damage and the reactions.

var guard: Callable = Callable()


func take(hit: Hit) -> bool:
	if not invulnerable and not health.is_dead() and guard.is_valid() and guard.call(hit):
		return false
	return super(hit)
