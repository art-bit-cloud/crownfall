class_name WarCry
extends FighterRite
## Grito de Guerra: the floor gives way under his feet, the enemies lose their footing and the whole group hits harder and moves faster.
## It begins before the blow, only to gather the dust and the light (GroundBurst). The blow comes in the tick it always came.

const MIGHT: BuffData = preload("res://data/buffs/war_might.tres")
const HASTE: BuffData = preload("res://data/buffs/haste.tres")
## The stone goes on falling for a while.
const TREMBLES: Array[int] = [8, 16]

var _burst: GroundBurst
var _hit: int
var _done_at: int = 0


func _open(_spot: Vector3) -> void:
	top_level = true
	_hit = maxi(player.blow_ticks() - attack.rite_from, 1)
	global_position = effects.ground(player.global_position)
	_burst = GroundBurst.prepare(effects, player.visual, global_position, attack.radius, _hit / 60.0)


func _tick() -> void:
	if _done_at > 0:
		if TREMBLES.has(ticks - _done_at):
			effects.shake(0.2)
		if ticks - _done_at > TREMBLES[-1]:
			queue_free()
	elif not is_going():
		_burst.give_up()
		queue_free()
	elif ticks >= _hit:
		_done_at = ticks
		_cry()


func _cry() -> void:
	global_position = effects.ground(player.global_position)
	_burst.open(global_position)
	effects.scars.break_at(global_position, 3.4, 8.0)
	effects.play_at(&"king_slam", global_position)
	effects.play_at(&"king_roar", global_position, 1.18)
	effects.shake(0.5)
	strike(global_position, attack.radius, attack, [], way)
	# The allies get it even when there is nobody to strike.
	player.status.share(MIGHT)
	player.status.share(HASTE)
