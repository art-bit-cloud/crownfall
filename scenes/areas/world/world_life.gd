class_name WorldLife
extends Node3D
## What makes the open world answer: the path that stays in the grass and in the bushes, prints in the mud, water under the feet,
## leaves and dust in the wind, crows that leave the road, torn banners and smoke far away. Only what is seen and heard: no fight knows it.
## The plants are bent by the card (field_trod); here is only where feet are. Everything else lives near the hero.

signal splashed(where: Vector3, strong: float)

const SHADERS: String = "res://scenes/areas/shaders/"
## The path behind the hero: how many places, metres between them, and how long the grass takes to rise.
const PATH: int = 8
const PATH_STEP: float = 0.8
const LIES_SECONDS: float = 1.1
const RISES_SECONDS: float = 3.6
const TROD_WIDE: float = 0.85
## The nearest enemies bend it too.
const FOES: int = 4
const FOES_NEAR: float = 13.0
const PRINTS: int = 60
const PRINT_SECONDS: float = 55.0
## Softer than this, the ground keeps a print.
const SOFT: float = 0.34
const RIPPLES: int = 16
const SPRAYS: int = 4
## For each level of the graphics.
const LEAVES: Array[float] = [0.35, 0.6, 1.0, 1.0]
const MOTES: Array[float] = [0.0, 0.5, 1.0, 1.0]
const LEAF_COUNT: int = 90
const MOTE_COUNT: int = 80

## Where crows stand: bare places of the road, away from where the packs wait.
const CROWS: Array[Vector2] = [Vector2(-9.0, 554.0), Vector2(-28.0, 596.0), Vector2(-4.0, 665.0), Vector2(8.0, 740.0), Vector2(-10.0, 764.0), Vector2(-7.0, 824.0)]
const CROWS_COME: Vector2 = Vector2(30.0, 62.0)
const CROWS_GO: float = 80.0
const CROWS_FEAR: float = 7.5
const CROWS_FEAR_RUN: float = 11.5
const CROWS_AWAY: float = 100.0

## Torn banners of the war beside the road.
const BANNERS: Array[Vector2] = [Vector2(5.0, 530.0), Vector2(-13.0, 572.0), Vector2(-35.5, 620.0), Vector2(3.5, 666.0), Vector2(19.0, 698.0), Vector2(-31.0, 794.0)]
const BANNER_SEEN: float = 85.0
## Fires that nobody will ever reach, behind the walls of the valley: place, size and tone.
const SMOKES: Array[Vector3] = [Vector3(-330.0, 760.0, 1.0), Vector3(345.0, 905.0, 1.25), Vector3(-120.0, 1130.0, 1.5)]
const SMOKE_SIZE: Vector2 = Vector2(70.0, 120.0)

var _world: OpenWorld
## Known only by what it does: with their classes here, the scripts of the world would wait for one another.
var _hero: CharacterBody3D
var _visual: Node3D
var _clock: float = 0.0
## Of each place of the path: where, and when he left it.
var _path: Array[Vector3] = []
var _next_path: int = 0
var _last: Vector2 = Vector2.INF
var _life: Image
var _way: Image
var _water: PackedVector3Array = []
var _prints: MultiMeshInstance3D
var _next_print: int = 0
var _is_left: bool = false
var _ripples: MultiMeshInstance3D
var _next_ripple: int = 0
var _sprays: Array[GPUParticles3D] = []
var _next_spray: int = 0
var _motes: GPUParticles3D
var _perches: Array[CrowPerch] = []
var _crow_waits: PackedFloat32Array = []
var _smokes: Array[ShaderMaterial] = []
var _look_in: float = 0.0
var _foes: Array[Vector4] = []


func begin(world: OpenWorld) -> void:
	name = "Life"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_world = world
	_life = (load(OpenWorld.WORLD + "life.res") as Texture2D).get_image()
	_way = (load(OpenWorld.WORLD + "way.res") as Texture2D).get_image()
	for image: Image in [_life, _way]:
		if image.is_compressed():
			image.decompress()
	var stream: MeshInstance3D = world._far.find_child("Stream", true, false) as MeshInstance3D
	if stream != null:
		_water = stream.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_path.resize(PATH)
	_path.fill(Vector3(0.0, 0.0, -1000.0))
	_prints = _lying("world_print.gdshader", PRINTS, Vector2(0.24, 0.38))
	_ripples = _lying("world_ripple.gdshader", RIPPLES, Vector2(0.85, 0.85))
	for i: int in SPRAYS:
		_sprays.append(make_spray())
		add_child(_sprays[i])
	_motes = _make_motes()
	add_child(_motes)
	world._loose.amount = LEAF_COUNT
	_perches.resize(CROWS.size())
	_crow_waits.resize(CROWS.size())
	for i: int in BANNERS.size():
		_plant_banner(BANNERS[i], i)
	for smoke: Vector3 in SMOKES:
		_raise_smoke(smoke)


## Null when the world sleeps.
func follow(hero: Node3D) -> void:
	if is_instance_valid(_visual) and _visual.is_connected(&"stepped", _on_stepped):
		_visual.disconnect(&"stepped", _on_stepped)
	_hero = hero as CharacterBody3D
	_visual = _hero.get(&"visual") if _hero != null else null
	_foes.clear()
	if _visual != null:
		_visual.connect(&"stepped", _on_stepped)
	else:
		_press(true)


func _exit_tree() -> void:
	_press(true)


func _process(delta: float) -> void:
	_clock += delta
	(_prints.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"now", _clock)
	(_ripples.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"now", _clock)
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null:
		_motes.global_position = eye.global_position - eye.global_basis.z * 5.0
	if _hero == null:
		return
	var at: Vector2 = Vector2(_hero.global_position.x, _hero.global_position.z)
	if at.distance_to(_last) > PATH_STEP:
		_last = at
		# in a jump he presses nothing
		if absf(_hero.global_position.y - _world.ground_point(at.x - _world.global_position.x, at.y - _world.global_position.z).y) < 0.45:
			_path[_next_path] = Vector3(at.x, at.y, _clock)
			_next_path = (_next_path + 1) % PATH
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.2
		_look_around()
	_press()


## How much a place still lies, after some seconds: whole at first, then it rises and goes a little past before it stands.
static func lies(age: float) -> float:
	if age < LIES_SECONDS:
		return 1.0
	var share: float = (age - LIES_SECONDS) / RISES_SECONDS
	return 0.0 if share >= 1.0 else exp(-3.2 * share) * cos(share * 7.0) * (1.0 - share)


func _press(is_over: bool = false) -> void:
	var feet: Array[Vector4] = []
	for i: int in PATH:
		feet.append(Vector4.ZERO if is_over else Vector4(_path[i].x, _path[i].y, lies(_clock - _path[i].z) * 0.9, TROD_WIDE))
	for i: int in FOES:
		feet.append(_foes[i] if not is_over and i < _foes.size() else Vector4.ZERO)
	for i: int in 3:
		RenderingServer.global_shader_parameter_set([&"field_trod_a", &"field_trod_b", &"field_trod_c"][i], Projection(feet[i * 4], feet[i * 4 + 1], feet[i * 4 + 2], feet[i * 4 + 3]))


## Five times in a second: who is near, the crows, and what the weather leaves in the air.
func _look_around() -> void:
	var here: Vector3 = _hero.global_position
	var near: Array[Node3D] = []
	for foe: Node in get_tree().get_nodes_in_group(&"enemies"):
		if foe is Node3D and (foe as Node3D).global_position.distance_to(here) < FOES_NEAR:
			near.append(foe)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	_foes.clear()
	for foe: Node3D in near.slice(0, FOES):
		_foes.append(Vector4(foe.global_position.x, foe.global_position.z, 0.9, 0.85))
	_watch_crows(here)
	var weather: Weather = _world.weather
	var level: int = Settings.graphics_quality
	_world._loose.amount_ratio = clampf((0.40 + weather.wind * 0.85) * LEAVES[level], 0.02, 1.0)
	_world._loose.speed_scale = clampf(0.95 + weather.wind * 1.1, 0.5, 2.2)
	# dust shines in the sun, and the rain takes it down
	var dusty: float = (1.0 - weather.now.x * 0.75) * (1.0 - smoothstep(0.0, 0.2, weather.now.z)) * MOTES[level]
	_motes.emitting = dusty > 0.02
	_motes.amount_ratio = clampf(dusty, 0.02, 1.0)
	_motes.speed_scale = clampf(0.9 + weather.wind, 0.4, 1.6)
	var fog: Color = _world.air().fog_light_color
	for paint: ShaderMaterial in _smokes:
		paint.set_shader_parameter(&"strength", 0.42 * (1.0 - smoothstep(0.25, 0.85, weather.now.x)))
		paint.set_shader_parameter(&"pale", fog.lerp(Color(0.42, 0.40, 0.39), 0.5))
		paint.set_shader_parameter(&"dark", fog.lerp(Color(0.16, 0.15, 0.15), 0.6))


func _watch_crows(here: Vector3) -> void:
	var is_running: bool = Vector2(_hero.velocity.x, _hero.velocity.z).length() > 4.0
	for i: int in CROWS.size():
		var spot: Vector3 = _world.ground_point(CROWS[i].x, CROWS[i].y)
		var away: float = spot.distance_to(here)
		var perch: CrowPerch = _perches[i] if is_instance_valid(_perches[i]) else null
		if perch == null:
			# nobody stands in heavy rain
			if away > CROWS_COME.x and away < CROWS_COME.y and _clock >= _crow_waits[i] and _world.weather.now.z < 0.7:
				perch = CrowPerch.new()
				add_child(perch)
				perch.settle(_world, CROWS[i], randi_range(3, 6))
				_perches[i] = perch
		elif perch.has_fled:
			continue
		elif away > CROWS_GO:
			perch.queue_free()
		elif away < (CROWS_FEAR_RUN if is_running else CROWS_FEAR):
			perch.flee(here)
			_crow_waits[i] = _clock + CROWS_AWAY


func _on_stepped(is_running: bool) -> void:
	_is_left = not _is_left
	var ahead: Vector3 = -_visual.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var side: Vector3 = Vector3.UP.cross(ahead) * (0.11 if _is_left else -0.11)
	var foot: Vector3 = _hero.global_position + side + ahead * 0.12
	var place: Vector3 = _world.to_local(foot)
	var at: Vector2 = Vector2(place.x, place.z)
	var deep: float = water_at(at)
	if deep > 0.0:
		splash(Vector3(foot.x, _hero.global_position.y + deep, foot.z), 1.0 if is_running else 0.6)
	elif puddle_at(at) > 0.0:
		splash(foot + Vector3.UP * 0.02, 0.85 if is_running else 0.5)
	elif soft_at(at) > SOFT:
		_leave_print(foot, ahead, clampf(remap(soft_at(at), SOFT, 0.8, 0.45, 1.0), 0.0, 1.0))


## Water where a foot comes down: drops, rings and a sound.
func splash(where: Vector3, strong: float) -> void:
	var spray: GPUParticles3D = _sprays[_next_spray]
	_next_spray = (_next_spray + 1) % SPRAYS
	spray.global_position = where
	spray.amount_ratio = strong
	spray.restart()
	_ripples.multimesh.set_instance_transform(_next_ripple, Transform3D(Basis.IDENTITY, where + Vector3.UP * 0.012))
	_ripples.multimesh.set_instance_custom_data(_next_ripple, Color(_clock, strong, 0.0, 0.0))
	_next_ripple = (_next_ripple + 1) % RIPPLES
	splashed.emit(where, strong)


func _leave_print(foot: Vector3, ahead: Vector3, deep: float) -> void:
	var ask: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.7, foot + Vector3.DOWN * 0.6, _hero.collision_mask, [_hero.get_rid()])
	var found: Dictionary = _hero.get_world_3d().direct_space_state.intersect_ray(ask)
	if found.is_empty() or not found["collider"] is StaticBody3D or (found["normal"] as Vector3).y < 0.8:
		return
	var up: Vector3 = found["normal"]
	var side: Vector3 = up.cross(ahead).normalized()
	_prints.multimesh.set_instance_transform(_next_print, Transform3D(Basis(side, up, side.cross(up)), (found["position"] as Vector3) + up * 0.012))
	# the rain washes them away
	_prints.multimesh.set_instance_custom_data(_next_print, Color(_clock, deep, PRINT_SECONDS * (1.0 - _world.weather.fall * 0.6), 0.0))
	_next_print = (_next_print + 1) % PRINTS


## The images of the stretch, by the place in the field. Nothing outside it.
func _read(image: Image, at: Vector2) -> Color:
	var share: Vector2 = (at - OpenWorld.STRIP.position) / OpenWorld.STRIP.size
	if not Rect2(0.0, 0.0, 1.0, 1.0).has_point(share):
		return Color(0.0, 0.0, 0.0, 0.0)
	return _smooth(image, share * Vector2(image.get_size()))


## Between the four nearest dots, as the card reads it: with only one, the ground would change from soft to hard in the middle of a step.
static func _smooth(image: Image, dot: Vector2) -> Color:
	dot -= Vector2.ONE * 0.5
	var low: Vector2i = Vector2i(dot.floor())
	var part: Vector2 = dot - Vector2(low)
	var last: Vector2i = image.get_size() - Vector2i.ONE
	var near: Array[Color] = []
	for off: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		near.append(image.get_pixelv((low + off).clamp(Vector2i.ZERO, last)))
	return near[0].lerp(near[1], part.x).lerp(near[2].lerp(near[3], part.x), part.y)


## How deep the stream is over a place. 0: dry.
func water_at(at: Vector2) -> float:
	if _read(_life, at).r < 0.7:
		return 0.0
	var best: float = INF
	var level: float = -INF
	for dot: Vector3 in _water:
		var away: float = at.distance_squared_to(Vector2(dot.x, dot.z))
		if away < best:
			best = away
			level = dot.y
	return maxf(level - _world.height(at.x, at.y), 0.0) if best < 25.0 else 0.0


## Above 0 there is water in this hollow now. The same as in world_ground, without its smallest shapes.
func puddle_at(at: Vector2) -> float:
	var worn: float = smoothstep(0.26, 0.58, _worn(at))
	var way: Color = _read(_way, at)
	var dip: float = smoothstep(0.52, 0.78, noise(at * 0.55) * 0.55 + noise(at * 0.31 + Vector2.ONE * 9.0) * 0.45)
	var basin: float = maxf(way.b, worn * (dip * 0.62 + clampf(way.a, 0.0, 1.0) * 0.12)) * (1.0 - _read(_life, at).b)
	return basin - lerpf(0.90, 0.47, _world.weather.pool)


## How much the ground gives under a foot.
func soft_at(at: Vector2) -> float:
	var way: Color = _read(_way, at)
	var worn: float = smoothstep(0.26, 0.58, _worn(at))
	var bare_mud: float = smoothstep(0.35, 0.75, way.b)
	var wet: float = maxf(_world.weather.wet, _world.weather.pool)
	return clampf(maxf(bare_mud, worn * (clampf(way.a, 0.0, 1.0) * 0.6 + wet * 0.6)) * (1.0 - _read(_life, at).b), 0.0, 1.0)


func _worn(at: Vector2) -> float:
	return _smooth(_world._masks, at - _world.land.position).r


## The same noise as field_noise in field.gdshaderinc.
static func noise(at: Vector2) -> float:
	var i: Vector2 = at.floor()
	var f: Vector2 = at - i
	f = f * f * (Vector2.ONE * 3.0 - f * 2.0)
	return lerpf(lerpf(_hash(i), _hash(i + Vector2(1, 0)), f.x), lerpf(_hash(i + Vector2(0, 1)), _hash(i + Vector2(1, 1)), f.x), f.y)


static func _hash(at: Vector2) -> float:
	var p: Vector2 = Vector2(fposmod(at.x * 0.1031, 1.0), fposmod(at.y * 0.1137, 1.0))
	p += Vector2.ONE * p.dot(Vector2(p.y + 33.33, p.x + 33.33))
	return fposmod((p.x + p.y) * p.x, 1.0)


func _lying(shader: String, count: int, size: Vector2) -> MultiMeshInstance3D:
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = lying_mesh(shader, count, size)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	node.top_level = true
	add_child(node)
	node.global_transform = Transform3D.IDENTITY
	return node


## Quads that lie on the ground, each with its own moment.
static func lying_mesh(shader: String, count: int, size: Vector2) -> MultiMesh:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load(SHADERS + shader)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = size
	sheet.material = paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = sheet
	many.instance_count = count
	for i: int in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(-1000.0, 0.0, 1.0, 0.0))
	return many


static func make_spray() -> GPUParticles3D:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.09
	way.direction = Vector3.UP
	way.spread = 52.0
	way.initial_velocity_min = 0.9
	way.initial_velocity_max = 2.3
	way.gravity = Vector3(0.0, -9.0, 0.0)
	way.scale_min = 0.5
	way.scale_max = 1.3
	var paint: StandardMaterial3D = _dot(Color(0.60, 0.64, 0.66, 0.55))
	var drop: QuadMesh = QuadMesh.new()
	drop.size = Vector2(0.028, 0.028)
	drop.material = paint
	var spray: GPUParticles3D = GPUParticles3D.new()
	spray.amount = 22
	spray.lifetime = 0.5
	spray.one_shot = true
	spray.explosiveness = 1.0
	spray.emitting = false
	spray.process_material = way
	spray.draw_pass_1 = drop
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.visibility_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	return spray


## Dust and seeds that float in the light. Few and small: they are noticed, not looked at.
static func _make_motes() -> GPUParticles3D:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(8.0, 2.6, 8.0)
	way.direction = Vector3(0.944, 0.1, 0.330)
	way.spread = 40.0
	way.initial_velocity_min = 0.10
	way.initial_velocity_max = 0.45
	way.gravity = Vector3.ZERO
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.5
	way.turbulence_noise_scale = 2.4
	way.turbulence_influence_min = 0.03
	way.turbulence_influence_max = 0.09
	way.scale_min = 0.5
	way.scale_max = 1.4
	var fade: Gradient = Gradient.new()
	fade.offsets = [0.0, 0.25, 0.75, 1.0]
	fade.colors = [Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	var dot: QuadMesh = QuadMesh.new()
	dot.size = Vector2(0.018, 0.018)
	dot.material = _dot(Color(0.95, 0.86, 0.66, 0.42))
	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = MOTE_COUNT
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.process_material = way
	motes.draw_pass_1 = dot
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.visibility_aabb = AABB(Vector3.ONE * -16.0, Vector3.ONE * 32.0)
	return motes


static func _dot(color: Color) -> StandardMaterial3D:
	var round_of: Gradient = Gradient.new()
	round_of.offsets = [0.0, 0.45, 1.0]
	round_of.colors = [Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)]
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = round_of
	picture.width = 32
	picture.height = 32
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = color
	paint.albedo_texture = picture
	return paint


## A lance left in the ground, with a rag that the same wind moves. Nobody bumps into it.
func _plant_banner(at: Vector2, index: int) -> void:
	var stand: Node3D = Node3D.new()
	stand.name = "Banner%d" % index
	add_child(stand)
	stand.global_position = _world.ground_point(at.x, at.y) + Vector3.DOWN * 0.15
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 0.022
	rod.bottom_radius = 0.034
	rod.height = 3.5
	rod.radial_segments = 7
	rod.rings = 1
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_color = Color(0.085, 0.064, 0.046)
	wood.roughness = 0.9
	rod.material = wood
	var pole: MeshInstance3D = MeshInstance3D.new()
	pole.mesh = rod
	pole.position.y = 1.75
	pole.visibility_range_end = BANNER_SEEN
	stand.add_child(pole)
	var cloth: MeshInstance3D = load("res://scenes/areas/world/fort/fort.gd").make_cloth(Vector2(1.35, 0.85), false)
	cloth.position.y = 3.0
	# it flies the way of the wind
	cloth.rotation.y = -atan2(0.3304, 0.9439)
	cloth.visibility_range_end = BANNER_SEEN
	stand.add_child(cloth)
	stand.rotation = Vector3(sin(index * 2.1) * 0.10, 0.0, cos(index * 1.7) * 0.12)


func _raise_smoke(place: Vector3) -> void:
	var smoke: MeshInstance3D = load("res://scenes/areas/world/secrets/secrets.gd").smoke_column()
	var size: Vector2 = SMOKE_SIZE * place.z
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = size
	sheet.center_offset.y = size.y * 0.5
	smoke.mesh = sheet
	smoke.custom_aabb = AABB(Vector3(-size.x, 0.0, -size.x), Vector3(size.x * 2.0, size.y, size.x * 2.0))
	smoke.visibility_range_end = 0.0
	add_child(smoke)
	smoke.global_position = _world.ground_point(place.x, place.y) + Vector3.DOWN * 4.0
	_smokes.append(smoke.material_override)
