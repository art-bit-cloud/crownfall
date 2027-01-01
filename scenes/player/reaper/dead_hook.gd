class_name DeadHook
extends ReaperRite
## Gancho dos Mortos: a dead giant that nobody sees plants its scythe behind the enemies and rakes all of them to his feet.

const BITE: int = 11
const HOME: int = 25
const GONE: int = 46
const SIZE: float = 2.3
## From the grip of the colossal scythe to the blade.
const ARM: float = 3.5
const WIDE: float = 2.4
const NEAR: float = 1.9

var _material: ShaderMaterial
var _scythe: Node3D
var _start: Vector3
var _far: float
var _dragged: Array[Enemy] = []
var _goals: Array[Vector3] = []
## Who flies: the scythe comes out over it and only takes that one.
var _high: Enemy
var _lift: float = 0.0


func _open(_spot: Vector3) -> void:
	_start = player.global_position
	_far = attack.reach
	if is_instance_valid(player._target) and player._target.is_over(_start):
		_high = player._target
	while _far > 3.0 and not HitQuery.is_clear(get_world_3d().direct_space_state, _start, _start + way * _far):
		_far -= 0.5
	_material = paint(1.7, _start.y - 0.4)
	_scythe = ghost(SIZE, _material)
	add_child(_scythe)
	_place()
	effects.play_at(&"gate_open", _start + way * _far, 1.3)


func _tick() -> void:
	if _high != null and ticks <= BITE:
		_follow()
	_place()
	if ticks < BITE and ticks % 3 == 1:
		# something runs under the stones, from his blade to the place where the other one comes out
		var under: Vector3 = effects.ground(_start + way * lerpf(1.8, _far, float(ticks) / BITE))
		effects.quake(under, 0.8, &"", VIOLET)
		effects.shadow_puff(under, 4)
	if ticks == BITE:
		_bite()
	if ticks > BITE and ticks <= HOME + 1:
		_drag()
	if ticks == HOME:
		effects.quake(effects.ground(_start + way * NEAR), 1.9, &"brute_slam", VIOLET)
		effects.shake(0.3)
	if ticks > HOME:
		_material.set_shader_parameter(&"progress", clampf(float(ticks - HOME) / (GONE - HOME), 0.0, 1.0))
	if ticks >= GONE:
		queue_free()


## It flies on while the scythe comes.
func _follow() -> void:
	if not is_instance_valid(_high) or not _high.is_alive():
		return
	way = flat(_start, _high.global_position)
	_far = maxf(Vector2(_high.global_position.x - _start.x, _high.global_position.z - _start.z).length(), NEAR)
	_lift = maxf(_high.global_position.y - _start.y, 0.0)


## Where the blade is, from him.
func _blade() -> float:
	return lerpf(_far, NEAR + 0.6, pow(clampf(float(ticks - BITE) / (HOME - BITE), 0.0, 1.0), 1.6))


## Out of the ground beyond them, up, down on them, and to him. The handle rises away from him, to hands that are not there.
func _place() -> void:
	var out: float = 1.0 - pow(1.0 - clampf(ticks / 7.0, 0.0, 1.0), 2.0)
	var fall: float = smoothstep(7.0, BITE, ticks)
	var back: float = clampf(float(ticks - BITE) / (HOME - BITE), 0.0, 1.0)
	var lean: float = deg_to_rad(lerpf(-8.0, -34.0, fall) + 10.0 * back)
	var turn: Basis = Basis.looking_at(-way) * Basis(Vector3.RIGHT, lean)
	var head: Vector3 = _start + way * _blade() + Vector3.UP * (lerpf(-2.0, 3.4, out) - 1.7 * fall + _lift * (1.0 - back))
	_scythe.global_basis = turn * Basis.from_scale(Vector3.ONE * SIZE)
	_scythe.global_position = head + turn.z * ARM


func _bite() -> void:
	if _high != null:
		effects.glow(WHO, _start + way * _far + Vector3.UP * (_lift + 1.8), 2.0, 0.3)
		effects.play_at(&"king_slam", _start + way * _far + Vector3.UP * _lift, 1.2)
		if is_instance_valid(_high) and _high.is_alive():
			reap(_high, attack, -way, true)
		return
	effects.quake(effects.ground(_start + way * _far), 2.0, &"king_slam", VIOLET)
	effects.glow(WHO, _start + way * _far + Vector3.UP, 2.0, 0.3)
	var across: Vector3 = way.cross(Vector3.UP)
	for enemy: Enemy in enemies(_start, _far + 2.0):
		if enemy.is_over(_start):
			continue
		var offset: Vector3 = enemy.global_position - _start
		var ahead: float = offset.dot(way)
		var aside: float = offset.dot(across)
		var body: float = maxf(enemy.hurtbox.body_radius - 0.4, 0.0)
		if ahead < 0.3 or ahead > _far + 1.0 + body or absf(aside) > WIDE + body or not HitQuery.is_clear(get_world_3d().direct_space_state, _start, enemy.global_position):
			continue
		var is_light: bool = enemy.can_be_held()
		reap(enemy, attack, -way, true)
		if is_light and enemy.is_alive() and enemy.state == Enemy.State.HURT:
			_dragged.append(enemy)
			_goals.append(_start + way * (NEAR + 0.25 * (_dragged.size() % 2)) + across * clampf(aside * 0.55, -1.2, 1.2))


## They go with the blade, from the moment when it reaches them, and stop where it stops.
func _drag() -> void:
	var share: float = clampf(float(ticks - BITE) / (HOME - BITE), 0.0, 1.0)
	var across: Vector3 = way.cross(Vector3.UP)
	for i: int in _dragged.size():
		var enemy: Enemy = _dragged[i]
		if not is_instance_valid(enemy) or enemy.state != Enemy.State.HURT:
			continue
		var offset: Vector3 = enemy.global_position - _start
		var goal: Vector3 = _goals[i] - _start
		var ahead: float = offset.dot(way)
		var edge: float = maxf(_blade() - 0.6, goal.dot(way))
		if ticks > HOME or ahead <= edge:
			enemy.velocity = Vector3(0.0, enemy.velocity.y, 0.0)
			continue
		var pull: Vector3 = way * (edge - ahead) + across * (goal.dot(across) - offset.dot(across)) * share * 0.5
		pull = (pull * 60.0).limit_length(48.0)
		enemy.velocity = Vector3(pull.x, enemy.velocity.y, pull.z)
		if ticks % 4 == 0:
			effects.dust(enemy.global_position, way, 3)
