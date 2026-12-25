class_name Player
extends CharacterBody3D
## Movement, three-hit combo, Spin, dodge and potion. All timing in ticks of 1/60 s.

signal landed_hit(heavy: bool)
signal was_hit(heavy: bool)
signal died

enum State { MOVE, ATTACK, DODGE, KNOCKDOWN, DEAD }

const BUFFER_TICKS: int = 10
const COMBO_MEMORY_TICKS: int = 24
const DODGE_TICKS: int = 18
const DODGE_SAFE_TICKS: int = 14
const DODGE_COOLDOWN: int = 45
const DODGE_DISTANCE: float = 4.5
const HURT_SAFE_TICKS: int = 20
const KNOCKDOWN_TICKS: int = 36
const POTION_COOLDOWN: int = 1200
const POTION_HEAL: float = 0.5
const CRIT_CHANCE: float = 0.1
const CRIT_MULT: float = 2.0
## Drawing and sheathing the sword, and the tick when it changes place.
const DRAW_TICKS: int = 22
const DRAW_GRAB: int = 9
const SHEATHE_TICKS: int = 26
const SHEATHE_DROP: int = 15
const WALK_MASK: int = 5
const DODGE_MASK: int = 1
const COMBO: Array[AttackData] = [
	preload("res://data/attacks/attack_1.tres"),
	preload("res://data/attacks/attack_2.tres"),
	preload("res://data/attacks/attack_3.tres"),
]
const SPIN: AttackData = preload("res://data/attacks/spin.tres")

## Share of the full speed while the walk key is held, and the push where running starts.
const WALK_FACTOR: float = 0.35
const WALK_LIMIT: float = 0.55
## Ground speed (m/s) that the feet have in each clip.
const WALK_CLIP_SPEED: float = 1.8
const RUN_CLIP_SPEED: float = 8.0

@export var speed: float = 6.0
@export var acceleration: float = 80.0
@export var turn_speed: float = 22.0

## Main sets both every tick. aim_direction is zero unless the mouse points somewhere.
var view_yaw: float = 0.0
var aim_direction: Vector3 = Vector3.ZERO
var effects: Effects
var camera: Camera3D
var state: State = State.MOVE
var potion_ticks: int = 0
var spin_ticks: int = 0
## Combat stance: sword in the hand. Off, it stays on the back until the player attacks.
var is_armed: bool = true

var _stance_ticks: int = 0
var _state_ticks: int = 0
var _buffered: StringName = &""
var _buffer_ticks: int = 0
var _combo_index: int = 0
var _combo_memory: int = 0
var _dodge_cooldown: int = 0
var _hurt_safe: int = 0
var _attack: AttackData
var _startup: int = 0
var _active: int = 0
var _recovery: int = 0
var _chain_from: int = 0
var _reach: float = 1.0
var _blade_damage: float = 1.0
var _already_hit: Array[Hurtbox] = []
var _stopped_time: bool = false
var _direction: Vector3 = Vector3.FORWARD
var _lunge_speed: float = 0.0
var _target: Enemy

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: CharacterVisual = $Visual
@onready var _ring: MeshInstance3D = $TargetRing


func _ready() -> void:
	health.setup(Session.get_max_health())
	health.died.connect(_on_died)
	hurtbox.hit_taken.connect(_on_hit_taken)
	Session.stats_changed.connect(_on_stats_changed)
	Session.leveled_up.connect(_on_leveled_up)
	_on_stats_changed()
	visual.sheathe(not is_armed)
	visual.play(_clip(&"idle"))


func _physics_process(delta: float) -> void:
	_read_buffer()
	if HitStop.is_active():
		return
	_state_ticks += 1
	_count_down()
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction: Vector3 = ViewMath.ground_direction(input, view_yaw)
	if state != State.DEAD and state != State.KNOCKDOWN:
		_use_buffer(direction)
	match state:
		State.MOVE:
			if Input.is_action_pressed(&"walk"):
				direction = direction.limit_length(WALK_FACTOR)
			_move(direction, 1.0, delta)
			_play_steps(direction.length())
		State.ATTACK:
			_attack_tick(direction, delta)
		State.DODGE:
			velocity = _direction * (DODGE_DISTANCE * 60.0 / DODGE_TICKS)
			if _state_ticks > DODGE_TICKS:
				velocity = _direction * speed
				_change_state(State.MOVE)
		State.KNOCKDOWN:
			_move(Vector3.ZERO, 1.0, delta * 0.4)
			if _state_ticks >= KNOCKDOWN_TICKS:
				_change_state(State.MOVE)
		State.DEAD:
			_move(Vector3.ZERO, 1.0, delta)
	hurtbox.invulnerable = is_invulnerable()
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	_update_ring(direction)


func get_facing() -> Vector3:
	return -visual.global_basis.z


func get_dodge_cooldown() -> int:
	return _dodge_cooldown


func is_dead() -> bool:
	return state == State.DEAD


func is_invulnerable() -> bool:
	return state == State.DEAD or state == State.KNOCKDOWN or _hurt_safe > 0 \
			or (state == State.DODGE and _state_ticks <= DODGE_SAFE_TICKS)


func respawn(where: Vector3) -> void:
	state = State.MOVE
	_state_ticks = 0
	_buffered = &""
	_target = null
	potion_ticks = 0
	spin_ticks = 0
	velocity = Vector3.ZERO
	global_position = where
	reset_physics_interpolation()
	health.setup(Session.get_max_health())
	visual.play(_clip(&"idle"))
	_hurt_safe = 60


func _change_state(new_state: State) -> void:
	state = new_state
	_state_ticks = 0
	collision_mask = DODGE_MASK if state == State.DODGE else WALK_MASK
	match state:
		State.DODGE:
			_state_ticks = 1
			_dodge_cooldown = DODGE_COOLDOWN
			visual.play(&"dodge", DODGE_TICKS, 0.03)
			effects.play(&"dodge")
		State.ATTACK:
			_state_ticks = 1
			_arm_now()
		State.KNOCKDOWN:
			visual.play(&"hurt", KNOCKDOWN_TICKS, 0.03)
		State.DEAD:
			visual.play(&"death", 45, 0.05)


## The hand moves first and the sword changes place when it gets there.
func _toggle_stance() -> void:
	is_armed = not is_armed
	_stance_ticks = DRAW_TICKS if is_armed else SHEATHE_TICKS
	visual.play(&"draw" if is_armed else &"sheathe", _stance_ticks, 0.08)
	effects.play(&"equip")


## An attack never waits for the sword.
func _arm_now() -> void:
	is_armed = true
	_stance_ticks = 0
	visual.sheathe(false)


func _clip(clip: StringName) -> StringName:
	if is_armed:
		return clip
	return {&"idle": &"relax", &"walk": &"walk_relax", &"run": &"run_relax"}[clip]


func _count_down() -> void:
	if _stance_ticks > 0:
		_stance_ticks -= 1
		if _stance_ticks == (DRAW_TICKS - DRAW_GRAB if is_armed else SHEATHE_TICKS - SHEATHE_DROP):
			visual.sheathe(not is_armed)
	potion_ticks = maxi(potion_ticks - 1, 0)
	spin_ticks = maxi(spin_ticks - 1, 0)
	_dodge_cooldown = maxi(_dodge_cooldown - 1, 0)
	_hurt_safe = maxi(_hurt_safe - 1, 0)
	_buffer_ticks = maxi(_buffer_ticks - 1, 0)
	if _buffer_ticks == 0:
		_buffered = &""
	if state != State.ATTACK:
		_combo_memory = maxi(_combo_memory - 1, 0)
		if _combo_memory == 0:
			_combo_index = 0


## One slot, last command wins. Holding attack repeats it.
## A command that is far from ready does not take the slot, so mashing it never stops the attack.
func _read_buffer() -> void:
	for action: StringName in [&"attack", &"spin", &"dodge"]:
		var wait: int = spin_ticks if action == &"spin" else (_dodge_cooldown if action == &"dodge" else 0)
		if Input.is_action_just_pressed(action) and wait <= BUFFER_TICKS:
			_buffered = action
			_buffer_ticks = BUFFER_TICKS + 1
	if _buffered == &"" and Input.is_action_pressed(&"attack"):
		_buffered = &"attack"
		_buffer_ticks = 2
	if Input.is_action_just_pressed(&"potion"):
		_drink()
	if Input.is_action_just_pressed(&"stance") and state == State.MOVE and _stance_ticks == 0:
		_toggle_stance()


func _use_buffer(direction: Vector3) -> void:
	var can_act: bool = state == State.MOVE or (state == State.ATTACK and _can_chain())
	match _buffered:
		&"dodge":
			if state == State.DODGE or _dodge_cooldown > 0:
				return
			_direction = direction.normalized() if not direction.is_zero_approx() else get_facing()
			_face(_direction)
			_change_state(State.DODGE)
		&"spin":
			if not can_act or spin_ticks > 0:
				return
			spin_ticks = SPIN.cooldown_ticks
			_start_attack(SPIN, direction)
		&"attack":
			if not can_act:
				return
			_start_attack(COMBO[_combo_index], direction)
			_combo_index = (_combo_index + 1) % COMBO.size()
		_:
			return
	_buffered = &""


func _can_chain() -> bool:
	return _attack.chain_from >= 0 and _state_ticks > _startup + _active + _chain_from


func _start_attack(attack: AttackData, direction: Vector3) -> void:
	_attack = attack
	var pace: float = 1.0
	_reach = 1.0
	_blade_damage = 1.0
	if attack != SPIN:
		var weapon: ItemData = Session.inventory.equipped[ItemData.Slot.WEAPON].data
		pace = weapon.get_speed()
		_reach = weapon.get_reach()
		_blade_damage = weapon.get_damage()
	_startup = roundi(attack.startup_ticks / pace)
	_active = roundi(attack.active_ticks / pace)
	_recovery = roundi(attack.recovery_ticks / pace)
	_chain_from = roundi(attack.chain_from / pace)
	_already_hit.clear()
	_stopped_time = false
	_combo_memory = COMBO_MEMORY_TICKS
	_target = _find_target(direction)
	var target_distance: float = -1.0
	if _target != null:
		var offset: Vector3 = _target.global_position - global_position
		offset.y = 0.0
		target_distance = offset.length()
		_direction = offset / target_distance if target_distance > 0.01 else get_facing()
	else:
		var wanted: Vector3 = aim_direction if not aim_direction.is_zero_approx() else direction
		_direction = wanted.normalized() if not wanted.is_zero_approx() else get_facing()
	_lunge_speed = 0.0 if attack == SPIN else AimAssist.lunge_distance(target_distance) * 60.0 / _startup
	_face(_direction)
	_change_state(State.ATTACK)
	visual.play(attack.animation, _startup + _active + _recovery, 0.03)


func _attack_tick(direction: Vector3, delta: float) -> void:
	if _attack == SPIN:
		_move(direction, 0.6, delta, false)
	elif _state_ticks <= _startup:
		velocity = Vector3(_direction.x * _lunge_speed, velocity.y, _direction.z * _lunge_speed)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
	if _state_ticks == _startup + 1:
		effects.slash(global_position, _direction, _attack.radius * _reach, _attack.arc_deg, _attack == COMBO[1])
		effects.play(&"swing_heavy" if _attack.hit_stop > 2 else &"swing")
	if _state_ticks > _startup and _state_ticks <= _startup + _active:
		_strike()
	var is_over: bool = _state_ticks >= _startup + _active + _recovery
	if is_over or (_can_chain() and not direction.is_zero_approx()):
		_change_state(State.MOVE)


func _strike() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var found: Array[Hurtbox] = HitQuery.find(space, global_position, _direction,
			_attack.radius * _reach, _attack.arc_deg, HitQuery.ENEMY_HURTBOX_MASK)
	var any_critical: bool = false
	var any_hit: bool = false
	for target: Hurtbox in found:
		if _already_hit.has(target):
			continue
		_already_hit.append(target)
		var critical: bool = randf() < CRIT_CHANCE
		var amount: float = Session.get_attack() * _attack.damage * _blade_damage * (CRIT_MULT if critical else 1.0)
		var push: Vector3 = target.global_position - global_position
		push.y = 0.0
		push = push.normalized() if push.length() > 0.05 else _direction
		if target.take(Hit.new(roundi(amount), push, _attack.knockback, false, critical, _attack == SPIN)):
			any_hit = true
			any_critical = any_critical or critical
	if any_hit and not _stopped_time:
		_stopped_time = true
		HitStop.request(4 if any_critical else _attack.hit_stop)
		effects.play(&"hit_heavy" if any_critical or _attack.hit_stop > 2 else &"hit")
		landed_hit.emit(any_critical or _attack.hit_stop > 2)


func _find_target(direction: Vector3) -> Enemy:
	var wanted: Vector3 = aim_direction if not aim_direction.is_zero_approx() else direction
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var enemies: Array[Enemy] = []
	var offsets: Array[Vector3] = []
	var seen: Array[bool] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		var offset: Vector3 = enemy.global_position - global_position
		if offset.length() > AimAssist.RANGE or not HitQuery.is_clear(space, global_position, enemy.global_position):
			continue
		enemies.append(enemy)
		offsets.append(offset)
		seen.append(camera == null or camera.is_position_in_frustum(enemy.global_position + Vector3.UP))
	# Without a direction, whoever is on screen comes first.
	if wanted.is_zero_approx() and seen.has(true):
		for i: int in range(enemies.size() - 1, -1, -1):
			if not seen[i]:
				enemies.remove_at(i)
				offsets.remove_at(i)
	var current: int = enemies.find(_target) if is_instance_valid(_target) else -1
	var best: int = AimAssist.pick(wanted, offsets, current)
	return enemies[best] if best >= 0 else null


func _update_ring(direction: Vector3) -> void:
	if Engine.get_physics_frames() % 4 == 0 and state == State.MOVE:
		_target = _find_target(direction)
	var has_target: bool = is_instance_valid(_target) and _target.is_alive() and state != State.DEAD
	_ring.visible = has_target
	if has_target:
		_ring.global_position = _target.global_position + Vector3.UP * 0.04


## A light push on the stick, or the walk key, walks. The steps follow the speed on the ground.
func _play_steps(push: float) -> void:
	if is_zero_approx(push):
		if _stance_ticks == 0:
			visual.play(_clip(&"idle"), 0, 0.15)
	elif push <= WALK_LIMIT:
		visual.play(_clip(&"walk"), 0, 0.15, push * speed / WALK_CLIP_SPEED)
	else:
		visual.play(_clip(&"run"), 0, 0.12, push * speed / RUN_CLIP_SPEED)


func _move(direction: Vector3, factor: float, delta: float, turn: bool = true) -> void:
	var ground: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	ground = ground.move_toward(direction * speed * factor, acceleration * delta)
	velocity = Vector3(ground.x, velocity.y, ground.z)
	if turn and not direction.is_zero_approx():
		visual.rotation.y = rotate_toward(visual.rotation.y, ViewMath.facing_yaw(direction), turn_speed * delta)


func _face(direction: Vector3) -> void:
	visual.rotation.y = ViewMath.facing_yaw(direction)


func _drink() -> void:
	if potion_ticks > 0 or is_dead() or health.health >= health.max_health:
		return
	potion_ticks = POTION_COOLDOWN
	heal(POTION_HEAL)
	effects.play(&"potion")


func heal(fraction: float) -> void:
	var amount: int = roundi(health.max_health * fraction)
	health.heal(amount)
	effects.heal_number(global_position + Vector3.UP * 2.2, amount)


func _on_hit_taken(hit: Hit) -> void:
	_hurt_safe = HURT_SAFE_TICKS
	hurtbox.invulnerable = true
	visual.flash(Color(1.0, 0.25, 0.1, 0.7), 8)
	effects.play(&"player_hurt")
	was_hit.emit(hit.heavy)
	if hit.heavy:
		_change_state(State.KNOCKDOWN)
		velocity = hit.direction * hit.knockback


func _on_died() -> void:
	_change_state(State.DEAD)
	died.emit()


func _on_stats_changed() -> void:
	health.set_max(Session.get_max_health())
	var weapon: ItemInstance = Session.inventory.equipped[ItemData.Slot.WEAPON]
	var armor: ItemInstance = Session.inventory.equipped[ItemData.Slot.ARMOR]
	visual.hold(weapon.data.scene, weapon.rarity)
	visual.wear(armor.rarity if armor != null else -1)


func _on_leveled_up(_level: int) -> void:
	if is_dead():
		return
	health.setup(Session.get_max_health())
	effects.level_up(self)
