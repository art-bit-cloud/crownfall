class_name LootSignal
extends Node3D
## The light of an item on the ground: the sign of its rarity, the beam, the halo and the motes.
## It opens when the item lands and stays there, fading, when the item flies away.

const BEAM: Shader = preload("res://scenes/pickups/beam.gdshader")
const MARK: Shader = preload("res://scenes/pickups/loot_mark.gdshader")
const HALO: Shader = preload("res://scenes/pickups/loot_halo.gdshader")
## By rarity: common, rare, epic, legendary.
const POWER: Array[float] = [0.45, 1.0, 1.25, 1.35]
const MARK_RADIUS: Array[float] = [0.42, 0.62, 0.78, 0.88]
const BEAM_WIDTH: Array[float] = [0.0, 0.75, 1.0, 1.5]
const HALO_SIZE: Array[float] = [0.9, 1.5, 2.0, 2.6]
const MOTES: Array[int] = [0, 8, 14, 24]
const LAMP: Array[float] = [0.0, 0.35, 0.5, 0.7]
const POINTS: int = 20
const OPEN_SECONDS: float = 0.32
const CLOSE_SECONDS: float = 0.28

static var _mote_mesh: QuadMesh

var _lights: Array[ShaderMaterial] = []
var _halo: MeshInstance3D
var _motes: CPUParticles3D
var _lamp: OmniLight3D
var _tween: Tween


func setup(rarity: int, slope: Quaternion, hover: float) -> void:
	var color: Color = tone(rarity)
	var plane: PlaneMesh = PlaneMesh.new()
	# Same reach as in the shader.
	plane.size = Vector2.ONE * MARK_RADIUS[rarity] * 1.9 * 2.0
	var mark: MeshInstance3D = _sheet(plane, MARK, color, POWER[rarity])
	mark.position.y = 0.05
	# The sign is read from the side of the camera.
	var eye: Camera3D = get_viewport().get_camera_3d()
	mark.quaternion = slope * Quaternion(Vector3.UP, eye.global_rotation.y if eye != null else 0.0)
	var points: PackedVector2Array = Rarity.shape(rarity)
	_lights[-1].set_shader_parameter(&"amount", points.size())
	points.resize(POINTS)
	_lights[-1].set_shader_parameter(&"points", points)
	_halo = _sheet(QuadMesh.new(), HALO, color, POWER[rarity] * 0.5)
	_halo.position.y = hover
	_halo.extra_cull_margin = HALO_SIZE[rarity]
	_lights[-1].set_shader_parameter(&"size", HALO_SIZE[rarity])
	_lights[-1].set_shader_parameter(&"rays", [0.0, 0.0, 0.35, 0.6][rarity])
	var height: float = Rarity.BEAM_HEIGHT[rarity]
	if height > 0.0:
		var beam: MeshInstance3D = _sheet(QuadMesh.new(), BEAM, color, POWER[rarity])
		beam.custom_aabb = AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, height, 2.0))
		_lights[-1].set_shader_parameter(&"height", height)
		_lights[-1].set_shader_parameter(&"width", BEAM_WIDTH[rarity])
	if Settings.shows_effects and MOTES[rarity] > 0:
		_add_motes(rarity, color)
		if Settings.effects_quality > 0:
			_lamp = OmniLight3D.new()
			_lamp.light_color = color
			_lamp.omni_range = 3.2
			_lamp.position.y = 0.7
			_lamp.light_energy = 0.0
			add_child(_lamp)
	_tween = create_tween()
	_tween.tween_method(_set_open, 0.0, 1.0, OPEN_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if _lamp != null:
		_tween.parallel().tween_property(_lamp, ^"light_energy", LAMP[rarity], OPEN_SECONDS)


## The item left: only the light on the ground stays, and goes out.
func close() -> void:
	_halo.hide()
	if _motes != null:
		_motes.emitting = false
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	for light: ShaderMaterial in _lights:
		var power: float = light.get_shader_parameter(&"power")
		_tween.parallel().tween_property(light, ^"shader_parameter/power", 0.0, CLOSE_SECONDS).from(power)
	if _lamp != null:
		_tween.parallel().tween_property(_lamp, ^"light_energy", 0.0, CLOSE_SECONDS)


## Light that is added needs a deeper color than the interface, or it ends up white.
static func tone(rarity: int) -> Color:
	var color: Color = Rarity.COLORS[rarity].srgb_to_linear()
	# Old gold instead of lemon.
	return Color(1.0, 0.44, 0.06) if rarity == Rarity.LEGENDARY else color


## Sparks that the item leaves behind when it flies.
static func tail(rarity: int) -> CPUParticles3D:
	var sparks: CPUParticles3D = _sparks(rarity, 10 + 8 * rarity, 0.4)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.12
	sparks.initial_velocity_max = 0.5
	return sparks


func _set_open(value: float) -> void:
	for light: ShaderMaterial in _lights:
		light.set_shader_parameter(&"open", value)


func _sheet(mesh: Mesh, shader: Shader, color: Color, power: float) -> MeshInstance3D:
	var light: ShaderMaterial = ShaderMaterial.new()
	light.shader = shader
	light.set_shader_parameter(&"color", Vector3(color.r, color.g, color.b))
	light.set_shader_parameter(&"power", power)
	light.set_shader_parameter(&"open", 0.0)
	light.set_shader_parameter(&"noise", Vfx.NOISE)
	_lights.append(light)
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = mesh
	sheet.material_override = light
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	return sheet


func _add_motes(rarity: int, color: Color) -> void:
	_motes = _sparks(rarity, Settings.amount(MOTES[rarity]), 1.5)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_height = 0.05
	_motes.emission_ring_radius = MARK_RADIUS[rarity]
	_motes.emission_ring_inner_radius = MARK_RADIUS[rarity] * 0.3
	_motes.gravity = Vector3.UP * 0.35
	_motes.initial_velocity_min = 0.2
	_motes.initial_velocity_max = 0.7
	_motes.spread = 12.0
	add_child(_motes)


static func _sparks(rarity: int, amount: int, seconds: float) -> CPUParticles3D:
	if _mote_mesh == null:
		_mote_mesh = _make_mote()
	var color: Color = tone(rarity)
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.mesh = _mote_mesh
	sparks.amount = amount
	sparks.lifetime = seconds
	sparks.lifetime_randomness = 0.4
	sparks.direction = Vector3.UP
	sparks.gravity = Vector3.ZERO
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.3
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(color.r * 3.0, color.g * 3.0, color.b * 3.0, 0.0))
	ramp.set_color(1, Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 0.0))
	ramp.add_point(0.2, Color(color.r * 3.0, color.g * 3.0, color.b * 3.0, 1.0))
	sparks.color_ramp = ramp
	return sparks


## A round soft point, with no picture to load.
static func _make_mote() -> QuadMesh:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	fade.add_point(0.35, Color(1.0, 1.0, 1.0, 0.45))
	var dot: GradientTexture2D = GradientTexture2D.new()
	dot.gradient = fade
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.disable_fog = true
	material.albedo_texture = dot
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 0.038
	quad.material = material
	return quad
