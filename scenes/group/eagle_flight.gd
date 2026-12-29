class_name EagleFlight
extends MeshInstance3D
## The eagle that carries the guard. It opens its wings behind whoever calls it, and another one flies to each ally.

const SHADER: Shader = preload("res://scenes/group/eagle_flight.gdshader")
const CALL_SECONDS: float = 0.55
const PACE: float = 24.0

static var _mist_mesh: QuadMesh

var _paint: ShaderMaterial = ShaderMaterial.new()
var _host: Node3D
var _from: Vector3
var _seconds: float
var _age: float = 0.0
var _flies: bool = false
var _arrived: Callable
var _tail: CPUParticles3D


func _init(is_shadow: bool, wide: float) -> void:
	var card: PlaneMesh = PlaneMesh.new()
	card.orientation = PlaneMesh.FACE_Z
	card.size = Vector2(wide, wide * 740.0 / 1316.0)
	card.subdivide_width = 12
	mesh = card
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.0
	_paint.shader = SHADER
	_paint.render_priority = -1
	_paint.set_shader_parameter(&"eagle", GuardLook.EAGLE)
	_paint.set_shader_parameter(&"noise", Vfx.NOISE)
	_paint.set_shader_parameter(&"shadow", 1.0 if is_shadow else 0.0)
	_paint.set_shader_parameter(&"power", Settings.effects_power)
	material_override = _paint


## Rises behind the hero and closes the wings over him.
static func call_over(place: Node3D, hero: Node3D, is_shadow: bool) -> void:
	var eagle: EagleFlight = EagleFlight.new(is_shadow, 3.3)
	eagle._host = hero
	eagle._seconds = CALL_SECONDS
	place.add_child(eagle)
	eagle._pose()


## Goes from the breast of one to the other. arrived is called there.
static func send(place: Node3D, from: Vector3, to: Node3D, is_shadow: bool, arrived: Callable) -> void:
	var eagle: EagleFlight = EagleFlight.new(is_shadow, 1.7)
	eagle._host = to
	eagle._from = from
	eagle._flies = true
	eagle._arrived = arrived
	eagle._seconds = clampf(from.distance_to(to.global_position) / PACE, 0.22, 0.5)
	place.add_child(eagle)
	eagle._tail = Vfx.shadow_smoke(Settings.amount(22), 0.4, 0.6) if is_shadow else _mist(Settings.amount(26))
	eagle._tail.local_coords = false
	eagle.add_child(eagle._tail)
	eagle._pose()


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(_host) or _age >= _seconds:
		if _flies and is_instance_valid(_host) and _arrived.is_valid():
			_arrived.call()
		if _tail != null:
			_tail.emitting = false
			_tail.reparent(get_parent())
			_tail.create_tween().tween_callback(_tail.queue_free).set_delay(0.5)
		queue_free()
		return
	_pose()


func _pose() -> void:
	var t: float = _age / _seconds
	var middle: Vector3 = _host.get_global_transform_interpolated().origin + Vector3.UP * 1.25
	if _flies:
		var before: Vector3 = _way(middle, maxf(t - 0.03, 0.0))
		var here: Vector3 = _way(middle, t)
		var way: Vector3 = here - before if here.distance_to(before) > 0.001 else middle - _from
		# The head goes ahead, and the back of the bird is up.
		var ahead: Vector3 = way.normalized()
		var right: Vector3 = ahead.cross(Vector3.UP).normalized()
		global_transform = Transform3D(Basis(right, ahead, right.cross(ahead)), here)
		_paint.set_shader_parameter(&"bend", sin(_age * 34.0) * 0.75 + 0.15)
		_paint.set_shader_parameter(&"seen", smoothstep(0.0, 0.12, t))
		return
	var eye: Camera3D = get_viewport().get_camera_3d()
	var toward: Vector3 = eye.global_position - middle if eye != null else Vector3.BACK
	toward.y = 0.0
	toward = toward.normalized()
	# On the far side of the hero, so that nothing goes through him.
	var rise: float = 1.0 - pow(1.0 - minf(t / 0.45, 1.0), 3.0)
	var size: float = lerpf(0.45, 1.0, rise)
	global_transform = Transform3D(Basis(Vector3.UP.cross(toward), Vector3.UP, toward).scaled(Vector3.ONE * size), middle - toward * 0.75 + Vector3.UP * lerpf(-0.2, 0.55, rise))
	_paint.set_shader_parameter(&"bend", lerpf(-0.9, 0.12, rise) + smoothstep(0.5, 1.0, t) * 1.1)
	_paint.set_shader_parameter(&"seen", smoothstep(0.0, 0.10, t))
	_paint.set_shader_parameter(&"torn", smoothstep(0.55, 1.0, t))


## The wake of steel light. It adds, so it never darkens the stage.
static func _mist(amount: int) -> CPUParticles3D:
	if _mist_mesh == null:
		_mist_mesh = Vfx._particle_mesh(Vfx.SMOKE, true)
	var puffs: CPUParticles3D = Vfx.smoke(amount, 0.42, 0.5, Color(0.30, 0.42, 0.60, 0.40))
	puffs.mesh = _mist_mesh
	return puffs


func _way(goal: Vector3, t: float) -> Vector3:
	var eased: float = t * t * (3.0 - 2.0 * t)
	return _from.lerp(goal, eased) + Vector3.UP * sin(PI * eased) * 0.8
