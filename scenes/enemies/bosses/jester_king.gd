class_name JesterKing
extends GrandBoss
## The king of the circus. A thief of attention: he bows, is gone, and a laugh tells from where he comes back. His boxes strike him too.
## At half of the health he fills the ring with himself. The false ones are seen in a mirror: the dark leg is on the other side.

signal was_fooled

const SELF: String = "res://scenes/enemies/bosses/jester_king.tscn"
const RED: Color = Color(0.95, 0.24, 0.16)
## Ticks after the first one that counts, in the clips with more than one blow.
const BEATS: Dictionary[StringName, Array] = {&"slash": [0, 32, 66], &"stab": [0, 34], &"spin": [0, 16], &"rush": [0, 40, 80]}
## Each of these blows counts for so many ticks.
const BEAT_TICKS: int = 5
## The leap: when he knows where to fall, when the feet leave the floor and when they come back.
const LEAP_AIM: int = 40
const LEAP_FROM: int = 44
## Gone: how long, when he laughs, and how far behind the hero he comes back.
const LAUGH_BEFORE: int = 26
const BEHIND: float = 2.5
const FOOLED: int = 400
const FOUND: int = 420
const COPIES: int = 3
const RING: float = 6.5
const COPIES_EVERY: int = 840
const COPY_LIFE: int = 960
const FUSE: int = 34
const BLAST: float = 2.7
const HELLO: int = 230
const RUN_FROM: float = 6.5

## The fan: how many daggers in each part, and the angle from the first to the last.
const KNIVES: Array[int] = [5, 7]
const FAN: float = 1.15
## The runs: ticks of each one, and how far behind the hero it ends.
const RUN_TICKS: int = 14
const RUN_PAST: float = 3.2
## The balls: ticks between them, and how many in each part.
const BALL_EVERY: int = 12
const BALLS: Array[int] = [3, 5]
## The cannon: when he leaves, when it comes, when it stops looking, and how fast he flies.
const CANNON_GO: int = 44
const CANNON_COMES: int = 50
const CANNON_LOCKS: int = 112
const FLY_SPEED: float = 30.0
const CRASHED: int = 420

@export var stab: BossAttack

## A false one. It leaves with one blow, and not in silence.
var mother: JesterKing
var copies: Array[JesterKing] = []
## The ring that he does not leave.
var ring: Vector3 = Vector3.ZERO
var ring_size: float = 0.0
## He bows before he fights.
var greets: bool = false

## How the hat and the tails hang now, by bone. The false ones ask.
var hanging: Dictionary[int, Quaternion] = {}

var _hello: int = 0
var _is_gone: bool = false
var _back: Vector3 = Vector3.ZERO
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _until_copies: int = 40
var _age: int = 0
var _fuse: int = -1
var _cannon: JesterCannon
var _land_tick: int = 0


func _ready() -> void:
	super()
	_lift(0.12)
	if is_copy():
		var echo: JesterEcho = JesterEcho.new()
		echo.mother = mother
		visual.skeleton().add_child(echo)
		is_second = true
		is_awake = true
		(visual.skeleton().get_parent() as Node3D).scale.x *= -1.0
	else:
		_hang()
		if greets:
			_hello = HELLO
			is_awake = true


func _body_name() -> StringName:
	return &"jester"


func _clips() -> Dictionary:
	return JesterClips.ALL


func is_copy() -> bool:
	return mother != null


func cannon() -> JesterCannon:
	return _cannon if is_instance_valid(_cannon) else null


func is_gone() -> bool:
	return _is_gone


## The points of the hat and the tails of the coat follow behind.
func _hang() -> void:
	var skeleton: Skeleton3D = visual.skeleton()
	var springs: SpringBoneSimulator3D = SpringBoneSimulator3D.new()
	skeleton.add_child(springs)
	var chains: Array[Array] = [["hatr", 5, 2.2, 0.35], ["hatl", 4, 2.2, 0.35], ["tailr", 2, 1.2, 1.1], ["taill", 2, 1.2, 1.1], ["tailb", 1, 1.2, 1.1]]
	springs.setting_count = chains.size()
	for i: int in chains.size():
		# the first bone of the hat stays with the head
		springs.set_root_bone_name(i, "%s_%d" % [chains[i][0], 1 if i < 2 else 0])
		springs.set_end_bone_name(i, "%s_%d" % [chains[i][0], chains[i][1]])
		springs.set_extend_end_bone(i, true)
		springs.set_end_bone_length(i, 0.2)
		springs.set_stiffness(i, chains[i][2])
		springs.set_drag(i, 0.35)
		springs.set_gravity(i, chains[i][3])
		for bone: int in range(1 if i < 2 else 0, int(chains[i][1]) + 1):
			hanging[skeleton.find_bone("%s_%d" % [chains[i][0], bone])] = Quaternion.IDENTITY
	springs.modification_processed.connect(func() -> void:
		if not copies.is_empty():
			for bone: int in hanging:
				hanging[bone] = skeleton.get_bone_pose_rotation(bone))


func cry(sound: StringName, where: Vector3, db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.stream = load("res://assets/audio/circus/%s.wav" % sound)
	voice.bus = &"SFX"
	voice.unit_size = 10.0
	voice.max_distance = 70.0
	voice.volume_db = db
	voice.pitch_scale = pitch * randf_range(0.97, 1.03)
	effects.add_child(voice)
	voice.global_position = where
	voice.finished.connect(voice.queue_free)
	voice.play()
	return voice


func _physics_process(delta: float) -> void:
	if not HitStop.is_active() and is_copy() and is_alive():
		_age += 1
		if _age > COPY_LIFE or not is_instance_valid(mother) or not mother.is_alive():
			vanish_for_good()
			return
		if _fuse >= 0:
			_fuse -= 1
			_burn(delta)
			return
	super(delta)
	if is_alive():
		_keep_in_ring()


## Nothing takes him out of it: neither his feet, nor a blow of his, nor a shove of the hero.
func _keep_in_ring() -> void:
	var off: Vector3 = Vector3(global_position.x - ring.x, 0.0, global_position.z - ring.z)
	if ring_size > 0.0 and off.length() > ring_size:
		var edge: Vector3 = ring + off.limit_length(ring_size)
		global_position = Vector3(edge.x, global_position.y, edge.z)


# --- between blows -----------------------------------------------------------

func _approach(delta: float) -> void:
	if _hello > 0:
		if _hello == HELLO:
			_once(&"hello", 0, 0.0)
			hurtbox.invulnerable = true
			cry(&"giggle", global_position + Vector3.UP * 2.0, 2.0)
		_hello -= 1
		_face(_toward(), turn_rate * 0.5 * delta)
		_brake(delta, 12.0)
		if _hello == 0:
			hurtbox.invulnerable = false
			rests = 24
			_loop(&"idle", 0.3)
		return
	if is_second and not is_copy():
		if copies.is_empty():
			_until_copies -= 1
			if _until_copies <= 0 and not player.is_dead() and not has_lost_player():
				_fill_the_ring()
				return
	super(delta)


## Far away he runs.
func _wander(distance: float, toward: Vector3, delta: float) -> void:
	var is_running: bool = visual.current_clip() == "run"
	if distance > (RUN_FROM - 2.0 if is_running else RUN_FROM) and get_facing().angle_to(toward) < 1.2:
		var made_for: float = _book[&"run"]["speed"]
		var goal: Vector3 = get_facing() * made_for * 0.8
		var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(goal, 14.0 * delta)
		velocity = Vector3(ground.x, velocity.y, ground.z)
		_loop(&"run", 0.25, clampf(_real_speed / made_for, 0.6, 1.0))
	else:
		super(distance, toward, delta)


func _allows(one: BossAttack) -> bool:
	if is_copy() or not copies.is_empty():
		# Among the false ones he does what they do.
		return one.kind in [&"slash", &"leap", &"throw"]
	return one.kind != &"box" or get_tree().get_nodes_in_group(&"boxes").is_empty()


# --- blows -------------------------------------------------------------------

func _warn() -> Node3D:
	match kind():
		&"slash", &"stab", &"spin":
			return effects.ground_warning(self, _attack.radius, _attack.arc_deg, _attack.startup_ticks)
	return null


func strike_with(attack: BossAttack) -> void:
	super(attack)
	_from = global_position
	_to = global_position


func _moment(t: int, first: int) -> void:
	var tick: int = t - first
	match kind():
		&"slash", &"stab", &"spin":
			var beats: Array = BEATS[kind()]
			for i: int in beats.size():
				if tick == beats[i] - Sounds.lead_ticks(data.sound_swing):
					effects.play_at(data.sound_swing, global_position, 1.15 + 0.08 * i)
				if tick == beats[i]:
					_struck.clear()
					effects.slash(global_position + Vector3.UP * (0.5 if kind() == &"spin" else 0.25), get_facing(), _attack.radius, _attack.arc_deg, i % 2 == 0, i == beats.size() - 1, RED, 0.7)
		&"leap":
			if t == LEAP_AIM:
				_to = _inside(effects.ground(player.global_position + Vector3.UP * 0.4) - _toward() * 0.7)
				if _flat_between(_from, _to) > _attack.reach:
					_to = global_position + _toward() * _attack.reach
			if t == LEAP_FROM:
				_from = global_position
				effects.dust(global_position, -get_facing(), 12)
				cry(&"giggle", global_position + Vector3.UP * 2.0, -3.0, 1.25)
			if tick == 0:
				effects.quake(global_position, _attack.radius, data.sound_slam, Color(0.72, 0.42, 0.30))
				effects.shake(0.22)
		&"throw":
			if t == 30:
				effects.play_at(data.sound_windup, global_position, 1.3)
			if tick == 0:
				_throw_fan()
		&"rush":
			if t == 6:
				cry(&"giggle", global_position + Vector3.UP * 2.0, 0.0, 1.35)
			if tick in BEATS[&"rush"]:
				_begin_run()
		&"juggle":
			if t == 10:
				cry(&"music_box", global_position + Vector3.UP, -6.0, 2.0)
			if tick >= 0 and tick % BALL_EVERY == 0 and tick / BALL_EVERY < BALLS[int(is_second)]:
				_throw_ball(tick / BALL_EVERY)
		&"cannon":
			_cannon_moment(t, tick)
		&"vanish":
			if tick == 0:
				_go()
			elif tick == _attack.recovery_ticks - LAUGH_BEFORE:
				_back = _behind(player)
				cry(&"giggle", _back + Vector3.UP * 1.8, 6.0, 1.1)
		&"box":
			if tick == 0:
				_put_box(_inside(global_position + get_facing() * 1.5), false)
				if is_second:
					var turn: float = randf() * TAU
					for i: int in 2:
						_put_box(_inside(player.global_position + Vector3.FORWARD.rotated(Vector3.UP, turn + PI * i) * 3.6), true)
			elif tick == 40:
				cry(&"giggle", global_position + Vector3.UP * 2.0, 0.0, 1.15)


## All of them leave at once. Whoever stands between two is not touched.
func _throw_fan() -> void:
	var count: int = KNIVES[int(is_second)]
	cry(&"knife", global_position + Vector3.UP * 1.4, 3.0)
	for i: int in count:
		var knife: JesterKnife = JesterKnife.new()
		var way: Vector3 = get_facing().rotated(Vector3.UP, FAN * (float(i) / (count - 1) - 0.5))
		knife.setup(self, damage_of(_attack), way, is_second and not is_copy())
		knife.position = global_position + Vector3.UP * JesterKnife.HIGH + way * 0.9
		litter.add_child(knife)


## Through the hero and out on the other side.
func _begin_run() -> void:
	_struck.clear()
	var way: Vector3 = _toward()
	visual.rotation.y = ViewMath.facing_yaw(way)
	_from = global_position
	_to = _inside(global_position + way * clampf(_far_from(player) + RUN_PAST, 5.0, 11.0))
	collision_layer = 0
	JesterPuff.at(effects, global_position + Vector3.UP * 0.9, 14, 3.0)
	effects.play_at(data.sound_swing, global_position, 1.3)
	effects.shade(visual, RED, 0.24)


## The first one falls where he is, the others around the place to which he goes.
func _throw_ball(which: int) -> void:
	var ball: JesterBomb = JesterBomb.new()
	var goal: Vector3 = player.global_position
	if which > 0:
		var going: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z) * 0.5
		goal += going.limit_length(3.0) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.8, 2.6)
	ball.setup(self, damage_of(_attack), global_position + Vector3.UP * 2.3, effects.ground(_inside(goal) + Vector3.UP * 0.5))
	litter.add_child(ball)
	cry(&"pop", global_position + Vector3.UP * 2.2, 0.0, 1.0 + 0.12 * which)


func _cannon_moment(t: int, tick: int) -> void:
	if t == CANNON_GO:
		_go()
		cry(&"giggle", global_position + Vector3.UP * 2.0, 0.0, 1.2)
		global_position = _far_side()
		_was = global_position
		reset_physics_interpolation()
	elif t == CANNON_COMES:
		_cannon = JesterCannon.new()
		_cannon.setup(player, effects)
		_cannon.position = effects.ground(global_position + Vector3.UP * 0.5)
		litter.add_child(_cannon)
		JesterPuff.at(effects, global_position + Vector3.UP, 30, 4.0)
		cry(&"clunk", global_position, 3.0, 0.8)
		cry(&"drum", global_position + Vector3.UP, 5.0)
	elif t == CANNON_LOCKS and is_instance_valid(_cannon):
		_cannon.is_locked = true
		cry(&"creak", global_position, 3.0, 1.9)
	elif tick == 0:
		_shoot_himself()
	elif tick > 0 and tick == _land_tick:
		# nobody catches him
		effects.quake(global_position, 2.0, data.sound_slam, Color(0.72, 0.42, 0.30))
		effects.shake(0.3)
		cry(&"clunk", global_position, 2.0, 0.7)
		visual.rotation.y += PI
		velocity = Vector3.ZERO
		_kneel(CRASHED)


func _shoot_himself() -> void:
	var way: Vector3 = _toward()
	if is_instance_valid(_cannon):
		way = _cannon.way()
		_cannon.fire()
	_show_again()
	collision_layer = 0
	hurtbox.invulnerable = false
	_struck.clear()
	visual.rotation.y = ViewMath.facing_yaw(way)
	_loop(&"fly", 0.0)
	_from = global_position + way * 1.2
	_to = _from + way * _way_across(_from, way)
	global_position = _from
	_was = _from
	reset_physics_interpolation()
	_land_tick = clampi(roundi(_flat_between(_from, _to) / FLY_SPEED * 60.0), 8, _attack.active_ticks - 1)
	cry(&"boom", global_position + Vector3.UP, 5.0)
	effects.shake(0.25)


## The place of the ring that is the farthest from the hero.
func _far_side() -> Vector3:
	var middle: Vector3 = ring if ring_size > 0.0 else player.global_position
	var out: Vector3 = middle - player.global_position
	out.y = 0.0
	if out.length() < 0.5:
		out = global_position - player.global_position
		out.y = 0.0
	if out.length() < 0.5:
		out = Vector3.BACK
	return effects.ground(middle + out.normalized() * (ring_size - 0.6 if ring_size > 0.0 else 9.0) + Vector3.UP) + Vector3.UP * 0.05


## From there to the other side of the ring.
func _way_across(from: Vector3, way: Vector3) -> float:
	if ring_size <= 0.0:
		return 17.0
	var off: Vector3 = Vector3(from.x - ring.x, 0.0, from.z - ring.z)
	var along: float = off.dot(way)
	return maxf(-along + sqrt(maxf(along * along - off.length_squared() + ring_size * ring_size, 0.0)), 2.0)


func _put_box(where: Vector3, falls: bool) -> void:
	var box: JesterBox = JesterBox.new()
	box.setup(self, damage_of(_attack), falls)
	box.position = effects.ground(where + Vector3.UP * 0.5)
	box.rotation.y = randf() * TAU
	litter.add_child(box)


func _travel(t: int, first: int, delta: float) -> void:
	var one: StringName = kind()
	if one == &"leap":
		if t > LEAP_FROM and t <= first:
			var step: Vector3 = (_to - _from) * 60.0 / (first - LEAP_FROM)
			velocity = Vector3(step.x, velocity.y, step.z)
		else:
			_brake(delta, 90.0)
		return
	if one == &"rush":
		for beat: int in BEATS[one]:
			if t - first >= beat and t - first < beat + RUN_TICKS:
				var run: Vector3 = (_to - _from) * 60.0 / RUN_TICKS
				velocity = Vector3(run.x, velocity.y, run.z)
				return
		_brake(delta, 120.0)
		return
	if one == &"cannon":
		if t > first and t - first <= _land_tick:
			var flight: Vector3 = (_to - _from) * 60.0 / _land_tick
			velocity = Vector3(flight.x, velocity.y, flight.z)
		else:
			_brake(delta, 120.0)
		return
	var path: Array = _book[_attack.animation]["path"]
	if path.is_empty() or t < 1 or t > path.size():
		_brake(delta, 30.0)
		return
	# The feet of the clip carry him, and a little more when the hero is out of reach.
	var pace: float = float(path[t - 1]) * 60.0
	if t > first - 16 and t < first + _attack.active_ticks and _far_from(player) > 2.2:
		pace = maxf(pace, 3.4)
	elif pace > 0.0 and _far_from(player) < 1.5:
		pace = 0.0
	var step: Vector3 = get_facing() * pace
	velocity = Vector3(step.x, velocity.y, step.z)


func _hurt_around(tick: int) -> void:
	match kind():
		&"slash", &"stab", &"spin":
			for beat: int in BEATS[kind()]:
				if tick >= beat and tick < beat + BEAT_TICKS:
					for victim: Hurtbox in _find(global_position, _attack.radius, _attack.arc_deg):
						_wound(victim, _away(global_position, victim))
				elif tick > beat + BEAT_TICKS and tick < beat + 24:
					# He turns again before the next one.
					_face(_toward(), turn_rate * 0.5 / 60.0)
		&"rush":
			for beat: int in BEATS[&"rush"]:
				if tick >= beat and tick <= beat + RUN_TICKS:
					for victim: Hurtbox in _find(global_position, _attack.radius):
						_wound(victim, _away(_from, victim))
				elif tick > beat + RUN_TICKS + 4 and tick < beat + 40:
					_face(_toward(), 0.12)
		&"leap", &"cannon":
			for victim: Hurtbox in _find(global_position, _attack.radius):
				_wound(victim, _away(global_position, victim))


func _after_blow() -> void:
	if _is_gone:
		_come_back()
		return
	super()


# --- here and gone -----------------------------------------------------------

func _go() -> void:
	_is_gone = true
	JesterPuff.at(effects, global_position + Vector3.UP * 1.2, 46, 4.5)
	cry(&"poof", global_position + Vector3.UP, 2.0)
	visual.hide()
	hurtbox.invulnerable = true
	collision_layer = 0
	remove_from_group(&"enemies")


## The last place is taken again, so that he is always behind, however the hero ran.
func _come_back() -> void:
	global_position = _behind(player)
	_was = global_position
	velocity = Vector3.ZERO
	visual.rotation.y = ViewMath.facing_yaw(_toward())
	reset_physics_interpolation()
	strike_with(stab)
	JesterPuff.at(effects, global_position + Vector3.UP * 1.2, 30, 3.5)
	cry(&"poof", global_position + Vector3.UP, 0.0, 1.15)


func _show_again() -> void:
	if _is_gone:
		_is_gone = false
		visual.show()
		collision_layer = _body_layer
		add_to_group(&"enemies")


func _behind(who: Player) -> Vector3:
	return _spot_for(who.global_position, atan2(who.get_facing().x, who.get_facing().z), BEHIND)


## From the middle to that side, where the walls and the ring allow.
func _spot_for(middle: Vector3, turn: float, far: float) -> Vector3:
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn)
	var free: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle + Vector3.UP, middle + Vector3.UP + way * (far + 0.8), HitQuery.WORLD_MASK))
	if not free.is_empty():
		far = maxf(middle.distance_to(free["position"]) - 1.4, 1.2)
	return effects.ground(_inside(middle + way * far) + Vector3.UP) + Vector3.UP * 0.05


func _inside(where: Vector3) -> Vector3:
	if ring_size <= 0.0:
		return where
	var out: Vector3 = Vector3(where.x - ring.x, 0.0, where.z - ring.z).limit_length(ring_size)
	return Vector3(ring.x + out.x, where.y, ring.z + out.z)


static func _flat_between(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- struck ------------------------------------------------------------------

func _change_state(new_state: State) -> void:
	if is_copy() and new_state in [State.ROAR, State.HURT]:
		return
	if state == State.DEAD:
		return
	_show_again()
	if state == State.ATTACK and kind() in [&"rush", &"cannon"]:
		collision_layer = _body_layer
	super(new_state)
	match state:
		State.ATTACK:
			if kind() == &"vanish":
				# The bow keeps its own pace: he is not there for the rest of the blow.
				_once(&"bow", 0, 0.14)
			elif kind() == &"cannon":
				_land_tick = 0
				_once(&"bow", 0, 0.14)
		State.ROAR:
			break_copies()
			clean()
			_once(&"laugh", 0, 0.16)
		State.HURT:
			if _hurt_ticks >= 120:
				_loop(&"broken", 0.16)


## His own trick caught him.
func fool() -> void:
	if is_copy():
		vanish_for_good()
		return
	if state in [State.ROAR, State.DEAD]:
		return
	_kneel(FOOLED)
	was_fooled.emit()


func _kneel(ticks: int) -> void:
	stun(ticks, false)
	effects.dizzy(self, 1.95, _hurt_ticks / 60.0)


func _on_hit_taken(hit: Hit) -> void:
	if is_copy():
		light()
		return
	super(hit)
	if hit.damage < health.health and not copies.is_empty() and state not in [State.ROAR, State.DEAD]:
		# The real one was found.
		break_copies()
		_kneel(FOUND)
		was_fooled.emit()


# --- the second part ---------------------------------------------------------

func _roar_tick(delta: float) -> void:
	_brake(delta, 12.0)
	if _state_ticks == 14:
		cry(&"giggle", global_position + Vector3.UP * 2.0, 8.0, 0.8)
	if _state_ticks == 46:
		JesterPuff.at(effects, global_position + Vector3.UP * 1.4, 90, 8.0)
		effects.quake(global_position, 1.6, data.sound_slam, RED)
		effects.shake(0.3)
	if _state_ticks >= int(_book[&"laugh"]["ticks"]):
		is_second = true
		_recent.clear()
		_cooldowns.clear()
		rests = 30
		_until_copies = 10
		changed_part.emit()
		_change_state(State.CHASE)


## Four of him around the hero. Each one leaps in its turn.
func _fill_the_ring() -> void:
	_until_copies = COPIES_EVERY
	var count: int = COPIES + 1
	var middle: Vector3 = effects.ground(player.global_position + Vector3.UP * 0.4)
	# never one of them between the eye and the hero
	var eye: Vector3 = get_viewport().get_camera_3d().global_position - middle
	var turn: float = atan2(-eye.x, -eye.z) + PI / count + randf_range(-0.25, 0.25)
	var mine: int = randi() % count
	var order: Array = range(count)
	order.shuffle()
	JesterPuff.at(effects, global_position + Vector3.UP * 1.2, 40, 4.5)
	for i: int in count:
		var spot: Vector3 = _spot_for(middle, turn + TAU * i / count, RING)
		var who: JesterKing = self
		if i != mine:
			who = (load(SELF) as PackedScene).instantiate()
			who.mother = self
			who.is_minion = true
			who.foes = foes
			who.ring = ring
			who.ring_size = ring_size
			who.setup(player, director, effects, 0.0001, damage_mult * 0.6)
			who.position = (get_parent() as Node3D).to_local(spot)
			add_sibling(who)
			copies.append(who)
		else:
			global_position = spot
			_was = spot
			reset_physics_interpolation()
		who.visual.rotation.y = ViewMath.facing_yaw((middle - spot).normalized())
		who.velocity = Vector3.ZERO
		who.rests = 70 + 62 * int(order[i])
		JesterPuff.at(effects, spot + Vector3.UP * 1.2, 22, 3.0)
		who._loop(&"idle", 0.0)
	cry(&"poof", middle + Vector3.UP, 4.0)
	cry(&"giggle", middle + Vector3.UP * 5.0, 3.0, 0.9)


func break_copies() -> void:
	# each one takes itself out of the list
	for copy: JesterKing in copies.duplicate():
		copy.vanish_for_good()
	_until_copies = COPIES_EVERY


## A false one that was struck laughs, swells and bursts: whoever struck it has this long to leave.
func light() -> void:
	if _fuse >= 0 or not is_alive():
		return
	_end_blow()
	director.release(self)
	velocity = Vector3.ZERO
	hurtbox.set_deferred(&"monitorable", false)
	_fuse = FUSE
	_once(&"laugh", 120, 0.08)
	cry(&"giggle", global_position + Vector3.UP * 2.0, 2.0, 1.5)


func _burn(_delta: float) -> void:
	var fear: float = 1.0 - float(_fuse) / FUSE
	visual.scale = Vector3.ONE * (1.0 + 0.16 * fear + 0.03 * sin(_fuse * 2.0))
	if _fuse > 0:
		return
	effects.quake(global_position, BLAST * 0.7, data.sound_slam, RED)
	for foe: Player in _living():
		if _far_from(foe) < BLAST + foe.hurtbox.body_radius:
			foe.hurtbox.take(Hit.new(damage_of(stab), _away(global_position, foe), 7.0, false))
	vanish_for_good()


func vanish_for_good() -> void:
	if state == State.DEAD:
		return
	_end_blow()
	if is_instance_valid(mother):
		mother.copies.erase(self)
	state = State.DEAD
	remove_from_group(&"enemies")
	director.release(self)
	JesterPuff.at(effects, global_position + Vector3.UP * 1.2, 40, 5.0)
	cry(&"poof", global_position + Vector3.UP, 0.0, 1.1)
	queue_free()


func _on_died() -> void:
	if is_copy():
		# The blow that breaks it only lights it.
		light()
		return
	_show_again()
	break_copies()
	super()


## On his back, a last laugh that does not end well, and then only the smoke.
func _dead_tick(delta: float) -> void:
	_brake(delta, 12.0)
	velocity += get_gravity() * delta
	move_and_slide()
	if _state_ticks == 130:
		cry(&"giggle", global_position + Vector3.UP * 0.5, 0.0, 0.55)
	if _state_ticks == 270:
		JesterPuff.at(effects, global_position + Vector3.UP * 0.5, 120, 5.0)
		cry(&"poof", global_position, 4.0, 0.8)
		visual.hide()
	if _state_ticks >= 330:
		queue_free()
