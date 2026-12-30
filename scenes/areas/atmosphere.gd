class_name Atmosphere
extends Node3D
## The air of the kingdom: how each place changes the moon, the mist and what floats in it, the strength of the fires, the light on the
## outline of the characters and the options of quality. It is ready before the Kingdom, which reads the fires afterwards.
## The values of each place are in Kingdom.MOODS.

const SHAFT_SHADER: Shader = preload("res://scenes/areas/shaders/moonbeam.gdshader")
const GLOW_SHADER: Shader = preload("res://scenes/areas/shaders/fire_glow.gdshader")
const MIST_SHADER: Shader = preload("res://scenes/areas/shaders/ground_mist.gdshader")
## Low mist: middle of the box, its size, the ground under it, its height and how thick it is.
const LOW_MIST: Array[Dictionary] = [
	{"at": Vector3(0, 0.9, 32), "size": Vector3(34, 2.6, 38), "bottom": 0.0, "height": 1.3, "thick": 0.184, "tint": Color(0.66, 0.73, 0.84)},
	{"at": Vector3(43, 0.9, 1.5), "size": Vector3(42, 2.8, 32), "bottom": 0.0, "height": 1.5, "thick": 0.173, "tint": Color(0.66, 0.74, 0.77)},
	{"at": Vector3(40, 3.9, -46), "size": Vector3(38, 2.8, 34), "bottom": 3.0, "height": 1.5, "thick": 0.236, "tint": Color(0.66, 0.72, 0.82)},
	{"at": Vector3(-8, 3.7, -46), "size": Vector3(32, 2.0, 32), "bottom": 3.0, "height": 0.9, "thick": 0.157, "tint": Color(0.75, 0.80, 0.92)},
	{"at": Vector3(-41, 0.7, 0), "size": Vector3(42, 2.2, 42), "bottom": 0.0, "height": 1.0, "thick": 0.157, "tint": Color(0.84, 0.74, 0.74)},
]
## By quality, from low to ultra: cells of the volumetric fog, fires with shadow, share of what floats.
## Shafts of moonlight: where they touch the ground, how many and how strong. They show up only among the trees.
const SHAFTS: Array[Dictionary] = [
	{"rect": Rect2(-10, 18, 20, 30), "ground": 0.0, "count": 12, "power": 0.060, "color": Color(0.58, 0.72, 1.0)},
	{"rect": Rect2(26, -12, 32, 27), "ground": 0.0, "count": 24, "power": 0.070, "color": Color(0.62, 0.78, 0.86)},
	{"rect": Rect2(26, -58, 28, 24), "ground": 3.0, "count": 12, "power": 0.032, "color": Color(0.55, 0.68, 1.0)},
]
const FOG_CELLS: Array[Vector2i] = [Vector2i(64, 48), Vector2i(80, 64), Vector2i(128, 96), Vector2i(176, 128)]
const FIRE_SHADOWS: Array[int] = [0, 1, 2, 4]
const FLOATING: Array[float] = [0.35, 0.65, 1.0, 1.3]
const CHOOSE_TICKS: int = 20
## The window around the hero in what covers him, in meters.
const OPEN: float = 2.5
## Beyond this the haze of the finish has already closed, in meters, and nothing is drawn. Tall things go farther: they stand out of the haze.
const SIGHT: float = 58.0
const SIGHT_BY_HEIGHT: float = 4.5
## The castle where the hunt ends, over the woods to the north: seen from most places when the player looks up.
const CASTLE: Mesh = preload("res://assets/map/meshes/castle.res")
const CASTLE_SHADER: Shader = preload("res://scenes/areas/shaders/far_castle.gdshader")
const CASTLE_AT: Vector3 = Vector3(2.0, -8.0, -190.0)
const CASTLE_HEIGHT: float = 76.0
## Share of the light of the outline that also comes from the front.
const FILL: float = 0.36

@export var environment: Environment
@export var moon: DirectionalLight3D
@export var world: Node3D
@export var hero: Node3D
@export var finish: NightFinish
@export var sky: MeshInstance3D

var _now: Dictionary = {}
var _tween: Tween
var _painting: ShaderMaterial
var _castle: ShaderMaterial
var _rim: DirectionalLight3D
## Weak and from the side of the lens: whoever stands in the shadow keeps his shape.
var _fill: DirectionalLight3D
var _fires: Array[OmniLight3D] = []
var _shadowed: Array[OmniLight3D] = []
var _low_mist: Array[FogVolume] = []
var _shafts: Array[MultiMeshInstance3D] = []
var _dust: GPUParticles3D
var _ash: GPUParticles3D
var _embers: GPUParticles3D


func _ready() -> void:
	_tune_fires()
	_make_glows()
	_make_low_mist()
	_make_shafts()
	_make_rim()
	_dust = _floating(160, 9.0, 0.022, Color(0.62, 0.72, 0.90, 0.40), Vector3(0.05, -0.02, 0.03), 0.25, false)
	_ash = _floating(150, 11.0, 0.045, Color(0.34, 0.34, 0.37, 0.75), Vector3(0.10, -0.16, 0.05), 0.35, false)
	_embers = _floating(90, 6.0, 0.035, Color(3.2, 1.05, 0.25, 1.0), Vector3(0.10, 0.18, 0.05), 0.55, true)
	# The lamp over the hero washed the stones around him like a torch that nobody carries. Now only characters take it.
	var lamp: OmniLight3D = hero.get_node_or_null(^"Glow") as OmniLight3D
	if lamp != null:
		lamp.light_energy = 5.0
		lamp.light_cull_mask = 2
		lamp.light_color = Color(0.86, 0.90, 1.0)
	Settings.graphics_changed.connect(apply_quality)
	apply_quality()
	if finish.material != null:
		_painting = sky.mesh.surface_get_material(0) as ShaderMaterial
		for sheet: ShaderMaterial in [finish.material, _painting]:
			sheet.set_shader_parameter(&"night", 1.0)
		_raise_castle()
		_hide_far.call_deferred()


## Drawn after the finish, like the sky, so that the haze does not swallow it.
func _raise_castle() -> void:
	_castle = ShaderMaterial.new()
	_castle.shader = CASTLE_SHADER
	_castle.render_priority = 1
	_castle.set_shader_parameter(&"height", CASTLE_HEIGHT)
	var box: AABB = CASTLE.get_aabb()
	var size: float = CASTLE_HEIGHT / box.size.y
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = CASTLE
	piece.material_override = _castle
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	piece.scale = Vector3.ONE * size
	piece.position = CASTLE_AT - Vector3.UP * box.position.y * size
	add_child(piece)


## What the night hides costs nothing.
func _hide_far() -> void:
	for node: Node in world.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		var box: AABB = piece.global_transform * piece.get_aabb()
		if piece.visibility_range_end == 0.0 and box.size.length() < 60.0:
			piece.visibility_range_end = maxf(SIGHT, box.end.y * SIGHT_BY_HEIGHT) + box.size.length() * 0.5


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"hero_open", 0.0)


## Goes to the air of a place.
func turn_to(mood: Dictionary, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	if seconds == 0.0 or _now.is_empty():
		_now = mood.duplicate()
		_breathe()
		return
	var before: Dictionary = _now.duplicate()
	_tween = create_tween()
	_tween.tween_method(func(share: float) -> void:
		for key: String in mood:
			_now[key] = lerp(before[key], mood[key], share)
		_breathe(), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


## The hero left for a place with an air of its own: a change that was on its way stops here.
func rest() -> void:
	if _tween != null:
		_tween.kill()


func _breathe() -> void:
	environment.fog_light_color = _now["fog"]
	if finish.material != null:
		# What is far melts into the same color as the foot of the sky. It is light already, not a color of the screen.
		var fog: Color = _now["haze"]
		for sheet: ShaderMaterial in [finish.material, _painting, _castle]:
			sheet.set_shader_parameter(&"haze", Vector3(fog.r, fog.g, fog.b))
	environment.ambient_light_color = _now["ambient"]
	environment.ambient_light_energy = _now["power"]
	environment.volumetric_fog_density = _now["mist"]
	moon.light_energy = _now["moon"]
	moon.light_color = _now["moon_color"]
	moon.light_volumetric_fog_energy = _now["beams"]
	_rim.light_energy = _now["rim"]
	_rim.light_color = (_now["moon_color"] as Color).lerp(Color.WHITE, 0.25)
	_fill.light_energy = float(_now["rim"]) * FILL
	_fill.light_color = _rim.light_color
	_set_amount(_dust, _now["dust"])
	_set_amount(_ash, _now["ash"])
	_set_amount(_embers, _now["embers"])
	RenderingServer.global_shader_parameter_set(&"damp", _now["damp"])


func _set_amount(what: GPUParticles3D, share: float) -> void:
	what.amount_ratio = clampf(share, 0.0, 1.0)
	what.emitting = share > 0.02


func _process(_delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	var from: Transform3D = eye.global_transform
	RenderingServer.global_shader_parameter_set(&"hero_place", hero.get_global_transform_interpolated().origin + Vector3.UP * 1.0)
	RenderingServer.global_shader_parameter_set(&"hero_open", OPEN)
	# Always behind the characters as the camera sees them, a little to the side of the moon.
	var back: Vector3 = Vector3(from.basis.z.x, 0.0, from.basis.z.z).normalized()
	_rim.global_basis = Basis.looking_at(back.rotated(Vector3.UP, 0.5) + Vector3.DOWN * 0.75)
	_fill.global_basis = Basis.looking_at(-back.rotated(Vector3.UP, -0.6) + Vector3.DOWN * 0.6)
	var middle: Vector3 = from.origin - back * 9.0
	for what: GPUParticles3D in [_dust, _ash, _embers]:
		what.global_position = middle


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % CHOOSE_TICKS == 0:
		_choose_shadows()


## Lanterns, candles, braziers and the bonfire: amber near the ground, orange where the fire is big.
func _tune_fires() -> void:
	for node: Node in world.find_children("*", "OmniLight3D", true, false):
		var light: OmniLight3D = node as OmniLight3D
		light.light_specular = 0.6
		light.light_size = 0.12
		light.omni_attenuation = 1.15
		if light.name == &"Bonfire":
			light.light_color = Color(1.0, 0.60, 0.29)
			light.light_energy *= 1.9
			light.omni_range = 17.0
			light.light_volumetric_fog_energy = 0.7
		elif light.omni_range > 8.5:
			light.light_color = Color(1.0, 0.63, 0.32)
			light.light_energy *= 1.65
			light.omni_range *= 1.15
			light.light_volumetric_fog_energy = 0.95
		else:
			light.light_color = Color(1.0, 0.70, 0.40)
			light.light_energy *= 1.7
			light.omni_range *= 1.15
			light.light_volumetric_fog_energy = 1.25
			light.add_to_group(&"flicker")
		light.light_energy *= _fire_share(light.global_position)
		if light.omni_range > 9.0:
			_fires.append(light)
	for node: Node in get_tree().get_nodes_in_group(&"fires"):
		if world.is_ancestor_of(node):
			(node as Node3D).add_child(_sparks())


## How much of its light a fire keeps, by the place where it stands. Outside of all of them, the nearest one counts.
func _fire_share(where: Vector3) -> float:
	var at: Vector2 = Vector2(where.x, where.z)
	var share: float = 1.0
	var nearest: float = INF
	for place: Dictionary in Kingdom.PLACES:
		var rect: Rect2 = place["rect"]
		var away: float = at.distance_to(at.clamp(rect.position, rect.end))
		if away < nearest:
			nearest = away
			share = place["fire"]
	return share


## One soft halo for each fire, all in a single draw.
func _make_glows() -> void:
	var lights: Array[Node] = world.find_children("*", "OmniLight3D", true, false)
	var halos: MultiMesh = MultiMesh.new()
	halos.transform_format = MultiMesh.TRANSFORM_3D
	halos.mesh = QuadMesh.new()
	halos.instance_count = lights.size()
	for i: int in lights.size():
		var light: OmniLight3D = lights[i] as OmniLight3D
		halos.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * light.omni_range * 0.75), light.global_position))
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GLOW_SHADER
	var glows: MultiMeshInstance3D = MultiMeshInstance3D.new()
	glows.multimesh = halos
	glows.material_override = material
	glows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glows.extra_cull_margin = 10.0
	add_child(glows)


func _make_low_mist() -> void:
	for data: Dictionary in LOW_MIST:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = MIST_SHADER
		material.set_shader_parameter(&"thickness", data["thick"])
		material.set_shader_parameter(&"tint", data["tint"])
		material.set_shader_parameter(&"bottom", data["bottom"])
		material.set_shader_parameter(&"height", data["height"])
		var volume: FogVolume = FogVolume.new()
		volume.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		volume.size = data["size"]
		volume.position = data["at"]
		volume.material = material
		add_child(volume)
		_low_mist.append(volume)


func _make_shafts() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 11
	for data: Dictionary in SHAFTS:
		var area: Rect2 = data["rect"]
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = SHAFT_SHADER
		material.set_shader_parameter(&"color", data["color"])
		material.set_shader_parameter(&"power", data["power"])
		material.set_shader_parameter(&"toward_moon", moon.global_basis.z)
		var strips: MultiMesh = MultiMesh.new()
		strips.transform_format = MultiMesh.TRANSFORM_3D
		strips.mesh = QuadMesh.new()
		strips.instance_count = data["count"]
		for i: int in strips.instance_count:
			var foot: Vector3 = Vector3(dice.randf_range(area.position.x, area.end.x), data["ground"], dice.randf_range(area.position.y, area.end.y))
			strips.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(1.0, 2.8)), foot))
		var shafts: MultiMeshInstance3D = MultiMeshInstance3D.new()
		shafts.multimesh = strips
		shafts.material_override = material
		shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shafts.custom_aabb = AABB(Vector3(area.position.x, data["ground"], area.position.y), Vector3(area.size.x, 12.0, area.size.y)).grow(12.0)
		add_child(shafts)
		_shafts.append(shafts)


func _make_rim() -> void:
	_rim = _character_light(0.7)
	_fill = _character_light(0.2)


## Only the characters (layer 2) take it.
func _character_light(shine: float) -> DirectionalLight3D:
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.light_cull_mask = 2
	light.light_specular = shine
	light.light_volumetric_fog_energy = 0.0
	light.shadow_enabled = false
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(light)
	return light


func _speck_mesh(size: float, shines: bool) -> QuadMesh:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if shines else BaseMaterial3D.BLEND_MODE_MIX
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.proximity_fade_enabled = false
	# never a big blot in front of the lens
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 2.5
	material.distance_fade_max_distance = 5.0
	var round: GradientTexture2D = GradientTexture2D.new()
	round.width = 32
	round.height = 32
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(1.0, 0.5)
	round.gradient = Gradient.new()
	round.gradient.set_color(0, Color.WHITE)
	round.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	material.albedo_texture = round
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	return quad


func _appear(color: Color) -> GradientTexture1D:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(color, 0.0))
	ramp.set_color(1, Color(color, 0.0))
	ramp.add_point(0.2, color)
	ramp.add_point(0.75, color)
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = ramp
	texture.use_hdr = true
	return texture


## Specks all around the camera, that stay in the world while it moves.
func _floating(amount: int, seconds: float, size: float, color: Color, wind: Vector3, unrest: float, shines: bool) -> GPUParticles3D:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(12.0, 3.6, 12.0)
	way.direction = wind.normalized()
	way.spread = 25.0
	way.initial_velocity_min = wind.length() * 0.5
	way.initial_velocity_max = wind.length() * 1.6
	way.gravity = Vector3.ZERO
	way.turbulence_enabled = true
	way.turbulence_noise_strength = unrest
	way.turbulence_noise_scale = 3.0
	way.turbulence_influence_min = 0.04
	way.turbulence_influence_max = 0.10
	way.scale_min = 0.5
	way.scale_max = 1.5
	way.color_ramp = _appear(color)
	var specks: GPUParticles3D = GPUParticles3D.new()
	specks.amount = amount
	specks.lifetime = seconds
	specks.preprocess = seconds
	specks.process_material = way
	specks.draw_pass_1 = _speck_mesh(size, shines)
	specks.local_coords = false
	specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	specks.visibility_aabb = AABB(Vector3.ONE * -18.0, Vector3.ONE * 36.0)
	add_child(specks)
	return specks


## The few sparks of each fire.
func _sparks() -> GPUParticles3D:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.25
	way.direction = Vector3.UP
	way.spread = 20.0
	way.initial_velocity_min = 0.5
	way.initial_velocity_max = 1.4
	way.gravity = Vector3(0.12, 0.25, 0.05)
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.8
	way.turbulence_noise_scale = 2.0
	way.scale_min = 0.5
	way.scale_max = 1.3
	way.color_ramp = _appear(Color(3.6, 1.2, 0.28, 1.0))
	var specks: GPUParticles3D = GPUParticles3D.new()
	specks.amount = 12
	specks.lifetime = 2.2
	specks.randomness = 0.6
	specks.process_material = way
	specks.draw_pass_1 = _speck_mesh(0.035, true)
	specks.top_level = false
	specks.local_coords = false
	specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	specks.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 5.0, 4.0))
	specks.visibility_range_end = 34.0
	return specks


## Only the fires nearest to the hero draw shadows. One comes and another goes without a jump.
func _choose_shadows() -> void:
	var here: Vector3 = hero.global_position
	var near: Array[OmniLight3D] = _fires.filter(func(light: OmniLight3D) -> bool: return light.global_position.distance_to(here) < light.omni_range + 5.0)
	near.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	near.resize(mini(near.size(), FIRE_SHADOWS[Settings.graphics_quality]))
	for light: OmniLight3D in _shadowed:
		if not near.has(light):
			var out: Tween = light.create_tween()
			out.tween_property(light, ^"shadow_opacity", 0.0, 0.5)
			out.tween_callback(func() -> void: light.shadow_enabled = _shadowed.has(light))
	for light: OmniLight3D in near:
		if not _shadowed.has(light):
			light.shadow_enabled = true
			light.shadow_bias = 0.06
			light.shadow_blur = 1.6
			light.shadow_opacity = 0.0
			light.create_tween().tween_property(light, ^"shadow_opacity", 0.85, 0.5)
	_shadowed = near


func apply_quality() -> void:
	var level: int = Settings.graphics_quality
	var view: Viewport = get_viewport()
	environment.volumetric_fog_enabled = level > 0
	RenderingServer.environment_set_volumetric_fog_volume_size(FOG_CELLS[level].x, FOG_CELLS[level].y)
	for volume: FogVolume in _low_mist:
		volume.visible = level > 0
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][level], level < 3, 0.5, 2, 50.0, 300.0)
	environment.ssil_enabled = level >= 2
	environment.ssr_enabled = level >= 2
	environment.ssr_max_steps = 64 if level > 2 else 32
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM if level > 2 else RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50.0, 300.0)
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][level])
	view.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level < 2 else Viewport.SCREEN_SPACE_AA_SMAA
	view.msaa_3d = Viewport.MSAA_2X if level == 3 else Viewport.MSAA_DISABLED
	_dust.amount = roundi(160 * FLOATING[level])
	_ash.amount = roundi(150 * FLOATING[level])
	_embers.amount = roundi(90 * FLOATING[level])
