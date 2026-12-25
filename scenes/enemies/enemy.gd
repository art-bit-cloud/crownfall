class_name Enemy
extends CharacterBody3D
## Ossada Ladra: surrounds the player, waits for a slot, warns and strikes.

signal died(enemy: Enemy)

enum State { SPAWN, CHASE, WAIT, ATTACK, HURT, DEAD }

const SPAWN_TICKS: int = 36
const HURT_TICKS: int = 20
const DEAD_TICKS: int = 75
const SLOT_TICKS: int = 150
const REQUEST_RANGE: float = 5.5
const PATH_TICKS: int = 15
const SEPARATION: float = 1.2
const WARNING_COLOR: Color = Color(1.0, 0.3, 0.08)

@export var data: EnemyData

var state: State = State.SPAWN
var player: Player
var director: EncounterDirector
var effects: Effects
var health_mult: float = 1.0
var damage_mult: float = 1.0
## Side of the player where this enemy waits, in radians. The pack shares the circle.
var seat: float = randf() * TAU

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
	health.setup(roundi(data.max_health * health_mult))
	hurtbox.hit_taken.connect(_on_hit_taken)
	health.died.connect(_on_died)
	visual.position.y = -1.9
	visual.play(&"idle")


func _exit_tree() -> void:
	if director != null:
		director.release(self)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_state_ticks += 1
	match state:
		State.SPAWN:
			visual.position.y = lerpf(-1.9, 0.0, minf(float(_state_ticks) / SPAWN_TICKS, 1.0))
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
		State.DEAD:
			_fly(delta)
			return
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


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
			visual.play(data.attack.animation, data.attack.total_ticks())
			_warning = effects.ground_warning(self, data.attack.radius, data.attack.arc_deg, data.attack.startup_ticks)
		State.HURT:
			visual.position.y = 0.0
			visual.play(&"hurt", HURT_TICKS, 0.02)
		State.DEAD:
			visual.play(&"death", 30, 0.02)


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
	elif distance < REQUEST_RANGE and director.request(self, data.attack.cost):
		_slot_ticks = SLOT_TICKS
	if _slot_ticks > 0:
		if distance <= data.attack.max_range and director.is_on_screen(self) \
				and HitQuery.is_clear(get_world_3d().direct_space_state, global_position, player.global_position):
			_face(toward, TAU)
			_change_state(State.ATTACK)
			return
		_walk_to(player.global_position, data.speed, delta)
		_face(toward, 10.0 * delta)
		return
	var is_waiting: bool = distance < data.preferred_range + 1.2
	if is_waiting != (state == State.WAIT):
		_change_state(State.WAIT if is_waiting else State.CHASE)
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
	var attack: AttackData = data.attack
	_brake(delta, 40.0)
	if _state_ticks <= attack.startup_ticks / 2:
		var offset: Vector3 = player.global_position - global_position
		_face(Vector3(offset.x, 0.0, offset.z).normalized(), 5.0 * delta)
	if _state_ticks == attack.startup_ticks + 1:
		effects.play(&"enemy_swing")
	if _state_ticks > attack.startup_ticks and _state_ticks <= attack.startup_ticks + attack.active_ticks:
		_strike(attack)
	elif _state_ticks == attack.startup_ticks + attack.active_ticks + 1:
		_give_slot_back()
	if _state_ticks >= attack.total_ticks():
		_change_state(State.CHASE)


func _strike(attack: AttackData) -> void:
	if _attack_landed:
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for target: Hurtbox in HitQuery.find(space, global_position, get_facing(), attack.radius, attack.arc_deg, HitQuery.PLAYER_HURTBOX_MASK):
		var hit: Hit = Hit.new(roundi(attack.damage * damage_mult), get_facing(), attack.knockback, attack.heavy)
		_attack_landed = target.take(hit) or _attack_landed


func _brake(delta: float, amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount * delta)
	velocity.z = move_toward(velocity.z, 0.0, amount * delta)


func _face(direction: Vector3, max_step: float) -> void:
	if not direction.is_zero_approx():
		visual.rotation.y = rotate_toward(visual.rotation.y, ViewMath.facing_yaw(direction), max_step)


func _on_hit_taken(hit: Hit) -> void:
	_last_hit = hit
	visual.flash(Color(1.0, 1.0, 1.0, 0.85))
	effects.damage_number(global_position + Vector3.UP * 2.0, hit.damage, hit.critical)
	effects.hit_burst(global_position + Vector3.UP * 1.1, hit.direction, hit.critical)
	_face(-hit.direction, TAU)
	_change_state(State.HURT)
	velocity = hit.direction * hit.knockback


func _on_died() -> void:
	_change_state(State.DEAD)
	remove_from_group(&"enemies")
	collision_layer = 0
	hurtbox.set_deferred(&"monitorable", false)
	var push: float = 5.0 + _last_hit.knockback * 0.7
	velocity = _last_hit.direction * push + Vector3.UP * randf_range(5.0, 7.0)
	_spin = Vector3(-randf_range(7.0, 11.0), randf_range(-4.0, 4.0), 0.0)
	effects.play(&"enemy_death")
	died.emit(self)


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
