class_name Hit
extends RefCounted

var damage: int
var direction: Vector3
var knockback: float
var heavy: bool
var critical: bool
## Comes from an ability of the player, not from the combo.
var skill: bool
## Comes with a sound of fire, so the cry of the player is softer.
var burns: bool = false


func _init(p_damage: int, p_direction: Vector3, p_knockback: float, p_heavy: bool = false, p_critical: bool = false, p_skill: bool = false) -> void:
	damage = p_damage
	direction = p_direction
	knockback = p_knockback
	heavy = p_heavy
	critical = p_critical
	skill = p_skill
