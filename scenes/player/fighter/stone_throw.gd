class_name StoneThrow
extends FighterRite
## Pedrada: he digs his hands in the floor, tears a piece of it out, lifts it over his head and throws it. Whoever it hits is left open for the group.
## A stone from ground that was already broken comes out bigger.

const SHADER: Shader = preload("res://scenes/effects/scar_stone.gdshader")
const TEARS: int = 6
const SPEED: float = 0.42
const FAR: float = 13.0
const ALONE: float = 9.0
const SIZE: float = 0.55
const BIGGER: float = 1.35
const HOLE: float = 1.15

var _stone: MeshInstance3D
var _paint: ShaderMaterial
var _size: float = SIZE
var _blow: AttackData
var _flies: bool = false
var _from: Vector3
var _to: Vector3
var _flight: int = 0
var _flown: int = 0
var _turn: Vector3
## Who flies: the stone goes up to it and does not break the ground.
var _high: Enemy


func _open(_spot: Vector3) -> void:
	top_level = true
	_blow = attack
	var hole: Vector3 = player.global_position + way * 0.75
	if effects.scars.is_broken(hole):
		_size *= BIGGER
		_blow = attack.duplicate() as AttackData
		_blow.damage *= BIGGER
		_blow.radius *= 1.2
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"is_loose", true)
	effects.scars.dress(_paint, hole)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.5
	ball.height = 0.86
	ball.radial_segments = 8
	ball.rings = 4
	_stone = MeshInstance3D.new()
	_stone.mesh = ball
	_stone.material_override = _paint
	_stone.visible = false
	add_child(_stone)
	_turn = Vector3(randf_range(5.0, 7.0), randf_range(-2.0, 2.0), 0.0)


func _tick() -> void:
	if _flies:
		_fly()
		return
	if not is_going():
		_crumble()
		return
	_turn_to_sky()
	var hands: Vector3 = _hands()
	if ticks == TEARS:
		var hole: Vector3 = player.global_position + way * 0.75
		effects.scars.break_at(hole, HOLE)
		effects.dust(hole, Vector3.UP, 10)
		effects.play_at(&"hit_wall", hole, 0.7)
		effects.shake(0.18)
		_stone.visible = true
	if ticks >= TEARS:
		# It comes out of the ground and into his hands.
		var share: float = smoothstep(0.0, 1.0, clampf(float(ticks - TEARS) / 7.0, 0.0, 1.0))
		_stone.scale = Vector3.ONE * _size * 1.7 * lerpf(0.6, 1.0, share)
		_stone.global_position = hands - Vector3.UP * 0.5 * (1.0 - share)
		if ticks % 4 == 0 and share >= 1.0:
			effects.dust(_stone.global_position, Vector3.DOWN, 1)
	if ticks >= attack.startup_ticks - attack.rite_from:
		_throw()


## Between the two palms, and a little beyond them.
func _hands() -> Vector3:
	var right: Vector3 = player.visual.bone_point(&"hand_r")
	var left: Vector3 = player.visual.bone_point(&"hand_l")
	var arms: Vector3 = (right + left) * 0.5
	var chest: Vector3 = player.global_position + Vector3.UP * 1.25
	return arms + (arms - chest).normalized() * _size * 0.75


func _throw() -> void:
	_flies = true
	way = player.get_facing()
	_from = _stone.global_position
	var prey: Enemy = _prey()
	_high = prey if prey != null and prey.is_over(player.global_position) else null
	_to = _high.heart() if _high != null else effects.ground(prey.global_position if prey != null else player.global_position + way * ALONE)
	if prey == null and not HitQuery.is_clear(get_world_3d().direct_space_state, player.global_position, _to):
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP, _to + Vector3.UP, HitQuery.WORLD_MASK))
		if not hit.is_empty():
			_to = effects.ground(hit["position"] - way * 0.6)
	_flight = maxi(roundi(_from.distance_to(_to) / SPEED), 8)
	effects.play_at(&"swing_heavy", _from, 0.75)
	effects.punch(_from, way, true, GOLD)


## Who flies does not wait for the stone: he turns with it while he lifts.
func _turn_to_sky() -> void:
	var foe: Enemy = _sky_prey()
	if foe == null:
		return
	var to: Vector3 = (foe.global_position - player.global_position) * Vector3(1.0, 0.0, 1.0)
	if to.length() > 0.5:
		player.turn_at_once(player.get_facing().rotated(Vector3.UP, clampf(player.get_facing().signed_angle_to(to, Vector3.UP), -0.06, 0.06)))


func _sky_prey() -> Enemy:
	var foe: Enemy = player.locked if player.has_lock() else (player._target if is_instance_valid(player._target) else null)
	return foe if foe != null and foe.is_over(player.global_position) and player.far_to(foe) <= FAR else null


## The one that he looks at, or the locked one.
func _prey() -> Enemy:
	if player.has_lock() and player.far_to(player.locked) <= FAR:
		return player.locked
	if _sky_prey() != null:
		return _sky_prey()
	var best: Enemy = null
	var least: float = INF
	for enemy: Enemy in enemies(player.global_position, FAR + 4.0):
		var to: Vector3 = enemy.global_position - player.global_position
		to.y = 0.0
		var angle: float = way.angle_to(to)
		if player.far_to(enemy) > FAR or angle > deg_to_rad(38.0) or not HitQuery.is_clear(get_world_3d().direct_space_state, player.global_position, enemy.global_position):
			continue
		if to.length() * (1.0 + angle) < least:
			least = to.length() * (1.0 + angle)
			best = enemy
	return best


func _fly() -> void:
	_flown += 1
	if is_instance_valid(_high) and _high.is_alive():
		_to = _high.heart()
	var share: float = minf(float(_flown) / _flight, 1.0)
	_stone.global_position = _from.lerp(_to, share) + Vector3.UP * 4.0 * share * (1.0 - share) * minf(_flight * 0.035, 1.1)
	_stone.rotate_object_local(Vector3.RIGHT, _turn.x / 60.0)
	_stone.global_rotate(Vector3.UP, _turn.y / 60.0)
	if _flown % 2 == 0:
		effects.dust(_stone.global_position, -way, 1)
	if share >= 1.0:
		_land()


func _land() -> void:
	if _high != null:
		effects.play_at(&"hit_wall", _to, 0.6)
		effects.dust(_to, way, 16)
		effects.lamp(_to, GOLD, 1.6, 5.0, 0.3)
		effects.shake(0.3)
		strike(_to + Vector3.DOWN * HitQuery.CHEST_HEIGHT, _blow.radius, _blow, [], way)
		queue_free()
		return
	effects.scars.break_at(_to, _blow.radius * 0.62)
	effects.quake(_to, _blow.radius, &"brute_slam", player.hero.trail_color if is_instance_valid(player) else GOLD)
	effects.dust(_to + Vector3.UP * 0.3, Vector3.UP, 14)
	effects.lamp(_to + Vector3.UP, GOLD, 1.6, 5.0, 0.3)
	effects.shake(0.3)
	strike(_to, _blow.radius, _blow, [], way)
	queue_free()


## Somebody struck him before he could throw it.
func _crumble() -> void:
	if _stone.visible:
		effects.dust(_stone.global_position, Vector3.DOWN, 12)
	queue_free()
