class_name FallenMark
extends Node3D
## Around a friend who fell: how far one may stand to help, and how much is left.

const RING: Shader = preload("res://scenes/net/fallen_mark.gdshader")

var part: float = 0.0

var _paint: ShaderMaterial = ShaderMaterial.new()
var _text: Label3D = Label3D.new()


func _ready() -> void:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * Rescue.REACH * 2.0
	ring.mesh = plane
	_paint.shader = RING
	ring.material_override = _paint
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.09
	add_child(ring)
	_text.text = tr(&"NET_HELP")
	_text.font = GuestHero.FONT
	_text.font_size = 34
	_text.pixel_size = 0.0055
	_text.outline_size = 12
	_text.modulate = Color(0.96, 0.62, 0.42)
	_text.outline_modulate = Color(0.02, 0.02, 0.03, 0.85)
	_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Seen through the enemies: he has to be found in the middle of a fight.
	_text.no_depth_test = true
	_text.position.y = 1.5
	add_child(_text)


func _process(_delta: float) -> void:
	_paint.set_shader_parameter(&"part", part)
