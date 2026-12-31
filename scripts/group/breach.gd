class_name Breach
extends Node
## A crack that one ability opens in an enemy and another one closes, for more damage. It remembers who opened it.

signal opened(is_new: bool)
signal closed(is_duo: bool, by: StatusComponent)
signal expired

const OPEN_TICKS: int = 300
## After it is closed, the enemy does not accept another one for this long.
const REST_TICKS: int = 240
const ALONE: float = 1.25
const TOGETHER: float = 1.5
## Share of what is left of the recharges that both lose.
const RALLY: float = 0.15

static var _casts: int = 0

## Who opened it first. Opening again only gives it the whole time back.
var author: StatusComponent
var ticks: int = 0
## The whole time of the one that is open.
var total: int = OPEN_TICKS
var rest_ticks: int = 0

## The use of an ability that opened it for the last time.
var _cast: int = -1


## A number for each use of an ability, never the same for two heroes.
static func next_cast() -> int:
	_casts += 1
	return _casts


func _physics_process(_delta: float) -> void:
	if not HitStop.is_active():
		advance()


## One tick.
func advance() -> void:
	rest_ticks = maxi(rest_ticks - 1, 0)
	if ticks > 0:
		ticks -= 1
		if ticks == 0:
			expired.emit()


func is_open() -> bool:
	return ticks > 0


func part() -> float:
	return float(ticks) / total


func open(who: StatusComponent, cast: int, lasts: int = OPEN_TICKS) -> bool:
	if rest_ticks > 0:
		return false
	var is_new: bool = not is_open()
	if is_new:
		author = who
	_cast = cast
	ticks = maxi(lasts, ticks)
	total = ticks
	opened.emit(is_new)
	return true


## An ability never closes what it has just opened.
func can_close(cast: int) -> bool:
	return is_open() and cast != _cast


## What multiplies the damage of the blow that closes it.
func bonus(who: StatusComponent, cast: int) -> float:
	if not can_close(cast):
		return 1.0
	return ALONE if author == who else TOGETHER


## True when it was open and two heroes did it.
func close(who: StatusComponent, cast: int) -> bool:
	if not can_close(cast):
		return false
	var is_duo: bool = author != who
	ticks = 0
	rest_ticks = REST_TICKS
	closed.emit(is_duo, who)
	return is_duo


## Whoever fell has nothing to close.
func forget() -> void:
	if is_open():
		ticks = 0
		expired.emit()
