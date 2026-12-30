class_name LobbyCourt
extends LobbySketch
## The court in steps at the foot of the castle. The tongues of the great fire are already in the scene; here come its sparks and its smoke.

const FAR: Shader = preload("res://scenes/areas/shaders/far_shape.gdshader")
const WAX: Color = Color(0.40, 0.30, 0.19)
const WINE: Vector3 = Vector3(0.40, 0.16, 0.24)

## By the old material and the kind of the new one.
var _changed: Dictionary[String, Material] = {}


func _ready() -> void:
	super()
	_color_pieces()


func _color_pieces() -> void:
	# The things that the court shares with the hunt have here a color of their own: the hunt keeps its own.
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece.mesh == null:
			continue
		match piece.mesh.resource_path.get_file().get_basename():
			"candles":
				var wax: StandardMaterial3D = _own_material(piece, 0, StandardMaterial3D.new())
				wax.albedo_color = WAX
				wax.roughness = 0.7
				var flame: StandardMaterial3D = _own_material(piece, 1, StandardMaterial3D.new())
				flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				flame.albedo_color = Color(2.6, 1.05, 0.24)
			"banner":
				for i: int in piece.mesh.get_surface_count():
					if piece.mesh.surface_get_material(i) is ShaderMaterial:
						_shade(piece, i, WINE)
			"conifer_a", "conifer_c", "rock_face_01", "namaqualand_cliff_01", "dead_tree_c":
				# only outside: no light, no fog
				for i: int in piece.mesh.get_surface_count():
					var shape: ShaderMaterial = ShaderMaterial.new()
					shape.shader = FAR
					var old: ShaderMaterial = piece.mesh.surface_get_material(i) as ShaderMaterial
					if old != null and old.shader.resource_path.ends_with("leaf.gdshader"):
						shape.set_shader_parameter(&"color_map", old.get_shader_parameter(&"color_map"))
					_own_material(piece, i, shape)
			"dead_tree_a":
				_shade(piece, 0, Vector3(0.22, 0.25, 0.30))
			"statue", "gothic_statue":
				for i: int in piece.mesh.get_surface_count():
					_shade(piece, i, Vector3(0.47, 0.47, 0.50))


func _shade(piece: MeshInstance3D, surface: int, tint: Vector3) -> void:
	(_own_material(piece, surface, piece.mesh.surface_get_material(surface).duplicate()) as ShaderMaterial).set_shader_parameter(&"tint", tint)


## One copy for all the pieces that share the same material.
func _own_material(piece: MeshInstance3D, surface: int, fresh: Material) -> Material:
	var old: Material = piece.mesh.surface_get_material(surface)
	var key: String = "%d %s" % [old.get_instance_id(), (fresh as ShaderMaterial).shader.resource_path if fresh is ShaderMaterial else ""]
	if not _changed.has(key):
		_changed[key] = fresh
	piece.set_surface_override_material(surface, _changed[key])
	return _changed[key]


func _feed(heart: Node3D) -> void:
	var sparks: CPUParticles3D = _cloud(170, 4.2, Vector2(0.10, 0.17), _dot())
	sparks.emission_sphere_radius = 3.2
	sparks.spread = 26.0
	sparks.initial_velocity_min = 1.5
	sparks.initial_velocity_max = 6.0
	sparks.gravity = Vector3(0.6, 0.8, 0.15)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.3
	sparks.color_ramp = _ramp([0.0, 0.45, 1.0], [Color(6.0, 3.0, 1.0, 1.0), Color(4.0, 1.0, 0.18, 1.0), Color(1.2, 0.10, 0.02, 0.0)])
	sparks.position.y = 1.0
	heart.add_child(sparks)
	# Lit from below at first, black against the sky later.
	var smoke: CPUParticles3D = _cloud(34, 9.0, Vector2(8.0, 8.0), Vfx.SMOKE)
	smoke.position.y = 7.5
	smoke.emission_sphere_radius = 1.8
	smoke.spread = 12.0
	smoke.initial_velocity_min = 1.3
	smoke.initial_velocity_max = 2.4
	smoke.angle_max = 360.0
	smoke.gravity = Vector3(0.35, 0.30, 0.05)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.2
	smoke.color_ramp = _ramp([0.0, 0.12, 0.35, 1.0], [Color(0.34, 0.11, 0.03, 0.0), Color(0.15, 0.06, 0.03, 0.34), Color(0.035, 0.032, 0.036, 0.42), Color(0.03, 0.03, 0.04, 0.0)])
	var growth: Curve = Curve.new()
	growth.max_value = 2.0
	growth.add_point(Vector2(0.0, 0.45))
	growth.add_point(Vector2(1.0, 1.7))
	smoke.scale_amount_curve = growth
	heart.add_child(smoke)


func _cloud(amount: int, seconds: float, size: Vector2, picture: Texture2D) -> CPUParticles3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = picture
	material.disable_fog = picture != Vfx.SMOKE
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = material
	var cloud: CPUParticles3D = CPUParticles3D.new()
	cloud.mesh = quad
	cloud.amount = amount
	cloud.lifetime = seconds
	cloud.preprocess = seconds
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.direction = Vector3.UP
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cloud


## A soft round point.
func _dot() -> GradientTexture2D:
	var dot: GradientTexture2D = GradientTexture2D.new()
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.gradient = _ramp([0.0, 0.35, 1.0], [Color.WHITE, Color(1.0, 1.0, 1.0, 0.7), Color(1.0, 1.0, 1.0, 0.0)])
	return dot


func _ramp(at: Array[float], colors: Array[Color]) -> Gradient:
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array(at)
	ramp.colors = PackedColorArray(colors)
	return ramp
