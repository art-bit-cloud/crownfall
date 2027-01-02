class_name GrandBoss
extends Enemy
## What the Bispo de Cera and the Duelista de Espelhos share: one health in two parts, blows that are always announced, and everything
## that they leave in the world in one place (litter). The clips stand still and the physics moves the body (art/bosses).
## Whoever is in foes may be the target, and every blow is counted once for each victim: there may be more than one hero.

signal changed_part

const CHIME: Dictionary[StringName, AudioStream] = {
	&"bell": preload("res://assets/audio/sfx/boss_bell.wav"), &"glass": preload("res://assets/audio/sfx/boss_glass.wav"),
	&"ting": preload("res://assets/audio/sfx/boss_ting.wav"), &"wax": preload("res://assets/audio/sfx/boss_wax.wav"),
}
const NOTICE_RANGE: float = 13.0

@export var first_rest_ticks: int = 50
@export var rest_ticks: int = 50
@export var second_rest_ticks: int = 38
@export var turn_rate: float = 2.0
## How much faster than the clip was made the feet may go.
@export var walk_pace: float = 1.5
@export var stop_at: float = 2.6

var foes: Array[Player] = []
var is_second: bool = false
var is_awake: bool = false
var rests: int = 0
var litter: Node3D = Node3D.new()

var _book: Dictionary = {}
var _struck: Array[Hurtbox] = []
var _marks: Array[Node3D] = []
var _recent: Array[AttackData] = []
var _wants_change: bool = false
var _place: Vector3 = Vector3.ZERO
var _was: Vector3 = Vector3.ZERO
var _real_speed: float = 0.0
var _flinch_ticks: int = 0
var _flinch_wait: int = 0
## When each one may be burned again, whatever the pool.
var _doses: Dictionary[Hurtbox, int] = {}
var _clock: int = 0


func _ready() -> void:
	# The clips have names of their own, so the common ones are never asked.
	_way = 0
	is_announced = false
	super()
	if foes.is_empty():
		foes = [player]
	_book = _clips()
	for clip: StringName in _book:
		if _book[clip]["loop"]:
			_player_of_clips().get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	litter.name = "Litter"
	effects.add_child(litter)
	(hurtbox as BossHurtbox).guard = _guard
	health.changed.connect(_on_health_changed)
	visual.position.y = 0.0
	state = State.CHASE
	_state_ticks = 0
	rests = first_rest_ticks
	_was = global_position
	_loop(_idle(), 0.0)


## Dark metal with a little light of its own, so that it is read in a dark place. All of the same kind share the paint.
func _lift(power: float) -> void:
	for mesh: MeshInstance3D in visual.meshes():
		for surface: int in mesh.mesh.get_surface_count():
			var worn: Material = mesh.get_surface_override_material(surface)
			if Ink.Paint.is_ours(worn):
				(worn as ShaderMaterial).set_shader_parameter(&"lift", power)
			var paint: BaseMaterial3D = worn as BaseMaterial3D
			if paint != null and paint.albedo_texture != null and not paint.emission_enabled:
				paint.emission_enabled = true
				paint.emission_texture = paint.albedo_texture
				paint.emission = Color.WHITE
				paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				paint.emission_energy_multiplier = power


func _exit_tree() -> void:
	super()
	if is_instance_valid(litter):
		litter.queue_free()


func _body_name() -> StringName:
	return &""


## The length and the pace of each clip.
func _clips() -> Dictionary:
	return BossClips.ALL[_body_name()]


func _idle() -> StringName:
	return &"idle"


func _player_of_clips() -> AnimationPlayer:
	return visual.find_children("*", "AnimationPlayer", true, false)[0]


## Something in the hand, in the space of the body.
func _arm_with(scene: PackedScene) -> Node3D:
	var thing: Node3D = scene.instantiate()
	visual.attach("prop_r", thing)
	thing.transform = Transform3D(visual.skeleton().get_bone_global_rest(visual.skeleton().find_bone("prop_r")).basis.inverse(), Vector3.ZERO)
	return thing


func chime(sound: StringName, where: Vector3, pitch: float = 1.0, db: float = 0.0) -> void:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.stream = CHIME[sound]
	voice.bus = &"SFX"
	voice.unit_size = 9.0
	voice.max_distance = 60.0
	voice.volume_db = db
	voice.pitch_scale = pitch * randf_range(0.97, 1.03)
	effects.add_child(voice)
	voice.global_position = where
	voice.finished.connect(voice.queue_free)
	voice.play()


## Pools that touch each other burn only once.
func may_burn(victim: Hurtbox, ticks: int) -> bool:
	if _clock < _doses.get(victim, 0):
		return false
	_doses[victim] = _clock + ticks
	return true


# --- the clock ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_clock += 1
	if _wants_change and is_alive():
		_wants_change = false
		_change_state(State.ROAR)
	super(delta)
	if is_queued_for_deletion():
		return
	var moved: Vector3 = global_position - _was
	_was = global_position
	_real_speed = lerpf(_real_speed, Vector2(moved.x, moved.z).length() / delta, 0.35)


func _change_state(new_state: State) -> void:
	if state == State.DEAD:
		return
	_end_blow()
	_flinch_ticks = 0
	super(new_state)
	hurtbox.invulnerable = new_state == State.ROAR
	match new_state:
		State.ATTACK:
			_struck.clear()
			_place = global_position
			_once(_attack.animation, _attack.total_ticks(), 0.14)
		State.HURT:
			_once(&"hurt", _hurt_ticks, 0.08)
		State.DEAD:
			_once(&"death", 0, 0.14)
		State.CHASE:
			_loop(_idle(), 0.25)


func _blow_clip() -> StringName:
	return &""


func _hurt_clip() -> StringName:
	return &""


func _stand(blend: float) -> void:
	if visual.has_clip(_idle()):
		_loop(_idle(), blend)


func _roam() -> void:
	pass


## Nothing turns a boss at once, not even a heavy blow from behind.
func _face(direction: Vector3, max_step: float) -> void:
	super(direction, minf(max_step, 0.12))


func stun(ticks: int, has_stars: bool = true) -> void:
	if state in [State.ROAR, State.DEAD] or not _may_stagger():
		return
	_hurt_ticks = maxi(roundi(ticks * BOSS_STUN), 60)
	effects.play_at(data.sound_hurt, global_position)
	_change_state(State.HURT)
	if has_stars:
		effects.dizzy(self, data.height - 0.02, _hurt_ticks / 60.0)


func _may_stagger() -> bool:
	return true


func _loop(clip: StringName, blend: float, pace: float = 1.0) -> void:
	visual.roam(clip, pace, blend, -1.0 if visual.current_clip() == clip else 0.0)


## ticks: how long the whole clip lasts. Zero is the pace that it was made for.
func _once(clip: StringName, ticks: int, blend: float) -> void:
	# The same blow twice begins again.
	if visual.current_clip() == clip:
		_player_of_clips().stop(true)
	visual.roam(clip, float(_book[clip]["ticks"]) / ticks if ticks > 0 else 1.0, blend, 0.0)


# --- between blows -----------------------------------------------------------

func _approach(delta: float) -> void:
	_flinch_wait = maxi(_flinch_wait - 1, 0)
	_choose_foe()
	if player == null or player.is_dead():
		_brake(delta, 12.0)
		_loop(_idle(), 0.35)
		return
	var toward: Vector3 = _toward()
	# Who is hidden is looked for in the last place, and no blow starts.
	var is_lost: bool = has_lost_player()
	var goal: Vector3 = _where_player_is()
	var distance: float = Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
	if not is_awake:
		if distance < NOTICE_RANGE and not is_lost:
			is_awake = true
			rests = first_rest_ticks
		return
	rests -= 1
	_face(toward, turn_rate * delta)
	if _flinch_ticks > 0:
		_flinch_ticks -= 1
		_brake(delta, 12.0)
		return
	if rests <= 0 and not is_lost and get_facing().angle_to(toward) < 0.35:
		var next: BossAttack = _pick(distance)
		if next != null:
			strike_with(next)
			return
	_wander(distance, toward, delta)


## Walks to the target and stops in reach of the blows.
func _wander(distance: float, toward: Vector3, delta: float) -> void:
	var is_walking: bool = visual.current_clip() == "walk"
	if distance > (stop_at if is_walking else stop_at + 0.7) and get_facing().angle_to(toward) < 1.2:
		var made_for: float = _book[&"walk"]["speed"]
		var goal: Vector3 = get_facing() * made_for * walk_pace
		var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(goal, 4.0 * delta)
		velocity = Vector3(ground.x, velocity.y, ground.z)
		_loop(&"walk", 0.3, clampf(_real_speed / made_for, 0.7, walk_pace * 1.1))
	else:
		_brake(delta, 6.0)
		_loop(_idle(), 0.35)


func strike_with(attack: BossAttack) -> void:
	_attack = attack
	_recent.append(attack)
	if _recent.size() > 2:
		_recent.pop_front()
	rests = second_rest_ticks if is_second else rest_ticks
	director.claim(self, attack.cost)
	_change_state(State.ATTACK)


func kind() -> StringName:
	return (_attack as BossAttack).kind if state == State.ATTACK else &""


## The nearest one that is alive. The one of now has a small advantage, so that the boss does not hesitate.
func _choose_foe() -> void:
	var best: float = INF
	for foe: Player in foes:
		if not is_instance_valid(foe) or foe.is_dead():
			continue
		var away: float = _far_from(foe) - (1.0 if foe == player else 0.0)
		if foe.is_unseen():
			away += 1000.0
		if away < best:
			best = away
			player = foe


func _living() -> Array[Player]:
	return foes.filter(func(foe: Player) -> bool: return is_instance_valid(foe) and not foe.is_dead())


func _far_from(who: Node3D) -> float:
	return Vector2(who.global_position.x - global_position.x, who.global_position.z - global_position.z).length()


func _toward() -> Vector3:
	var offset: Vector3 = _where_player_is() - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.05 else get_facing()


## Any blow that fits, but the one that was not used lately comes first.
func _pick(distance: float) -> BossAttack:
	var fitting: Array[AttackData] = data.attacks.filter(func(one: AttackData) -> bool:
		var part: int = (one as BossAttack).part
		return distance >= one.min_range and distance <= one.max_range and _cooldowns.get(one, 0) == 0 and (part == 0 or (part == 2) == is_second) and _allows(one as BossAttack))
	if fitting.is_empty():
		return null
	var fresh: Array[AttackData] = fitting.filter(func(one: AttackData) -> bool: return not _recent.has(one))
	return (fresh if not fresh.is_empty() else fitting).pick_random() as BossAttack


func _allows(_one: BossAttack) -> bool:
	return true


# --- blows -------------------------------------------------------------------

func _warn() -> Node3D:
	return null


func _attack_tick(delta: float) -> void:
	var t: int = _state_ticks
	var first: int = _attack.startup_ticks + 1
	_travel(t, first, delta)
	if t <= _attack.startup_ticks * _attack.aim_share:
		_face(_toward(), turn_rate * 1.6 * delta)
	_moment(t, first)
	if state != State.ATTACK:
		return
	if t >= first and t < first + _attack.active_ticks:
		_hurt_around(t - first)
	elif t == first + _attack.active_ticks:
		_give_slot_back()
	if t >= _attack.total_ticks():
		_after_blow()


func _after_blow() -> void:
	_change_state(State.CHASE)


func _travel(_t: int, _first: int, delta: float) -> void:
	_brake(delta, 30.0)


## What is seen and heard in each blow, by its tick.
func _moment(_t: int, _first: int) -> void:
	pass


func _hurt_around(_tick: int) -> void:
	pass


func _find(where: Vector3, reach: float, arc: float = 360.0) -> Array[Hurtbox]:
	return HitQuery.find(get_world_3d().direct_space_state, where, get_facing(), reach, arc, HitQuery.PLAYER_HURTBOX_MASK)


func _away(where: Vector3, victim: Node3D) -> Vector3:
	var way: Vector3 = victim.global_position - where
	way.y = 0.0
	return way.normalized() if way.length() > 0.1 else get_facing()


func damage_of(attack: AttackData, share: float = 1.0) -> int:
	return roundi(attack.damage * damage_mult * share)


## Once for each victim in each blow.
func _wound(victim: Hurtbox, way: Vector3) -> bool:
	if _struck.has(victim) or not victim.take(Hit.new(damage_of(_attack), way, _attack.knockback, _attack.heavy)):
		return false
	_struck.append(victim)
	return true


## A blow may be sent back by a guard.
func _guard(_hit: Hit) -> bool:
	return false


## The marks and whatever else belongs to the blow of now.
func _end_blow() -> void:
	for mark: Node3D in _marks:
		if is_instance_valid(mark):
			mark.queue_free()
	_marks.clear()


## Takes all the dangers out of the world.
func clean() -> void:
	for thing: Node in litter.get_children():
		thing.queue_free()


# --- reactions, the change and the end ---------------------------------------

func _on_health_changed(now: int, maximum: int) -> void:
	if not is_second and now > 0 and now * 2 <= maximum and state != State.ROAR:
		_wants_change = true


func _on_hit_taken(hit: Hit) -> void:
	super(hit)
	# Enough to be felt, never enough to stop the fight.
	if hit.damage < health.health and state == State.CHASE and (hit.skill or hit.critical) and _flinch_wait == 0 and _may_stagger():
		_flinch_wait = 80
		_flinch_ticks = roundi(_book[&"hurt"]["ticks"] * 0.8)
		_once(&"hurt", _flinch_ticks, 0.06)
	is_awake = true


func _on_died() -> void:
	if _last_hit == null:
		_last_hit = Hit.new(0, -get_facing(), 0.0)
	super()
	clean()
	_wants_change = false
	velocity = Vector3.ZERO
	effects.slow_time(0.35, 0.5)


func _strikes_walls() -> bool:
	return false
