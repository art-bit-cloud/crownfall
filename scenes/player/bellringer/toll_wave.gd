class_name TollWave
extends BellRite
## Badalada: the sound of the bell goes ahead in a line and opens whoever it goes through.

const WAVE: Shader = preload("res://scenes/player/bellringer/bell_wave.gdshader")
const PACE: float = 0.46
const FRONTS: int = 4
const APART: float = 0.85
const FADE: int = 14
const PROFILE: Array[Vector2] = [Vector2(0.0, 0.02), Vector2(0.12, 0.42), Vector2(0.30, 0.68), Vector2(0.55, 0.87), Vector2(0.80, 0.96), Vector2(1.0, 1.0)]

static var _bowl: ArrayMesh

var _from: Vector3
## Where the sound goes, and who flies there, if it is the one that she calls.
var _toward: Vector3
var _high: Enemy
var _far: float = 0.0
var _reach: float = 0.0
var _over: int = 0
var _struck: Array[Hurtbox] = []
var _fronts: Array[MeshInstance3D] = []
var _paints: Array[ShaderMaterial] = []


func _open(_spot: Vector3) -> void:
	if _bowl == null:
		_bowl = BellLook.lathe(PROFILE, 0.55)
	_from = player.global_position
	_far = 0.9
	_toward = way
	if is_instance_valid(player._target) and player._target.is_over(_from):
		_high = player._target
		_climb()
	else:
		_reach = _free_way()
	for i: int in FRONTS:
		var front: MeshInstance3D = MeshInstance3D.new()
		front.mesh = _bowl
		front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material: ShaderMaterial = paint(WAVE, [2.2, 1.3, 0.8, 0.5][i])
		front.material_override = material
		add_child(front)
		_fronts.append(front)
		_paints.append(material)
	_place()
	effects.play_at(&"toll", _from + Vector3.UP * 1.4)
	effects.lamp(_from + way * 1.4 + Vector3.UP * 1.4, GOLD, 3.0, 7.0, 0.4)
	effects.shake(0.28)
	strike(_from, 1.9, attack, _struck, way, 150.0)


## Up to who flies, and a little beyond.
func _climb() -> void:
	if not is_instance_valid(_high) or not _high.is_alive() or _struck.has(_high.hurtbox):
		return
	var goal: Vector3 = _high.heart() - (_from + Vector3.UP * 1.25)
	_toward = goal.normalized()
	_reach = goal.length() + 1.5


## Up to the first wall.
func _free_way() -> float:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var far: float = 1.0
	var at: Vector3 = _from
	while far < attack.reach:
		var next: Vector3 = effects.ground(Vector3(_from.x + way.x * far, at.y, _from.z + way.z * far))
		if absf(next.y - at.y) > 1.2 or not HitQuery.is_clear(space, at, next):
			break
		at = next
		far += 0.8
	return minf(far, attack.reach)


func _tick() -> void:
	if _high != null:
		_climb()
	if _far < _reach:
		_far = minf(_far + PACE, _reach)
		var where: Vector3 = _ground(_far)
		strike(where, attack.radius, attack, _struck, way)
		if ticks % 3 == 0:
			if _high == null:
				effects.dust(where, way, 4)
			effects.lamp(where + Vector3.UP, GOLD, 1.4, 5.0, 0.25)
	else:
		_over += 1
		if _over > FADE:
			queue_free()
			return
	_place()


func _ground(far: float) -> Vector3:
	if _high != null:
		return _from + _toward * far
	return effects.ground(Vector3(_from.x + way.x * far, _from.y, _from.z + way.z * far))


func _place() -> void:
	for i: int in FRONTS:
		var far: float = _far - i * APART + _over * PACE * 0.35
		_fronts[i].visible = far > 0.5
		var size: float = lerpf(0.55, attack.radius * 1.15, clampf(far / 5.0, 0.0, 1.0)) * (1.0 - i * 0.07)
		# The bowl opens to where it goes.
		var facing: Basis = Basis.looking_at(_toward) * Basis(Vector3.RIGHT, -PI * 0.5)
		_fronts[i].global_transform = Transform3D(facing.scaled_local(Vector3(size, 1.2, size)), _from + _toward * far + Vector3.UP * 1.25)
		_paints[i].set_shader_parameter(&"light", (1.0 - float(_over) / FADE) * smoothstep(0.5, 1.4, far))
