class_name Cortege
extends Rite
## Cortejo: three dead leave the ground and fight for him. Called again, they run to the enemies and burst.

const SOLDIERS: int = 3
const REST_TICKS: int = 840
const REST_ALONE: int = 420


func _open(_spot: Vector3) -> void:
	var living: Array[Node] = get_tree().get_nodes_in_group(&"cortege").filter(func(node: Node) -> bool: return (node as DeadSoldier).obeys(player))
	if living.is_empty():
		_call_the_dead()
	else:
		for i: int in living.size():
			(living[i] as DeadSoldier).give_up(i * 7)
		rest(REST_TICKS)
		effects.card(HERO, &"debuff", player.global_position + Vector3.UP * 2.2, 1.6)
	queue_free()


func _call_the_dead() -> void:
	var across: Vector3 = way.cross(Vector3.UP)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i: int in SOLDIERS:
		var side: float = i - (SOLDIERS - 1) * 0.5
		var where: Vector3 = player.global_position + way * (2.3 - absf(side) * 0.7) + across * side * 1.7
		if not HitQuery.is_clear(space, player.global_position, where):
			where = player.global_position + way * 0.6 + across * side * 0.5
		var soldier: DeadSoldier = DeadSoldier.new()
		soldier.setup(player, attack, way, i)
		effects.add_child(soldier)
		soldier.global_position = effects.ground(where)
		soldier.reset_physics_interpolation()


## The next call waits from here on, not from the last one.
func rest(wait: int) -> void:
	rest_of(player, wait)


static func rest_of(who: Player, wait: int) -> void:
	for i: int in who.hero.skills().size():
		if who.hero.skills()[i].rite.ends_with("cortege.gd"):
			who.skill_ticks[i] = wait
