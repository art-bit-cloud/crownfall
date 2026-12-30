class_name FoeNews
extends RefCounted
## What the server and the players say about the enemies. The server decides who is born, what each one does and how much life is left.

enum Kind {
	## number, kind, way of standing, place, turn, life, whole life, damage, is it coming out of the ground now
	BORN,
	## number, seconds of the server, state, and what that state needs
	ACT,
	## number of the hero, his blow
	STRUCK,
	## number
	GONE,
	## which pack, and is it here
	WAVE,
}

## In places: number, x, y, z, turn of the body, life.
const PLACE: int = 6
## A blow in numbers, so that nobody opens a file that somebody else names.
const BLOW: int = 20
const HEAVY: int = 1
const CRITICAL: int = 2
const ABILITY: int = 4
const SHOVES: int = 8
const PARRIED: int = 16
const RADIAL: int = 32
const STARLESS: int = 64
const MOST_DAMAGE: float = 1000000.0
## Bigger than any force of the game.
const MOST_FORCE: float = 1000.0


static func from_hit(number: int, hit: Hit, is_parried: bool, from: Vector3) -> PackedFloat32Array:
	var attack: AttackData = hit.attack if hit.attack != null else AttackData.new()
	var flags: int = (HEAVY if hit.heavy else 0) | (CRITICAL if hit.critical else 0) | (ABILITY if hit.skill else 0) | (SHOVES if hit.shoves else 0) \
			| (PARRIED if is_parried else 0) | (RADIAL if attack.is_radial else 0) | (STARLESS if attack.is_starless else 0)
	var origin: Vector3 = hit.origin if hit.origin.is_finite() else from
	return PackedFloat32Array([number, hit.damage, flags, hit.direction.x, hit.direction.y, hit.direction.z, hit.knockback, origin.x, origin.y, origin.z, hit.power,
			attack.poise, attack.stun_ticks, attack.launch, attack.lift, attack.side, attack.twist, attack.tumble, attack.strike_height, attack.breach])


static func to_hit(blow: PackedFloat32Array) -> Hit:
	var flags: int = int(blow[2])
	var attack: AttackData = AttackData.new()
	attack.is_radial = flags & RADIAL != 0
	attack.is_starless = flags & STARLESS != 0
	attack.poise = blow[11]
	attack.stun_ticks = int(blow[12])
	attack.launch = blow[13]
	attack.lift = blow[14]
	attack.side = blow[15]
	attack.twist = blow[16]
	attack.tumble = blow[17]
	attack.strike_height = blow[18]
	attack.breach = int(blow[19]) as AttackData.BreachUse
	attack.knockback = blow[6]
	var hit: Hit = Hit.new(int(blow[1]), Vector3(blow[3], blow[4], blow[5]), blow[6], flags & HEAVY != 0, flags & CRITICAL != 0, flags & ABILITY != 0)
	hit.shoves = flags & SHOVES != 0
	return hit.strike_from(attack, Vector3(blow[7], blow[8], blow[9]), blow[10])


static func is_good_blow(blow: PackedFloat32Array) -> bool:
	if blow.size() != BLOW:
		return false
	for i: int in BLOW:
		if not is_finite(blow[i]) or (i > 2 and absf(blow[i]) > MOST_FORCE):
			return false
	return blow[0] >= 0.0 and blow[1] >= 0.0 and blow[1] <= MOST_DAMAGE and blow[2] >= 0.0 and blow[2] < 128.0 \
			and Vector3(blow[3], blow[4], blow[5]).length() < 1.5 and blow[19] >= 0.0 and blow[19] < AttackData.BreachUse.size()
