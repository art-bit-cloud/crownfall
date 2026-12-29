class_name HealthComponent
extends Node

signal changed(health: int, max_health: int)
## Emitted exactly once until revive(). Loot depends on that.
signal died
## The blow would have killed, and something did not let it.
signal held

var max_health: int = 1
var health: int = 1
## Takes the damage before the body and returns what is left. See StatusComponent.
var guard: Callable
## The damage never leaves less than this. Zero lets it kill.
var least: int = 0


func setup(new_max: int) -> void:
	max_health = new_max
	health = new_max
	changed.emit(health, max_health)


## Changes the maximum and keeps the damage already taken.
func set_max(new_max: int) -> void:
	if is_dead():
		max_health = new_max
		return
	health = clampi(health + new_max - max_health, 1, new_max)
	max_health = new_max
	changed.emit(health, max_health)


func damage(amount: int) -> void:
	if is_dead():
		return
	if guard.is_valid():
		amount = guard.call(amount)
		if amount <= 0:
			return
	var is_held: bool = least > 0 and health - amount < least
	health = maxi(health - amount, mini(least, health))
	changed.emit(health, max_health)
	if health == 0:
		died.emit()
	elif is_held:
		held.emit()


func heal(amount: int) -> void:
	if is_dead():
		return
	health = mini(health + amount, max_health)
	changed.emit(health, max_health)


func is_dead() -> bool:
	return health <= 0
