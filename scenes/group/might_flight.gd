class_name MightFlight
extends Node3D
## What carries the strength: a blade of light that leaves the hand of the giver and enters the hand of the ally. And the pulse of whoever
## gets it.

const BLADE: Shader = preload("res://scenes/group/might_blade.gdshader")
const PULSE: Shader = preload("res://scenes/group/might_pulse.gdshader")
const PACE: float = 25.0
const LONG: float = 1.7
const PULSE_SECONDS: float = 0.55
const PULSE_SIZE: Vector2 = Vector2(3.0, 3.6)

static var _streak: QuadMesh

var _to: Player
var _from: Vector3
var _seconds: float = 0.3
var _age: float = 0.0
var _arrived: Callable
var _paint: ShaderMaterial = ShaderMaterial.new()
var _tail: CPUParticles3D


static func send(effects: Effects, from: Vector3, to: Player, tint: Color, arrived: Callable) -> void:
	var flight: MightFlight = MightFlight.new()
	flight._from = from
	flight._to = to
	flight._arrived = arrived
	flight._seconds = clampf(from.distance_to(to.global_position) / PACE, 0.20, 0.48)
	flight._paint.shader = BLADE
	flight._paint.render_priority = -1
	flight._paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	flight._paint.set_shader_parameter(&"power", 1.7 * Settings.effects_power)
	# Two crossed cards, so that it has a body from every side.
	for turn: float in [0.0, PI * 0.5]:
		var card: MeshInstance3D = MeshInstance3D.new()
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(0.42, LONG)
		card.mesh = plane
		card.rotation.z = turn
		card.material_override = flight._paint
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flight.add_child(card)
	flight._tail = sparks(Settings.amount(40), 0.38, tint)
	flight._tail.emission_sphere_radius = 0.12
	flight._tail.initial_velocity_max = 1.4
	flight._tail.spread = 180.0
	flight.add_child(flight._tail)
	effects.add_child(flight)
	flight._pose()


## Behind the body, so that he is dark against it.
static func pulse(effects: Effects, who: Node3D, tint: Color, power: float, late: float) -> void:
	var card: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = PULSE_SIZE
	card.mesh = quad
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = PULSE
	paint.render_priority = -1
	paint.set_shader_parameter(&"noise", Vfx.NOISE)
	paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	paint.set_shader_parameter(&"power", power * Settings.effects_power)
	paint.set_shader_parameter(&"seed", randf())
	card.material_override = paint
	effects.add_child(card)
	# He may leave the match before the end.
	var held: WeakRef = weakref(who)
	var draw: Callable = func(t: float) -> void:
		var body: Node3D = held.get_ref()
		paint.set_shader_parameter(&"t", t)
		var eye: Camera3D = card.get_viewport().get_camera_3d()
		if body != null and eye != null:
			# It stands on the ground and turns to the eye.
			var feet: Vector3 = body.get_global_transform_interpolated().origin
			var toward: Vector3 = eye.global_position - feet
			toward.y = 0.0
			toward = toward.normalized()
			card.global_transform = Transform3D(Basis(Vector3.UP.cross(toward), Vector3.UP, toward), feet - toward * 0.45 + Vector3.UP * PULSE_SIZE.y * 0.5)
	draw.call(0.0)
	var tween: Tween = card.create_tween()
	if late > 0.0:
		tween.tween_interval(late)
	tween.tween_method(draw, 0.0, 1.0, PULSE_SECONDS)
	tween.tween_callback(card.queue_free)


## Thin lines of light, long in the way that they go.
static func sparks(amount: int, seconds: float, tint: Color) -> CPUParticles3D:
	if _streak == null:
		var soft: Gradient = Gradient.new()
		soft.set_color(0, Color.WHITE)
		soft.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var dot: GradientTexture2D = GradientTexture2D.new()
		dot.gradient = soft
		dot.width = 32
		dot.height = 32
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(0.5, 0.0)
		_streak = QuadMesh.new()
		_streak.size = Vector2(0.035, 0.26)
		var light: StandardMaterial3D = Vfx._picture(dot, true)
		light.vertex_color_use_as_albedo = true
		light.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		light.billboard_keep_scale = true
		_streak.material = light
	var lines: CPUParticles3D = Vfx._particles(_streak, amount, seconds, 1.0)
	lines.color_ramp = Vfx._fade(Color(tint.r * 2.0, tint.g * 2.0, tint.b * 2.0, 1.0), Color(tint, 0.0))
	lines.local_coords = false
	lines.gravity = Vector3.UP * 1.0
	return lines


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(_to) or _age >= _seconds:
		if is_instance_valid(_to) and _arrived.is_valid():
			_arrived.call()
		_tail.emitting = false
		_tail.reparent(get_parent())
		_tail.create_tween().tween_callback(_tail.queue_free).set_delay(0.6)
		queue_free()
		return
	_pose()


func _pose() -> void:
	var t: float = _age / _seconds
	var goal: Vector3 = _to.visual.bone_point(&"hand_r")
	var here: Vector3 = _way(goal, t)
	var way: Vector3 = _way(goal, t + 0.02) - _way(goal, t - 0.02)
	if way.length() < 0.001:
		way = goal - _from
	if way.length() < 0.001:
		way = Vector3.FORWARD
	var ahead: Vector3 = way.normalized()
	var up: Vector3 = Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT
	global_transform = Transform3D(Basis.looking_at(ahead, up).rotated(ahead, _age * 9.0), here)
	_paint.set_shader_parameter(&"seen", smoothstep(0.0, 0.15, t))


func _way(goal: Vector3, t: float) -> Vector3:
	var eased: float = t * t * (2.2 - 1.2 * t)
	return _from.lerp(goal, eased) + Vector3.UP * sin(PI * clampf(eased, 0.0, 1.0)) * 1.1
