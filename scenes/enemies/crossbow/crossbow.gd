class_name Crossbow
extends Enemy
## Besteira: shoots from afar and does not let anybody come near. Who comes sees her roll back and walk away without turning her eyes;
## who reaches her finds a weak blow with the stock. Between two shots she has to draw the string: that is the time to run to her.

const TOO_NEAR: float = 4.2
const FLEE_WAIT: int = 330
const BACK_PACE: float = 0.72
## Where the bolt leaves, ahead and up.
const TIP: Vector2 = Vector2(0.85, 1.5)

var _flee_wait: int = 40


func _physics_process(delta: float) -> void:
	if not HitStop.is_active():
		_flee_wait = maxi(_flee_wait - 1, 0)
	super(delta)


func _approach(delta: float) -> void:
	var away: Vector3 = global_position - _foe().global_position
	away.y = 0.0
	var distance: float = away.length()
	if side == 0 and not has_lost_player() and not _has_nobody() and distance < data.preferred_range - 1.2 and _can_see_player():
		if distance < TOO_NEAR and _flee_wait == 0 and _flee(away / maxf(distance, 0.01)):
			return
		if _slot_ticks == 0 and _steps_back(away / maxf(distance, 0.01), delta):
			# the turn to shoot comes as it does to the others
			if _choose(distance) != null and director.request(self, data.attacks[0].cost, false):
				_slot_ticks = SLOT_TICKS
			return
	super(delta)


func _flee(way: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for turn: float in [0.0, 0.6, -0.6, 1.1, -1.1]:
		var to: Vector3 = way.rotated(Vector3.UP, turn)
		var goal: Vector3 = global_position + to * data.temper.roll_path[-1]
		if HitQuery.is_clear(space, global_position, goal) and _has_floor(space, goal):
			_flee_wait = FLEE_WAIT
			_roll_way = to
			_roll_clip = _way_clip(&"roll")
			_give_slot_back()
			_change_state(State.ROLL)
			return true
	return false


## Walks back looking at him. False with a wall behind.
func _steps_back(way: Vector3, delta: float) -> bool:
	var goal: Vector3 = global_position + way * 1.4
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not HitQuery.is_clear(space, global_position, goal) or not _has_floor(space, goal):
		return false
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(way * data.speed * BACK_PACE, 24.0 * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)
	_face(-way, 8.0 * delta)
	_roam()
	return true


func _warn() -> Node3D:
	if _attack.shape == AttackData.Shape.SHOT:
		return effects.lane_warning(self, _attack.max_range, 0.3, _attack.startup_ticks)
	return super()


func _throw(attack: AttackData) -> void:
	if _warning != null:
		_warning.queue_free()
		_warning = null
	var way: Vector3 = get_facing()
	var from: Vector3 = global_position + way * TIP.x + Vector3.UP * TIP.y
	var far: Vector3 = _where_player_is() + Vector3.UP * 1.1 - from
	way.y = far.y / maxf(Vector2(far.x, far.z).length(), 2.0)
	var shot: BoltShot = BoltShot.new()
	shot.setup(player, effects, way, attack, roundi(attack.damage * (damage_mult if not has_rival() else rival_harm)))
	shot.source = self if side != 0 else null
	shot.rival = rival if has_rival() else null
	shot.position = from
	effects.add_child(shot)
	effects.dust(from, get_facing(), 3)
