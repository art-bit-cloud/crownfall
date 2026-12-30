class_name EnemyBar
extends MeshInstance3D
## Health bar over the head of an enemy. Always faces the camera. The part just lost stays pale for a moment.
## The bar of an elite is large and always there; the common ones show theirs only while they are being hurt.

const SHADER: Shader = preload("res://scenes/enemies/enemy_bar.gdshader")
const ELITE_SIZE: Vector2 = Vector2(1.6, 0.17)
const COMMON_SIZE: Vector2 = Vector2(0.95, 0.105)
const LOST_WAIT: float = 0.35
const LOST_SPEED: float = 0.7
## Seconds without a wound until the bar of a common one is gone, and how long it takes to fade.
const STAYS: float = 4.0
const FADES: float = 0.5

var _material: ShaderMaterial = ShaderMaterial.new()
var _is_elite: bool
var _part: float = 1.0
var _lost: float = 1.0
var _calm: float = 0.0


func _init(is_elite: bool = true) -> void:
	_is_elite = is_elite
	var quad: QuadMesh = QuadMesh.new()
	quad.size = ELITE_SIZE if is_elite else COMMON_SIZE
	mesh = quad
	_material.shader = SHADER
	_material.set_shader_parameter(&"size", quad.size)
	_material.set_shader_parameter(&"is_elite", is_elite)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_process(false)


func follow(health: HealthComponent) -> void:
	_part = float(health.health) / health.max_health
	_lost = _part
	visible = _is_elite and _part > 0.0
	_paint()
	health.changed.connect(_show)


func _show(health: int, max_health: int) -> void:
	var now: float = float(health) / max_health
	if now < _part:
		_calm = 0.0
	_part = now
	_lost = maxf(_lost, now)
	visible = health > 0 and (_is_elite or (now < 1.0 and _calm < STAYS))
	set_process(visible)
	_paint()


func _process(delta: float) -> void:
	_calm += delta
	if _calm > LOST_WAIT:
		_lost = move_toward(_lost, _part, LOST_SPEED * delta)
	if not _is_elite and _calm >= STAYS:
		visible = false
	if not visible or (_is_elite and _calm > LOST_WAIT and _lost <= _part):
		set_process(false)
	_paint()


func _paint() -> void:
	_material.set_shader_parameter(&"amount", _part)
	_material.set_shader_parameter(&"lost", _lost)
	_material.set_shader_parameter(&"seen", 1.0 if _is_elite else clampf((STAYS - _calm) / FADES, 0.0, 1.0))
