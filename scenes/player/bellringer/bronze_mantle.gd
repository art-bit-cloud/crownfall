class_name BronzeMantle
extends BellRite
## Manto de Bronze: a bell falls over her and over each ally around. The one that breaks bursts over whoever broke it.

const MANTLE: BuffData = preload("res://data/buffs/mantle.tres")
const BURST: AttackData = preload("res://data/attacks/bell_burst.tres")

var _held: Array[StatusComponent] = []


func _open(_spot: Vector3) -> void:
	effects.play_at(&"toll_soft", player.global_position + Vector3.UP * 1.6)
	for ally: StatusComponent in player.status.allies_near(attack.reach):
		if ally.take(MANTLE, player.status):
			_held.append(ally)
			ally.ended.connect(_on_ended.bind(ally))


func _tick() -> void:
	if ticks == 14 and is_instance_valid(player):
		# The lip reaches the ground.
		effects.dust(player.global_position, Vector3.UP, 8)
		effects.shake(0.18)
	if ticks > MANTLE.ticks + 30:
		queue_free()


func _on_ended(buff: BuffData, is_broken: bool, who: StatusComponent) -> void:
	if buff != MANTLE or not is_broken or not is_instance_valid(who):
		return
	# Out of the middle of the blow that broke it.
	_burst.call_deferred(who.body().global_position)


func _burst(where: Vector3) -> void:
	if not is_inside_tree():
		return
	effects.quake(where, BURST.radius * 0.8, &"", GOLD)
	strike(where, BURST.radius, BURST)
