class_name GroundBurst
extends Node3D
## A great blow on the floor, in layers: the place darkens and the dust is pulled in, the light breaks out and bends the air,
## stone plates stand up and pebbles fly, and the dust opens while the cracks cool from gold to charcoal.
## Only pictures: who strikes, and when, is not decided here.

const STONE: Shader = preload("res://scenes/effects/burst/burst_stone.gdshader")
const CRACKS: Shader = preload("res://scenes/effects/burst/burst_cracks.gdshader")
const WAVE: Shader = preload("res://scenes/effects/burst/burst_wave.gdshader")
const DUST: Shader = preload("res://scenes/effects/burst/burst_dust.gdshader")
const FIST: Shader = preload("res://scenes/effects/burst/burst_fist.gdshader")
const GOLD: Color = Color(1.0, 0.68, 0.28)
const BLUE: Color = Color(0.35, 0.58, 1.0)
## Seconds after the blow until nothing is left.
const LASTS: float = 4.2
const WAVE_SECONDS: float = 0.34
const NEVER: float = 1000.0

enum Stone { PULLED, THROWN, PLATE }
enum Dust { PULLED, FLOOR, COLUMN }

var effects: Effects
var visual: CharacterVisual
var radius: float = 6.0

var _age: float = 0.0
## The moment of the blow. Until it comes nobody knows it for sure, because the blow can be stopped or wait.
var _wait: float = 0.5
var _is_open: bool = false
var _given_up: float = -1.0
var _timed: Array[ShaderMaterial] = []
var _cracks: ShaderMaterial
var _wave: MeshInstance3D
var _air: ShaderMaterial
var _fists: Array[MeshInstance3D] = []
var _glow: OmniLight3D
var _dark: OmniLight3D


## seconds: from now to the blow.
static func prepare(p_effects: Effects, p_visual: CharacterVisual, where: Vector3, p_radius: float, seconds: float) -> GroundBurst:
	var burst: GroundBurst = GroundBurst.new()
	burst.effects = p_effects
	burst.visual = p_visual
	burst.radius = p_radius
	burst._wait = maxf(seconds, 0.05)
	p_effects.add_child(burst)
	burst.global_position = where
	burst._build()
	return burst


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Now. The hero may have moved a little since the beginning.
func open(where: Vector3) -> void:
	_is_open = true
	_wait = _age
	global_position = where
	for paint: ShaderMaterial in _timed:
		paint.set_shader_parameter(&"wait", _wait)
		paint.set_shader_parameter(&"heart", where)
	_wave.show()
	_sparks(where)
	_glow.light_color = GOLD
	_glow.global_position = where + Vector3.UP * 1.3


## The blow was stopped before it came: what was rising goes out.
func give_up() -> void:
	if not _is_open and _given_up < 0.0:
		_given_up = 0.0


func _build() -> void:
	var is_full: bool = Settings.shows_effects
	_stones()
	_floor()
	if is_full:
		_puffs()
	_wave = MeshInstance3D.new()
	var shell: SphereMesh = SphereMesh.new()
	shell.radial_segments = 48
	shell.rings = 24
	_air = _paint(WAVE)
	# before the dust, which the picture of the screen does not have yet
	_air.render_priority = -2
	_wave.mesh = shell
	_wave.hide()
	_hang(_wave, _air)
	for hand: int in 2 if is_full else 0:
		var fist: MeshInstance3D = MeshInstance3D.new()
		var card: QuadMesh = QuadMesh.new()
		fist.mesh = card
		var fire: ShaderMaterial = _paint(FIST)
		fire.set_shader_parameter(&"noise_map", Vfx.NOISE)
		fire.set_shader_parameter(&"own", hand * 0.37)
		fire.render_priority = 2
		_hang(fist, fire)
		_fists.append(fist)
	_glow = _bulb(GOLD, radius * 1.7)
	_dark = _bulb(Color(0.9, 0.9, 0.9), radius * 1.5)
	_dark.light_negative = true
	# Not on the characters (layer 2): one that touches it would turn into a number that is none, and the glow would make a ball of it.
	_dark.light_cull_mask = 1
	_dark.position = Vector3.UP * 3.0
	_tell(0.0)


func _paint(shader: Shader) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	return paint


func _hang(what: GeometryInstance3D, paint: ShaderMaterial) -> void:
	what.material_override = paint
	what.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(what)


func _bulb(color: Color, reach: float) -> OmniLight3D:
	var bulb: OmniLight3D = OmniLight3D.new()
	bulb.light_color = color
	bulb.light_energy = 0.0
	bulb.omni_range = reach
	bulb.omni_attenuation = 1.3
	bulb.light_specular = 0.3
	add_child(bulb)
	return bulb


## Everything of one kind in one piece. custom: what the shader of each kind reads.
func _crowd(mesh: Mesh, poses: Array[Transform3D], custom: Array[Color], paint: ShaderMaterial) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = poses.size()
	for i: int in poses.size():
		many.set_instance_transform(i, poses[i])
		many.set_instance_custom_data(i, custom[i])
	var crowd: MultiMeshInstance3D = MultiMeshInstance3D.new()
	crowd.multimesh = many
	crowd.custom_aabb = AABB(Vector3(-2.0, -0.4, -2.0) * radius, Vector3(4.0, 1.6, 4.0) * radius)
	for timed: Array in [[&"heart", global_position], [&"radius", radius], [&"wait", _wait]]:
		paint.set_shader_parameter(timed[0], timed[1])
	_timed.append(paint)
	_hang(crowd, paint)
	return crowd


func _spot(angle: float, far: float) -> Vector3:
	var at: Vector3 = effects.ground(global_position + Vector3.FORWARD.rotated(Vector3.UP, angle) * far)
	return at - global_position if absf(at.y - global_position.y) < 1.0 else Vector3(at.x - global_position.x, 0.0, at.z - global_position.z)


func _stones() -> void:
	var slab: CylinderMesh = CylinderMesh.new()
	slab.top_radius = 0.5
	slab.bottom_radius = 0.42
	slab.height = 1.0
	slab.radial_segments = 6
	slab.rings = 0
	var poses: Array[Transform3D] = []
	var custom: Array[Color] = []
	for i: int in Settings.amount(64):
		var size: float = randf_range(0.08, 0.24)
		poses.append(Transform3D(Basis.from_scale(Vector3(size, size * 0.7, size)), _spot(randf() * TAU, randf_range(0.7, radius * 0.55)) + Vector3.UP * 0.05))
		custom.append(Color(randf(), randf(), Stone.PULLED, 0.0))
	for i: int in Settings.amount(70):
		# a few big ones, many small
		var size: float = lerpf(0.09, 0.42, pow(randf(), 3.0))
		poses.append(Transform3D(Basis.from_scale(Vector3(size, size * randf_range(0.45, 0.8), size)), _spot(randf() * TAU, randf_range(0.4, 2.2)) + Vector3.UP * size * 0.25))
		custom.append(Color(randf(), randf(), Stone.THROWN, 0.0))
	for ring: int in 2:
		var amount: int = Settings.amount([10, 19][ring])
		for i: int in amount:
			var angle: float = TAU * (i + randf_range(-0.6, 0.6)) / amount
			var far: float = radius * ([0.42, 0.72][ring] + randf_range(-0.11, 0.10))
			var high: float = lerpf(1.0, 2.7, pow(randf(), 1.5)) * [0.75, 1.0][ring]
			var wide: float = randf_range(0.6, 0.95) * lerpf(0.8, 1.3, high / 2.7)
			var turned: Basis = Basis(Vector3.UP, angle + randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, randf_range(-0.28, 0.28)) * Basis.from_scale(Vector3(wide, high, randf_range(0.3, 0.55)))
			poses.append(Transform3D(turned, _spot(angle, far) + Vector3.UP * high * 0.28))
			custom.append(Color(randf(), randf(), Stone.PLATE, far / radius))
	var paint: ShaderMaterial = _paint(STONE)
	effects.scars.dress(paint, global_position)
	_crowd(slab, poses, custom, paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _floor() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(radius * 2.0, 1.0, radius * 2.0)
	var floor_light: MeshInstance3D = MeshInstance3D.new()
	floor_light.mesh = box
	_cracks = _paint(CRACKS)
	_cracks.render_priority = -3
	_cracks.set_shader_parameter(&"own", randf())
	_cracks.set_shader_parameter(&"heart", global_position)
	_cracks.set_shader_parameter(&"radius", radius)
	_cracks.set_shader_parameter(&"wait", _wait)
	_timed.append(_cracks)
	_hang(floor_light, _cracks)


func _puffs() -> void:
	var poses: Array[Transform3D] = []
	var custom: Array[Color] = []
	var kinds: Array[Vector3i] = [Vector3i(Dust.PULLED, 18, 0), Vector3i(Dust.FLOOR, 34, 0), Vector3i(Dust.COLUMN, 7, 0)]
	for kind: Vector3i in kinds:
		var amount: int = Settings.amount(kind.y)
		for i: int in amount:
			var angle: float = TAU * (i + randf_range(-0.4, 0.4)) / amount
			poses.append(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(1.7, 2.9)), Vector3.FORWARD.rotated(Vector3.UP, angle)))
			custom.append(Color(randf(), randf(), kind.x, randf()))
	var paint: ShaderMaterial = _paint(DUST)
	paint.set_shader_parameter(&"puff", Vfx.SMOKE)
	paint.set_shader_parameter(&"noise_map", Vfx.NOISE)
	_crowd(QuadMesh.new(), poses, custom, paint)


func _sparks(where: Vector3) -> void:
	for kind: int in 2:
		var line: BoxMesh = BoxMesh.new()
		line.size = Vector3(0.03, 0.42, 0.03)
		var light: StandardMaterial3D = StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.vertex_color_use_as_albedo = true
		line.material = light
		var sparks: CPUParticles3D = CPUParticles3D.new()
		sparks.mesh = line
		sparks.amount = Settings.amount([46, 20][kind])
		sparks.one_shot = true
		sparks.explosiveness = 0.95
		sparks.lifetime = [0.75, 0.45][kind]
		sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sparks.emission_sphere_radius = 0.5
		sparks.direction = Vector3.UP
		sparks.spread = [72.0, 88.0][kind]
		sparks.initial_velocity_min = [4.0, 9.0][kind]
		sparks.initial_velocity_max = [12.0, 17.0][kind]
		sparks.damping_min = 3.0
		sparks.damping_max = 7.0
		sparks.gravity = Vector3.DOWN * 15.0
		sparks.particle_flag_align_y = true
		sparks.scale_amount_min = 0.4
		sparks.scale_amount_max = 1.2
		var thin: Curve = Curve.new()
		thin.add_point(Vector2(0.0, 1.0))
		thin.add_point(Vector2(1.0, 0.0))
		sparks.scale_amount_curve = thin
		sparks.color = [Color(3.2, 1.9, 0.75), Color(1.1, 1.8, 3.4)][kind]
		sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sparks)
		sparks.global_position = where + Vector3.UP * 0.5
		sparks.emitting = true


func _process(delta: float) -> void:
	_age += delta
	if _given_up >= 0.0:
		_given_up += delta
		if _given_up > 0.25:
			queue_free()
			return
	elif not _is_open:
		# a blow that waits keeps everything gathered, just before the end
		_age = minf(_age, _wait * 0.98)
	elif _age - _wait > LASTS:
		queue_free()
		return
	_tell(_age - _wait)


func _tell(since: float) -> void:
	var share: float = clampf(_age / _wait, 0.0, 1.0)
	var fades: float = 1.0 - clampf(_given_up / 0.25, 0.0, 1.0)
	for paint: ShaderMaterial in _timed:
		paint.set_shader_parameter(&"age", _age)
	_cracks.set_shader_parameter(&"fades", fades * (1.0 - smoothstep(LASTS - 1.4, LASTS, since)))
	var fist_power: float = smoothstep(0.1, 0.9, share)
	if _is_open:
		fist_power = 1.7 * exp(-since * 2.0) * (1.0 - smoothstep(1.0, 1.8, since))
		var opens: float = clampf(since / WAVE_SECONDS, 0.0, 1.0)
		_wave.visible = opens < 1.0
		_wave.scale = Vector3(1.0, 0.55, 1.0) * (radius * 2.3 * (1.0 - pow(1.0 - opens, 3.0)) + 0.5)
		_air.set_shader_parameter(&"strength", pow(1.0 - opens, 1.4))
		# White for an instant, then gold that leaves slowly.
		_glow.light_color = Color(1.0, 0.93, 0.80).lerp(GOLD, smoothstep(0.0, 0.12, since))
		_glow.light_energy = 4.0 * exp(-since * 11.0) + 2.0 * exp(-since * 2.1)
		_dark.light_energy = 0.0
	else:
		_glow.light_energy = 1.1 * share * share * fades
		_glow.position = Vector3.UP * 1.0
		_dark.light_energy = 1.3 * smoothstep(0.0, 0.7, share) * fades
	_glow.visible = _glow.light_energy > 0.02
	_dark.visible = _dark.light_energy > 0.02
	for hand: int in _fists.size():
		var fist: MeshInstance3D = _fists[hand]
		fist.visible = fist_power > 0.02 and is_instance_valid(visual)
		if fist.visible:
			fist.global_position = visual.bone_place([&"hand_r", &"hand_l"][hand], 0.08)
			fist.scale = Vector3.ONE * lerpf(0.5, 0.95, minf(fist_power, 1.0))
			(fist.material_override as ShaderMaterial).set_shader_parameter(&"power", fist_power * fades)
