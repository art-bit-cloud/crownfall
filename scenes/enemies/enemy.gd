class_name Enemy
extends CharacterBody3D
## Surrounds the player, waits for a slot, warns and strikes. The data says how each kind fights.

signal died(enemy: Enemy)
signal spoke(voice: String, line: StringName)

enum State { SPAWN, CHASE, WAIT, ATTACK, HURT, DEAD, ROAR }

const SPAWN_TICKS: int = 36
const HURT_TICKS: int = 20
const DEAD_TICKS: int = 75
const COLLAPSE_TICKS: int = 84
## Where the chain leaves the player, from the enemy.
const PULL_END: float = 1.7
const SLOT_TICKS: int = 150
const REQUEST_RANGE: float = 5.5
const PATH_TICKS: int = 15
const SEPARATION: float = 1.2
## Share of the warning in which a leap is still on the ground.
const CROUCH: float = 0.45

## Share of the warning after which a common blow no longer stops the attack: leave or use an ability.
const COMMITTED: float = 0.4

@export var data: EnemyData

var state: State = State.SPAWN
var player: Player
var director: EncounterDirector
var effects: Effects
var health_mult: float = 1.0
var damage_mult: float = 1.0
## Side of the player where this enemy waits, in radians. The pack shares the circle.
var seat: float = randf() * TAU
## Called by the boss: gives only orbs.
var is_minion: bool = false

var _attack: AttackData
var _cooldowns: Dictionary[AttackData, int] = {}
var _landing: Vector3 = Vector3.ZERO
var _state_ticks: int = 0
var _slot_ticks: int = 0
var _path_offset: int = randi() % PATH_TICKS
var _path: PackedVector3Array = []
var _path_index: int = 0
var _strafe: float = 1.0 if randf() < 0.5 else -1.0
var _last_hit: Hit
var _attack_landed: bool = false
var _warning: Node3D
var _spin: Vector3 = Vector3.ZERO
var _ragdoll: Ragdoll

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: CharacterVisual = $Visual


## Call before adding to the tree.
func setup(p_player: Player, p_director: EncounterDirector, p_effects: Effects, p_health: float, p_damage: float) -> void:
	player = p_player
	director = p_director
	effects = p_effects
	health_mult = p_health
	damage_mult = p_damage


func _ready() -> void:
	_attack = data.attacks[0]
	health.setup(roundi(data.max_health * health_mult))
	hurtbox.hit_taken.connect(_on_hit_taken)
	health.died.connect(_on_died)
	visual.position.y = -data.height
	visual.play(&"idle")
	effects.play_at(&"enemy_spawn", global_position)
	effects.arrival(global_position, data.height * 0.45)
	speak("ENTRANCE")
	if data.sound_step != &"":
		visual.stepped.connect(func(_is_running: bool) -> void: effects.play_at(data.sound_step, global_position, data.step_pitch))
	if data.is_elite:
		# The colossal ones are known by the size; the outline would hide their armor.
		if not data.is_colossal:
			visual.outline(Color(1.0, 0.78, 0.25))
		var bar: EnemyBar = EnemyBar.new()
		bar.position.y = data.height + 0.35
		add_child(bar)
		bar.follow(health)


func _exit_tree() -> void:
	if director != null:
		director.release(self)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_state_ticks += 1
	for attack: AttackData in _cooldowns:
		_cooldowns[attack] = maxi(_cooldowns[attack] - 1, 0)
	match state:
		State.SPAWN:
			visual.position.y = lerpf(-data.height, 0.0, minf(float(_state_ticks) / SPAWN_TICKS, 1.0))
			if _state_ticks >= SPAWN_TICKS:
				_change_state(State.CHASE)
		State.CHASE, State.WAIT:
			_approach(delta)
		State.ATTACK:
			_attack_tick(delta)
		State.HURT:
			_brake(delta, 28.0)
			if _state_ticks >= HURT_TICKS:
				_change_state(State.CHASE)
		State.ROAR:
			_roar_tick(delta)
		State.DEAD:
			_dead_tick(delta)
			return
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func speak(moment: String) -> void:
	if data.voice != "":
		spoke.emit(data.voice, Speech.pick(data.voice, moment))


func is_alive() -> bool:
	return state != State.DEAD


func get_facing() -> Vector3:
	return -visual.global_basis.z


func _change_state(new_state: State) -> void:
	if state == State.DEAD:
		return
	if state == State.ATTACK or new_state == State.HURT or new_state == State.DEAD:
		_give_slot_back()
		if _warning != null:
			_warning.queue_free()
			_warning = null
	state = new_state
	_state_ticks = 0
	match state:
		State.CHASE:
			visual.position.y = 0.0
			visual.play(&"walk")
		State.WAIT:
			visual.play(&"walk")
		State.ATTACK:
			_attack_landed = false
			velocity = Vector3.ZERO
			_cooldowns[_attack] = _attack.cooldown_ticks
			visual.play(_attack.animation, _attack.total_ticks())
			_warning = _warn()
			effects.play_at(data.sound_windup, global_position)
		State.HURT:
			visual.position.y = 0.0
			visual.play(&"hurt", HURT_TICKS, 0.02)
		State.DEAD:
			if data.is_colossal or not data.is_limp:
				visual.play(&"death", COLLAPSE_TICKS if data.is_colossal else 30, 0.02)


## Shows where the blow will land.
func _warn() -> Node3D:
	match _attack.shape:
		AttackData.Shape.LEAP:
			_landing = player.global_position
			return effects.spot_warning(_landing, _attack.radius, _attack.startup_ticks)
		AttackData.Shape.LANE, AttackData.Shape.LASH:
			return effects.lane_warning(self, _attack.reach, _attack.radius * 2.0, _attack.startup_ticks)
		AttackData.Shape.SHOT:
			return effects.hand_coal(visual, _attack.startup_ticks)
	return effects.ground_warning(self, _attack.radius, _attack.arc_deg, _attack.startup_ticks)


## The first attack that fits the distance, or null.
func _choose(distance: float) -> AttackData:
	for attack: AttackData in data.attacks:
		if distance >= attack.min_range and distance <= attack.max_range and _cooldowns.get(attack, 0) == 0 and (not attack.when_angry or health.health * 2 <= health.max_health):
			return attack
	return null


func _longest_range() -> float:
	var longest: float = REQUEST_RANGE
	for attack: AttackData in data.attacks:
		longest = maxf(longest, attack.max_range)
	return longest


func _can_see_player() -> bool:
	return HitQuery.is_clear(get_world_3d().direct_space_state, global_position, player.global_position)


func _roar_tick(delta: float) -> void:
	_brake(delta, 40.0)


func _give_slot_back() -> void:
	_slot_ticks = 0
	director.release(self)


func _approach(delta: float) -> void:
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	var toward: Vector3 = offset / distance if distance > 0.01 else Vector3.FORWARD
	if player.is_dead():
		_give_slot_back()
		_brake(delta, 20.0)
		visual.play(&"idle")
		return
	if _slot_ticks > 0:
		_slot_ticks -= 1
		if _slot_ticks == 0:
			director.release(self)
	elif distance < _longest_range() and (not data.is_ranged or _choose(distance) != null) and director.request(self, data.attacks[0].cost):
		_slot_ticks = SLOT_TICKS
	if _slot_ticks > 0:
		var next: AttackData = _choose(distance)
		if next != null and director.is_on_screen(self) and _can_see_player():
			_attack = next
			_face(toward, TAU)
			_change_state(State.ATTACK)
			return
		_walk_to(player.global_position, data.speed, delta)
		_face(toward, 10.0 * delta)
		return
	var is_waiting: bool = distance < data.preferred_range + 1.2
	if is_waiting != (state == State.WAIT):
		_change_state(State.WAIT if is_waiting else State.CHASE)
	# Whoever shoots does not run away: with the player near, it stays and faces him.
	if data.is_ranged and distance < data.preferred_range - 1.2 and _can_see_player():
		_brake(delta, 24.0)
		visual.play(&"idle")
		_face(toward, 8.0 * delta)
		return
	if data.is_ranged:
		visual.play(&"walk")
	# Goes around the player to its own side, then keeps circling slowly, so nobody stands still.
	seat += _strafe * 0.3 * delta
	var now: float = atan2(-toward.z, -toward.x)
	var next: float = now + clampf(angle_difference(now, seat), -0.8, 0.8)
	_walk_to(player.global_position + Vector3(cos(next), 0.0, sin(next)) * data.preferred_range, data.speed * (0.7 if is_waiting else 1.0), delta)
	_face(toward, 8.0 * delta)
	if is_waiting and is_on_wall():
		_strafe = -_strafe


func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	if (Engine.get_physics_frames() + _path_offset) % PATH_TICKS == 0 or _path.is_empty():
		if HitQuery.is_clear(get_world_3d().direct_space_state, global_position, goal):
			_path = PackedVector3Array([goal])
		else:
			_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, goal, true)
		_path_index = 0
	var direction: Vector3 = Vector3.ZERO
	while _path_index < _path.size():
		direction = _path[_path_index] - global_position
		direction.y = 0.0
		if direction.length() > 0.35:
			break
		_path_index += 1
		direction = Vector3.ZERO
	var desired: Vector3 = direction.normalized() * speed + _separation() * 3.0
	desired = desired.limit_length(speed * 1.2)
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(desired, 24.0 * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)


func _separation() -> Vector3:
	var push: Vector3 = Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if node == self:
			continue
		var away: Vector3 = global_position - (node as Enemy).global_position
		away.y = 0.0
		var distance: float = away.length()
		if distance < 0.01:
			push += Vector3(_strafe, 0.0, 0.3)
		elif distance < SEPARATION:
			push += away / distance * (1.0 - distance / SEPARATION)
	return push


func _attack_tick(delta: float) -> void:
	var attack: AttackData = _attack
	_move_in_attack(attack, delta)
	if _state_ticks <= attack.startup_ticks * attack.aim_share:
		var offset: Vector3 = player.global_position - global_position
		_face(Vector3(offset.x, 0.0, offset.z).normalized(), 5.0 * delta)
	if _state_ticks == attack.startup_ticks + 1 - Sounds.lead_ticks(data.sound_swing):
		effects.play_at(data.sound_swing, global_position)
	if _state_ticks == attack.startup_ticks + 1:
		if attack.shape == AttackData.Shape.SHOT:
			_throw(attack)
		elif attack.shape == AttackData.Shape.LEAP or attack.radius >= 4.0:
			effects.quake(global_position, attack.radius, data.sound_slam)
	if _state_ticks > attack.startup_ticks and _state_ticks <= attack.startup_ticks + attack.active_ticks:
		if attack.shape != AttackData.Shape.SHOT:
			_strike(attack)
	elif _state_ticks == attack.startup_ticks + attack.active_ticks + 1:
		_give_slot_back()
	if _state_ticks >= attack.total_ticks():
		_change_state(State.CHASE)


func _move_in_attack(attack: AttackData, delta: float) -> void:
	var crouch: int = roundi(attack.startup_ticks * CROUCH)
	if attack.shape == AttackData.Shape.LEAP and _state_ticks > crouch and _state_ticks <= attack.startup_ticks:
		var way: Vector3 = (_landing - global_position) * 60.0 / (attack.startup_ticks - _state_ticks + 1)
		velocity = Vector3(way.x, velocity.y, way.z)
	elif attack.shape == AttackData.Shape.LANE and _state_ticks > attack.startup_ticks and _state_ticks <= attack.startup_ticks + attack.active_ticks:
		var run: Vector3 = get_facing() * attack.reach * 60.0 / attack.active_ticks
		velocity = Vector3(run.x, velocity.y, run.z)
	else:
		_brake(delta, 60.0)


func _throw(attack: AttackData) -> void:
	if _warning != null:
		_warning.queue_free()
		_warning = null
	var from: Vector3 = global_position + get_facing() * 0.6 + Vector3.UP * 1.3
	var shot: EmberShot = EmberShot.new()
	# It goes where the enemy looks, so a dodge at the end of the warning works.
	var way: Vector3 = get_facing()
	var far: Vector3 = player.global_position - global_position
	way.y = far.y / maxf(Vector2(far.x, far.z).length(), 2.0)
	shot.setup(player, effects, way, attack, roundi(attack.damage * damage_mult))
	shot.position = from
	effects.add_child(shot)


func _strike(attack: AttackData) -> void:
	if _attack_landed:
		return
	if attack.shape == AttackData.Shape.LASH:
		_pull(attack)
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for target: Hurtbox in HitQuery.find(space, global_position, get_facing(), attack.radius, attack.arc_deg, HitQuery.PLAYER_HURTBOX_MASK):
		var hit: Hit = Hit.new(roundi(attack.damage * damage_mult), get_facing(), attack.knockback, attack.heavy)
		_attack_landed = target.take(hit) or _attack_landed


## Whoever is on the lane is hit and dragged to the feet of the enemy.
func _pull(attack: AttackData) -> void:
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var ahead: float = offset.dot(get_facing())
	var aside: float = (offset - get_facing() * ahead).length()
	if ahead < 0.0 or ahead > attack.reach or aside > attack.radius + player.hurtbox.body_radius or not _can_see_player():
		return
	# The speed that the fallen player loses exactly at the end of the way.
	var pull: float = sqrt(2.0 * player.acceleration * Player.KNOCKDOWN_GRIP * maxf(offset.length() - PULL_END, 0.0))
	_attack_landed = player.hurtbox.take(Hit.new(roundi(attack.damage * damage_mult), -offset.normalized(), pull, attack.heavy))


func _brake(delta: float, amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount * delta)
	velocity.z = move_toward(velocity.z, 0.0, amount * delta)


func _face(direction: Vector3, max_step: float) -> void:
	if not direction.is_zero_approx():
		visual.rotation.y = rotate_toward(visual.rotation.y, ViewMath.facing_yaw(direction), max_step)


func _on_hit_taken(hit: Hit) -> void:
	_last_hit = hit
	visual.flash(Color(1.0, 1.0, 1.0, 0.4))
	effects.damage_number(global_position + Vector3.UP * (data.height + 0.1), hit.damage, hit.critical)
	effects.hit_burst(global_position + Vector3.UP * 1.1, hit.direction, hit.critical, data.is_armored)
	if hit.critical and data.is_armored:
		effects.play_at(data.sound_hurt, global_position)
	# Even who does not stop bends with the blow, to the side it came from.
	visual.jolt(hit.direction, Impact.lean_of(hit.knockback, data.mass, hit.critical))
	if data.stagger == EnemyData.Stagger.NEVER or (data.stagger == EnemyData.Stagger.SKILL and not hit.skill):
		return
	if _is_committed() and not hit.skill:
		return
	effects.play_at(data.sound_hurt, global_position)
	_face(-hit.direction, TAU)
	_change_state(State.HURT)
	velocity = hit.direction * Impact.push_of(hit.knockback, data.mass)


func _is_committed() -> bool:
	return state == State.ATTACK and _state_ticks > _attack.startup_ticks * COMMITTED \
			and _state_ticks <= _attack.startup_ticks + _attack.active_ticks


## Falls without a blow, when the boss dies.
func perish() -> void:
	if is_alive():
		_last_hit = Hit.new(0, -get_facing(), 2.0)
		health.damage(health.max_health)


func _dead_tick(delta: float) -> void:
	if data.is_colossal:
		_collapse(delta)
	elif _ragdoll != null:
		if _state_ticks >= Ragdoll.TICKS:
			queue_free()
		else:
			_ragdoll.fade(float(_state_ticks - Ragdoll.TICKS + 30) / 30.0)
	else:
		_fly(delta)


func _on_died() -> void:
	_change_state(State.DEAD)
	remove_from_group(&"enemies")
	collision_layer = 0
	hurtbox.set_deferred(&"monitorable", false)
	if data.is_colossal:
		velocity = _last_hit.direction * 1.5
		effects.play_at(data.sound_death, global_position)
		died.emit(self)
		return
	var push: float = 5.0 + Impact.push_of(absf(_last_hit.knockback), data.mass) * 0.7
	if data.is_limp:
		_ragdoll = Ragdoll.make(visual, data.mass)
		if _ragdoll != null:
			_ragdoll.throw(_last_hit.direction * push * 0.75 + Vector3.UP * randf_range(1.6, 2.8), _last_hit.direction)
	velocity = _last_hit.direction * push + Vector3.UP * randf_range(5.0, 7.0)
	_spin = Vector3(-randf_range(7.0, 11.0), randf_range(-4.0, 4.0), 0.0)
	effects.play_at(data.sound_death, global_position)
	speak("DEATH")
	died.emit(self)


## Kneels, falls ahead and only then sinks.
func _collapse(delta: float) -> void:
	_brake(delta, 6.0)
	velocity += get_gravity() * delta
	move_and_slide()
	if _state_ticks == COLLAPSE_TICKS * 3 / 4:
		effects.quake(global_position + get_facing() * data.height * 0.4, 2.0, data.sound_slam)
	if _state_ticks > COLLAPSE_TICKS + 40:
		visual.position.y -= 0.9 * delta
	if _state_ticks >= COLLAPSE_TICKS + 90:
		queue_free()


## Thrown away by the last blow, then sinks and leaves.
func _fly(delta: float) -> void:
	velocity += get_gravity() * 1.6 * delta
	move_and_slide()
	if is_on_floor():
		_brake(delta, 30.0)
		_spin = Vector3.ZERO
		visual.rotation.x = rotate_toward(visual.rotation.x, 0.0, 14.0 * delta)
	else:
		visual.rotation.x = clampf(visual.rotation.x - _spin.x * 0.35 * delta, -1.4, 1.4)
		visual.rotation.y += _spin.y * delta
	if _state_ticks > DEAD_TICKS - 20:
		visual.scale = Vector3.ONE * maxf(float(DEAD_TICKS - _state_ticks) / 20.0, 0.01)
	if _state_ticks >= DEAD_TICKS:
		queue_free()
