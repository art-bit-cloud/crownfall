class_name HeartMark
extends MeshInstance3D
## Coração de Varda: the heart over the chest of who was marked by a critical blow. The next ability on it breaks it.

const SHADER: Shader = preload("res://scenes/player/gear/heart_mark.gdshader")
const TINT: Color = Color(1.0, 0.26, 0.16)
const SIZE: float = 0.85

var _host: Enemy
var _seconds: float
var _age: float = 0.0
var _left: float = 1.0
var _is_leaving: bool = false
var _paint: ShaderMaterial = ShaderMaterial.new()


func _init(host: Enemy, seconds: float) -> void:
	_host = host
	_seconds = seconds
	mesh = QuadMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"ahead", host.hurtbox.body_radius + 0.35)
	material_override = _paint


func _ready() -> void:
	_process(0.0)


func leave() -> void:
	_is_leaving = true


func _process(delta: float) -> void:
	_age += delta
	if _is_leaving or not is_instance_valid(_host):
		_left -= delta / 0.18
		if _left <= 0.0:
			queue_free()
			return
	if is_instance_valid(_host):
		global_position = _host.breast() + Vector3.UP * 0.05
	# Two beats and a rest.
	var time: float = fposmod(_age, 0.8)
	var beat: float = exp(-time * 11.0) + 0.7 * exp(-absf(time - 0.22) * 16.0)
	scale = Vector3.ONE * SIZE * (1.0 + 0.16 * beat) * (2.0 - minf(_age / 0.14, 1.0)) * (1.0 + 0.8 * (1.0 - _left))
	_paint.set_shader_parameter(&"beat", beat)
	_paint.set_shader_parameter(&"part", clampf(1.0 - _age / _seconds, 0.0, 1.0))
	_paint.set_shader_parameter(&"light", _left * Settings.effects_power)
