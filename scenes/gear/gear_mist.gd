class_name GearMist
extends RefCounted
## The little things that fall from an equipment. Few and faint: the fight comes first.

static func make(kind: GearData.Mist) -> CPUParticles3D:
	var mist: CPUParticles3D
	match kind:
		GearData.Mist.FEATHERS:
			mist = _spread(_feather(), 7, 2.6)
			mist.gravity = Vector3(0.0, -0.45, 0.0)
			mist.angular_velocity_max = 90.0
			mist.angular_velocity_min = -90.0
			mist.particle_flag_rotate_y = true
			mist.scale_amount_min = 0.6
		GearData.Mist.SPIRIT:
			mist = Vfx.smoke(7, 2.0, 0.55, Color(0.42, 0.62, 0.60, 0.10))
		GearData.Mist.NECROTIC:
			mist = _spread(_glint(), 8, 0.9)
			mist.color = Color(0.25, 1.5, 0.55, 0.8)
			mist.gravity = Vector3.UP * 0.6
		GearData.Mist.GLINTS:
			mist = _spread(_glint(), 6, 0.7)
			mist.color = Color(0.55, 0.95, 1.6, 0.9)
			mist.gravity = Vector3.ZERO
		GearData.Mist.SMOKE:
			mist = SmokeLook.wisp(12, 1.9, 0.20, 0.13)
			mist.gravity = Vector3.UP * 0.75
			mist.initial_velocity_max = 0.25
			mist.name = "Mist"
			return mist
		_:
			return null
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(0.10, 0.10, 0.10) if kind == GearData.Mist.NECROTIC else Vector3(0.55, 0.55, 0.12)
	mist.name = "Mist"
	return mist


## What leaves the wings when they awake. They stay behind in the run.
static func sparks(tint: Color) -> CPUParticles3D:
	var mist: CPUParticles3D = _spread(_glint(), 34, 1.1)
	mist.color = Color(tint.r * 2.2, tint.g * 2.2, tint.b * 2.2, 0.9)
	mist.gravity = Vector3.UP * 0.9
	mist.scale_amount_min = 0.2
	mist.scale_amount_max = 0.5
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(0.95, 0.8, 0.15)
	mist.emitting = false
	mist.name = "Sparks"
	return mist


static func _spread(mesh: Mesh, amount: int, seconds: float) -> CPUParticles3D:
	var mist: CPUParticles3D = CPUParticles3D.new()
	mist.mesh = mesh
	mist.amount = amount
	mist.lifetime = seconds
	mist.randomness = 0.6
	mist.spread = 180.0
	mist.initial_velocity_max = 0.25
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var life: Curve = Curve.new()
	life.add_point(Vector2(0.0, 0.0))
	life.add_point(Vector2(0.2, 1.0))
	life.add_point(Vector2(0.75, 0.9))
	life.add_point(Vector2(1.0, 0.0))
	mist.scale_amount_curve = life
	return mist


static func _feather() -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in 7:
		var along: float = i / 6.0
		var width: float = 0.013 * sin(PI * pow(along, 0.7)) + 0.001
		var bend: float = 0.03 * along * along
		for side: float in [-1.0, 1.0]:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(width * side, along * 0.12 - 0.06, bend))
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.035, 0.032, 0.04)
	paint.roughness = 0.7
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	return tool.commit()


static func _glint() -> Mesh:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = Vfx.STAR
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 0.14
	quad.material = paint
	return quad
