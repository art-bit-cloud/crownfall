class_name Hit
extends RefCounted

var damage: int
var direction: Vector3
var knockback: float
var heavy: bool
var critical: bool
## Comes from an ability of the player, not from the combo.
var skill: bool
## A blow of the combo of the hero: it drives the body back, see Impact.shove_of.
var shoves: bool = false
## Comes with a sound of fire, so the cry of the player is softer.
var burns: bool = false
## From an enemy that is neither a leader nor a boss.
var is_common: bool = false
## Who says how the body is thrown. Null uses the knockback only.
var attack: AttackData
## Center of the blow, for the ones that push to all sides.
var origin: Vector3 = Vector3.INF
## Known place of the blow. When it is not known, it comes from the attack.
var place: Vector3 = Vector3.INF
## Share of the force of the attack.
var power: float = 1.0
## What multiplies how long it stuns.
var hold: float = 1.0
## The enemy that struck another one. Null for the player.
var source: Enemy


func _init(p_damage: int, p_direction: Vector3, p_knockback: float, p_heavy: bool = false, p_critical: bool = false, p_skill: bool = false) -> void:
	damage = p_damage
	direction = p_direction
	knockback = p_knockback
	heavy = p_heavy
	critical = p_critical
	skill = p_skill


func strike_from(p_attack: AttackData, p_origin: Vector3, p_power: float = 1.0) -> Hit:
	attack = p_attack
	origin = p_origin
	power = p_power
	return self


func poise() -> float:
	return (attack.poise if attack != null else 10.0) * power * (1.4 if critical else 1.0)


## Where the blow goes over the ground.
func way(target: Vector3) -> Vector3:
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if attack != null and attack.is_radial and origin.is_finite():
		var out: Vector3 = Vector3(target.x - origin.x, 0.0, target.z - origin.z)
		if out.length() > 0.15:
			flat = out
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	if attack != null and attack.side != 0.0:
		flat = (flat + flat.cross(Vector3.UP) * attack.side).normalized()
	return flat


## The place of the body that was struck, seen from the feet.
func point(feet: Vector3, height: float) -> Vector3:
	if place.is_finite():
		return place
	var share: float = attack.strike_height if attack != null else 0.65
	var toward: Vector3 = Vector3(direction.x, 0.0, direction.z).normalized()
	var aside: float = signf(attack.side) * 0.22 if attack != null and absf(attack.side) > 0.3 else 0.0
	return feet + Vector3.UP * height * share - toward * 0.25 - toward.cross(Vector3.UP) * aside * height / 1.9
