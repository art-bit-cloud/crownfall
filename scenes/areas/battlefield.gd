class_name Battlefield
extends Node3D
## The field where a new hero wakes (Opening), and where he meets Dornak before he goes on to the square. Nobody fights here.
## Built by tools/build_battlefield.gd. The hero wakes at the origin; the forge is to the north.

## The hero came near the smith, or left him.
signal smith_near(is_near: bool)

## Far from the kingdom and from the square, which stay loaded.
const AWAY: Vector3 = Vector3(0.0, 0.0, -1000.0)
const SMITH: Vector3 = Vector3(-1.0, 0.0, -24.6)
const SMITH_YAW: float = 0.35
## Layer of the pictures of the smith, so that the fire behind him can be weaker on him.
const SMITH_LAYER: int = 1 << 10
## In the space of the smith, who looks to +Z.
const ANVIL: Vector3 = Vector3(0.0, 0.0, 1.14)
const ANVIL_YAW: float = 0.0
## Where the hero stands when the player takes him, and to where he looks.
const HANDOVER: Vector3 = Vector3(0.0, 0.02, -11.0)
const TALK_REACH: float = 3.6
## How far from the way between the hero and the forge people may go.
const EDGE: float = 13.5
const EDGE_SIDES: int = 20
const DAMP: float = 0.55
const FLOATING_BOX: Vector3 = Vector3(14.0, 3.5, 14.0)

var dornak: Dornak
var crows: Array[Crow] = []

var _flames: Array[Light3D] = []
var _power: PackedFloat32Array = []
var _time: float = 0.0
var _player: Player
var _effects: Effects
var _is_near: bool = false
var _air: Environment
var _floating: Array[GPUParticles3D] = []
var _mist: Array[FogVolume] = []


func _ready() -> void:
	for node: Node in find_children("Fire*", "Light3D", true, false):
		_flames.append(node as Light3D)
		_power.append((node as Light3D).light_energy)
	var hearth: Node3D = $Hearth
	var fire: CPUParticles3D = Vfx.flames(15, 0.75, 0.42, 0.55)
	fire.emission_sphere_radius = 0.24
	# Many of them lie over each other: each one is dim, so that the heart of the fire keeps its color.
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(0.95, 0.40, 0.11, 0.75))
	ramp.set_color(1, Color(0.55, 0.07, 0.01, 0.0))
	fire.color_ramp = ramp
	hearth.add_child(fire)
	var smoke: CPUParticles3D = Vfx.smoke(16, 7.0, 3.6, Color(0.10, 0.10, 0.12, 0.30))
	smoke.position = Vector3(0.0, 3.7, -0.3)
	smoke.gravity = Vector3(0.55, 0.65, 0.15)
	hearth.add_child(smoke)
	Sounds.add_loop(hearth, &"fire_loop", 0.0, 16.0)
	dornak = Dornak.new()
	dornak.name = "Dornak"
	dornak.position = SMITH
	dornak.rotation.y = SMITH_YAW
	add_child(dornak)
	_make_edge()
	_make_mist()
	_make_crows()
	_floating.append(_specks(170, 11.0, 0.045, Color(0.36, 0.36, 0.40, 0.8), Vector3(0.35, -0.10, 0.12)))
	_floating.append(_specks(110, 6.5, 0.034, Color(4.2, 1.25, 0.26, 1.0), Vector3(0.55, 0.20, 0.18)))


## Takes its place in a world that already has air (the same way as Lobby).
func settle() -> void:
	position = AWAY
	var world: WorldEnvironment = $WorldEnvironment
	_air = world.environment
	remove_child(world)
	world.queue_free()
	Settings.graphics_changed.connect(_apply_quality)
	_apply_quality()
	var ground: MeshInstance3D = $Ground
	var material: ShaderMaterial = (ground.mesh.surface_get_material(0) as ShaderMaterial).duplicate()
	var area: Vector4 = material.get_shader_parameter(&"area")
	material.set_shader_parameter(&"area", area + Vector4(AWAY.x, AWAY.z, 0.0, 0.0))
	ground.material_override = material
	sleep()


func _apply_quality() -> void:
	_air.volumetric_fog_enabled = Settings.graphics_quality > 0
	for volume: FogVolume in _mist:
		volume.visible = Settings.graphics_quality > 0


func wake(player: Player, effects: Effects) -> void:
	show()
	RenderingServer.global_shader_parameter_set(&"damp", DAMP)
	process_mode = Node.PROCESS_MODE_INHERIT
	_player = player
	_effects = effects
	_is_near = false
	effects.surface_at = func(_where: Vector3) -> StringName: return &"dirt"
	if not player.visual.stepped.is_connected(_on_player_stepped):
		player.visual.stepped.connect(_on_player_stepped)


func sleep() -> void:
	hide()
	if _player != null and _player.visual.stepped.is_connected(_on_player_stepped):
		_player.visual.stepped.disconnect(_on_player_stepped)
	_player = null
	process_mode = Node.PROCESS_MODE_DISABLED


func air() -> Environment:
	return _air


func spawn_point() -> Vector3:
	return to_global(HANDOVER)


## The crows leave when something that was dead moves.
func scare() -> void:
	for crow: Crow in crows:
		crow.fly()


func is_near_smith() -> bool:
	return _is_near


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var way: Vector3 = _player.global_position - dornak.global_position
	way.y = 0.0
	var is_near: bool = way.length() < TALK_REACH
	if is_near != _is_near:
		_is_near = is_near
		smith_near.emit(is_near)


func _on_player_stepped(is_running: bool) -> void:
	_effects.play_at(&"footstep_dirt", _player.global_position, 1.0 if is_running else 0.9)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _flames.size():
		var beat: float = sin(_time * 7.0 + i * 1.7) * 0.07 + sin(_time * 13.0 + i * 3.1) * 0.05 + sin(_time * 23.0 + i) * 0.03
		_flames[i].light_energy = _power[i] * (1.0 + beat)
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null:
		var call_light: Light3D = $FireFar
		call_light.light_energy *= smoothstep(9.0, 17.0, eye.global_position.distance_to(call_light.global_position))
		var middle: Vector3 = eye.global_position - eye.global_basis.z * 9.0
		for what: GPUParticles3D in _floating:
			what.global_position = middle


func _make_edge() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Edge"
	body.collision_layer = 1
	body.collision_mask = 0
	# Two half circles and two straight sides around the way.
	var points: Array[Vector2] = []
	for i: int in EDGE_SIDES + 1:
		points.append(Vector2(0.0, 1.0) + Vector2.from_angle(PI * i / EDGE_SIDES) * EDGE)
	for i: int in EDGE_SIDES + 1:
		points.append(Vector2(0.0, -24.0) + Vector2.from_angle(PI + PI * i / EDGE_SIDES) * EDGE)
	for i: int in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(1.0, 16.0, a.distance_to(b) + 0.6)
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3((a.x + b.x) * 0.5, 6.0, (a.y + b.y) * 0.5)
		shape.rotation.y = atan2(b.x - a.x, b.y - a.y)
		body.add_child(shape)
	add_child(body)


## Low mist, that leaves the swords standing out of it.
func _make_mist() -> void:
	for data: Dictionary in [
		{"at": Vector3(0, 0.8, 4), "size": Vector3(46, 3.0, 40), "height": 1.0, "thick": 0.50},
		{"at": Vector3(4, 0.8, -36), "size": Vector3(70, 4.0, 40), "height": 2.2, "thick": 0.13},
	] as Array[Dictionary]:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = preload("res://scenes/areas/shaders/ground_mist.gdshader")
		material.set_shader_parameter(&"thickness", data["thick"])
		material.set_shader_parameter(&"tint", Color(0.60, 0.60, 0.62))
		material.set_shader_parameter(&"height", data["height"])
		var volume: FogVolume = FogVolume.new()
		volume.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		volume.size = data["size"]
		volume.position = data["at"]
		volume.material = material
		add_child(volume)
		_mist.append(volume)


## On the dead, and where they are seen against the sky: place, and to where each one looks.
func _make_crows() -> void:
	for data: Array in [[Vector3(5.32, 1.02, 7.22), 2.4], [Vector3(2.7, 0.30, 10.2), 0.6], [Vector3(3.3, 0.24, 10.9), 4.0], [Vector3(7.5, 0.32, 10.4), 2.0],
			[Vector3(4.55, 0.26, 2.15), 5.2], [Vector3(-3.45, 1.02, 4.75), 1.0], [Vector3(3.3, 0.30, -5.1), 3.4]]:
		var crow: Crow = Crow.new()
		crow.position = data[0]
		crow.rotation.y = data[1]
		crow.beat = crows.size() * 1.37
		add_child(crow)
		crows.append(crow)


func _specks(amount: int, seconds: float, size: float, color: Color, wind: Vector3) -> GPUParticles3D:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = FLOATING_BOX
	way.direction = wind.normalized()
	way.spread = 25.0
	way.initial_velocity_min = wind.length() * 0.5
	way.initial_velocity_max = wind.length() * 1.6
	way.gravity = Vector3.ZERO
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.6
	way.turbulence_noise_scale = 3.0
	way.turbulence_influence_min = 0.04
	way.turbulence_influence_max = 0.12
	way.scale_min = 0.4
	way.scale_max = 1.5
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(color, 0.0))
	ramp.set_color(1, Color(color, 0.0))
	ramp.add_point(0.2, color)
	ramp.add_point(0.7, color)
	var fade: GradientTexture1D = GradientTexture1D.new()
	fade.gradient = ramp
	fade.use_hdr = true
	way.color_ramp = fade
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if color.r > 1.0 else BaseMaterial3D.BLEND_MODE_MIX
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 1.4
	material.distance_fade_max_distance = 3.6
	var spot: GradientTexture2D = GradientTexture2D.new()
	spot.width = 32
	spot.height = 32
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	spot.gradient = Gradient.new()
	spot.gradient.set_color(0, Color.WHITE)
	spot.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	material.albedo_texture = spot
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	var specks: GPUParticles3D = GPUParticles3D.new()
	specks.amount = Settings.amount(amount)
	specks.lifetime = seconds
	specks.preprocess = seconds
	specks.process_material = way
	specks.draw_pass_1 = quad
	specks.local_coords = false
	specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	specks.visibility_aabb = AABB(Vector3.ONE * -20.0, Vector3.ONE * 40.0)
	add_child(specks)
	return specks
