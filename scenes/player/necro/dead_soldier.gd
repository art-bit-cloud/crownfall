class_name DeadSoldier
extends Node3D
## One of the dead of the Cortejo. It has no body for the enemies: it only strikes, for some seconds or until it is spent.

enum State { RISE, HUNT, STRIKE, RUSH, END }

const BODY: PackedScene = preload("res://assets/models/skeleton.glb")
## Blows of the thief that count at the same share of the clip.
const BLOWS: Array[StringName] = [&"attack_chop", &"attack_sweep", &"attack_thrust"]
const BLAST: AttackData = preload("res://data/attacks/necro_blast.tres")
const RISE_TICKS: int = 34
const LIFE_TICKS: int = 720
const STRIKE_TICKS: int = 42
const CONTACT_TICK: int = 15
const CONTACT: float = 0.43
const PAUSE_TICKS: int = 16
const SPEED: float = 5.4
const RUSH_SPEED: float = 10.5
const RUSH_LIMIT: int = 75
const CLIP_SPEED: float = 4.0
const SIGHT: float = 13.0
const TOUCH: float = 1.35

var _player: Player
var _attack: AttackData
var _effects: Effects
var _visual: CharacterVisual
var _meshes: Array[MeshInstance3D] = []
var _state: State = State.RISE
var _ticks: int = 0
var _age: int = 0
var _pause: int = 0
var _way: int = 0
var _facing: Vector3 = Vector3.FORWARD
var _goal: Enemy
var _wait: int = 0


func setup(player: Player, attack: AttackData, facing: Vector3, order: int) -> void:
	_player = player
	_attack = attack
	_effects = player.effects
	_facing = facing
	_way = order % Enemy.WAYS
	_pause = order * 7


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_to_group(&"cortege")
	_visual = CharacterVisual.new()
	var model: Node = BODY.instantiate()
	model.name = "Model"
	_visual.add_child(model)
	add_child(_visual)
	_meshes = NecroPaint.dress(_visual, 0.9)
	NecroPaint.tell(_meshes, &"heat", 0.35)
	_visual.rotation.y = ViewMath.facing_yaw(_facing)
	_visual.position.y = -2.1
	_visual.play(StringName("idle_%d" % _way))


## Still there to be told what to do.
## who: only the ones that this hero called. Null asks for any.
func obeys(who: Player = null) -> bool:
	return _state in [State.RISE, State.HUNT, State.STRIKE] and (who == null or who == _player)


## Runs to somebody and bursts. The others wait a little, so that the bursts come one after the other.
func give_up(wait: int) -> void:
	_wait = wait
	_goal = null
	_go(State.RUSH)
	NecroPaint.tell(_meshes, &"heat", 1.0)
	_visual.flash(Color(0.4, 1.0, 0.6, 0.5), 8)


func _go(state: State) -> void:
	_state = state
	_ticks = 0


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_ticks += 1
	_age += 1
	if not is_instance_valid(_player) or (_player.is_dead() and obeys()):
		if _state != State.END:
			_crumble()
	match _state:
		State.RISE:
			_rise()
		State.HUNT:
			_hunt(delta)
		State.STRIKE:
			_strike()
		State.RUSH:
			_rush(delta)
		State.END:
			var share: float = _ticks / 40.0
			NecroPaint.tell(_meshes, &"dissolve", share)
			NecroPaint.tell(_meshes, &"burst", share * (1.0 if _wait >= 0 else 0.25))
			if _ticks >= 40:
				queue_free()
	if _age >= LIFE_TICKS and _state == State.HUNT:
		_crumble()


func _rise() -> void:
	if _ticks == 1:
		var hole: Vector3 = _effects.ground(global_position)
		_effects.quake(hole, 0.8)
		_effects.card(Rite.HERO, &"skill_4", hole, 2.4)
		_effects.play_at(&"enemy_spawn", hole)
	# it claws its way out: two pulls
	var share: float = 0.55 * smoothstep(0.0, 0.42, _ticks / float(RISE_TICKS)) + 0.45 * smoothstep(0.55, 1.0, _ticks / float(RISE_TICKS))
	_visual.position.y = -2.1 * (1.0 - share)
	_visual.rotation.x = -0.35 * (1.0 - share)
	if _ticks >= RISE_TICKS:
		_visual.rotation.x = 0.0
		_go(State.HUNT)


func _look_for() -> void:
	_goal = null
	var best: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or not enemy.is_alive() or enemy.is_over(global_position) or enemy.global_position.distance_to(_player.global_position) > SIGHT:
			continue
		var far: float = enemy.global_position.distance_to(global_position) - (3.0 if enemy == _player.locked else 0.0)
		# Not all of them on the same one.
		for other: Node in get_tree().get_nodes_in_group(&"cortege"):
			if other != self and (other as DeadSoldier)._goal == enemy:
				far += 2.5
		if far < best and HitQuery.is_clear(get_world_3d().direct_space_state, global_position, enemy.global_position):
			best = far
			_goal = enemy


func _touches() -> bool:
	return _goal != null and _flat(_goal.global_position - global_position).length() < TOUCH + _goal.hurtbox.body_radius - 0.4


func _hunt(delta: float) -> void:
	_pause = maxi(_pause - 1, 0)
	if _goal == null or not is_instance_valid(_goal) or not _goal.is_alive() or _ticks % 20 == 0:
		_look_for()
	if _goal != null:
		if _touches():
			_turn(_goal.global_position - global_position, delta)
			if _pause == 0:
				_go(State.STRIKE)
				_visual.play(StringName("%s_%d" % [BLOWS.pick_random(), _way]), STRIKE_TICKS, 0.1, 1.0, CONTACT, CONTACT_TICK - 1)
				_effects.play_at(&"enemy_swing", global_position, 0.85)
			else:
				_visual.play(StringName("idle_%d" % _way), 0, 0.15)
			return
		_walk(_goal.global_position - global_position, SPEED, delta)
		return
	var home: Vector3 = _flat(_player.global_position - global_position)
	if home.length() > 3.2:
		_walk(home, SPEED * clampf(home.length() / 5.0, 0.7, 1.3), delta)
	else:
		_visual.play(StringName("idle_%d" % _way), 0, 0.2)


func _strike() -> void:
	if _ticks == CONTACT_TICK:
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		for target: Hurtbox in HitQuery.find(space, global_position, _facing, 1.9, 110.0, HitQuery.ENEMY_HURTBOX_MASK):
			_player.strike_from(target, _attack, _facing, global_position, 0)
	if _ticks >= STRIKE_TICKS:
		_pause = PAUSE_TICKS + randi() % 10
		_go(State.HUNT)


func _rush(delta: float) -> void:
	if _ticks <= _wait:
		return
	if _goal == null or not is_instance_valid(_goal) or not _goal.is_alive():
		_look_for()
	var way: Vector3 = _goal.global_position - global_position if _goal != null else _facing
	_walk(way, RUSH_SPEED, delta)
	if _touches() or _ticks - _wait >= (RUSH_LIMIT if _goal != null else 26):
		_burst()


func _burst() -> void:
	var where: Vector3 = _effects.ground(global_position)
	_effects.card(Rite.HERO, &"skill_2", where + Vector3.UP * 1.0, 4.4)
	_effects.card(Rite.HERO, &"attack_4", where, 5.0)
	_effects.glow(Rite.HERO, where + Vector3.UP, 2.4, 0.35)
	_effects.quake(where, BLAST.radius * 0.8, &"brute_slam", Rite.GREEN)
	var order: int = 0
	for target: Hurtbox in HitQuery.find(get_world_3d().direct_space_state, where, _facing, BLAST.radius, 360.0, HitQuery.ENEMY_HURTBOX_MASK):
		var push: Vector3 = _flat(target.global_position - where)
		_player.strike_from(target, BLAST, push.normalized() if push.length() > 0.05 else _facing, where, order)
		order += 1
	_wait = 0
	_go(State.END)


## Its time is over: it falls apart where it stands.
func _crumble() -> void:
	_wait = -1
	_go(State.END)
	_effects.dust(global_position, Vector3.UP, 5)
	if is_instance_valid(_player) and not get_tree().get_nodes_in_group(&"cortege").any(func(node: Node) -> bool: return (node as DeadSoldier).obeys(_player)):
		Cortege.rest_of(_player, Cortege.REST_ALONE)


func _walk(way: Vector3, speed: float, delta: float) -> void:
	var ahead: Vector3 = _flat(way).normalized()
	for other: Node in get_tree().get_nodes_in_group(&"cortege"):
		var off: Vector3 = _flat(global_position - (other as Node3D).global_position)
		if other != self and off.length() < 1.1:
			ahead += off * 0.8
	_turn(ahead, delta)
	var next: Vector3 = global_position + ahead.normalized() * speed * delta
	if HitQuery.is_clear(get_world_3d().direct_space_state, global_position, next + ahead.normalized() * 0.4):
		var floor_place: Vector3 = _effects.ground(next)
		if absf(floor_place.y - global_position.y) < 1.0:
			next.y = move_toward(global_position.y, floor_place.y, 8.0 * delta)
			global_position = next
	_visual.roam(StringName("walk_%d" % _way), speed / CLIP_SPEED, 0.15)


func _turn(way: Vector3, delta: float) -> void:
	way = _flat(way)
	if way.length() < 0.02:
		return
	_visual.rotation.y = rotate_toward(_visual.rotation.y, ViewMath.facing_yaw(way.normalized()), 12.0 * delta)
	_facing = Vector3.FORWARD.rotated(Vector3.UP, _visual.rotation.y)


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)
