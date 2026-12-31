class_name JesterPuff
extends CPUParticles3D
## Dark smoke and scraps of canvas: how the king of the circus leaves, and how he comes.

const COLORS: Array[Color] = [Color(0.42, 0.07, 0.09), Color(0.78, 0.70, 0.55), Color(0.05, 0.055, 0.08)]

static var _scrap: QuadMesh
static var _paint: StandardMaterial3D


static func at(effects: Effects, where: Vector3, count: int, speed: float) -> void:
	# smoke on the lens would hide the whole fight
	var eye: Camera3D = effects.get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(where) > 3.5:
		effects.shadow_puff(where, count / 2)
	if _scrap == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paint.roughness = 0.95
		_scrap = QuadMesh.new()
		_scrap.size = Vector2(0.09, 0.15)
		_scrap.material = _paint
	var puff: JesterPuff = JesterPuff.new()
	puff.mesh = _scrap
	puff.amount = maxi(count, 1)
	puff.one_shot = true
	puff.explosiveness = 0.95
	puff.lifetime = 1.7
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.6
	puff.direction = Vector3.UP
	puff.spread = 100.0
	puff.initial_velocity_min = speed * 0.35
	puff.initial_velocity_max = speed
	puff.damping_min = 1.5
	puff.damping_max = 3.0
	puff.angular_velocity_min = -500.0
	puff.angular_velocity_max = 500.0
	puff.particle_flag_rotate_y = true
	puff.gravity = Vector3.DOWN * 3.2
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.3
	var ramp: Gradient = Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 0.8])
	ramp.colors = PackedColorArray(COLORS)
	puff.color_initial_ramp = ramp
	effects.add_child(puff)
	puff.global_position = where
	puff.emitting = true
	puff.finished.connect(puff.queue_free)
