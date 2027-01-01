class_name Grapple
extends RefCounted
## One holds the player from behind and another one comes to the front and bites. The player can do nothing until the bite is over:
## the defense is to stay away or to dodge the hands. A blow of a friend on who holds frees him. Numbers in the AttackData of the grab.

## From the player to who holds him and to who bites, in metres.
const BEHIND: float = 0.46
const FRONT: float = 0.92
const ARRIVED: float = 0.3
const RUSH: float = 1.7
## Ticks that the hands stay closed after the teeth.
const AFTER_BITE: int = 26
## Seconds until the two bodies push each other again, when they are no longer in the same place.
const APART: float = 0.6

static var _free_from: int = 0

var holder: Enemy
var partner: Enemy
var player: Player
var attack: AttackData
## From the holder to the player.
var way: Vector3
var _ticks: int = 0
var _bite: AttackData
var _bite_ticks: int = 0


## Nobody has him, and the pack has waited enough.
static func is_free(who: Player) -> bool:
	return Engine.get_physics_frames() >= _free_from and not who.is_caught()


static func forget() -> void:
	_free_from = 0


## The hands close. False when he was not there.
static func try_hold(enemy: Enemy, p_attack: AttackData) -> bool:
	var offset: Vector3 = enemy.player.global_position - enemy.global_position
	if absf(offset.y) > 0.8 or not is_free(enemy.player):
		return false
	offset.y = 0.0
	if offset.length() > p_attack.radius or enemy.get_facing().dot(offset.normalized()) < cos(deg_to_rad(p_attack.arc_deg * 0.5)):
		return false
	if not enemy.player.catch_him(offset.normalized()):
		return false
	var hold: Grapple = Grapple.new()
	hold.holder = enemy
	hold.player = enemy.player
	hold.attack = p_attack
	hold.way = offset.normalized()
	enemy.grapple = hold
	# The two bodies touch now, and one must not push the other.
	enemy.add_collision_exception_with(enemy.player)
	enemy.player.add_collision_exception_with(enemy)
	enemy._change_state(Enemy.State.GRIP)
	enemy.visual.play(enemy._way_clip(&"hold"), 0, 0.12)
	enemy.effects.play_at(enemy.data.sound_windup, enemy.global_position, 0.8)
	enemy.effects.shake(0.3)
	hold._call_partner()
	return true


## The nearest one of the kind that is free. Who was striking may come when he ends.
func _call_partner() -> void:
	var best: float = attack.call_range
	for node: Node in holder.get_tree().get_nodes_in_group(&"enemies"):
		var other: Enemy = node as Enemy
		if other == holder or other.side != 0 or other.data.resource_path != holder.data.resource_path or not _may_come(other):
			continue
		var far: float = other.global_position.distance_to(player.global_position)
		if far < best:
			best = far
			partner = other
	if partner != null:
		partner.grapple = self
		partner._change_state(Enemy.State.FEAST)


## Who only began to raise the arms leaves the own blow for this.
static func _may_come(other: Enemy) -> bool:
	return other.state in [Enemy.State.CHASE, Enemy.State.WAIT] \
			or (other.state == Enemy.State.ATTACK and other._state_ticks < other._attack.startup_ticks)


## The tick of who holds.
func tick(delta: float) -> void:
	_ticks += 1
	if player.is_dead() or not player.is_caught():
		_end()
		return
	var goal: Vector3 = player.global_position - way * BEHIND
	var step: Vector3 = (goal - holder.global_position).limit_length(5.0 * delta)
	holder.velocity = Vector3(step.x / delta, holder.velocity.y, step.z / delta)
	holder._face(way, 10.0 * delta)
	if _bite == null:
		if partner == null and _ticks <= 22:
			_call_partner()
		elif partner == null:
			_begin_bite(attack.own_bite, holder, &"hold_bite")
		elif _ticks > attack.hold_ticks:
			if partner != null:
				partner.grapple = null
				partner = null
			_begin_bite(attack.own_bite, holder, &"hold_bite")
		return
	_bite_ticks += 1
	if _bite_ticks == _bite.startup_ticks:
		var mouth: Vector3 = player.global_position + Vector3.UP * 1.45
		holder.effects.hit_burst(mouth, way, true)
		holder.effects.play_at(&"player_hurt", mouth, 0.85)
		var from: Vector3 = way if partner == null else -way
		player.bitten(Hit.new(roundi(_bite.damage * holder.damage_mult), from, 0.0))
	elif _bite_ticks >= _bite.startup_ticks + AFTER_BITE:
		_end()


## The tick of who comes to the front.
func feast(delta: float) -> void:
	var goal: Vector3 = player.global_position + way * FRONT
	var offset: Vector3 = goal - partner.global_position
	offset.y = 0.0
	if _bite == null:
		if offset.length() > ARRIVED:
			# Around the two, not through them.
			var round_goal: Vector3 = goal
			if (partner.global_position - player.global_position).dot(way) < 0.3:
				var side: Vector3 = way.cross(Vector3.UP)
				round_goal += side * signf((partner.global_position - player.global_position).dot(side) + 0.01) * 1.1
			partner._walk_to(round_goal, partner.data.speed * RUSH, delta)
			partner._face(partner._toward_player(), 8.0 * delta)
			partner._roam()
			return
		_begin_bite(attack.pair_bite, partner, &"maul")
	var step: Vector3 = offset.limit_length(3.0 * delta)
	partner.velocity = Vector3(step.x / delta, partner.velocity.y, step.z / delta)
	partner._face(partner._toward_player(), 10.0 * delta)


func _begin_bite(bite: AttackData, who: Enemy, clip: StringName) -> void:
	_bite = bite
	_bite_ticks = 0
	who.visual.play(who._way_clip(clip), bite.total_ticks(), 0.12)
	who.effects.play_at(who.data.sound_windup, who.global_position, 1.2)


## One of them was struck, fell or died.
func leave(who: Enemy) -> void:
	who.grapple = null
	if who == partner:
		partner = null
		if _bite == attack.pair_bite:
			_bite = null
			_ticks = 0
		return
	_end()


func _end() -> void:
	_free_from = Engine.get_physics_frames() + attack.pack_wait
	var both: Array[Enemy] = [holder, partner]
	if holder != null and is_instance_valid(holder) and holder.is_inside_tree():
		holder.get_tree().create_timer(APART).timeout.connect(_apart.bind(holder, player))
	holder = null
	partner = null
	for who: Enemy in both:
		if who != null and is_instance_valid(who):
			who.grapple = null
			if who.state in [Enemy.State.GRIP, Enemy.State.FEAST]:
				who._retreat_ticks = attack.sated_ticks
				who._sated_ticks = attack.sated_ticks
				who._change_state(Enemy.State.CHASE)
	player.let_him_go(way * 2.5 if both[1] == null else way.cross(Vector3.UP) * 2.5)


static func _apart(who: Variant, other: Variant) -> void:
	if is_instance_valid(who) and is_instance_valid(other) and (who as Enemy).grapple == null:
		(who as Enemy).remove_collision_exception_with(other as Player)
		(other as Player).remove_collision_exception_with(who as Enemy)
