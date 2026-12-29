class_name Chainer
extends Enemy
## Capataz das Correntes. Strikes in sequences, stops blows with the tight chain and answers with a kick, steps out of the way,
## pulls whoever runs, and at half of the health roars and gets faster. Every number that makes him harder or easier is here or in data/attacks/chainer_*.tres.

enum Act { NONE, GUARD, PARRY, STEP }

## Seconds that the pose of before takes to go away.
const BRIDGE: float = 0.2
const GUARD_IN: float = 0.09
const PARRY_TICKS: int = 16
const STEP_TICKS: int = 34
const BROKEN_FROM: int = 40
const CLIP_WALK: float = 2.22
## The clip of the roar: how long it lasts in the game and the tick in which the foot comes down.
const ROAR_TICKS: int = 126
const STAMP_TICK: int = 92
const ROAR_CONTACT: float = 0.73
const ARRIVE_TICKS: int = 468
## A whole turn of the chain over the head.
const WHIRL_TURN: int = 26
const WHIRL_ARC: float = 100.0

@export_group("Reaction")
## Chance of raising the chain when the hero starts a blow near him, and ticks before he may do it again.
@export_range(0.0, 1.0) var guard_chance: float = 0.45
@export var guard_cooldown: int = 210
@export var guard_ticks: int = 46
## Share of the damage that goes through the chain. An ability always breaks the guard.
@export_range(0.0, 1.0) var guard_leak: float = 0.15
@export var counter: AttackData
## Chance of a step to the side when the hero strikes, near or from afar.
@export_range(0.0, 1.0) var step_chance: float = 0.4
@export var step_cooldown: int = 170
@export var step_speed: float = 6.0
@export_group("Rhythm")
## Ticks between the end of a sequence and the next one.
@export var rest_ticks: int = 34
@export var angry_rest_ticks: int = 14
## More blows after the first one: from, to.
@export var more_blows: Vector2i = Vector2i(0, 1)
@export var angry_more_blows: Vector2i = Vector2i(1, 2)
## How fast he comes ahead during a warning.
@export var lunge_speed: float = 2.6
@export var whirl_speed: float = 2.4
@export_group("Anger")
@export var angry_speed: float = 1.25
## Share of the warning that is left when he is angry.
@export_range(0.5, 1.0) var angry_haste: float = 0.84
@export var stamp: AttackData
@export_group("Stun")
## Share of each dizziness in a row. After the last one he does not feel it until the memory ends.
@export var stun_shares: PackedFloat32Array = [1.0, 0.6, 0.3]
@export var stun_memory: int = 540

var is_angry: bool = false
var is_arriving: bool = false

var _act: Act = Act.NONE
var _act_ticks: int = 0
var _guard_wait: int = 60
var _step_wait: int = 60
var _rest: int = 0
var _blows_left: int = 0
var _stuns: int = 0
var _stun_wait: int = 0
var _side: float = 1.0
var _hero_struck: bool = false
var _hasty: Dictionary[AttackData, AttackData] = {}


func _ready() -> void:
	super()
	health.changed.connect(_on_health_changed)
	# Each blow starts from the pose where the body is: he never goes back to the stance between two of them.
	visual.bridge_poses(true)


func act() -> Act:
	return _act


## Where the end of the chain is while it goes around over the head.
func whirl_way(tick: int) -> Vector3:
	return get_facing().rotated(Vector3.UP, TAU * float(tick) / WHIRL_TURN - 1.2)


## For whoever stages the arrival: he is out of the ground and walks where he is put.
func stand_ready() -> void:
	is_arriving = true
	_change_state(State.ROAR)
	visual.position.y = 0.0
	visual.roam(&"walk", 1.0, 0.0)


## Walks in dragging the chains, pulls them, and roars. For whoever stages the arrival: the clip starts behind and ends where the enemy is.
func arrive() -> void:
	is_arriving = true
	_change_state(State.ROAR)
	# he may not have risen from the ground yet
	visual.position.y = 0.0
	visual.play(&"arrive", ARRIVE_TICKS, 0.0)


func _physics_process(delta: float) -> void:
	if not HitStop.is_active():
		_guard_wait = maxi(_guard_wait - 1, 0)
		_step_wait = maxi(_step_wait - 1, 0)
		_rest = maxi(_rest - 1, 0)
		_stun_wait = maxi(_stun_wait - 1, 0)
		if _stun_wait == 0:
			_stuns = 0
	super(delta)


func _change_state(new_state: State) -> void:
	if state == State.DEAD:
		return
	_act = Act.NONE
	if new_state == State.ATTACK:
		var plain: AttackData = _attack
		_attack = _hasten(plain)
		super(new_state)
		_cooldowns.erase(_attack)
		_cooldowns[plain] = plain.cooldown_ticks
		visual.play(_attack.animation, _attack.total_ticks(), BRIDGE, 1.0, _attack.contact, _attack.startup_ticks)
		return
	if state == State.ATTACK and new_state == State.CHASE:
		_rest = angry_rest_ticks if is_angry else rest_ticks
	super(new_state)


## The same blow with a shorter warning.
func _hasten(attack: AttackData) -> AttackData:
	if not is_angry or _hasty.values().has(attack):
		return attack
	if not _hasty.has(attack):
		var quick: AttackData = attack.duplicate()
		quick.startup_ticks = roundi(attack.startup_ticks * angry_haste)
		_hasty[attack] = quick
	return _hasty[attack]


func _choose(distance: float) -> AttackData:
	return null if _rest > 0 else super(distance)


func _approach(delta: float) -> void:
	if _act != Act.NONE:
		_act_tick(delta)
		return
	if _reacts():
		return
	var before: State = state
	super(delta)
	if state == State.ATTACK and before != State.ATTACK:
		var more: Vector2i = angry_more_blows if is_angry else more_blows
		_blows_left = randi_range(more.x, more.y)
	elif state != State.ATTACK and _slot_ticks > 0 and _flat_to_player().length() < 2.0:
		_brake(delta, 30.0)


func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	super(goal, speed * (angry_speed if is_angry else 1.0), delta)


func _roam() -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if speed < 0.3:
		visual.roam(&"idle", 1.0, 0.25)
	else:
		var way: float = -1.0 if velocity.dot(get_facing()) < -0.2 else 1.0
		visual.roam(&"walk", clampf(speed / CLIP_WALK, 0.55, 1.5) * way, 0.2)


func _flat_to_player() -> Vector3:
	var offset: Vector3 = _where_player_is() - global_position
	offset.y = 0.0
	return offset


## His steps keep the pace of the ground while he looks for who is hidden.
func _search(delta: float) -> void:
	super(delta)
	_roam()


## Reads the start of each blow of the hero.
func _reacts() -> bool:
	var strikes: bool = player.state == Player.State.ATTACK
	var is_new: bool = strikes and not _hero_struck
	_hero_struck = strikes
	if not is_new or has_lost_player():
		return false
	var offset: Vector3 = _flat_to_player()
	var distance: float = offset.length()
	if distance > 12.0 or player.get_facing().dot(-offset.normalized()) < 0.5:
		return false
	if distance < 4.0 and _guard_wait == 0 and randf() < guard_chance:
		_guard_wait = guard_cooldown
		_give_slot_back()
		_begin(Act.GUARD)
		visual.roam(&"guard", 1.0, GUARD_IN, 0.0)
		return true
	if _step_wait == 0 and randf() < step_chance:
		_step_wait = step_cooldown
		_side = 1.0 if randf() < 0.5 else -1.0
		_begin(Act.STEP)
		visual.play(&"step_l" if _side > 0.0 else &"step_r", STEP_TICKS, 0.08)
		return true
	return false


func _begin(next: Act) -> void:
	_act = next
	_act_ticks = 0


func _act_tick(delta: float) -> void:
	_act_ticks += 1
	var toward: Vector3 = _flat_to_player().normalized()
	match _act:
		Act.GUARD:
			_brake(delta, 40.0)
			_face(toward, 6.0 * delta)
			if _act_ticks >= guard_ticks:
				_end_act()
		Act.PARRY:
			_brake(delta, 40.0)
			_face(toward, 10.0 * delta)
			if _act_ticks >= PARRY_TICKS:
				if counter != null and _flat_to_player().length() < counter.radius + 1.2 and not player.is_dead() and not has_lost_player():
					_strike_with(counter, 0)
				else:
					_end_act()
		Act.STEP:
			_face(toward, 8.0 * delta)
			# Ahead of the hero as well, or whoever strikes from afar would never see him come.
			var share: float = sin(PI * clampf((_act_ticks - 3) / 22.0, 0.0, 1.0))
			var way: Vector3 = (Vector3.UP.cross(toward) * _side + toward * (0.6 if _flat_to_player().length() > 3.0 else 0.0)).normalized()
			velocity = Vector3(way.x * step_speed * share, velocity.y, way.z * step_speed * share)
			if _act_ticks >= STEP_TICKS:
				_end_act()


func _end_act() -> void:
	_act = Act.NONE
	_change_state(State.CHASE)
	_rest = mini(_rest, 6)


## Goes straight to this blow, without waiting for a turn.
func _strike_with(attack: AttackData, more: int) -> void:
	_attack = attack
	_blows_left = more
	_change_state(State.ATTACK)
	director.claim(self, attack.cost)


func _attack_tick(delta: float) -> void:
	var now: AttackData = _attack
	super(delta)
	if state != State.ATTACK or _attack != now:
		return
	if now.animation == &"pound" and _state_ticks == now.startup_ticks + 1:
		effects.quake(global_position, now.radius, data.sound_slam)
	if now.follow == null or now.chain_from < 0 or _state_ticks != now.startup_ticks + now.active_ticks + now.chain_from:
		return
	# The pull always ends with the fists. The others go on while there are blows left.
	var goes_on: bool = _attack_landed if now.shape == AttackData.Shape.LASH else _blows_left > 0
	if goes_on and not player.is_dead() and not has_lost_player() and _flat_to_player().length() < now.follow.max_range + 1.4:
		_strike_with(now.follow, _blows_left - 1)


func _move_in_attack(attack: AttackData, delta: float) -> void:
	var offset: Vector3 = _flat_to_player()
	var speed: float = 0.0
	if attack.animation == &"whirl":
		if _state_ticks > attack.startup_ticks and _state_ticks <= attack.startup_ticks + attack.active_ticks:
			speed = whirl_speed
			_face(offset.normalized(), 1.6 * delta)
	elif attack.shape == AttackData.Shape.ARC and _state_ticks > attack.startup_ticks * 0.45 and _state_ticks <= attack.startup_ticks + 3:
		speed = lunge_speed
	if speed > 0.0 and offset.length() > 1.7:
		var way: Vector3 = get_facing() * speed
		velocity.x = move_toward(velocity.x, way.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, way.z, 30.0 * delta)
	else:
		super(attack, delta)


## The whirl hurts where the chain is, not all around: a roll goes through it.
func _strike(attack: AttackData) -> void:
	if attack.animation != &"whirl":
		super(attack)
		return
	if _attack_landed:
		return
	var way: Vector3 = whirl_way(_state_ticks - attack.startup_ticks)
	for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, global_position, way, attack.radius, WHIRL_ARC, HitQuery.PLAYER_HURTBOX_MASK):
		var out: Vector3 = _flat_to_player().normalized()
		_attack_landed = target.take(Hit.new(roundi(attack.damage * damage_mult), out, attack.knockback, attack.heavy)) or _attack_landed


func _on_hit_taken(hit: Hit) -> void:
	if _act == Act.GUARD or _act == Act.PARRY:
		var is_ahead: bool = hit.way(global_position).dot(get_facing()) < 0.2
		if is_ahead and not hit.skill:
			_stop_blow(hit)
			return
		_act = Act.NONE
		if hit.skill:
			# The chain gives in: this is the moment to strike him.
			_guard_wait = guard_cooldown * 2
			super(hit)
			if state in [State.CHASE, State.WAIT]:
				_hurt_ticks = data.impact.broken_ticks
				_change_state(State.HURT)
			return
	super(hit)


func _stop_blow(hit: Hit) -> void:
	hit.damage = maxi(roundi(hit.damage * guard_leak), 1)
	_last_hit = hit
	effects.damage_number(global_position + Vector3.UP * (data.height + 0.1), hit.damage, false)
	effects.hit_burst(global_position + get_facing() * 0.7 + Vector3.UP * 1.7, -get_facing(), false, true)
	effects.play_at(&"hit_armor", global_position, 0.8)
	if hit.damage >= health.health:
		return
	if _act == Act.GUARD:
		_begin(Act.PARRY)
		visual.play(&"parry", PARRY_TICKS + 10, 0.03)
	velocity = hit.direction * 1.2


func _hurt_clip() -> StringName:
	return &"broken" if _hurt_ticks >= BROKEN_FROM else &"hurt"


func stun(ticks: int, has_stars: bool = true) -> void:
	var share: float = stun_shares[_stuns] if _stuns < stun_shares.size() else 0.0
	_stuns += 1
	_stun_wait = stun_memory
	if share <= 0.0:
		visual.flash(Color(1.0, 0.3, 0.15, 0.5), 10)
		effects.play_at(&"hit_armor", global_position, 0.7)
		return
	super(roundi(ticks * share), has_stars)
	visual.play(_hurt_clip(), _hurt_ticks, 0.05)
	_guard_wait = maxi(_guard_wait, _hurt_ticks + 30)


## His own clip already staggers.
func _sway() -> void:
	pass


func _on_health_changed(now: int, maximum: int) -> void:
	if is_angry or now <= 0 or now * 2 > maximum:
		return
	is_angry = true
	hurtbox.set_deferred(&"invulnerable", true)
	_enrage.call_deferred()


func _enrage() -> void:
	if not is_alive():
		return
	is_arriving = false
	_change_state(State.ROAR)
	visual.play(&"roar", ROAR_TICKS, BRIDGE, 1.0, ROAR_CONTACT, STAMP_TICK)
	effects.play_at(&"king_enrage", global_position, 0.85)


func _roar_tick(delta: float) -> void:
	super(delta)
	if is_arriving:
		if _state_ticks >= ARRIVE_TICKS:
			is_arriving = false
			_change_state(State.CHASE)
		return
	if stamp != null:
		if _state_ticks == STAMP_TICK - stamp.startup_ticks:
			_warning = effects.ground_warning(self, stamp.radius, stamp.arc_deg, stamp.startup_ticks)
		if _state_ticks == STAMP_TICK:
			_attack_landed = false
			_strike(stamp)
			effects.quake(global_position, stamp.radius, data.sound_slam)
	if _state_ticks == STAMP_TICK:
		hurtbox.invulnerable = false
	if _state_ticks >= ROAR_TICKS:
		_change_state(State.CHASE)
