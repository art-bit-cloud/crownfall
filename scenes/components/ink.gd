class_name Ink
extends RefCounted
## The line of ink around heroes, enemies and bosses. Each material gets a twin that also draws the line, only on them:
## the same sword on the ground stays as it is. "-- --ink=0..2" chooses the strength, to compare.

const LINE: ShaderMaterial = preload("res://scenes/components/ink.tres")
## None, fine and strong, in pixels of a screen of 1080 lines.
const WIDTHS: Array[float] = [0.0, 1.8, 3.8]
## Lights are not outlined.
const LIGHTS: Array[String] = ["glow", "soul", "life", "Spirit", "flame"]

const ARMOUR: Shader = preload("res://scenes/components/armour.gdshader")
const SCRATCHES: Texture2D = preload("res://assets/models/hero_metal_normal.png")
const THREADS: Texture2D = preload("res://assets/models/hero_cloth_normal.png")
## The paints that are steel, gold and cloth of a hero. Only they take the shader of the armour.
const WORN: Array[String] = ["hero_Color", "set_eagle", "ruin_"]

static var _twins: Dictionary[Material, Material] = {}


static func set_strength(strength: int) -> void:
	RenderingServer.global_shader_parameter_set(&"ink_width", WIDTHS[clampi(strength, 0, WIDTHS.size() - 1)])


static func draw(root: Node) -> void:
	if _twins.is_empty():
		for word: String in OS.get_cmdline_user_args():
			if word.begins_with("--ink="):
				set_strength(int(word.get_slice("=", 1)))
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece == null or piece.mesh == null:
			continue
		for surface: int in piece.mesh.get_surface_count():
			# What was painted for this one alone, as the light of a rarity, keeps its own paint.
			if piece.get_surface_override_material(surface) == null:
				piece.set_surface_override_material(surface, _twin(piece.mesh.surface_get_material(surface)))


static func _twin(source: Material) -> Material:
	var paint: BaseMaterial3D = source as BaseMaterial3D
	if paint == null or paint.next_pass != null or LIGHTS.has(paint.resource_name) or paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return null
	if not _twins.has(source):
		var twin: Material = _armour(paint) if _is_worn(paint) else paint.duplicate() as Material
		twin.next_pass = LINE
		_twins[source] = twin
	return _twins[source]


static func _is_worn(paint: BaseMaterial3D) -> bool:
	if paint.albedo_texture == null or paint.normal_texture == null or paint.roughness_texture == null:
		return false
	var file: String = paint.albedo_texture.resource_path.get_file()
	return WORN.any(func(start: String) -> bool: return file.begins_with(start))


static func _armour(paint: BaseMaterial3D) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = ARMOUR
	made.set_shader_parameter(&"albedo_map", paint.albedo_texture)
	made.set_shader_parameter(&"normal_map", paint.normal_texture)
	made.set_shader_parameter(&"orm_map", paint.roughness_texture)
	made.set_shader_parameter(&"scratch_map", SCRATCHES)
	made.set_shader_parameter(&"thread_map", THREADS)
	return made
