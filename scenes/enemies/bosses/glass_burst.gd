class_name GlassBurst
extends CPUParticles3D
## Glass that flies apart and falls.


static func at(effects: Effects, where: Vector3, count: int, speed: float, spread: float) -> void:
	var burst: GlassBurst = GlassBurst.new()
	var one: MeshInstance3D = MirrorShard.piece(1.0)
	burst.mesh = one.mesh
	burst.material_override = one.material_override
	one.free()
	burst.amount = maxi(count, 1)
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = 1.1
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = spread
	burst.direction = Vector3.UP
	burst.spread = 110.0
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	burst.angular_velocity_max = 700.0
	burst.particle_flag_rotate_y = true
	burst.gravity = Vector3.DOWN * 9.0
	burst.scale_amount_min = 0.06
	burst.scale_amount_max = 0.30
	var fades: Curve = Curve.new()
	fades.add_point(Vector2(0.0, 1.0))
	fades.add_point(Vector2(0.7, 0.9))
	fades.add_point(Vector2(1.0, 0.0))
	burst.scale_amount_curve = fades
	effects.add_child(burst)
	burst.global_position = where
	burst.emitting = true
	burst.finished.connect(burst.queue_free)
