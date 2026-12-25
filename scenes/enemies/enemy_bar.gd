class_name EnemyBar
extends MeshInstance3D
## Health bar over the head of an elite. Always faces the camera.

const SHADER: Shader = preload("res://scenes/enemies/enemy_bar.gdshader")

var _material: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.5, 0.16)
	mesh = quad
	_material.shader = SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func follow(health: HealthComponent) -> void:
	health.changed.connect(_show)
	_show(health.health, health.max_health)


func _show(health: int, max_health: int) -> void:
	visible = health > 0
	_material.set_shader_parameter(&"amount", float(health) / max_health)
