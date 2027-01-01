class_name Vfx
extends Node3D
## Pictures that move and vanish: sword trails, impacts, rings, cracks, magic circles, fire and smoke.
## White and cyan belong to the player, red-orange to danger. Nothing here covers a ground warning.

const SLASH_SHADER: Shader = preload("res://scenes/effects/slash.gdshader")
const SLASH: Texture2D = preload("res://assets/textures/vfx/slash.png")
const STAR: Texture2D = preload("res://assets/textures/vfx/star.png")
const SPARKS: Texture2D = preload("res://assets/textures/vfx/sparks.png")
const FLAME: Texture2D = preload("res://assets/textures/vfx/flame.png")
const SMOKE: Texture2D = preload("res://assets/textures/vfx/smoke.png")
const RING: Texture2D = preload("res://assets/textures/vfx/ring.png")
const NOISE: Texture2D = preload("res://assets/textures/vfx/noise.png")
const CRACK: Texture2D = preload("res://assets/textures/vfx/crack.png")
const CIRCLE: Texture2D = preload("res://assets/textures/vfx/circle.png")

const ICE: Color = Color(0.62, 0.88, 1.0)
const STEEL: Color = Color(1.0, 0.93, 0.80)
const FIRE: Color = Color(1.0, 0.36, 0.08)
const SPIRIT: Color = Color(0.35, 0.95, 0.80)
const GOLD: Color = Color(1.0, 0.80, 0.35)
## The mesh of a trail is a little wider than the reach, for the wisps.
const MARGIN: float = 1.08
const CRACK_SECONDS: float = 2.6

const REAP_SHADER: Shader = preload("res://scenes/effects/reap.gdshader")
const CLEAVE_SHADER: Shader = preload("res://scenes/effects/cleave.gdshader")
const RAZOR_SHADER: Shader = preload("res://scenes/effects/razor.gdshader")
const GUST_SHADER: Shader = preload("res://scenes/effects/gust.gdshader")
const SHADE_SHADER: Shader = preload("res://scenes/effects/shade.gdshader")
const GRAVE_SHADER: Shader = preload("res://scenes/effects/grave.gdshader")
const WIND: Color = Color(0.72, 0.90, 1.0)
const EMBER: Color = Color(1.0, 0.30, 0.10)

## Blades of the golden grass of the open world, earth, and dry meat. Lit by the sun as the things around them.
const GRASS_DRY: Color = Color(0.60, 0.46, 0.17)
const GRASS_GREEN: Color = Color(0.36, 0.38, 0.13)
const SOIL: Color = Color(0.15, 0.10, 0.065)
const SOIL_DRY: Color = Color(0.27, 0.19, 0.12)
const MEAT: Color = Color(0.12, 0.022, 0.018)
const BONE: Color = Color(0.52, 0.46, 0.36)

static var _blade_mesh: QuadMesh
static var _crumb_mesh: SphereMesh
static var _flame_mesh: QuadMesh
static var _clod_mesh: SphereMesh
static var _shard_mesh: QuadMesh
static var _smoke_mesh: QuadMesh
static var _shadow_mesh: QuadMesh


## The trail has the reach and the angle of the blow. Two blades make a full turn.
## power: less of it when the blades leave their own trail.
func slash(where: Vector3, direction: Vector3, radius: float, arc_deg: float, left_to_right: bool, heavy: bool, color: Color = ICE, power: float = 1.0) -> void:
	var turns: bool = arc_deg >= 300.0
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SLASH_SHADER
	material.set_shader_parameter(&"trail", SLASH)
	material.set_shader_parameter(&"tint", color)
	# A dark color would turn pink with a white middle.
	material.set_shader_parameter(&"heat", smoothstep(0.2, 0.7, color.get_luminance()))
	material.set_shader_parameter(&"margin", MARGIN)
	material.set_shader_parameter(&"blades", 2.0 if turns else 1.0)
	material.set_shader_parameter(&"power", ((1.5 if turns else 2.8) if heavy else 2.2) * power)
	material.set_shader_parameter(&"inner", 0.62 if turns else 0.42)
	var arc: MeshInstance3D = fan(radius * MARGIN, arc_deg, material)
	add_child(arc)
	arc.global_position = where + Vector3.UP * 1.0
	arc.rotation.y = ViewMath.facing_yaw(direction)
	if left_to_right:
		arc.scale.x = -1.0
	# The plane of the cut leans, so that two blows never draw the same line.
	if not turns:
		arc.rotate_object_local(Vector3.BACK, 0.0 if heavy else (0.22 if left_to_right else -0.22))
	var seconds: float = 0.36 if turns else (0.32 if heavy else 0.26)
	var tween: Tween = arc.create_tween()
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"progress", value), 0.05, 1.0, seconds)
	if turns:
		tween.parallel().tween_property(arc, ^"rotation:y", arc.rotation.y + PI * 1.5, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		ring(where, radius, color, 0.34, 1.3)
	tween.tween_callback(arc.queue_free)


## The cut of the great scythe. steep: it falls from the top instead of going around. shards: splinters that the point throws ahead.
func reap(where: Vector3, direction: Vector3, radius: float, arc_deg: float, left_to_right: bool, steep: bool, color: Color, power: float, shards: int) -> void:
	var is_full: bool = arc_deg >= 300.0
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = REAP_SHADER
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
	material.set_shader_parameter(&"power", power)
	material.set_shader_parameter(&"around_length", deg_to_rad(arc_deg) * radius)
	material.set_shader_parameter(&"full", 1.0 if is_full else 0.0)
	material.set_shader_parameter(&"turned", 0.0 if left_to_right else 1.0)
	var arc: MeshInstance3D = fan(radius * 0.92, arc_deg, material)
	add_child(arc)
	arc.global_position = where + Vector3.UP * (1.25 if steep else 1.05)
	arc.rotation.y = ViewMath.facing_yaw(direction)
	if steep:
		arc.rotate_object_local(Vector3.BACK, PI * 0.5)
	elif not is_full:
		arc.rotate_object_local(Vector3.BACK, 0.20 if left_to_right else -0.20)
	_throw_shards(arc, radius, arc_deg, left_to_right, shards)
	var seconds: float = 0.46 if is_full else 0.40
	arc.scale = Vector3.ONE * 0.90
	var tween: Tween = arc.create_tween()
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"progress", value), 0.06, 1.0, seconds)
	tween.parallel().tween_property(arc, ^"scale", Vector3.ONE * 1.08, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(arc.queue_free)


## The cut of a katana. lean: how far the plane of the cut is from level, in radians.
func razor(where: Vector3, direction: Vector3, radius: float, arc_deg: float, left_to_right: bool, lean: float, color: Color, power: float) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = RAZOR_SHADER
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
	material.set_shader_parameter(&"power", power)
	material.set_shader_parameter(&"turned", 0.0 if left_to_right else 1.0)
	var arc: MeshInstance3D = fan(radius, arc_deg, material)
	add_child(arc)
	arc.global_position = where + Vector3.UP * 1.1
	arc.rotation.y = ViewMath.facing_yaw(direction)
	arc.rotate_object_local(Vector3.BACK, lean)
	var tween: Tween = arc.create_tween()
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"progress", value), 0.08, 1.0, 0.26)
	tween.tween_callback(arc.queue_free)


## Embers that leave the edge in the way of the blade.
func _throw_shards(arc: Node3D, radius: float, arc_deg: float, left_to_right: bool, amount: int) -> void:
	if amount <= 0:
		return
	if _shard_mesh == null:
		_make_shards()
	var points: PackedVector3Array = []
	var ways: PackedVector3Array = []
	var side: float = -1.0 if left_to_right else 1.0
	for i: int in 24:
		var angle: float = deg_to_rad(arc_deg) * (i / 23.0 - 0.5)
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, angle)
		points.append(arc.global_transform * (out * radius * 0.9))
		ways.append((arc.global_basis * (out.rotated(Vector3.UP, PI * 0.5 * side) + out * 0.35)).normalized())
	var embers: CPUParticles3D = _particles(_shard_mesh, amount, 0.42, 1.0)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	embers.emission_points = points
	embers.emission_normals = ways
	embers.particle_flag_align_y = true
	embers.spread = 12.0
	embers.initial_velocity_min = 3.0
	embers.initial_velocity_max = 8.5
	embers.damping_min = 6.0
	embers.damping_max = 12.0
	embers.gravity = Vector3.DOWN * 3.0
	embers.color_ramp = _fade(Color(EMBER.r * 3.0, EMBER.g * 3.0, EMBER.b * 3.0, 1.0), Color(0.6, 0.05, 0.25, 0.0))
	_once(embers, Vector3.ZERO)


## The line of the cut over whoever was hit, in the lean of the blow.
func cleave(where: Vector3, size: float, lean: float, color: Color, power: float) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size * 0.34)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = CLEAVE_SHADER
	material.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
	material.set_shader_parameter(&"power", power)
	var line: MeshInstance3D = MeshInstance3D.new()
	line.mesh = quad
	line.material_override = material
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	line.global_position = where
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		line.global_basis = camera.global_basis.rotated(camera.global_basis.z.normalized(), lean)
	var tween: Tween = line.create_tween()
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"progress", value), 0.1, 1.0, 0.24)
	tween.tween_callback(line.queue_free)


## The wind of a dash: a tube of lines that grows behind the body, rings of air where it left and some leaves of dust.
## The shade of somebody stays where he was, and the wind tears it.
func shade(visual: CharacterVisual, color: Color, seconds: float, power: float, late: float) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADE_SHADER
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"tint", color)
	material.set_shader_parameter(&"power", power)
	material.set_shader_parameter(&"ground_y", visual.global_position.y)
	var body: Node3D = visual.shade(material)
	add_child(body)
	var tween: Tween = body.create_tween()
	tween.tween_interval(maxf(late, 0.001))
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"progress", value), 0.0, 1.0, seconds)
	tween.tween_callback(body.queue_free)


func gust(who: Node3D, direction: Vector3, seconds: float, power: float, amount: int, color: Color = WIND) -> void:
	var from: Vector3 = who.global_position + Vector3.UP * 0.95
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GUST_SHADER
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
	material.set_shader_parameter(&"power", power)
	var tube: MeshInstance3D = MeshInstance3D.new()
	tube.mesh = _tube(0.42, 0.72)
	tube.material_override = material
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tube)
	tube.global_position = from
	tube.rotation.y = ViewMath.facing_yaw(direction)
	tube.scale.z = 0.1
	var grow: Tween = tube.create_tween()
	# He may leave the match in the middle of it.
	var runner: WeakRef = weakref(who)
	grow.tween_method(func(value: float) -> void:
		var now: Node3D = runner.get_ref()
		if now != null:
			var reach: float = maxf((now.global_position - from).dot(direction) + 0.35, 0.1)
			if value * 0.55 <= seconds:
				tube.scale.z = reach
				material.set_shader_parameter(&"reach", reach)
		material.set_shader_parameter(&"progress", value), 0.0, 1.0, 0.55)
	grow.tween_callback(tube.queue_free)
	_air_ring(from + direction * 0.3, direction, 1.5, 0.30, power, color)
	_air_ring(from + direction * 1.5, direction, 1.0, 0.36, power * 0.7, color)
	if amount > 0:
		if _shard_mesh == null:
			_make_shards()
		var streaks: CPUParticles3D = _particles(_shard_mesh, amount, 0.34, 1.0)
		streaks.emission_sphere_radius = 0.55
		streaks.particle_flag_align_y = true
		streaks.direction = direction
		streaks.spread = 7.0
		streaks.gravity = Vector3.ZERO
		streaks.initial_velocity_min = 5.0
		streaks.initial_velocity_max = 13.0
		streaks.color_ramp = _fade(Color(color.r * 1.6, color.g * 1.6, color.b * 1.6, 0.9), Color(color, 0.0))
		_once(streaks, from)
	if color == WIND:
		dust(who.global_position, -direction, maxi(amount / 2, 4))


## Open at both ends, one metre long to -Z.
static func _tube(near: float, far: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 24:
		for corner: Vector2 in [Vector2(i, 0), Vector2(i, 1), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i + 1, 0)]:
			var out: Vector3 = Vector3.UP.rotated(Vector3.BACK, TAU * corner.x / 24.0)
			tool.set_uv(Vector2(corner.x / 24.0, corner.y))
			tool.set_normal(out)
			tool.add_vertex(out * lerpf(near, far, corner.y) * Vector3(0.8, 1.0, 1.0) + Vector3.FORWARD * corner.y)
	return tool.commit()


## A ring of air that stands across the way.
func _air_ring(where: Vector3, direction: Vector3, size: float, seconds: float, power: float, color: Color = WIND) -> void:
	var mark: MeshInstance3D = _flat(RING, where, size * 2.0, color, power * 0.8, true)
	mark.basis = Basis.looking_at(direction) * Basis(Vector3.RIGHT, PI * 0.5)
	var stood: Basis = mark.basis
	var tween: Tween = mark.create_tween()
	tween.tween_method(func(value: float) -> void: mark.basis = stood.scaled(Vector3.ONE * value), 0.2, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(mark.material_override, ^"albedo_color:a", 0.0, seconds * 0.8).set_delay(seconds * 0.2)
	tween.tween_callback(mark.queue_free)


static func _make_shards() -> void:
	_shard_mesh = _particle_mesh(STAR, true)
	_shard_mesh.material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	_shard_mesh.size = Vector2(0.05, 0.42)


## A ring of air across the way of the fist, that opens as it goes.
func punch(where: Vector3, direction: Vector3, heavy: bool, color: Color = ICE) -> void:
	var size: float = 1.7 if heavy else 1.0
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	var material: StandardMaterial3D = _picture(RING, true)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(color.r, color.g, color.b) * (2.0 if heavy else 1.3)
	var air: MeshInstance3D = MeshInstance3D.new()
	air.mesh = quad
	air.material_override = material
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)
	air.global_position = where
	air.rotation.y = ViewMath.facing_yaw(direction)
	air.scale = Vector3.ONE * 0.3
	var seconds: float = 0.26 if heavy else 0.17
	var tween: Tween = air.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(air, ^"scale", Vector3.ONE, seconds)
	tween.tween_property(air, ^"position", air.position + direction * (0.9 if heavy else 0.5), seconds)
	tween.tween_property(material, ^"albedo_color:a", 0.0, seconds)
	tween.chain().tween_callback(air.queue_free)


## A light that crosses the reach at once and leaves a thread behind.
func bolt(from: Vector3, direction: Vector3, reach: float, color: Color) -> void:
	_billboard(STAR, from, 0.9, 0.16, color, 1.8, 0.4)
	var trail: CPUParticles3D = _particles(_particle_mesh(STAR, true), 26, 0.35, 0.34)
	trail.color_ramp = _fade(Color(color.r * 1.8, color.g * 1.8, color.b * 1.8, 0.9), Color(color, 0.0))
	trail.initial_velocity_max = 0.5
	trail.gravity = Vector3.ZERO
	add_child(trail)
	trail.global_position = from
	var tween: Tween = trail.create_tween()
	tween.tween_property(trail, ^"position", trail.position + direction * reach, 0.16)
	tween.tween_callback(func() -> void: trail.emitting = false)
	tween.tween_interval(0.4)
	tween.tween_callback(trail.queue_free)


static func soul_tail(amount: int) -> CPUParticles3D:
	var tail: CPUParticles3D = _particles(_particle_mesh(SMOKE, true), amount, 0.42, 0.55)
	tail.color_ramp = _fade(Color(0.16, 1.1, 0.5, 0.75), Color(0.02, 0.35, 0.16, 0.0))
	tail.gravity = Vector3.UP * 0.5
	tail.initial_velocity_max = 0.5
	tail.angle_max = 360.0
	tail.local_coords = false
	return tail


func soul_way(from: Vector3, to: Node3D, height: float, amount: int) -> void:
	var tail: CPUParticles3D = soul_tail(amount)
	add_child(tail)
	tail.global_position = from
	var tween: Tween = tail.create_tween()
	var taker: WeakRef = weakref(to)
	tween.tween_method(func(t: float) -> void:
		var now: Node3D = taker.get_ref()
		if now != null:
			var goal: Vector3 = now.global_position + Vector3.UP * height
			tail.global_position = from.lerp(goal, t) + Vector3.UP * sin(PI * t) * 0.7, 0.0, 1.0, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void: tail.emitting = false)
	tween.tween_interval(0.5)
	tween.tween_callback(tail.queue_free)


## The star shows the blow, the sparks where it went.
func hit(where: Vector3, critical: bool, armored: bool) -> void:
	var color: Color = STEEL if armored else ICE
	var size: float = 2.0 if critical else 0.9
	_billboard(STAR, where, size, 0.13 if critical else 0.10, color, 3.2 if critical else 2.0, 0.55)
	_billboard(SPARKS, where, size * 1.25, 0.24, STEEL, 3.0, 0.35)


## A short star of light in any color.
func flare(where: Vector3, size: float, seconds: float, color: Color, power: float) -> void:
	_billboard(STAR, where, size, seconds, color, power, 0.45)


## Opens along the ground, from the middle to the edge.
func ring(where: Vector3, radius: float, color: Color, seconds: float, power: float) -> void:
	# In the picture the line is at 86% of the half size.
	var mark: MeshInstance3D = _flat(RING, where + Vector3.UP * 0.12, radius * 2.0 / 0.86, color, power, true)
	mark.rotation.y = randf() * TAU
	mark.scale = Vector3.ONE * 0.25
	var tween: Tween = mark.create_tween()
	tween.tween_property(mark, ^"scale", Vector3.ONE, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(mark.material_override, ^"albedo_color:a", 0.0, seconds * 0.6).set_delay(seconds * 0.4)
	tween.tween_callback(mark.queue_free)


## A dark crack that stays a little. It follows the slope of the ground.
func crack(where: Vector3, radius: float) -> void:
	var mark: Decal = Decal.new()
	mark.texture_albedo = CRACK
	mark.modulate = Color(0.02, 0.015, 0.015)
	mark.size = Vector3(radius * 2.6, 1.0, radius * 2.6)
	mark.upper_fade = 0.02
	mark.lower_fade = 0.02
	# Only the ground: it would paint a line across whoever stands on it.
	mark.cull_mask = 1
	add_child(mark)
	mark.global_position = Vector3(where.x, where.y, where.z)
	mark.rotation.y = randf() * TAU
	var tween: Tween = mark.create_tween()
	tween.tween_interval(CRACK_SECONDS - 0.8)
	tween.tween_property(mark, ^"albedo_mix", 0.0, 0.8)
	tween.tween_callback(mark.queue_free)


## The ground opens for whoever rises from it: a torn hole with cold light, earth that jumps and a low mist.
func grave(where: Vector3, slope: Quaternion, radius: float, seconds: float, color: Color) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 4.0
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GRAVE_SHADER
	material.render_priority = -1
	material.set_shader_parameter(&"noise", NOISE)
	material.set_shader_parameter(&"tint", Vector3(color.r, color.g, color.b))
	material.set_shader_parameter(&"luck", randf())
	var mark: MeshInstance3D = MeshInstance3D.new()
	mark.mesh = plane
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	mark.global_position = where + Vector3.UP * 0.06
	mark.quaternion = slope * Quaternion(Vector3.UP, randf() * TAU)
	var tween: Tween = mark.create_tween()
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"progress", value), 0.0, 1.0, seconds)
	tween.tween_callback(mark.queue_free)
	var clods: CPUParticles3D = _particles(_clods(), Settings.amount(16), 0.8, 1.0)
	clods.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	clods.emission_ring_axis = Vector3.UP
	clods.emission_ring_height = 0.05
	clods.emission_ring_radius = radius * 0.9
	clods.emission_ring_inner_radius = radius * 0.5
	clods.spread = 28.0
	clods.gravity = Vector3.DOWN * 12.0
	clods.initial_velocity_min = 1.8
	clods.initial_velocity_max = 4.2
	clods.angle_max = 360.0
	clods.angular_velocity_min = -400.0
	clods.angular_velocity_max = 400.0
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.75, 0.9))
	shrink.add_point(Vector2(1.0, 0.0))
	clods.scale_amount_curve = shrink
	_once(clods, where)
	var mist: CPUParticles3D = smoke(Settings.amount(9), 1.1, radius * 1.1, Color(0.10, 0.20, 0.18, 0.34))
	mist.emission_sphere_radius = radius * 0.6
	mist.gravity = Vector3.UP * 0.7
	_once(mist, where + Vector3.UP * 0.2)


static func _clods() -> SphereMesh:
	if _clod_mesh == null:
		var earth: StandardMaterial3D = StandardMaterial3D.new()
		earth.albedo_color = Color(0.11, 0.10, 0.095)
		earth.roughness = 1.0
		_clod_mesh = SphereMesh.new()
		_clod_mesh.radius = 0.045
		_clod_mesh.height = 0.06
		_clod_mesh.radial_segments = 5
		_clod_mesh.rings = 2
		_clod_mesh.material = earth
	return _clod_mesh


## Runes on the ground: who calls and who grows stronger.
func circle(where: Vector3, radius: float, color: Color, seconds: float) -> void:
	var mark: MeshInstance3D = _flat(CIRCLE, where + Vector3.UP * 0.07, radius * 2.0 / 0.78, color, 1.5, true)
	var material: StandardMaterial3D = mark.material_override
	material.albedo_color.a = 0.0
	mark.scale = Vector3.ONE * 0.6
	var tween: Tween = mark.create_tween()
	tween.tween_property(material, ^"albedo_color:a", 0.85, seconds * 0.2)
	tween.parallel().tween_property(mark, ^"scale", Vector3.ONE, seconds * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(mark, ^"rotation:y", 1.4, seconds)
	tween.parallel().tween_property(material, ^"albedo_color:a", 0.0, seconds * 0.35).set_delay(seconds * 0.65)
	tween.tween_callback(mark.queue_free)


## Flames that jump and a smoke that stays.
func blast(where: Vector3) -> void:
	_billboard(STAR, where, 2.6, 0.14, FIRE, 2.4, 0.5)
	_once(flames(16, 0.5, 1.3, 2.2), where)
	_once(smoke(9, 1.2, 1.7, Color(0.10, 0.09, 0.09, 0.8)), where)


func dust(where: Vector3, direction: Vector3, amount: int, size: float = 0.7) -> void:
	var puffs: CPUParticles3D = smoke(amount, 0.7, size, Color(0.24, 0.225, 0.22, 0.5))
	puffs.direction = direction + Vector3.UP * 0.25
	puffs.initial_velocity_min = 0.6
	puffs.initial_velocity_max = 2.4 * size / 0.7
	_once(puffs, where + Vector3.UP * 0.15)


## An animal eats: torn grass, earth thrown by the snout or scraps of meat. share: how many of them, by the quality of the effects.
func feed(meal: AnimalData.Meal, where: Vector3, ahead: Vector3, strength: float, share: float) -> void:
	# From far, bigger pieces, or they would be thinner than a pixel.
	var eye: Camera3D = get_viewport().get_camera_3d()
	var size: float = clampf(eye.global_position.distance_to(where) / 7.0, 1.0, 2.8) if eye != null else 1.0
	var count: Callable = func(full: float) -> int: return maxi(roundi(full * strength * share), 1)
	match meal:
		AnimalData.Meal.GRASS:
			_once(_blades(count.call(14.0), 1.3 * strength, size), where)
		AnimalData.Meal.ROOTS:
			_once(_crumbs(count.call(16.0), SOIL, SOIL_DRY, 0.022 * size, 2.3 * strength, ahead), where)
			_once(_blades(count.call(6.0), 1.5 * strength, size), where)
			if strength >= 1.0:
				var cloud: CPUParticles3D = smoke(count.call(4.0), 0.9, 0.42, Color(SOIL_DRY * 0.6, 0.32))
				cloud.direction = ahead + Vector3.UP * 0.4
				cloud.initial_velocity_max = 0.9
				_once(cloud, where)
		AnimalData.Meal.MEAT:
			_once(_crumbs(count.call(9.0), MEAT, Color(0.19, 0.04, 0.03), 0.010 * size, 1.7 * strength, ahead), where)
			_once(_crumbs(count.call(2.0), BONE, BONE, 0.011 * size, 1.9 * strength, ahead), where)


## Blades of grass that turn in the air and come down slowly.
static func _blades(amount: int, speed: float, size: float) -> CPUParticles3D:
	if _blade_mesh == null:
		_blade_mesh = QuadMesh.new()
		_blade_mesh.size = Vector2(0.009, 0.10)
		_blade_mesh.material = _matter(true)
	var blades: CPUParticles3D = _particles(_blade_mesh, amount, 1.1, size)
	blades.emission_sphere_radius = 0.07
	blades.spread = 75.0
	blades.gravity = Vector3.DOWN * 3.4
	blades.initial_velocity_min = speed * 0.35
	blades.initial_velocity_max = speed
	blades.damping_min = 0.4
	blades.damping_max = 1.2
	blades.angle_max = 360.0
	blades.angular_velocity_min = -320.0
	blades.angular_velocity_max = 320.0
	blades.color_initial_ramp = _fade(GRASS_DRY, GRASS_GREEN)
	blades.scale_amount_curve = _vanish()
	return blades


## Small round pieces that are thrown ahead and fall.
static func _crumbs(amount: int, dark: Color, light: Color, size: float, speed: float, ahead: Vector3) -> CPUParticles3D:
	if _crumb_mesh == null:
		_crumb_mesh = SphereMesh.new()
		_crumb_mesh.radial_segments = 6
		_crumb_mesh.rings = 3
		_crumb_mesh.radius = 0.5
		_crumb_mesh.height = 0.8
		_crumb_mesh.material = _matter(false)
	var crumbs: CPUParticles3D = _particles(_crumb_mesh, amount, 0.75, size * 2.0)
	crumbs.emission_sphere_radius = 0.06
	crumbs.direction = ahead * 0.7 + Vector3.UP
	crumbs.spread = 38.0
	crumbs.gravity = Vector3.DOWN * 9.0
	crumbs.initial_velocity_min = speed * 0.4
	crumbs.initial_velocity_max = speed
	crumbs.color_initial_ramp = _fade(dark, Color(light, 1.0))
	crumbs.scale_amount_curve = _vanish()
	return crumbs


## Things, not light: the sun and the shadow of the trees fall on them.
static func _matter(is_blade: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.metallic_specular = 0.1
	if is_blade:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.billboard_keep_scale = true
		# The sun goes through a blade.
		material.backlight_enabled = true
		material.backlight = Color(0.16, 0.13, 0.05)
	return material


static func _vanish() -> Curve:
	var size: Curve = Curve.new()
	size.add_point(Vector2(0.0, 1.0))
	size.add_point(Vector2(0.75, 1.0))
	size.add_point(Vector2(1.0, 0.0))
	return size


static func flames(amount: int, seconds: float, size: float, speed: float) -> CPUParticles3D:
	if _flame_mesh == null:
		_flame_mesh = _particle_mesh(FLAME, true)
	var fire: CPUParticles3D = _particles(_flame_mesh, amount, seconds, size)
	fire.gravity = Vector3.UP * 2.5
	fire.initial_velocity_max = speed
	fire.angle_min = -35.0
	fire.angle_max = 35.0
	fire.color_ramp = _fade(Color(2.4, 0.85, 0.22, 0.9), Color(1.4, 0.16, 0.02, 0.0))
	return fire


static func smoke(amount: int, seconds: float, size: float, color: Color) -> CPUParticles3D:
	if _smoke_mesh == null:
		_smoke_mesh = _particle_mesh(SMOKE, false)
	var puffs: CPUParticles3D = _particles(_smoke_mesh, amount, seconds, size)
	puffs.gravity = Vector3.UP * 0.5
	puffs.initial_velocity_max = 1.0
	puffs.damping_min = 1.5
	puffs.damping_max = 3.0
	puffs.angle_max = 360.0
	puffs.color_ramp = _fade(color, Color(color, 0.0))
	var growth: Curve = Curve.new()
	growth.add_point(Vector2(0.0, 0.4))
	growth.add_point(Vector2(1.0, 1.0))
	puffs.scale_amount_curve = growth
	return puffs


## Black smoke. It is drawn before the warnings of the ground, which stay on top.
static func shadow_smoke(amount: int, seconds: float, size: float) -> CPUParticles3D:
	if _shadow_mesh == null:
		_shadow_mesh = _particle_mesh(SMOKE, false)
		_shadow_mesh.material.render_priority = -1
	var puffs: CPUParticles3D = smoke(amount, seconds, size, Color(0.010, 0.010, 0.016, 0.88))
	puffs.mesh = _shadow_mesh
	puffs.emission_sphere_radius = 0.35 * size
	return puffs


func shadow_puff(where: Vector3, amount: int) -> void:
	_once(shadow_smoke(amount, 0.6, 1.1), where + Vector3.UP * 0.4)


## Fan on the ground plane, centered on -Z.
static func fan(radius: float, arc_deg: float, material: Material) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = maxi(ceili(arc_deg / 8.0), 4)
	var half: float = deg_to_rad(arc_deg) * 0.5
	for i: int in steps:
		var corners: Array[Vector2] = [Vector2(i, 0), Vector2(i, 1), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i + 1, 0)]
		for corner: Vector2 in corners:
			var around: float = corner.x / steps
			var angle: float = lerpf(-half, half, around)
			tool.set_uv(Vector2(around, corner.y))
			tool.add_vertex(Vector3.FORWARD.rotated(Vector3.UP, angle) * radius * corner.y)
	var arc: MeshInstance3D = MeshInstance3D.new()
	arc.mesh = tool.commit()
	arc.material_override = material
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return arc


func _once(particles: CPUParticles3D, where: Vector3) -> void:
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.position = where
	add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


## Turned to the camera, with a random roll. Grows a little and goes.
func _billboard(picture: Texture2D, where: Vector3, size: float, seconds: float, color: Color, power: float, start: float) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	var sprite: MeshInstance3D = MeshInstance3D.new()
	sprite.mesh = quad
	var material: StandardMaterial3D = _picture(picture, true)
	material.albedo_color = Color(color.r * power, color.g * power, color.b * power, 1.0)
	# In front of the body that was hit.
	material.no_depth_test = true
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)
	sprite.global_position = where
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		sprite.global_basis = camera.global_basis.rotated(camera.global_basis.z, randf() * TAU)
	var turned: Basis = sprite.basis
	var tween: Tween = sprite.create_tween()
	tween.tween_method(func(value: float) -> void: sprite.basis = turned.scaled(Vector3.ONE * value), start, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(material, ^"albedo_color:a", 0.0, seconds * 0.6).set_delay(seconds * 0.4)
	tween.tween_callback(sprite.queue_free)


func _flat(picture: Texture2D, where: Vector3, size: float, color: Color, power: float, adds: bool) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * size
	var mark: MeshInstance3D = MeshInstance3D.new()
	mark.mesh = plane
	var material: StandardMaterial3D = _picture(picture, adds)
	material.albedo_color = Color(color.r * power, color.g * power, color.b * power, 1.0)
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	mark.global_position = where
	return mark


static func _picture(picture: Texture2D, adds: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if adds else BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = adds
	material.albedo_texture = picture
	return material


static func _particle_mesh(picture: Texture2D, adds: bool) -> QuadMesh:
	var material: StandardMaterial3D = _picture(picture, adds)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	var quad: QuadMesh = QuadMesh.new()
	quad.material = material
	return quad


static func _particles(mesh: Mesh, amount: int, seconds: float, size: float) -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.mesh = mesh
	particles.amount = amount
	particles.lifetime = seconds
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.2 * size
	particles.spread = 60.0
	particles.direction = Vector3.UP
	particles.scale_amount_min = size * 0.6
	particles.scale_amount_max = size * 1.2
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles


static func _fade(from: Color, to: Color) -> Gradient:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, from)
	ramp.set_color(1, to)
	return ramp
