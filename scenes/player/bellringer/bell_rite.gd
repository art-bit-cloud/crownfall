class_name BellRite
extends Rite
## What the abilities of the Sineira share: the gold of her candles and the great bell that is not there.

const WHO: StringName = &"bellringer"
const GOLD: Color = Color(1.0, 0.56, 0.17)
const STAFF: PackedScene = preload("res://assets/gear/bellstaff.glb")
const GHOST: Shader = preload("res://scenes/player/bellringer/ghost_bell.gdshader")


static func paint(shader: Shader, power: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.render_priority = -1
	material.set_shader_parameter(&"noise", Vfx.NOISE)
	material.set_shader_parameter(&"tint", Vector3(GOLD.r, GOLD.g, GOLD.b))
	material.set_shader_parameter(&"power", power * Settings.effects_power)
	return material


## The bell of her staff alone, hanging from this node with the mouth down.
static func ghost(material: ShaderMaterial) -> Node3D:
	var staff: Node = STAFF.instantiate()
	var source: MeshInstance3D = staff.find_child("Bell", true, false) as MeshInstance3D
	var bell: MeshInstance3D = MeshInstance3D.new()
	bell.mesh = source.mesh
	var old: BaseMaterial3D = source.mesh.surface_get_material(0) as BaseMaterial3D
	if old != null and old.albedo_texture != null:
		material.set_shader_parameter(&"albedo_map", old.albedo_texture)
	staff.free()
	bell.material_override = material
	bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# There the mouth looks to +Z.
	bell.basis = Basis(Vector3.RIGHT, PI * 0.5)
	return bell
