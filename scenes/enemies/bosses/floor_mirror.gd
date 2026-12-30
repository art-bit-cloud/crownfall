class_name FloorMirror
extends Node3D
## The image of a body under a floor of dark glass. The floor lets it be seen; the copies of the duelist do not have one.

var _visual: CharacterVisual
var _pairs: Array[Array] = []
var _known: int = -1


static func of(visual: CharacterVisual) -> FloorMirror:
	var mirror: FloorMirror = FloorMirror.new()
	mirror._visual = visual
	mirror.top_level = true
	mirror.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visual.add_child(mirror)
	return mirror


func _process(_delta: float) -> void:
	var parts: Array[Node] = _visual.find_children("*", "MeshInstance3D", true, false).filter(func(one: Node) -> bool: return not is_ancestor_of(one) and (one.is_in_group(&"mirrored") or _is_body(one)))
	if parts.size() != _known:
		_known = parts.size()
		_rebuild(parts)
	var ground: float = (_visual.get_parent() as Node3D).get_global_transform_interpolated().origin.y
	var flip: Transform3D = Transform3D(Basis.from_scale(Vector3(1.0, -1.0, 1.0)), Vector3(0.0, 2.0 * ground - 0.02, 0.0))
	for pair: Array in _pairs:
		var source: MeshInstance3D = pair[0]
		var twin: MeshInstance3D = pair[1]
		if not is_instance_valid(source):
			_known = -1
			continue
		twin.visible = source.is_visible_in_tree()
		var from: Node3D = _visual.skeleton() if source.skin != null else source
		twin.global_transform = flip * from.get_global_transform_interpolated()


## The body and what it holds, not the marks and the lights.
func _is_body(node: Node) -> bool:
	var above: Node = node
	while above != null and above != _visual:
		if above == _visual.skeleton():
			return not (node is WickFlame or node is GlintStar)
		above = above.get_parent()
	return false


func _rebuild(parts: Array[Node]) -> void:
	for pair: Array in _pairs:
		(pair[1] as Node).queue_free()
	_pairs.clear()
	for node: Node in parts:
		var source: MeshInstance3D = node as MeshInstance3D
		if source.mesh == null:
			continue
		var twin: MeshInstance3D = MeshInstance3D.new()
		twin.mesh = source.mesh
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		twin.layers = 2
		for surface: int in source.mesh.get_surface_count():
			var paint: Material = source.get_surface_override_material(surface)
			if paint == null:
				paint = source.mesh.surface_get_material(surface)
			if paint != null and paint.next_pass != null:
				paint = paint.duplicate()
				paint.next_pass = null
				# Under the floor the lamps fall on the wrong side: the image brings a little light of its own.
				if Ink.Paint.is_ours(paint):
					(paint as ShaderMaterial).set_shader_parameter(&"lift", 0.9)
				var solid: BaseMaterial3D = paint as BaseMaterial3D
				if solid != null and solid.albedo_texture != null:
					solid.emission_enabled = true
					solid.emission_texture = solid.albedo_texture
					solid.emission = Color.WHITE
					solid.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					solid.emission_energy_multiplier = 0.9
			twin.set_surface_override_material(surface, paint)
		add_child(twin)
		if source.skin != null:
			twin.skin = source.skin
			twin.skeleton = twin.get_path_to(_visual.skeleton())
		_pairs.append([source, twin])
