class_name NecroPaint
extends RefCounted
## Gives the paint of the dead to a model, and makes the dead copy of a body.

const SHADER: Shader = preload("res://scenes/player/necro/necro_dead.gdshader")

## Bodies of the same model share the paint.
static var _paints: Dictionary[Array, ShaderMaterial] = {}


## Lights, as the eyes, keep their own material.
static func dress(root: Node, rim: float = 1.0, grain: float = 0.11) -> Array[MeshInstance3D]:
	var done: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var paint: ShaderMaterial = _paint(mesh.mesh.surface_get_material(surface), rim, grain)
			if paint != null:
				mesh.set_surface_override_material(surface, paint)
		done.append(mesh)
	return done


static func _paint(source: Material, rim: float, grain: float) -> ShaderMaterial:
	var old: BaseMaterial3D = source as BaseMaterial3D
	if old == null or Ink.LIGHTS.has(old.resource_name):
		return null
	var key: Array = [source, rim, grain]
	if not _paints.has(key):
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter(&"tint", old.albedo_color)
		paint.set_shader_parameter(&"uses_vertex_color", old.vertex_color_use_as_albedo)
		paint.set_shader_parameter(&"has_normal", old.normal_enabled)
		paint.set_shader_parameter(&"rim", rim)
		paint.set_shader_parameter(&"grain", grain)
		if old.albedo_texture != null:
			paint.set_shader_parameter(&"albedo_map", old.albedo_texture)
		if old.normal_texture != null:
			paint.set_shader_parameter(&"normal_map", old.normal_texture)
		_paints[key] = paint
	return _paints[key]


static func tell(meshes: Array[MeshInstance3D], parameter: StringName, value: float) -> void:
	for mesh: MeshInstance3D in meshes:
		mesh.set_instance_shader_parameter(parameter, value)


## The body as it is now, standing alone, already painted. It holds no script and no weapon.
static func husk_of(visual: CharacterVisual) -> Node3D:
	var from: Skeleton3D = visual.skeleton()
	var bones: Skeleton3D = Skeleton3D.new()
	for i: int in from.get_bone_count():
		bones.add_bone(from.get_bone_name(i))
	for i: int in from.get_bone_count():
		bones.set_bone_parent(i, from.get_bone_parent(i))
		bones.set_bone_rest(i, from.get_bone_rest(i))
	for i: int in from.get_bone_count():
		bones.set_bone_pose(i, from.get_bone_pose(i))
	for mesh: MeshInstance3D in visual.meshes():
		if not is_instance_valid(mesh) or mesh.skin == null or not mesh.is_visible_in_tree():
			continue
		var copy: MeshInstance3D = MeshInstance3D.new()
		copy.mesh = mesh.mesh
		copy.skin = mesh.skin
		bones.add_child(copy)
		copy.skeleton = ^".."
	bones.transform = from.global_transform
	return bones
