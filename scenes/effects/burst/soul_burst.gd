class_name SoulBurst
extends GroundBurst
## The end of Possessao, in layers: the floor goes dark and the mist is pulled in, seven scythes leave a wound like a star,
## thin white cuts cross the air one after the other, and a low mist stays with petals of light in it.
## Only pictures: who strikes, and when, is not decided here.

const CUT: Shader = preload("res://scenes/effects/burst/soul_cut.gdshader")
const STAR: Shader = preload("res://scenes/effects/burst/soul_star.gdshader")
const GHOST: Shader = preload("res://scenes/effects/burst/soul_ghost.gdshader")
const VIOLET: Color = Color(0.50, 0.18, 0.95)
const PALE: Color = Color(0.95, 0.86, 1.0)
const RING_STEPS: int = 72
## How far from the middle of its ring a cut begins. The rest is empty.
const INNER: float = 0.74

var _first: Vector3 = Vector3.FORWARD


## seconds: from now to the blow. first: where the first of the seven scythes goes.
static func gather(p_effects: Effects, where: Vector3, p_radius: float, seconds: float, first: Vector3) -> SoulBurst:
	var burst: SoulBurst = SoulBurst.new()
	burst.effects = p_effects
	burst.radius = p_radius
	burst._wait = maxf(seconds, 0.05)
	burst._first = first
	p_effects.add_child(burst)
	burst.global_position = where
	burst._build()
	return burst


## The scythes that fly out wear it.
static func ghost_paint() -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = GHOST
	paint.set_shader_parameter(&"noise", Vfx.NOISE)
	paint.set_shader_parameter(&"power", Settings.effects_power)
	return paint


func _build() -> void:
	_star()
	_cuts()
	if Settings.shows_effects:
		_mist()
	_wave = MeshInstance3D.new()
	var shell: SphereMesh = SphereMesh.new()
	shell.radial_segments = 48
	shell.rings = 24
	_air = _paint(WAVE)
	_air.render_priority = -2
	_air.set_shader_parameter(&"rim", PALE)
	_wave.mesh = shell
	_wave.hide()
	_hang(_wave, _air)
	_glow = _bulb(VIOLET, radius * 1.7)
	_dark = _bulb(Color(0.9, 0.9, 0.9), radius * 1.4)
	_dark.light_negative = true
	_dark.light_cull_mask = 1
	_dark.position = Vector3.UP * 3.0
	_tell(0.0)


func _star() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(radius * 2.0, 1.0, radius * 2.0)
	var wound: MeshInstance3D = MeshInstance3D.new()
	wound.mesh = box
	_cracks = _paint(STAR)
	_cracks.render_priority = -3
	for told: Array in [[&"noise_map", Vfx.NOISE], [&"own", randf()], [&"heart", global_position], [&"radius", radius], [&"wait", _wait], [&"first", Vector2(_first.x, _first.z)], [&"power", Settings.effects_power]]:
		_cracks.set_shader_parameter(told[0], told[1])
	_timed.append(_cracks)
	_hang(wound, _cracks)


## Wide and almost level ones first, then a few that stand up.
func _cuts() -> void:
	var poses: Array[Transform3D] = []
	var custom: Array[Color] = []
	var amount: int = maxi(Settings.amount(13), 6)
	for i: int in amount:
		var stands: bool = i % 3 == 2
		var size: float = radius * (randf_range(0.42, 0.62) if stands else randf_range(0.55, 1.0))
		var lean: float = randf_range(0.85, 1.3) if stands else randf_range(0.10, 0.52)
		var turned: Basis = Basis(Vector3.UP, TAU * (i * 0.382 + randf_range(-0.05, 0.05))) * Basis(Vector3.RIGHT, lean)
		if i % 2 == 1:
			turned = turned * Basis(Vector3.BACK, PI)
		poses.append(Transform3D(turned * Basis.from_scale(Vector3.ONE * size), Vector3.UP * randf_range(1.0, 1.7)))
		custom.append(Color(randf(), 0.022 * i, randf_range(0.24, 0.46), randf_range(0.24, 0.36)))
	var paint: ShaderMaterial = _paint(CUT)
	paint.set_shader_parameter(&"noise_map", Vfx.NOISE)
	paint.set_shader_parameter(&"power", Settings.effects_power)
	paint.render_priority = 2
	_crowd(_ring(), poses, custom, paint)


static func _ring() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in RING_STEPS + 1:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / RING_STEPS)
		for rim: int in 2:
			tool.set_uv(Vector2(float(i) / RING_STEPS, rim))
			tool.add_vertex(out * (1.0 if rim == 1 else INNER))
	return tool.commit()


func _mist() -> void:
	var poses: Array[Transform3D] = []
	var custom: Array[Color] = []
	for kind: Vector2i in [Vector2i(Dust.PULLED, 16), Vector2i(Dust.FLOOR, 38)]:
		var amount: int = Settings.amount(kind.y)
		for i: int in amount:
			var angle: float = TAU * (i + randf_range(-0.4, 0.4)) / amount
			poses.append(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(2.0, 3.4)), Vector3.FORWARD.rotated(Vector3.UP, angle)))
			# the second number is how high it goes: this mist stays low
			custom.append(Color(randf(), randf() * 0.35, kind.x, randf()))
	var paint: ShaderMaterial = _paint(DUST)
	paint.set_shader_parameter(&"puff", Vfx.SMOKE)
	paint.set_shader_parameter(&"noise_map", Vfx.NOISE)
	paint.set_shader_parameter(&"tint", Color(0.46, 0.42, 0.52))
	paint.set_shader_parameter(&"gold", Color(0.62, 0.42, 0.95))
	paint.set_shader_parameter(&"whole", 0.5)
	_crowd(QuadMesh.new(), poses, custom, paint)


## Petals of light: some are thrown with the cuts, others rise slowly from the wound.
func _sparks(where: Vector3) -> void:
	for kind: int in 2:
		var petal: PrismMesh = PrismMesh.new()
		petal.size = Vector3(0.07, 0.22, 0.012)
		var light: StandardMaterial3D = StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.vertex_color_use_as_albedo = true
		petal.material = light
		var petals: CPUParticles3D = CPUParticles3D.new()
		petals.mesh = petal
		petals.amount = Settings.amount([34, 30][kind])
		petals.one_shot = true
		petals.explosiveness = [0.95, 0.35][kind]
		petals.lifetime = [0.8, 1.9][kind]
		petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		petals.emission_sphere_radius = [0.5, radius * 0.55][kind]
		petals.direction = Vector3.UP
		petals.spread = [85.0, 30.0][kind]
		petals.initial_velocity_min = [5.0, 0.4][kind]
		petals.initial_velocity_max = [13.0, 1.5][kind]
		petals.damping_min = [7.0, 0.2][kind]
		petals.damping_max = [12.0, 0.5][kind]
		petals.gravity = Vector3.UP * [-2.0, 0.5][kind]
		petals.particle_flag_align_y = kind == 0
		petals.particle_flag_rotate_y = kind == 1
		petals.angle_max = 360.0
		petals.scale_amount_min = 0.4
		petals.scale_amount_max = 1.1
		var thin: Curve = Curve.new()
		thin.add_point(Vector2(0.0, 1.0))
		thin.add_point(Vector2(1.0, 0.0))
		petals.scale_amount_curve = thin
		petals.color = [Color(2.5, 2.2, 3.2), Color(1.3, 0.9, 2.6)][kind]
		petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(petals)
		petals.global_position = where + Vector3.UP * [1.2, 0.2][kind]
		if kind == 1:
			petals.scale = Vector3(1.0, 0.1, 1.0)
		petals.emitting = true


func _tell(since: float) -> void:
	var share: float = clampf(_age / _wait, 0.0, 1.0)
	var fades: float = 1.0 - clampf(_given_up / 0.25, 0.0, 1.0)
	for paint: ShaderMaterial in _timed:
		paint.set_shader_parameter(&"age", _age)
	_cracks.set_shader_parameter(&"fades", fades * (1.0 - smoothstep(LASTS - 1.6, LASTS - 0.2, since)))
	if _is_open:
		var opens: float = clampf(since / WAVE_SECONDS, 0.0, 1.0)
		_wave.visible = opens < 1.0
		_wave.scale = Vector3(1.0, 0.5, 1.0) * (radius * 2.2 * (1.0 - pow(1.0 - opens, 3.0)) + 0.5)
		_air.set_shader_parameter(&"strength", 0.45 * pow(1.0 - opens, 1.4))
		_glow.light_color = PALE.lerp(VIOLET, smoothstep(0.0, 0.18, since))
		_glow.light_energy = (3.0 * exp(-since * 10.0) + 2.2 * exp(-since * 2.0)) * Settings.effects_power
		_dark.light_energy = 0.0
	else:
		_glow.light_energy = 0.9 * share * share * fades
		_glow.position = Vector3.UP * 1.0
		_dark.light_energy = 1.4 * smoothstep(0.0, 0.6, share) * fades
	_glow.visible = _glow.light_energy > 0.02
	_dark.visible = _dark.light_energy > 0.02
