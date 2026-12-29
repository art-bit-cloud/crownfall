class_name WarCry
extends FighterRite
## Grito de Guerra: the floor gives way under his feet, the enemies lose their footing and the whole group hits harder and moves faster.

const MIGHT: BuffData = preload("res://data/buffs/war_might.tres")
const HASTE: BuffData = preload("res://data/buffs/haste.tres")
const WAVES: Array[int] = [1, 9, 17]


func _open(_spot: Vector3) -> void:
	top_level = true
	global_position = effects.ground(player.global_position)
	effects.scars.break_at(global_position, 3.4, 8.0)
	effects.quake(global_position, 4.2, &"king_slam", player.hero.trail_color)
	effects.play_at(&"king_roar", global_position, 1.18)
	effects.lamp(global_position + Vector3.UP * 1.6, GOLD, 3.0, 9.0, 0.7)
	effects.dust(global_position, Vector3.UP, 18)
	effects.shake(0.5)
	strike(global_position, attack.radius, attack, [], way)
	# The allies get it even when there is nobody to strike.
	player.status.share(MIGHT)
	player.status.share(HASTE)


func _tick() -> void:
	if WAVES.has(ticks):
		ring(global_position, attack.radius * (1.0 + 0.25 * WAVES.find(ticks)), 0.55)
		effects.shake(0.2)
	if ticks > WAVES[-1] + 2:
		queue_free()
