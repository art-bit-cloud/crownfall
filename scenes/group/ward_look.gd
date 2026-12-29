class_name WardLook
extends MeshInstance3D
## Who cannot die: a thin curtain of gold that goes up around the body, and that burns when it stops the last blow.

const SHADER: Shader = preload("res://scenes/group/ward_veil.gdshader")
const PROFILE: Array[Vector2] = [Vector2(0.0, 0.66), Vector2(0.5, 0.70), Vector2(0.85, 0.80), Vector2(1.0, 0.94)]

static var _veil: ArrayMesh

var style: BuffStyle

var _paint: ShaderMaterial = ShaderMaterial.new()
var _light: float = 0.0
var _flash: float = 0.0
var _is_leaving: bool = false


func _init() -> void:
	if _veil == null:
		_veil = BellLook.lathe(PROFILE, 2.5)
	mesh = _veil
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.shader = SHADER
	_paint.render_priority = -1
	_paint.set_shader_parameter(&"noise", Vfx.NOISE)
	material_override = _paint
	hide()


func is_on() -> bool:
	return visible and not _is_leaving


func rise(p_style: BuffStyle) -> void:
	style = p_style
	_is_leaving = false
	_flash = 0.7
	_paint.set_shader_parameter(&"tint", Vector3(style.tint.r, style.tint.g, style.tint.b))
	show()


func strike() -> void:
	_flash = 1.0


func undo() -> void:
	_is_leaving = true


func _process(delta: float) -> void:
	if not visible or style == null:
		return
	_light = move_toward(_light, 0.0 if _is_leaving else 1.0, delta / (style.end_seconds if _is_leaving else style.birth_seconds))
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	_paint.set_shader_parameter(&"light", _light)
	_paint.set_shader_parameter(&"flash", _flash * _flash)
	_paint.set_shader_parameter(&"power", Settings.effects_power * style.birth_light)
	if _is_leaving and _light <= 0.0:
		hide()
