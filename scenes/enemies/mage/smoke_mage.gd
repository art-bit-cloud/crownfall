class_name SmokeMage
extends Enemy
## Mago da Fumaça: pale, with a wide hat and a pipe that never goes out. Everything he does is smoke. He throws coils with a coal inside,
## blows rings that close around the legs, breathes a cloud over whoever comes near, and when he is reached he is only smoke:
## he comes back somewhere else. In the battles he is a friend of the hero, and at the end he thanks and leaves (MageFarewell).

const RING: StringName = &"attack_ring"
const PUFF: StringName = &"attack_puff"

## Nobody has to be nearer than this for him to leave, and he waits this long to do it again.
const TOO_NEAR: float = 3.0
const VANISH_WAIT: int = 420
## Ticks of the way: the body goes, nobody is there, and it comes back.
const GONE_FROM: int = 16
const MOVES_AT: int = 34
const BACK_AT: int = 46
const LANDS: Vector2 = Vector2(6.5, 9.0)
const TRIES: int = 14

const CLOUD_RADIUS: float = 2.3
const CLOUD_TICKS: int = 170
## The mouth and the bowl of the pipe, from the bone of the head, in the way that the body looks (art/make_models.py).
const MOUTH: Vector3 = Vector3(0.0, 0.10, -0.17)
const BOWL: Vector3 = Vector3(0.05, 0.09, -0.36)

var _vanish_wait: int = 90
var _pipe: CPUParticles3D
## Where he goes when the battle is over, instead of looking for somebody to fight.
var _meeting: Vector3 = Vector3.INF
var _is_friend: bool = false


func _ready() -> void:
	super()
	_pipe = SmokeLook.wisp(9, 1.9, 0.26, 0.40)
	_pipe.gravity = Vector3.UP * 0.55
	_pipe.initial_velocity_max = 0.12
	add_child(_pipe)


func _physics_process(delta: float) -> void:
	super(delta)
	if HitStop.is_active():
		return
	_vanish_wait = maxi(_vanish_wait - 1, 0)
	_pipe.global_position = _from_head(BOWL)
	_pipe.emitting = is_alive() and visual.visible


func is_friend() -> bool:
	return _is_friend


## The hero's blows, skills and aim look for the group and the layer of the enemies: out of both, they pass through him.
func befriend() -> void:
	_is_friend = true
	remove_from_group(&"enemies")
	add_to_group(&"friends")
	hurtbox.collision_layer = HitQuery.FRIEND_HURTBOX_MASK
	hurtbox.guard = func(hit: Hit) -> bool: return hit.source == null or _parries(hit)


## Never the hero: with no other to fight, he only stands.
func _has_nobody() -> bool:
	return super() or (_is_friend and not has_rival())


func meet(where: Vector3) -> void:
	_meeting = where


func has_met() -> bool:
	return state == State.CHASE and Vector2(global_position.x - _meeting.x, global_position.z - _meeting.z).length() < 0.6


func pipe_point() -> Vector3:
	return _from_head(BOWL)


## He folds over himself, and there is only smoke.
func leave_for_good() -> void:
	_change_state(State.WAIT)
	set_physics_process(false)
	visual.play(_way_clip(&"vanish"), data.temper.roll_ticks, 0.1)
	var end: Tween = create_tween()
	end.tween_interval(GONE_FROM / 60.0)
	end.tween_callback(func() -> void:
		SmokeCloud.puff(effects, global_position + Vector3.UP * 1.1, 16, 1.7)
		queue_free())


func _from_head(offset: Vector3) -> Vector3:
	return visual.bone_point(&"head") + visual.global_basis * offset


func _approach(delta: float) -> void:
	if _meeting.is_finite():
		if has_met():
			_brake(delta, 20.0)
			_face(_toward_player(), 5.0 * delta)
			_stand(0.25)
		else:
			_walk_to(_meeting, data.speed, delta)
			_face((_meeting - global_position) * Vector3(1.0, 0.0, 1.0), 7.0 * delta)
			_roam()
		return
	if _vanish_wait == 0 and not _has_nobody() and not has_lost_player() and global_position.distance_to(_foe().global_position) < TOO_NEAR:
		_roll_away()
		if state == State.ROLL:
			return
	super(delta)


## In place of the roll of the others: smoke, and he is somewhere else.
func _roll_away() -> void:
	if _vanish_wait > 0:
		return
	var goal: Vector3 = _somewhere_else()
	if not goal.is_finite():
		return
	_landing = goal
	_vanish_wait = VANISH_WAIT
	_roll_way = -get_facing()
	_roll_clip = _way_clip(&"vanish")
	if _wits != null:
		_wits.rolled()
	_change_state(State.ROLL)
	effects.play_at(&"ember_charge", global_position, 0.8)


## Far enough from who he fights, on the same ground, in the open, and with him in sight.
func _somewhere_else() -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var foe: Vector3 = _foe().global_position
	var first: float = randf() * TAU
	for i: int in TRIES:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, first + TAU * i / TRIES)
		var place: Vector3 = foe + out * randf_range(LANDS.x, LANDS.y)
		if not HitQuery.is_clear(space, foe, place) or not _has_floor(space, place + Vector3.UP * 0.4):
			continue
		place = effects.ground(place) + Vector3.UP * 0.05
		if absf(place.y - foe.y) < 1.5 and not test_move(Transform3D(global_basis, place + Vector3.UP * 0.1), Vector3.ZERO):
			return place
	return Vector3.INF


func _roll_tick() -> void:
	_brake(1.0 / 60.0, 60.0)
	hurtbox.invulnerable = _state_ticks > 6 and _state_ticks < BACK_AT
	if _state_ticks == GONE_FROM:
		SmokeCloud.leave(effects, effects.ground(global_position), CLOUD_RADIUS * 0.85, CLOUD_TICKS / 2, side)
		SmokeCloud.puff(effects, global_position + Vector3.UP * 1.1, 12, 1.5)
		visual.visible = false
		collision_layer = 0
	elif _state_ticks == MOVES_AT:
		global_position = _landing
		velocity = Vector3.ZERO
		reset_physics_interpolation()
		_face(_toward_player(), TAU)
		SmokeCloud.puff(effects, global_position + Vector3.UP * 1.0, 12, 1.4)
		effects.play_at(&"ember_throw", global_position, 0.7)
	elif _state_ticks == BACK_AT:
		_be_seen()
	elif _state_ticks >= data.temper.roll_ticks:
		_change_state(State.CHASE)


func _be_seen() -> void:
	visual.visible = true
	collision_layer = _body_layer


func _change_state(new_state: State) -> void:
	if state == State.ROLL and new_state != State.ROLL:
		_be_seen()
	super(new_state)


## The bowl burns brighter while he draws the smoke, and the smoke gathers in the hand.
func _warn() -> Node3D:
	match _attack.animation:
		PUFF:
			return null if _is_friend else effects.ground_warning(self, _attack.radius, _attack.arc_deg, _attack.startup_ticks)
		RING:
			_draws()
			return null if _is_friend else effects.lane_warning(self, _attack.reach * 0.6, _attack.radius * 2.0, _attack.startup_ticks)
	var ball: Node3D = Node3D.new()
	var coal: Node3D = SmokeLook.ember(0.075)
	coal.scale = Vector3.ONE * 0.1
	coal.create_tween().tween_property(coal, ^"scale", Vector3.ONE, _attack.startup_ticks / 60.0)
	ball.add_child(coal)
	ball.add_child(SmokeLook.wisp(12, 0.5, 0.45, 0.5))
	return visual.attach("hand_r", ball)


## A light on his face: he pulls the air through the pipe.
func _draws() -> void:
	effects.lamp(_from_head(BOWL), Color(1.0, 0.42, 0.12), 1.6, 2.6, _attack.startup_ticks / 60.0)


func _throw(attack: AttackData) -> void:
	if _warning != null:
		_warning.queue_free()
		_warning = null
	var shot: SmokeShot = SmokeShot.new()
	shot.is_ring = attack.animation == RING
	var from: Vector3 = _from_head(MOUTH) if shot.is_ring else global_position + get_facing() * 0.6 + Vector3.UP * 1.3
	var way: Vector3 = get_facing()
	var far: Vector3 = _where_player_is() + Vector3.UP * 0.9 - from
	way.y = far.y / maxf(Vector2(far.x, far.z).length(), 2.0)
	shot.setup(player, effects, way, attack, roundi(attack.damage * damage_mult))
	shot.source = self if side != 0 else null
	shot.rival = rival if has_rival() else null
	shot.spares_hero = _is_friend
	shot.position = from
	effects.add_child(shot)
	if shot.is_ring:
		SmokeCloud.puff(effects, from + way * 0.2, 4, 0.4)


## The breath hurts once and leaves the cloud there.
func _strike(attack: AttackData) -> void:
	if attack.animation == PUFF and _state_ticks == attack.startup_ticks + 1:
		var mouth: Vector3 = _from_head(MOUTH)
		for i: int in 3:
			SmokeCloud.puff(effects, mouth + get_facing() * (0.5 + 0.9 * i), 5, 0.7 + 0.45 * i)
		SmokeCloud.leave(effects, effects.ground(global_position + get_facing() * attack.radius * 0.62), CLOUD_RADIUS, CLOUD_TICKS, side)
	super(attack)
