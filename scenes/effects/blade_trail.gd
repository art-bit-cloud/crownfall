class_name BladeTrail
extends MeshInstance3D
## The band of light that a blade leaves. It is made from where the blade really was in the last frames.

const SHADER: Shader = preload("res://scenes/effects/blade_trail.gdshader")
const REAP: Shader = preload("res://scenes/effects/blade_trail_reap.gdshader")
const SECONDS: float = 0.17
## A great scythe leaves smoke, that stays longer.
const REAP_SECONDS: float = 0.30
## Pieces between two frames, so that a fast turn is round.
const PIECES: int = 5
const MAX_POINTS: int = 40

static var _ends: Dictionary[Mesh, PackedVector3Array] = {}

var _blade: Node3D
var _part: MeshInstance3D
var _inner: Vector3
var _point: Vector3
var _seconds: float = SECONDS
var _tint: Color
var _power: float = 1.0
var _is_drawing: bool = false
var _samples: Array[Sample] = []
var _shape: ImmediateMesh = ImmediateMesh.new()
var _material: ShaderMaterial = ShaderMaterial.new()


class Sample:
	var inner: Vector3
	var point: Vector3
	var age: float = 0.0


func _init() -> void:
	mesh = _shape
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	extra_cull_margin = 4.0
	_material.shader = SHADER
	_material.set_shader_parameter(&"noise", preload("res://assets/textures/vfx/noise.png"))
	material_override = _material


## The blade points to -Z. False when there is no long blade in it.
func follow(blade: Node3D, tint: Color, power: float) -> bool:
	_blade = blade
	_part = blade as MeshInstance3D
	if _part == null:
		var parts: Array[Node] = blade.find_children("*", "MeshInstance3D", true, false)
		if parts.is_empty():
			return false
		_part = parts[0] as MeshInstance3D
	var ends: PackedVector3Array = _find_ends(_part.mesh)
	_inner = ends[0]
	var is_reaping: bool = ends[1].y < -0.5
	_material.shader = REAP if is_reaping else SHADER
	_seconds = REAP_SECONDS if is_reaping else SECONDS
	_point = ends[1]
	_tint = tint
	_power = power
	heat(1.0, tint, 0.0)
	return _point.length() > 0.45


## Another light over its own one: how much stronger, and how much of the color it takes.
func heat(strong: float, tint: Color, share: float) -> void:
	_material.set_shader_parameter(&"tint", _tint.lerp(tint, share))
	_material.set_shader_parameter(&"power", _power * strong)


func draw_on(on: bool) -> void:
	_is_drawing = on


## The far end of the blade and where its edge begins. A scythe has the edge across the handle.
static func _find_ends(blade_mesh: Mesh) -> PackedVector3Array:
	if _ends.has(blade_mesh):
		return _ends[blade_mesh]
	var points: PackedVector3Array = blade_mesh.get_faces()
	var low: Vector3 = Vector3.ZERO
	var straight: Vector3 = Vector3.ZERO
	var hooked: Vector3 = Vector3.ZERO
	for p: Vector3 in points:
		low = low.min(p)
		if p.z < straight.z:
			straight = p
		if p.y < hooked.y:
			hooked = p
	var is_hook: bool = -low.y > -low.z * 0.35
	var ends: PackedVector3Array = [Vector3(0.0, 0.0, low.z * 0.92), hooked] if is_hook else [straight * 0.38, straight]
	_ends[blade_mesh] = ends
	return ends


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_follow)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow)


## Right before the picture, when the clip has already moved the bones: the light never falls behind the steel.
func _follow() -> void:
	var delta: float = get_process_delta_time()
	if HitStop.is_active() or not can_process():
		return
	for sample: Sample in _samples:
		sample.age += delta
	while not _samples.is_empty() and (_samples[0].age > _seconds or _samples.size() > MAX_POINTS):
		_samples.pop_front()
	if _is_drawing and is_instance_valid(_part) and _part.is_inside_tree():
		var place: Transform3D = _part.get_global_transform_interpolated()
		var sample: Sample = Sample.new()
		sample.inner = place * _inner
		sample.point = place * _point
		_samples.append(sample)
	_draw()


func _draw() -> void:
	_shape.clear_surfaces()
	if _samples.size() < 2 or not Settings.shows_effects:
		return
	global_transform = Transform3D.IDENTITY
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last: int = _samples.size() - 1
	for i: int in last:
		var a: Sample = _samples[maxi(i - 1, 0)]
		var b: Sample = _samples[i]
		var c: Sample = _samples[i + 1]
		var d: Sample = _samples[mini(i + 2, last)]
		for step: int in PIECES + (1 if i == last - 1 else 0):
			var t: float = float(step) / PIECES
			var age: float = clampf(lerpf(b.age, c.age, t) / _seconds, 0.0, 1.0)
			# The old end vanishes: a cut never begins as a wall of light.
			var along: float = (i + t) / last
			_shape.surface_set_color(Color(1.0, 1.0, 1.0, smoothstep(0.0, 0.42, along) * (1.0 - 0.35 * smoothstep(0.92, 1.0, along))))
			_shape.surface_set_uv(Vector2(age, 0.0))
			_shape.surface_add_vertex(b.inner.cubic_interpolate(c.inner, a.inner, d.inner, t))
			_shape.surface_set_uv(Vector2(age, 1.0))
			_shape.surface_add_vertex(b.point.cubic_interpolate(c.point, a.point, d.point, t))
	_shape.surface_end()
