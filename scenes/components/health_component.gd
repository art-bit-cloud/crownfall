class_name HealthComponent
extends Node

signal changed(health: int, max_health: int)
## Emitted exactly once until revive(). Loot depends on that.
signal died

var max_health: int = 1
var health: int = 1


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
	health = maxi(health - amount, 0)
	changed.emit(health, max_health)
	if health == 0:
		died.emit()


func heal(amount: int) -> void:
	if is_dead():
		return
	health = mini(health + amount, max_health)
	changed.emit(health, max_health)


func is_dead() -> bool:
	return health <= 0
