class_name ImpactReceiver
extends Node
## Keeps the posture of a body and says what each blow does to it.

## BEND: only the struck part gives in. BREAK: the posture is gone and it stops. DOWN: goes to the floor.
enum Reaction { BEND, BREAK, DOWN }

signal posture_broken

var profile: ImpactProfile
var mass: float = 1.0
var poise: float = 0.0

var _quiet_ticks: int = 0
var _immune_ticks: int = 0


func setup(p_profile: ImpactProfile, p_mass: float) -> void:
	profile = p_profile
	mass = p_mass
	poise = profile.poise


func _physics_process(delta: float) -> void:
	if HitStop.is_active() or profile == null:
		return
	_immune_ticks = maxi(_immune_ticks - 1, 0)
	_quiet_ticks += 1
	if _quiet_ticks > profile.poise_wait_ticks:
		poise = minf(poise + profile.poise_back_per_second * delta, profile.poise)


func take(hit: Hit, where: Vector3) -> Reaction:
	_quiet_ticks = 0
	if _immune_ticks > 0:
		return Reaction.BEND
	poise -= hit.poise()
	if poise > 0.0:
		return Reaction.BEND
	poise = profile.poise
	posture_broken.emit()
	if profile.can_be_downed and Impact.throw_of(hit, where, mass, profile).length() >= profile.knockdown_resistance:
		return Reaction.DOWN
	return Reaction.BREAK


## Called when it is on its feet again.
func stand() -> void:
	poise = profile.poise
	_immune_ticks = profile.immune_ticks
