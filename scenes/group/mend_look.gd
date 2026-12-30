class_name MendLook
## The healing in one hero: threads of life enter his breast, it beats twice and the wounds go up as light.

const BLOOM: Shader = preload("res://scenes/group/mend_bloom.gdshader")
const SIZE: Vector2 = Vector2(2.3, 2.9)
const SECONDS: float = 0.95
## From the first thread to the beat.
const DRAW_SECONDS: float = 0.34


static func bloom(effects: Effects, who: Player, tint: Color, power: float) -> void:
	var card: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = SIZE
	card.mesh = quad
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = BLOOM
	paint.render_priority = -1
	paint.set_shader_parameter(&"noise", Vfx.NOISE)
	paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	paint.set_shader_parameter(&"power", power * Settings.effects_power)
	card.material_override = paint
	effects.add_child(card)
	# He may leave the match before the end.
	var held: WeakRef = weakref(who)
	var draw: Callable = func(t: float) -> void:
		var body: Node3D = held.get_ref()
		paint.set_shader_parameter(&"t", t)
		var eye: Camera3D = card.get_viewport().get_camera_3d()
		if body != null and eye != null:
			var middle: Vector3 = body.get_global_transform_interpolated().origin + Vector3.UP * 1.6
			# In front of the body.
			card.global_transform = Transform3D(eye.global_basis.orthonormalized(), middle + (eye.global_position - middle).normalized() * 0.55)
	draw.call(0.0)
	var tween: Tween = card.create_tween()
	tween.tween_method(draw, 0.0, 1.0, SECONDS)
	tween.tween_callback(card.queue_free)
	var motes: CPUParticles3D = MightFlight.sparks(Settings.amount(22), 0.8, tint)
	motes.one_shot = true
	motes.explosiveness = 0.55
	motes.emission_sphere_radius = 0.55
	motes.gravity = Vector3.UP * 1.6
	motes.initial_velocity_max = 0.5
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 0.9
	effects.add_child(motes)
	motes.global_position = who.global_position + Vector3.UP * 0.9
	motes.emitting = true
	motes.finished.connect(motes.queue_free)
