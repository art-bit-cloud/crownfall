class_name WaxBishop
extends GrandBoss
## Bispo de Cera. Slow and tall: the bell announces, the wax holds the feet, the long arms do the rest. The candles of the mitre are his
## health. At half of it he falls on his knees in his own wax and fights from there, with hands that come out of the floor.

const STAFF: PackedScene = preload("res://assets/models/bosses/staff.glb")
const BELL: PackedScene = preload("res://assets/models/bosses/bell.glb")
const CANDLE: PackedScene = preload("res://scenes/enemies/bosses/wax_candle.tscn")
const ROPE: float = 0.33
const SWING_LIMIT: float = 0.8
const RINGS: Array[int] = [14, 36, 58]
const ERUPTS: int = 46
const POOL_RADIUS: float = 2.1
const MOST_POOLS: int = 7
const LAKE_RADIUS: float = 3.6
const SINKS: float = 0.42
const CANDLES: int = 3
const HEAL_EVERY: int = 30
## Share of the health that each lit candle gives back each time.
const HEAL_SHARE: float = 0.0035
const PULL_AT: Dictionary[StringName, int] = {&"grab": 102, &"low_grab": 92}
const SLAM_AHEAD: float = 2.3

var lit: int = 11

var _flames: Array[WickFlame] = []
var _crown: OmniLight3D = OmniLight3D.new()
var _bell: Node3D
var _hook: Node3D = Node3D.new()
var _weight: Vector3 = Vector3.ZERO
var _weight_speed: Vector3 = Vector3.ZERO
var _arm: WaxArm = WaxArm.new()
var _caught: Player
var _lake: WaxPool
var _candles: Array[WaxCandle] = []


func _ready() -> void:
	super()
	var staff: Node3D = _arm_with(STAFF)
	_hook.position = BossClips.BELL
	staff.add_child(_hook)
	_bell = BELL.instantiate()
	_bell.top_level = true
	_hook.add_child(_bell)
	Ink.draw(_bell)
	for wick: Array in BossClips.WICKS:
		var flame: WickFlame = WickFlame.new(0.21)
		var holder: Node3D = Node3D.new()
		visual.attach(String(wick[0]), holder)
		holder.transform = Transform3D(visual.skeleton().get_bone_global_rest(visual.skeleton().find_bone(wick[0])).basis.inverse(), Vector3.ZERO)
		flame.position = wick[1]
		holder.add_child(flame)
		_flames.append(flame)
	_crown.light_color = Color(1.0, 0.60, 0.27)
	_crown.omni_range = 6.0
	_crown.light_energy = 2.2
	add_child(_crown)
	_arm.from = func() -> Vector3: return visual.bone_point(&"hand_l")
	add_child(_arm)
	_count_candles()


func _body_name() -> StringName:
	return &"bishop"


func _idle() -> StringName:
	return &"low_idle" if is_second else &"idle"


## On his knees nothing throws him off, and there is no clip for that.
func _may_stagger() -> bool:
	return not is_second


func _process(delta: float) -> void:
	_crown.global_position = visual.bone_point(&"head") + Vector3.UP * 0.75 + get_facing() * 0.2
	_crown.light_energy = (0.25 + 0.95 * lit / _flames.size()) * (0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.013)) if state != State.DEAD else 0.0
	_swing(delta)


## The bell is a weight on a short rope: it stays behind when the staff goes.
func _swing(delta: float) -> void:
	var anchor: Vector3 = _hook.global_position
	if _weight.distance_to(anchor) > 3.0:
		_weight = anchor + Vector3.DOWN * ROPE
		_weight_speed = Vector3.ZERO
	var before: Vector3 = _weight
	_weight_speed = (_weight_speed + Vector3.DOWN * 9.8 * delta) * exp(-1.1 * delta)
	_weight += _weight_speed * delta
	var hang: Vector3 = (_weight - anchor).normalized()
	var off: float = hang.angle_to(Vector3.DOWN)
	if off > SWING_LIMIT:
		hang = Vector3.DOWN.slerp(hang, SWING_LIMIT / off)
	_weight = anchor + hang * ROPE
	if delta > 0.0001:
		_weight_speed = ((_weight - before) / delta).limit_length(6.0)
	var ahead: Vector3 = get_facing()
	var side: Vector3 = ahead.cross(-hang).normalized()
	_bell.global_transform = Transform3D(Basis(side, -hang, side.cross(-hang)), anchor)


func ring(pitch: float = 1.0) -> void:
	chime(&"bell", _bell.global_position, pitch)
	_weight_speed += get_facing().cross(Vector3.UP) * (3.2 if _weight_speed.dot(get_facing().cross(Vector3.UP)) >= 0.0 else -3.2)


func pool(where: Vector3, radius: float, hot: int) -> WaxPool:
	var pools: Array[Node] = litter.get_children().filter(func(one: Node) -> bool: return one is WaxPool and not (one as WaxPool).is_lake and not one.is_queued_for_deletion())
	if pools.size() >= MOST_POOLS:
		pools[0].queue_free()
	var one: WaxPool = WaxPool.new()
	one.setup(self, radius, hot, roundi(16.0 * damage_mult))
	one.position = effects.ground(where + Vector3.UP * 0.4)
	litter.add_child(one)
	return one


# --- blows -------------------------------------------------------------------

func _allows(one: BossAttack) -> bool:
	return one.kind != &"pray" or (health.health < health.max_health * 0.85 and _burning() == 0)


func strike_with(attack: BossAttack) -> void:
	# The bell always speaks before the blow.
	if attack.animation not in [&"toll", &"low_toll"]:
		ring(1.12)
	super(attack)


func _warn() -> Node3D:
	var ticks: int = _attack.startup_ticks
	match kind_of(_attack):
		&"slam":
			var mark: Node3D = effects.ground_warning(self, _attack.radius, 360.0, ticks)
			mark.position += Vector3.FORWARD * SLAM_AHEAD
			return mark
		&"sweep", &"crown":
			return effects.ground_warning(self, _attack.radius, _attack.arc_deg, ticks)
		&"grab":
			return effects.lane_warning(self, _attack.reach, _attack.radius * 2.0, ticks)
	return null


static func kind_of(attack: AttackData) -> StringName:
	return (attack as BossAttack).kind


func _moment(t: int, first: int) -> void:
	var tick: int = t - first
	match kind_of(_attack):
		&"slam":
			if tick == 0:
				var where: Vector3 = effects.ground(global_position + get_facing() * SLAM_AHEAD + Vector3.UP * 0.4)
				effects.quake(where, _attack.radius, data.sound_slam, Color(0.85, 0.66, 0.40))
				chime(&"wax", where)
				pool(where, POOL_RADIUS, 150)
		&"sweep":
			if tick == -Sounds.lead_ticks(data.sound_swing):
				effects.play_at(data.sound_swing, global_position)
		&"toll":
			if RINGS.has(tick):
				ring(1.0 - RINGS.find(tick) * 0.05)
				for foe: Player in _living():
					_erupt(foe.global_position + foe.velocity * 0.35)
		&"hands":
			if RINGS.has(tick):
				ring(0.86)
				for foe: Player in _living():
					_raise(foe.global_position + foe.velocity * 0.3, 1.55)
		&"wave":
			if tick in [0, 40]:
				ring(0.72)
				effects.quake(global_position, 2.0, data.sound_slam, Color(0.85, 0.66, 0.40))
				var wave: WaxWave = WaxWave.new()
				wave.setup(self, damage_of(_attack), 1.6)
				wave.position = effects.ground(global_position + Vector3.UP * 0.4)
				litter.add_child(wave)
		&"crown":
			if tick == 0:
				ring(0.8)
				for i: int in 9:
					var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0)
					_raise(global_position + way * (_attack.radius - 0.8), 0.85, 1, 0)
		&"pray":
			if tick == -30:
				ring(0.9)
				_light_candles()
			if tick >= 0 and tick < _attack.active_ticks:
				if _burning() == 0:
					# Without a candle there is no prayer: he loses his footing.
					effects.shake(0.2)
					stun(260)
				elif tick % HEAL_EVERY == 0:
					health.heal(roundi(health.max_health * HEAL_SHARE * _burning()))
			elif tick == _attack.active_ticks:
				_put_out()
		&"grab":
			_reach(tick)


func _erupt(where: Vector3) -> void:
	var spot: Vector3 = effects.ground(where + Vector3.UP * 0.4)
	var mark: Node3D = effects.spot_warning(spot, POOL_RADIUS, ERUPTS)
	var tween: Tween = litter.create_tween()
	tween.tween_interval(ERUPTS / 60.0)
	mark.reparent(litter)
	var attack: AttackData = _attack
	tween.tween_callback(func() -> void:
		if not is_instance_valid(mark) or mark.is_queued_for_deletion():
			return
		mark.queue_free()
		chime(&"wax", spot)
		effects.quake(spot, 1.2, &"", Color(0.85, 0.66, 0.40))
		for victim: Hurtbox in _find(spot, POOL_RADIUS * 0.95):
			victim.take(Hit.new(damage_of(attack), _away(spot, victim), 2.0, false))
		pool(spot, POOL_RADIUS, 200))


func _raise(where: Vector3, radius: float, wait: int = 50, damage: int = -1) -> void:
	var hand: WaxHand = WaxHand.new()
	hand.setup(self, wait, radius, damage_of(_attack) if damage < 0 else damage, radius > 1.0)
	hand.position = effects.ground(where + Vector3.UP * 0.4)
	litter.add_child(hand)


## The arm leaves, closes on whoever it finds and holds. It pulls only later: a dodge in the meantime gets out.
func _reach(tick: int) -> void:
	var ahead: Vector3 = get_facing()
	if tick == 0:
		chime(&"wax", global_position + Vector3.UP * 1.6, 1.3)
	if tick < 0:
		return
	var pulls: int = PULL_AT[_attack.animation] - _attack.startup_ticks
	if tick < _attack.active_ticks and _caught == null:
		var reach: float = _attack.reach * minf((tick + 1.0) / 9.0, 1.0)
		_arm.point = global_position + ahead * reach + Vector3.UP * 1.1
		_arm.out = 1.0
		var best: Hurtbox = null
		for victim: Hurtbox in _find(global_position, reach):
			var offset: Vector3 = victim.global_position - global_position
			offset.y = 0.0
			var along: float = offset.dot(ahead)
			if along > 0.3 and (offset - ahead * along).length() < _attack.radius + victim.body_radius and (best == null or along < (best.global_position - global_position).dot(ahead)):
				best = victim
		if best != null and best.take(Hit.new(damage_of(_attack, 0.3), -ahead, 0.0, false)):
			_caught = best.owner as Player
			effects.shake(0.15)
	elif _caught != null:
		if not is_instance_valid(_caught) or _caught.is_dead() or _caught.state == Player.State.DODGE:
			_caught = null
			return
		_arm.point = _caught.global_position + Vector3.UP * 1.1
		if tick < pulls:
			_caught.hold_feet(0.0, 3)
		else:
			# The speed that the fallen one loses exactly at the feet of the bishop.
			var way: Vector3 = _away(global_position, _caught)
			var speed: float = sqrt(2.0 * _caught.acceleration * Player.KNOCKDOWN_GRIP * maxf(_far_from(_caught) - 2.2, 0.0))
			_caught.hurtbox.take(Hit.new(damage_of(_attack, 0.7), -way, speed, true))
			_caught = null
			_arm.out = 0.98
	elif _arm.out > 0.0:
		_arm.out = maxf(_arm.out - (0.012 if tick < pulls else 0.05), 0.0)


func _hurt_around(tick: int) -> void:
	match kind_of(_attack):
		&"slam":
			var where: Vector3 = global_position + get_facing() * SLAM_AHEAD
			for victim: Hurtbox in _find(where, _attack.radius):
				_wound(victim, _away(global_position, victim))
		&"sweep":
			for victim: Hurtbox in _find(global_position, _attack.radius, _attack.arc_deg):
				_wound(victim, _away(global_position, victim))
		&"crown":
			if tick < 8:
				for victim: Hurtbox in _find(global_position, _attack.radius):
					_wound(victim, _away(global_position, victim))


func _end_blow() -> void:
	super()
	_caught = null
	_arm.out = 0.0
	_put_out()


# --- candles -----------------------------------------------------------------

func _light_candles() -> void:
	var turn: float = randf() * TAU
	for i: int in CANDLES:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / CANDLES)
		var spot: Vector3 = global_position + way * 5.0
		if not HitQuery.is_clear(get_world_3d().direct_space_state, global_position, spot):
			spot = global_position + way * 3.0
		var candle: WaxCandle = CANDLE.instantiate()
		candle.setup(player, director, effects, health_mult, damage_mult)
		candle.bishop = self
		candle.is_minion = true
		candle.position = effects.ground(spot + Vector3.UP * 0.4)
		litter.add_child(candle)
		_candles.append(candle)


func _burning() -> int:
	return _candles.filter(func(one: Variant) -> bool: return is_instance_valid(one) and (one as WaxCandle).is_alive()).size()


func _put_out() -> void:
	for candle: WaxCandle in _candles:
		if is_instance_valid(candle) and candle.is_alive():
			candle.perish()
	_candles.clear()


func _count_candles() -> void:
	lit = ceili(_flames.size() * float(health.health) / health.max_health)
	for i: int in _flames.size():
		_flames[i].light(i < lit)


func _on_health_changed(now: int, maximum: int) -> void:
	super(now, maximum)
	if not _flames.is_empty():
		_count_candles()


# --- the fall and the end ----------------------------------------------------

func _change_state(new_state: State) -> void:
	super(new_state)
	if state == State.ROAR:
		clean()
		_once(&"fall", 0, 0.2)
		effects.play_at(&"king_enrage", global_position)
		ring(0.7)


func _roar_tick(delta: float) -> void:
	_brake(delta, 12.0)
	var length: int = _book[&"fall"]["ticks"]
	if _state_ticks == 66:
		effects.quake(global_position + get_facing() * 0.6, 2.2, data.sound_slam, Color(0.85, 0.66, 0.40))
		chime(&"wax", global_position, 0.7)
		_lake = WaxPool.new()
		_lake.setup(self, LAKE_RADIUS, 0, 0, true)
		_lake.position = effects.ground(global_position + Vector3.UP * 0.4)
		litter.add_child(_lake)
	if _state_ticks > 66:
		visual.position.y = -SINKS * smoothstep(66.0, float(length), float(_state_ticks))
	if _state_ticks >= length:
		is_second = true
		visual.position.y = -SINKS
		_recent.clear()
		_cooldowns.clear()
		rests = 24
		changed_part.emit()
		_change_state(State.CHASE)
		visual.position.y = -SINKS


## He does not leave the place where he knelt.
func _wander(distance: float, toward: Vector3, delta: float) -> void:
	if is_second:
		visual.position.y = -SINKS
		_brake(delta, 20.0)
		_loop(&"low_idle", 0.3)
	else:
		super(distance, toward, delta)


func _dead_tick(delta: float) -> void:
	_brake(delta, 12.0)
	velocity += get_gravity() * delta
	move_and_slide()
	_arm.out = 0.0
	if not is_second:
		visual.position.y = lerpf(visual.position.y, -SINKS, 0.03)
	if _state_ticks == 100:
		effects.quake(global_position + get_facing() * 0.8, 1.6, data.sound_slam, Color(0.85, 0.66, 0.40))
	# He melts into the floor.
	if _state_ticks > 230:
		visual.position.y -= 0.7 * delta
		visual.scale.y = maxf(visual.scale.y - 0.25 * delta, 0.2)
	if _state_ticks >= 400:
		queue_free()
