class_name EncounterDirector
extends Node
## Limits how many enemies attack together. A slot always comes back: on finish, interruption or death.

const CAPACITY: int = 4
const TICKS_BETWEEN_STARTS: int = 12
## Two of the pack do not start with the same blow inside this time, when there is another one that fits.
const REPEAT_TICKS: int = 150

## Enemies outside this camera never start an attack. Null skips the check.
var camera: Camera3D

## How much the blows of the same moment may weigh together.
var capacity: int = CAPACITY

var _holders: Dictionary[Enemy, int] = {}
var _wait_ticks: int = 0
var _ticks: int = 0
var _used_at: Dictionary[AttackData, int] = {}


func _physics_process(_delta: float) -> void:
	if not HitStop.is_active():
		_wait_ticks = maxi(_wait_ticks - 1, 0)
		_ticks += 1


## is_urgent: does not wait for the start of the last one, but still needs a place.
func request(enemy: Enemy, cost: int, is_urgent: bool = false) -> bool:
	if _holders.has(enemy):
		return true
	if (_wait_ticks > 0 and not is_urgent) or used() + cost > capacity or not is_on_screen(enemy):
		return false
	_holders[enemy] = cost
	_wait_ticks = TICKS_BETWEEN_STARTS
	return true


## A heavy blow needs more room than the place it already has. Takes it when there is.
func fits(enemy: Enemy, cost: int) -> bool:
	var held: int = _holders.get(enemy, 0)
	if used() - held + maxi(cost, held) > capacity:
		return false
	_holders[enemy] = maxi(cost, held)
	return true


func note(attack: AttackData) -> void:
	_used_at[attack] = _ticks


func was_just_used(attack: AttackData) -> bool:
	return _used_at.has(attack) and _ticks - _used_at[attack] < REPEAT_TICKS


## The boss never waits for a turn, but it takes the place of others.
func claim(enemy: Enemy, cost: int) -> void:
	_holders[enemy] = cost


func release(enemy: Enemy) -> void:
	_holders.erase(enemy)


func used() -> int:
	var total: int = 0
	for cost: int in _holders.values():
		total += cost
	return total


func is_on_screen(enemy: Enemy) -> bool:
	return camera == null or camera.is_position_in_frustum(enemy.global_position + Vector3.UP)
