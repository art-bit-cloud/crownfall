class_name LightThreads
extends MeshInstance3D
## Some threads of light that go somewhere: from one hero to another, around the legs of somebody or into his breast.

const SHADER: Shader = preload("res://scenes/group/thread.gdshader")
const POINTS: int = 14
const PACE: float = 24.0

## Where a thread is: how far it went (0 to 1) and its number.
var _way: Callable
var _count: int
var _wide: float
## Share of the way that is lit behind the head.
var _long: float
var _seconds: float
var _age: float = 0.0
var _arrived: Callable
var _shape: ImmediateMesh = ImmediateMesh.new()


## From the giver to the ally. height: where it enters. It turns around its own way, as a braid.
static func send(effects: Effects, from: Vector3, to: Player, height: float, braid: float, count: int, wide: float, tint: Color, power: float, arrived: Callable) -> void:
	var seconds: float = clampf(from.distance_to(to.global_position) / PACE, 0.22, 0.5)
	# He may leave the match before the end.
	var held: WeakRef = weakref(to)
	var way: Callable = func(t: float, number: int) -> Vector3:
		var body: Node3D = held.get_ref()
		var goal: Vector3 = body.get_global_transform_interpolated().origin + Vector3.UP * height if body != null else from
		var ahead: Vector3 = goal - from
		var side: Vector3 = ahead.cross(Vector3.UP).normalized() if ahead.length() > 0.1 else Vector3.RIGHT
		var angle: float = number * TAU / count + t * 9.0
		var off: float = braid * sin(PI * clampf(t, 0.0, 1.0))
		return from.lerp(goal, t) + (side * cos(angle) + Vector3.UP * (sin(angle) + 0.9)) * off
	_begin(effects, way, count, wide, 0.45, seconds, tint, power, arrived)


## Up around the legs, from the ground.
static func coil(effects: Effects, who: Player, count: int, wide: float, seconds: float, tint: Color, power: float) -> void:
	var start: float = randf() * TAU
	var held: WeakRef = weakref(who)
	var way: Callable = func(t: float, number: int) -> Vector3:
		var body: Node3D = held.get_ref()
		var feet: Vector3 = body.get_global_transform_interpolated().origin if body != null else Vector3.ZERO
		var angle: float = start + number * TAU / count - t * 7.5
		var far: float = lerpf(1.9, 0.48, 1.0 - pow(1.0 - t, 2.2))
		return feet + Vector3(cos(angle) * far, 0.10 + 1.25 * t * t, sin(angle) * far)
	_begin(effects, way, count, wide, 0.42, seconds, tint, power, Callable())


## From the air around into the breast.
static func draw_in(effects: Effects, who: Player, count: int, wide: float, seconds: float, tint: Color, power: float) -> void:
	var start: float = randf() * TAU
	var held: WeakRef = weakref(who)
	var way: Callable = func(t: float, number: int) -> Vector3:
		var body: Node3D = held.get_ref()
		var middle: Vector3 = body.get_global_transform_interpolated().origin + Vector3.UP * 1.35 if body != null else Vector3.ZERO
		var own: float = fposmod(number * 0.618, 1.0)
		var angle: float = start + number * TAU / count + t * (2.2 + own)
		var left: float = pow(1.0 - t, 1.5)
		return middle + Vector3(cos(angle) * 2.0, lerpf(-1.1, 1.1, own), sin(angle) * 2.0) * left
	_begin(effects, way, count, wide, 0.5, seconds, tint, power, Callable())


static func _begin(effects: Effects, way: Callable, count: int, wide: float, long: float, seconds: float, tint: Color, power: float, arrived: Callable) -> void:
	var threads: LightThreads = LightThreads.new()
	threads._way = way
	threads._count = count
	threads._wide = wide
	threads._long = long
	threads._seconds = seconds
	threads._arrived = arrived
	threads.mesh = threads._shape
	threads.top_level = true
	threads.material_override = paint(tint, power)
	threads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	threads.extra_cull_margin = 3.0
	effects.add_child(threads)
	threads.global_transform = Transform3D.IDENTITY


static func paint(tint: Color, power: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	# The warnings of the ground are drawn over it.
	material.render_priority = -1
	material.set_shader_parameter(&"noise", Vfx.NOISE)
	material.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	material.set_shader_parameter(&"power", power * Settings.effects_power)
	return material


## The tails arrive after the heads.
func _process(delta: float) -> void:
	_age += delta
	var head: float = _age / _seconds
	if head >= 1.0 and _arrived.is_valid():
		_arrived.call()
		_arrived = Callable()
	_shape.clear_surfaces()
	if head >= 1.0 + _long:
		queue_free()
		return
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null:
		return
	for number: int in _count:
		var points: PackedVector3Array = []
		var lights: PackedFloat32Array = []
		for i: int in POINTS:
			var along: float = float(i) / (POINTS - 1)
			var t: float = head - _long * (1.0 - along)
			var inside: float = clampf(t, 0.0, 1.0)
			points.append(_way.call(inside * inside * (1.8 - 0.8 * inside), number))
			lights.append(along if t > 0.0 and t < 1.0 else 0.0)
		ribbon(_shape, points, lights, _wide, eye.global_position)


## A strip that shows its face to the eye. lights: how much of it is left in each point.
static func ribbon(shape: ImmediateMesh, points: PackedVector3Array, lights: PackedFloat32Array, wide: float, eye: Vector3) -> void:
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side: Vector3 = Vector3.RIGHT
	for i: int in points.size():
		var way: Vector3 = points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var across: Vector3 = way.cross(eye - points[i])
		if across.length_squared() > 0.000001:
			side = across.normalized()
		var half: Vector3 = side * wide * 0.5 * (0.25 + 0.75 * lights[i])
		for edge: int in 2:
			shape.surface_set_color(Color(1.0, 1.0, 1.0, lights[i]))
			shape.surface_set_uv(Vector2(float(i) / points.size(), edge))
			shape.surface_add_vertex(points[i] + half * (1.0 if edge == 0 else -1.0))
	shape.surface_end()
