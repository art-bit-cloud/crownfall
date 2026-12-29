class_name MirrorDuelist
extends GrandBoss
## Duelista de Espelhos. Fast and exact: her face glints before the lunge, the mirror sends the blows back, the shards wait in the air.
## At half of the health the fan breaks and she fights among copies. Only she has an image on the floor.

const RAPIER: PackedScene = preload("res://assets/models/bosses/rapier.glb")
const SELF: String = "res://scenes/enemies/bosses/mirror_duelist.tscn"
const TIP: float = 1.25
const LUNGE_WIDTH: float = 0.6
const SHARDS: int = 6
const SHARD_GAP: int = 13
const GUARD_FRONT: float = 0.35
const MOST_RETURNS: int = 3
const COPIES: int = 3
const RING: float = 6.0
const COPIES_EVERY: int = 780
const COPY_LIFE: int = 900
const RETURNED: float = 0.7

@export var riposte: BossAttack

## A copy only follows orders. It breaks with one blow.
var mother: MirrorDuelist
var copies: Array[MirrorDuelist] = []

var _shards: Array[MirrorShard] = []
var _returns: int = 0
var _answers: bool = false
var _shield: MeshInstance3D = MeshInstance3D.new()
var _shield_paint: ShaderMaterial = ShaderMaterial.new()
var _flare: float = 0.0
var _open: float = 0.0
var _until_copies: int = 40
var _age: int = 0
var _light: OmniLight3D = OmniLight3D.new()


func _ready() -> void:
	super()
	_lift(0.2)
	_arm_with(RAPIER)
	_shield_paint.shader = preload("res://scenes/enemies/bosses/mirror_shield.gdshader")
	var glass: QuadMesh = QuadMesh.new()
	glass.size = Vector2.ONE * 2.5
	_shield.mesh = glass
	_shield.material_override = _shield_paint
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield.position = Vector3(0.0, 1.45, -0.95)
	_shield.hide()
	visual.add_child(_shield)
	_light.light_color = Color(0.70, 0.85, 1.0)
	_light.light_energy = 0.0
	_light.omni_range = 5.0
	_light.position = Vector3(0.0, 2.3, -0.8)
	visual.add_child(_light)
	if mother == null:
		FloorMirror.of(visual)
	else:
		is_second = true
		is_awake = true


func _body_name() -> StringName:
	return &"duelist"


func is_copy() -> bool:
	return mother != null


func _process(delta: float) -> void:
	var wants: float = 1.0 if kind() == &"guard" and _state_ticks > 6 and _state_ticks <= _attack.startup_ticks + _attack.active_ticks else 0.0
	_open = move_toward(_open, wants, delta * 4.5)
	_flare = move_toward(_flare, 0.0, delta * 3.0)
	_shield.visible = _open > 0.01
	_shield_paint.set_shader_parameter(&"open", _open)
	_shield_paint.set_shader_parameter(&"flare", _flare)
	_light.light_energy = move_toward(_light.light_energy, 0.0, delta * 6.0)


func _physics_process(delta: float) -> void:
	if not HitStop.is_active():
		_age += 1
		if is_copy() and is_alive() and (_age > COPY_LIFE or not is_instance_valid(mother) or not mother.is_alive()):
			shatter()
			return
		if _answers and state == State.ATTACK:
			_answers = false
			strike_with(riposte)
	super(delta)


## The light runs over the face: something fast is coming.
func glint() -> void:
	chime(&"ting", visual.bone_point(&"head"))
	_light.light_energy = 3.0
	var star: GlintStar = GlintStar.new()
	visual.attach("head", star)
	star.position = visual.skeleton().get_bone_global_rest(visual.skeleton().find_bone("head")).basis.inverse() * Vector3(0.0, 0.12, 0.22)


# --- blows -------------------------------------------------------------------

func _warn() -> Node3D:
	var ticks: int = _attack.startup_ticks
	match kind():
		&"slash", &"riposte":
			return effects.ground_warning(self, _attack.radius, _attack.arc_deg, ticks)
		&"lunge":
			return effects.lane_warning(self, _attack.reach + TIP, LUNGE_WIDTH * 2.0, ticks)
	return null


func _allows(one: BossAttack) -> bool:
	# Among the copies she does what they do.
	return (not is_copy() and copies.is_empty()) or one.kind in [&"lunge", &"slash"]


func strike_with(attack: BossAttack) -> void:
	_returns = 0
	super(attack)
	if attack.kind == &"lunge":
		glint()
	elif attack.kind == &"guard":
		chime(&"ting", global_position + Vector3.UP * 1.5, 0.7)


func _moment(t: int, first: int) -> void:
	var tick: int = t - first
	match kind():
		&"slash", &"riposte":
			if tick == -Sounds.lead_ticks(data.sound_swing):
				effects.play_at(data.sound_swing, global_position)
			if tick == 0:
				effects.slash(global_position + Vector3.UP * 1.35, get_facing(), _attack.radius, _attack.arc_deg, _attack.kind == &"riposte", true, Color(0.75, 0.88, 1.0), 0.8)
		&"lunge":
			if tick == 0:
				effects.play_at(data.sound_swing, global_position, 1.2)
				effects.bolt(global_position + Vector3.UP * 1.35, get_facing(), _attack.reach + TIP, Color(0.72, 0.88, 1.0))
				effects.dust(global_position, -get_facing(), 14)
		&"cast":
			if t % 11 == 0 and _shards.size() < SHARDS and tick < -14:
				_raise_shard(_shards.size())
			if tick == 0:
				for i: int in _shards.size():
					if is_instance_valid(_shards[i]):
						_shards[i].send(i * SHARD_GAP)
				_shards.clear()


func _raise_shard(index: int) -> void:
	var living: Array[Player] = _living()
	if living.is_empty():
		return
	var side: Vector3 = get_facing().cross(Vector3.UP)
	var turn: float = lerpf(-1.25, 1.25, float(index) / (SHARDS - 1))
	var shard: MirrorShard = MirrorShard.new()
	var home: Vector3 = global_position + Vector3.UP * (1.7 + cos(turn) * 1.25) + side * sin(turn) * 1.9 - get_facing() * 0.2
	shard.setup(self, living[index % living.size()], home, _attack, damage_of(_attack))
	shard.position = home
	litter.add_child(shard)
	_shards.append(shard)
	chime(&"ting", home, 1.0 + index * 0.08, -12.0)


func _travel(t: int, first: int, delta: float) -> void:
	if kind() == &"lunge" and t >= first and t < first + _attack.active_ticks:
		var run: Vector3 = get_facing() * _attack.reach * 60.0 / _attack.active_ticks
		velocity = Vector3(run.x, velocity.y, run.z)
	elif kind() in [&"slash", &"riposte"] and t >= first - 6 and t < first and _far_from(player) > 1.7:
		var step: Vector3 = get_facing() * 9.0
		velocity = Vector3(step.x, velocity.y, step.z)
	else:
		_brake(delta, 120.0)


func _hurt_around(_tick: int) -> void:
	var ahead: Vector3 = get_facing()
	match kind():
		&"slash", &"riposte":
			for victim: Hurtbox in _find(global_position, _attack.radius, _attack.arc_deg):
				_wound(victim, ahead)
		&"lunge":
			var gone: float = (global_position - _place).dot(ahead)
			for victim: Hurtbox in _find(global_position, TIP + 1.6):
				var offset: Vector3 = victim.global_position - _place
				offset.y = 0.0
				var along: float = offset.dot(ahead)
				if along > gone - 1.0 and along - victim.body_radius < gone + TIP and (offset - ahead * along).length() < LUNGE_WIDTH + victim.body_radius:
					_wound(victim, ahead)




## One cut calls the other, more often in the second part.
func _attack_tick(delta: float) -> void:
	super(delta)
	if state == State.ATTACK and kind() == &"slash" and not is_copy() and _state_ticks == _attack.startup_ticks + _attack.active_ticks + 14 and _far_from(player) < 3.8:
		if randf() < (0.8 if is_second else 0.5):
			strike_with(riposte)


## What comes from ahead of the mirror goes back to who sent it.
func _guard(hit: Hit) -> bool:
	if is_copy() or kind() != &"guard" or _open < 0.6:
		return false
	var from: Vector3 = Vector3(-hit.direction.x, 0.0, -hit.direction.z).normalized()
	if from.dot(get_facing()) < GUARD_FRONT:
		return false
	_flare = 1.0
	_light.light_energy = 3.0
	_returns += 1
	var where: Vector3 = _shield.global_position
	chime(&"glass", where, 1.3, -6.0)
	effects.damage_number(where + Vector3.UP * 0.8, 0, false)
	HitStop.request(3)
	var who: Player = _sender(from)
	if who != null:
		_return_to.call_deferred(who, clampi(roundi(hit.damage * RETURNED), 1, damage_of(_attack)))
	if _returns >= MOST_RETURNS:
		_answers = true
	return true


## Who struck is the hero nearest to where the blow came from.
func _sender(from: Vector3) -> Player:
	var best: Player = null
	var least: float = INF
	for foe: Player in _living():
		var way: Vector3 = foe.global_position - global_position
		way.y = 0.0
		var off: float = way.normalized().angle_to(from) + way.length() * 0.05
		if off < least:
			least = off
			best = foe
	return best


func _return_to(who: Player, amount: int) -> void:
	if not is_instance_valid(who) or who.is_dead():
		return
	var way: Vector3 = _away(global_position, who)
	effects.bolt(_shield.global_position, way, _far_from(who), Color(0.75, 0.88, 1.0))
	who.hurtbox.take(Hit.new(amount, way, 5.0, false))


func _end_blow() -> void:
	super()
	# The ones that were not sent fall.
	for shard: MirrorShard in _shards:
		if is_instance_valid(shard):
			GlassBurst.at(effects, shard.global_position, 6, 1.2, 0.2)
			shard.queue_free()
	_shards.clear()


func _on_hit_taken(hit: Hit) -> void:
	# From behind, the mirror does not help her: it breaks.
	var was_guarding: bool = kind() == &"guard" and _open > 0.6
	super(hit)
	if hit.damage >= health.health:
		return
	if was_guarding and state == State.ATTACK:
		GlassBurst.at(effects, _shield.global_position, 34, 5.0, 0.8)
		chime(&"glass", global_position + Vector3.UP * 1.4)
		stun(240)
	elif not copies.is_empty() and state != State.ROAR:
		# The real one was found.
		break_copies()
		stun(280)


# --- the broken fan and the copies -------------------------------------------

func _change_state(new_state: State) -> void:
	if is_copy() and new_state == State.ROAR:
		return
	super(new_state)
	if state == State.ROAR:
		clean()
		_once(&"broken", 0, 0.16)


func _roar_tick(delta: float) -> void:
	_brake(delta, 12.0)
	var length: int = _book[&"broken"]["ticks"]
	if _state_ticks == 30:
		var fan: Vector3 = visual.bone_point(&"head") + Vector3.UP * 0.25
		GlassBurst.at(effects, fan, 90, 6.5, 0.45)
		chime(&"glass", fan, 0.85, 3.0)
		effects.shake(0.3)
		_light.light_energy = 5.0
	if _state_ticks == 64:
		effects.quake(global_position, 1.2, data.sound_slam, Color(0.70, 0.85, 1.0))
	if _state_ticks >= length:
		is_second = true
		_recent.clear()
		_cooldowns.clear()
		rests = 30
		_until_copies = 10
		changed_part.emit()
		_change_state(State.CHASE)


func _approach(delta: float) -> void:
	if is_second and not is_copy():
		copies = copies.filter(func(one: MirrorDuelist) -> bool: return is_instance_valid(one) and one.is_alive())
		if copies.is_empty():
			_until_copies -= 1
			if _until_copies <= 0 and not player.is_dead() and not has_lost_player():
				_part_ways()
				return
	super(delta)


## She breaks into a ring of herself around the target. Each one lunges in its turn.
func _part_ways() -> void:
	_until_copies = COPIES_EVERY
	var count: int = COPIES + 1
	var middle: Vector3 = effects.ground(player.global_position + Vector3.UP * 0.4)
	var turn: float = randf() * TAU
	var mine: int = randi() % count
	var order: Array = range(count)
	order.shuffle()
	GlassBurst.at(effects, global_position + Vector3.UP * 1.3, 40, 4.0, 0.6)
	chime(&"glass", global_position + Vector3.UP * 1.3)
	for i: int in count:
		var spot: Vector3 = _spot_for(middle, turn + TAU * i / count)
		if i == mine:
			global_position = spot
			_was = spot
			reset_physics_interpolation()
			_arrive(self, middle, 60 + 58 * int(order[i]))
			continue
		var copy: MirrorDuelist = (load(SELF) as PackedScene).instantiate()
		copy.mother = self
		copy.is_minion = true
		copy.foes = foes
		copy.setup(player, director, effects, 0.0001, damage_mult * 0.6)
		copy.position = spot
		add_sibling(copy)
		copies.append(copy)
		_arrive(copy, middle, 60 + 58 * int(order[i]))
	_loop(&"idle", 0.0)


## Inside of the walls.
func _spot_for(middle: Vector3, turn: float) -> Vector3:
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn)
	var free: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle + Vector3.UP, middle + Vector3.UP + way * (RING + 0.8), HitQuery.WORLD_MASK))
	var far: float = RING if free.is_empty() else maxf(middle.distance_to(free["position"]) - 1.4, 1.5)
	return middle + way * far + Vector3.UP * 0.05


func _arrive(who: MirrorDuelist, middle: Vector3, wait: int) -> void:
	who.visual.rotation.y = ViewMath.facing_yaw((middle - who.global_position).normalized())
	who.velocity = Vector3.ZERO
	who.rests = wait
	GlassBurst.at(effects, who.global_position + Vector3.UP * 1.3, 18, 2.5, 0.6)


func break_copies() -> void:
	for copy: MirrorDuelist in copies:
		if is_instance_valid(copy) and copy.is_alive():
			copy.shatter()
	copies.clear()
	_until_copies = COPIES_EVERY


## A copy goes away in pieces.
func shatter() -> void:
	if state == State.DEAD:
		return
	_end_blow()
	state = State.DEAD
	remove_from_group(&"enemies")
	director.release(self)
	GlassBurst.at(effects, global_position + Vector3.UP * 1.3, 44, 4.5, 0.6)
	chime(&"glass", global_position + Vector3.UP * 1.3, 1.15, -3.0)
	queue_free()


func _on_died() -> void:
	if is_copy():
		shatter()
		return
	break_copies()
	super()


## On her knees she cracks, and then there is only glass.
func _dead_tick(delta: float) -> void:
	_brake(delta, 12.0)
	velocity += get_gravity() * delta
	move_and_slide()
	if _state_ticks in [70, 105, 128]:
		chime(&"ting", visual.bone_point(&"chest"), 1.4, -4.0)
		GlassBurst.at(effects, visual.bone_point(&"chest"), 10, 2.0, 0.35)
	if _state_ticks == 160:
		var heart: Vector3 = visual.bone_point(&"chest")
		GlassBurst.at(effects, heart, 140, 6.0, 0.7)
		chime(&"glass", heart, 0.75, 4.0)
		effects.shake(0.35)
		visual.hide()
	if _state_ticks >= 300:
		queue_free()
