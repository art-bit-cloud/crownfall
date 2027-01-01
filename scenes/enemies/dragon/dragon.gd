class_name Dragon
extends Enemy
## Dragão das Cinzas. It goes around over the fight, passes low with the fire, comes down to bite and leaves again. In the air only who
## throws something reaches it. Who hurts it enough up there brings it down, and then it lies open for a while.
## In the air it follows curves: no gravity, no paths, no turns of the director.

enum Flight { ROUND, PASS, LAND, NONE, LEAVE, FALL, LIE, RISE }

## Metres over the ground, radius of its round over a glade, and metres in a second.
const HIGH: float = 8.0
const ROUND: float = 5.2
const PACE: float = 7.5
## With the feet higher than this, only what flies reaches it.
const OVER: float = 2.4
const ROUND_TICKS: Vector2i = Vector2i(200, 320)
## The pass: how low, how long, and in which share of it the fire comes out.
const LOW: float = 2.6
const PASS_TICKS: int = 170
const FIRE_SHARE: Vector2 = Vector2(0.30, 0.68)
const PASS_FROM: float = 11.0
## How far ahead of the feet the fire reaches the ground.
const FIRE_AHEAD: float = 5.2
const LAND_TICKS: int = 96
## The clips touch the ground, and leave it, in these ticks (art/dragon.py).
const LAND_CLIP: int = 90
const TOUCH: int = 45
const LEAVE_CLIP: int = 90
const LEAVES_AT: int = 34
const LAND_AWAY: float = 4.6
const GROUND_TICKS: Vector2i = Vector2i(520, 700)
const LIE_TICKS: int = 210
const RISE_CLIP: int = 78
## Share of its whole life that brings it down from the air.
const FALLS_AT: float = 0.10
const BREATH: StringName = &"attack_breath"
const GALE: StringName = &"attack_gale"
const BREATH_TURN: float = deg_to_rad(25.0)
## How far the glade is free of trunks: it never goes out of it on the ground.
const ROOM: float = 5.0

var flight: Flight = Flight.ROUND
## The middle of the place over which it flies.
var middle: Vector3 = Vector3.INF

var _flight_ticks: int = 0
var _limit: int = 0
var _around: float = randf() * TAU
var _curve: Array[Vector3] = []
## The line on the ground that the fire of the pass follows, chosen when the pass begins: who leaves it is safe.
var _line_from: Vector3 = Vector3.ZERO
var _line_way: Vector3 = Vector3.FORWARD
var _speed: Vector3 = Vector3.ZERO
var _bank: float = 0.0
var _hurt_in_air: int = 0
var _has_passed: bool = false
var _fire: DragonFire
var _body: DragonBody
var _chest: OmniLight3D = OmniLight3D.new()


func _ready() -> void:
	is_announced = false
	super()
	visual.position.y = 0.0
	_body = DragonBody.new(self)
	visual.skeleton().add_child(_body)
	_body.stepped.connect(func(where: Vector3) -> void: effects.body_fall(where, 4.6, 1.8))
	_fire = DragonFire.new(self)
	effects.add_child(_fire)
	_chest.light_color = Color(1.0, 0.36, 0.08)
	_chest.light_energy = 0.0
	_chest.omni_range = 7.0
	_chest.shadow_enabled = false
	add_child(_chest)
	_change_state(State.CHASE)
	# the one of the rehearsal stays under the ground (Battles)
	if process_mode == Node.PROCESS_MODE_DISABLED:
		return
	middle = floor_under(global_position)
	global_position = _round_place() + Vector3.UP * 3.0
	reset_physics_interpolation()
	_fly(Flight.ROUND)


func _exit_tree() -> void:
	super()
	if is_instance_valid(_fire):
		_fire.go_out()


## The floor below a point, however high it is.
func floor_under(where: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(where + Vector3.UP * 1.5, where + Vector3.DOWN * 40.0, HitQuery.WORLD_MASK)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] if not hit.is_empty() else where


## The ground itself, below the stones and the pillars: a body that lands on one of them slides off and stays in the air.
func _bare_floor_under(where: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(where + Vector3.UP * 1.5, where + Vector3.DOWN * 40.0, HitQuery.WORLD_MASK)
	var lowest: Vector3 = where
	var passed: Array[RID] = []
	for i: int in 6:
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			break
		lowest = hit["position"]
		passed.append(hit["rid"])
		ray.exclude = passed
	return lowest


func is_flying() -> bool:
	return is_alive() and flight in [Flight.ROUND, Flight.PASS, Flight.LAND, Flight.FALL] or flight == Flight.LEAVE and _flight_ticks > LEAVES_AT


func is_over(from: Vector3) -> bool:
	return is_alive() and is_flying() and global_position.y - from.y > OVER


## Its weight is on the legs.
func is_on_feet() -> bool:
	match flight:
		Flight.NONE:
			return true
		Flight.LAND:
			return _flight_ticks > LAND_TICKS
		Flight.LEAVE:
			return _flight_ticks < LEAVES_AT
		Flight.RISE:
			return _flight_ticks > 60
	return false


## Where it will be in some ticks, if it goes on turning as now.
func ahead_of(ticks: float) -> Vector3:
	if flight != Flight.ROUND:
		return global_position + _speed * ticks / 60.0
	var around: float = atan2(global_position.z - middle.z, global_position.x - middle.x) + PACE / ROUND * ticks / 60.0
	return Vector3(middle.x + cos(around) * ROUND, global_position.y, middle.z + sin(around) * ROUND)


func can_be_held() -> bool:
	return false


func mouth() -> Vector3:
	return visual.bone_point(&"jaw") + mouth_way() * 0.7


func mouth_way() -> Vector3:
	var skeleton: Skeleton3D = visual.skeleton()
	# the bone of the head looks along its own Y
	return (skeleton.global_basis * skeleton.get_bone_global_pose(skeleton.find_bone(&"head")).basis.y).normalized()


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_flight_ticks += 1
	_warm(delta)
	_body.is_standing = is_alive() and is_on_feet()
	if state == State.DEAD:
		if flight == Flight.FALL:
			_fall(delta)
			return
		visual.rotation.x = lerpf(visual.rotation.x, 0.0, 6.0 * delta)
		visual.rotation.z = lerpf(visual.rotation.z, 0.0, 6.0 * delta)
		super(delta)
		return
	if flight == Flight.NONE:
		super(delta)
		return
	_blind_ticks = maxi(_blind_ticks - 1, 0)
	for attack: AttackData in _cooldowns:
		_cooldowns[attack] = maxi(_cooldowns[attack] - 1, 0)
	match flight:
		Flight.ROUND:
			_go_round(delta)
		Flight.PASS:
			_pass(delta)
		Flight.LAND:
			_land(delta)
		Flight.LEAVE:
			_leave(delta)
		Flight.FALL:
			_fall(delta)
		Flight.LIE:
			_brake(delta, 12.0)
			velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
			move_and_slide()
			if _flight_ticks == 30:
				visual.play(&"down", 0, 0.2)
			if _flight_ticks >= LIE_TICKS:
				_fly(Flight.RISE)
		Flight.RISE:
			if _flight_ticks >= RISE_CLIP:
				_fly(Flight.NONE)


func _fly(next: Flight) -> void:
	flight = next
	_flight_ticks = 0
	# in the air nobody runs into it
	collision_layer = _body_layer if next in [Flight.NONE, Flight.LIE, Flight.RISE] else 0
	match next:
		Flight.ROUND:
			_hurt_in_air = 0
			_limit = randi_range(ROUND_TICKS.x, ROUND_TICKS.y)
			visual.play(&"fly", 0, 0.35)
		Flight.PASS:
			_plan_pass()
			visual.play(&"glide", 0, 0.4)
			effects.play_at(&"king_roar", global_position, 1.25)
		Flight.LAND:
			_plan_landing()
			visual.play(&"hover", 0, 0.4)
		Flight.NONE:
			_limit = randi_range(GROUND_TICKS.x, GROUND_TICKS.y)
			velocity = Vector3.ZERO
			visual.rotation.x = 0.0
			visual.rotation.z = 0.0
			_change_state(State.CHASE)
			visual.play(&"idle", 0, 0.3)
		Flight.LEAVE:
			_give_slot_back()
			velocity = Vector3.ZERO
			_speed = Vector3.ZERO
			_has_passed = false
			visual.play(&"takeoff", LEAVE_CLIP, 0.15)
			effects.play_at(&"swing_heavy", global_position, 0.5)
		Flight.FALL:
			_fire.stop()
			visual.play(&"fall", 48, 0.12)
			effects.play_at(data.sound_hurt, global_position, 0.8)
		Flight.LIE:
			visual.rotation.x = 0.0
			visual.rotation.z = 0.0
			_change_state(State.CHASE)
			visual.play(&"crash", 30, 0.05)
		Flight.RISE:
			visual.play(&"rise", RISE_CLIP, 0.15)


# ---- in the air

func _round_place() -> Vector3:
	return middle + Vector3(cos(_around) * ROUND, HIGH, sin(_around) * ROUND)


func _go_round(delta: float) -> void:
	_around += PACE / ROUND * delta
	_move(global_position + (_round_place() - global_position).limit_length(PACE * 1.5 * delta), delta)
	if _flight_ticks % 60 == 1:
		effects.play_at(&"swing_heavy", global_position, 0.45)
	if _flight_ticks >= _limit and not _has_nobody() and not has_lost_player():
		_fly(Flight.LAND if _has_passed else Flight.PASS)
	elif _flight_ticks >= _limit * 2 and _has_nobody() and side != 0:
		# the fight is over: it comes down and stays there
		_fly(Flight.LAND)


## From one side of the glade to the other, low in the middle, over who it fights.
func _plan_pass() -> void:
	var foe: Vector3 = _foe().global_position
	# it goes on to where it already looks, or else it would turn in the air
	var way: Vector3 = _speed * Vector3(1.0, 0.0, 1.0)
	way = way.normalized() if way.length() > 0.5 else get_facing()
	var toward: Vector3 = (foe - global_position) * Vector3(1.0, 0.0, 1.0)
	if toward.length() > 1.0:
		way = way.slerp(toward.normalized(), 0.6) if way.dot(toward.normalized()) > -0.95 else toward.normalized()
	way = way.normalized()
	_line_from = foe
	_line_way = way
	var over: Vector3 = foe - way * (FIRE_AHEAD * 0.8)
	_curve = [global_position, global_position - way * 4.0 + Vector3.UP * 3.0, over - way * PASS_FROM + Vector3.UP * (LOW + 5.0), over - way * 5.0 + Vector3.UP * LOW,
			over + way * 5.0 + Vector3.UP * LOW, over + way * PASS_FROM + Vector3.UP * HIGH, _round_place() + way * 4.0 + Vector3.UP * 3.0]


func on_the_line(at: Vector3) -> Vector3:
	return _line_from + _line_way * (at - _line_from).dot(_line_way)


func _pass(delta: float) -> void:
	var share: float = float(_flight_ticks) / PASS_TICKS
	_move(_on_curve(share), delta)
	if _flight_ticks == roundi((FIRE_SHARE.x - 0.12) * PASS_TICKS):
		visual.play(&"swoop", 0, 0.25)
	elif _flight_ticks == roundi(FIRE_SHARE.x * PASS_TICKS):
		_fire.start(data.attacks[0], true)
	elif _flight_ticks == roundi(FIRE_SHARE.y * PASS_TICKS):
		_fire.stop()
		visual.play(&"fly", 0, 0.4)
	if _flight_ticks >= PASS_TICKS:
		_has_passed = true
		_around = atan2(global_position.z - middle.z, global_position.x - middle.x)
		_fly(Flight.ROUND)


## Through every point, without corners.
func _on_curve(share: float) -> Vector3:
	var last: int = _curve.size() - 1
	var at: float = clampf(share, 0.0, 0.9999) * last
	var i: int = int(at)
	return _curve[i].cubic_interpolate(_curve[i + 1], _curve[maxi(i - 1, 0)], _curve[mini(i + 2, last)], at - i)


func _plan_landing() -> void:
	var foe: Vector3 = _foe().global_position if not _has_nobody() else middle + get_facing()
	var away: Vector3 = (global_position - foe) * Vector3(1.0, 0.0, 1.0)
	away = away.normalized() if away.length() > 0.5 else -get_facing()
	var spot: Vector3 = foe + away * LAND_AWAY
	spot = floor_under(middle + ((spot - middle) * Vector3(1.0, 0.0, 1.0)).limit_length(ROOM) + Vector3.UP * 3.0)
	_curve = [global_position, spot + away * 2.6 + Vector3.UP * (HIGH * 0.7), spot + away * 0.5 + Vector3.UP * 2.2, spot]


func _land(delta: float) -> void:
	var way: Vector3 = (_foe().global_position - global_position) * Vector3(1.0, 0.0, 1.0)
	global_position = _on_curve(1.0 - pow(1.0 - minf(float(_flight_ticks) / LAND_TICKS, 1.0), 1.5))
	visual.rotation.x = lerpf(visual.rotation.x, 0.0, 4.0 * delta)
	visual.rotation.z = lerpf(visual.rotation.z, 0.0, 4.0 * delta)
	if not _has_nobody():
		_face(way.normalized(), 3.2 * delta)
	if _flight_ticks == LAND_TICKS - TOUCH:
		visual.play(&"land", LAND_CLIP, 0.2)
	elif _flight_ticks == LAND_TICKS:
		effects.quake(global_position, 3.4, data.sound_slam)
		effects.dust(global_position, Vector3.UP, 18)
	elif _flight_ticks >= LAND_TICKS + LAND_CLIP - TOUCH:
		_fly(Flight.NONE)


func _leave(delta: float) -> void:
	if _flight_ticks < LEAVES_AT:
		return
	if _flight_ticks == LEAVES_AT:
		collision_layer = 0
		effects.dust(global_position, Vector3.UP, 18)
		effects.play_at(&"swing_heavy", global_position, 0.45)
	var rise: float = float(_flight_ticks - LEAVES_AT) / (LEAVE_CLIP - LEAVES_AT)
	_speed = get_facing() * 3.0 * rise + Vector3.UP * lerpf(2.5, 7.0, rise)
	global_position += _speed * delta
	if _flight_ticks >= LEAVE_CLIP:
		_around = atan2(global_position.z - middle.z, global_position.x - middle.x)
		_fly(Flight.ROUND)


func _fall(delta: float) -> void:
	_speed += Vector3.DOWN * 16.0 * delta
	_speed.x *= 0.985
	_speed.z *= 0.985
	global_position += _speed * delta
	visual.rotation.x = lerpf(visual.rotation.x, 0.0, 3.0 * delta)
	visual.rotation.z = lerpf(visual.rotation.z, 0.0, 3.0 * delta)
	var above: Vector3 = global_position + Vector3.UP * 2.0
	var ground: Vector3 = floor_under(above) if is_alive() else _bare_floor_under(above)
	if global_position.y > ground.y + 0.1 and _flight_ticks < 240:
		return
	global_position = ground + Vector3.UP * 0.03
	velocity = Vector3(_speed.x, 0.0, _speed.z) * 0.6
	effects.scars.break_at(ground, 2.6)
	effects.quake(ground, 4.5, data.sound_slam)
	effects.dust(ground, Vector3.UP, 26)
	effects.shake(0.5)
	if state == State.DEAD:
		# only now it lies, and the rest is as for the others
		flight = Flight.NONE
		_state_ticks = COLLAPSE_TICKS - 30
		visual.play(&"crash", 30, 0.05)
	else:
		_fly(Flight.LIE)


## Goes there, looks to where it goes, and leans into the turns.
func _move(to: Vector3, delta: float) -> void:
	var speed: Vector3 = (to - global_position) / delta
	_speed = _speed.lerp(speed, 1.0 - exp(-5.0 * delta))
	var before: float = visual.rotation.y
	global_position += _speed * delta
	var flat: Vector3 = Vector3(_speed.x, 0.0, _speed.z)
	if flat.length() > 0.5:
		_face(flat.normalized(), 3.4 * delta)
	var turning: float = angle_difference(before, visual.rotation.y) / delta
	_bank = lerpf(_bank, clampf(turning * 0.42, -0.75, 0.75), 1.0 - exp(-3.0 * delta))
	visual.rotation.z = _bank
	visual.rotation.x = lerpf(visual.rotation.x, clampf(atan2(_speed.y, maxf(flat.length(), 2.0)) * 0.8, -0.7, 0.6), 1.0 - exp(-4.0 * delta))


# ---- on the ground

func _approach(delta: float) -> void:
	var offset: Vector3 = (_foe().global_position - global_position) * Vector3(1.0, 0.0, 1.0)
	if _has_nobody():
		_give_slot_back()
		_brake(delta, 20.0)
		visual.play(&"idle", 0, 0.3)
		return
	if _flight_ticks > _limit or offset.length() > 16.0:
		_fly(Flight.LEAVE)
		return
	var toward: Vector3 = offset.normalized()
	_face(toward, 1.9 * delta)
	var next: AttackData = _choose(offset.length())
	var is_ahead: bool = get_facing().dot(toward) > 0.86
	if next != null and is_ahead and _state_ticks > 24 and _can_see_player() and director.request(self, next.cost):
		_attack = next
		director.note(next)
		_change_state(State.ATTACK)
		return
	var from_middle: Vector3 = (global_position - middle) * Vector3(1.0, 0.0, 1.0)
	if offset.length() > 3.6 and (from_middle.length() < ROOM or from_middle.dot(toward) < 0.0):
		var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(get_facing() * data.speed, 6.0 * delta)
		velocity = Vector3(ground.x, velocity.y, ground.z)
		visual.play(&"walk", 0, 0.25)
	else:
		_brake(delta, 12.0)
		visual.play(&"idle", 0, 0.3)


func _choose(distance: float) -> AttackData:
	return _choose_any(distance)


func _is_ready(attack: AttackData) -> bool:
	# the first one is the fire of the pass
	return attack != data.attacks[0] and super(attack)


func _attack_tick(delta: float) -> void:
	if _attack.animation == BREATH:
		if _state_ticks == _attack.startup_ticks:
			_fire.start(_attack, false)
		elif _state_ticks == _attack.startup_ticks + _attack.active_ticks:
			_fire.stop()
	super(delta)
	if state == State.ATTACK and _attack.animation == GALE and _state_ticks == _attack.startup_ticks + 1:
		effects.play_at(&"swing_heavy", global_position, 0.5)
		for i: int in 5:
			effects.dust(floor_under(global_position + get_facing().rotated(Vector3.UP, (i - 2) * 0.35) * 3.0 + Vector3.UP), get_facing(), 6)


## The breath burns by itself, where it is.
func _strike(attack: AttackData) -> void:
	if attack.animation != BREATH:
		super(attack)


## No marks on the ground: the chest lights up.
func _warn() -> Node3D:
	return null


func _change_state(new_state: State) -> void:
	if _fire != null and new_state != State.ATTACK:
		_fire.stop()
	super(new_state)
	# who gives it a place in a battle does it while it flies
	if state == State.CHASE:
		visual.play(&"idle" if flight == Flight.NONE else &"fly", 0, 0.3)


## The light in the chest comes before the fire, always.
func _warm(delta: float) -> void:
	var wants: float = 0.0
	if is_alive():
		if flight == Flight.PASS and float(_flight_ticks) / PASS_TICKS < FIRE_SHARE.y or flight == Flight.NONE and state == State.ATTACK and _attack.animation == BREATH and _state_ticks < _attack.startup_ticks + _attack.active_ticks:
			wants = 3.2
	_chest.light_energy = lerpf(_chest.light_energy, wants, 1.0 - exp(-4.0 * delta))
	_chest.visible = _chest.light_energy > 0.03
	if _chest.visible:
		_chest.global_position = visual.bone_point(&"neck") + get_facing() * 0.8 + Vector3.DOWN * 0.5


# ---- being hurt

func _on_died() -> void:
	var was_flying: bool = is_flying()
	super()
	velocity = Vector3.ZERO
	if was_flying:
		_fly(Flight.FALL)
		_speed.y = minf(_speed.y, 0.0)
	else:
		flight = Flight.NONE


func _on_hit_taken(hit: Hit) -> void:
	if flight == Flight.NONE:
		super(hit)
		return
	_last_hit = hit
	if hit.source == null:
		hurt_by_player += mini(hit.damage, health.health)
		visual.flash(Color(1.0, 1.0, 1.0, 0.2))
		effects.damage_number(global_position + Vector3.UP * data.height, hit.damage, hit.critical)
	effects.hit_burst(global_position + Vector3.UP * 1.8, hit.direction, hit.critical, false)
	if hit.damage >= health.health or not is_flying() or flight == Flight.FALL:
		return
	_hurt_in_air += hit.damage
	if hit.heavy or _hurt_in_air >= health.max_health * FALLS_AT:
		_fly(Flight.FALL)


## In the air nothing holds it. On the ground it is as the other big ones.
func stun(ticks: int, has_stars: bool = true) -> void:
	if flight == Flight.NONE:
		super(ticks, has_stars)
