class_name WingPowers
extends RefCounted
## What the wings give in the fight. Each pair has one bonus of its own (GearData), also when it is hidden. Blows that land charge them;
## full, they awake for some seconds, and the bonus is worth twice.

## Blows to awake. One that kills counts as two.
const BLOWS: int = 24
const AWAKE_TICKS: int = 480
const AWAKE_TIMES: float = 2.0
## Without a blow for this long, the charge goes away little by little.
const KEEP_TICKS: int = 600
const LOSE_TICKS: int = 60

var charge: int = 0
var awake_ticks: int = 0

var _hero: Player
var _pair: GearData
var _idle: int = 0
var _last_blow: int = -1


func _init(hero: Player) -> void:
	_hero = hero


## The ones on his back. Null for whoever does not wear what is in the inventory.
func pair() -> GearData:
	return Session.wings if _hero.gear.works else null


func is_awake() -> bool:
	return awake_ticks > 0


## From 0 to 1: how full they are or, awake, how much is left.
func share() -> float:
	return float(awake_ticks) / AWAKE_TICKS if is_awake() else float(charge) / BLOWS


func might() -> float:
	return pair().might * _times() if pair() != null else 0.0


func guard() -> float:
	return pair().guard * _times() if pair() != null else 0.0


func haste() -> float:
	return pair().haste * _times() if pair() != null else 0.0


func forget() -> void:
	charge = 0
	awake_ticks = 0
	_idle = 0
	_show()


func tick() -> void:
	# Another pair begins empty: nobody changes them in the middle of the light.
	if pair() != _pair:
		_pair = pair()
		forget()
	if _pair == null:
		return
	if is_awake():
		awake_ticks -= 1
	else:
		_idle += 1
		if charge > 0 and _idle > KEEP_TICKS and _idle % LOSE_TICKS == 0:
			charge -= 1
	_show()


## A blow on somebody. One blow counts once, however many it catches.
func landed(killed: bool) -> void:
	if pair() == null or is_awake():
		return
	_idle = 0
	if _last_blow != _hero.blow_count:
		_last_blow = _hero.blow_count
		charge += 1
	if killed:
		charge += 1
	if charge >= BLOWS:
		_awake()


func _awake() -> void:
	charge = 0
	awake_ticks = AWAKE_TICKS
	_show()
	var back: Vector3 = _hero.global_position + Vector3.UP * 1.5
	_hero.effects.lamp(back, pair().tint, 7.0, 7.0, 0.7)
	_hero.effects.play_at(&"swing_heavy", back, 0.55)
	_hero.effects.shake(0.25)


func _times() -> float:
	return AWAKE_TIMES if is_awake() else 1.0


func _show() -> void:
	_hero.visual.power_wings(float(charge) / BLOWS, is_awake())
