class_name DeathDissolve
extends RefCounted
## Paints a model with the shader of the end, once, and then only changes how much of it is left.

const SHADER: Shader = preload("res://scenes/components/death_dissolve.gdshader")
const CHANNELS: Array[Vector4] = [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(0.33, 0.33, 0.33, 0)]

## Bodies of the same model share the paint.
static var _paints: Dictionary[Material, ShaderMaterial] = {}

var _meshes: Array[MeshInstance3D] = []
## What keeps its own paint, as the chains, and goes away by getting thin.
var _others: Array[GeometryInstance3D] = []


func _init(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var is_ours: bool = true
		for surface: int in mesh.mesh.get_surface_count():
			var paint: ShaderMaterial = _paint(mesh.get_active_material(surface))
			if paint != null:
				mesh.set_surface_override_material(surface, paint)
			else:
				is_ours = false
		mesh.material_overlay = null
		if is_ours:
			_meshes.append(mesh)
		else:
			_others.append(mesh)
			mesh.create_tween().tween_property(mesh, "transparency", 1.0, GameFeel.now().dissolve_seconds * 0.5)

	for chain: Node in root.get_parent().find_children("*", "MultiMeshInstance3D", true, false):
		_others.append(chain)
		chain.create_tween().tween_property(chain, "transparency", 1.0, GameFeel.now().dissolve_seconds)


func at(share: float) -> void:
	for mesh: MeshInstance3D in _meshes:
		mesh.set_instance_shader_parameter(&"dissolve", clampf(share, 0.0, 1.0))


## For the rehearsal, where no time passes: a thin shape is another work for the card.
func thin(share: float) -> void:
	for shape: GeometryInstance3D in _others:
		shape.transparency = share


static func _paint(source: Material) -> ShaderMaterial:
	if _paints.has(source):
		return _paints[source]
	var end: ShaderMaterial = Ink.Paint.ending(source)
	if end != null:
		_paints[source] = end
		return end
	var old: BaseMaterial3D = source as BaseMaterial3D
	if old == null:
		return null
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"tint", old.albedo_color)
	paint.set_shader_parameter(&"uses_vertex_color", old.vertex_color_use_as_albedo)
	paint.set_shader_parameter(&"roughness", old.roughness)
	paint.set_shader_parameter(&"metallic", old.metallic)
	paint.set_shader_parameter(&"rough_channel", CHANNELS[old.roughness_texture_channel])
	paint.set_shader_parameter(&"metal_channel", CHANNELS[old.metallic_texture_channel])
	paint.set_shader_parameter(&"has_normal", old.normal_enabled)
	if old.albedo_texture != null:
		paint.set_shader_parameter(&"albedo_map", old.albedo_texture)
	if old.normal_texture != null:
		paint.set_shader_parameter(&"normal_map", old.normal_texture)
	if old.roughness_texture != null:
		paint.set_shader_parameter(&"rough_map", old.roughness_texture)
	if old.metallic_texture != null:
		paint.set_shader_parameter(&"metal_map", old.metallic_texture)
	_paints[source] = paint
	return paint
