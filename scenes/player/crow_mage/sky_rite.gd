class_name SkyRite
extends Rite
## What the abilities of the Mago dos Corvos share: the red of the stone, the violet of the dark and the things that come from the sky.

const WHO: StringName = &"crow_mage"
const HOT: Color = Color(1.0, 0.16, 0.10)
const DEEP: Color = Color(0.30, 0.06, 0.58)
const DISC: Shader = preload("res://scenes/player/crow_mage/dark_disc.gdshader")
const CORONA: Shader = preload("res://scenes/player/crow_mage/corona.gdshader")
const SHOCK: Shader = preload("res://scenes/player/crow_mage/shock.gdshader")

static var _quad: QuadMesh
static var _plate: PlaneMesh
static var _ball: SphereMesh


## Somebody stopped him before the ability was done.
func is_broken() -> bool:
	return not is_instance_valid(player) or player.state != Player.State.ATTACK


## The stone of the staff.
func stone() -> Vector3:
	var point: Node3D = player.visual.tip()
	return point.global_position if point != null and point.is_inside_tree() else player.global_position + Vector3.UP * 1.6


## The camera looks a little up for that time, to see what comes from there.
func look_up(for_ticks: int) -> void:
	player.gaze_until = Engine.get_physics_frames() + for_ticks


## Whoever he aims at, if it is near enough. The height of who flies does not count, as in the aim of the hero.
func aimed(reach: float) -> Enemy:
	var target: Enemy = player._target if is_instance_valid(player._target) else null
	return target if target != null and target.is_alive() and player.far_to(target) <= reach + 2.0 else null


## The living ones around, the nearest first.
func nearest(near: Vector3, reach: float) -> Array[Enemy]:
	var found: Array[Enemy] = enemies(near, reach)
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(near) < b.global_position.distance_squared_to(near))
	return found


## One body. order: only the first one stops the time.
func strike_one(enemy: Enemy, blow: AttackData, from: Vector3, order: int) -> void:
	if not is_instance_valid(player):
		return
	var push: Vector3 = (enemy.global_position - from) * Vector3(1.0, 0.0, 1.0)
	player.strike_from(enemy.hurtbox, blow, push.normalized() if push.length() > 0.05 else way, from, order)


static func paint(shader: Shader, hot: Color = HOT, deep: Color = DEEP) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"noise", Vfx.NOISE)
	material.set_shader_parameter(&"hot", Vector3(hot.r, hot.g, hot.b))
	material.set_shader_parameter(&"deep", Vector3(deep.r, deep.g, deep.b))
	material.set_shader_parameter(&"power", Settings.effects_power)
	return material


func shape(mesh: Mesh, material: Material, where: Vector3, size: float) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = material
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.extra_cull_margin = 1.0
	add_child(made)
	made.scale = Vector3.ONE * size
	made.global_position = where
	made.reset_physics_interpolation()
	return made


## One metre from side to side: it looks to the eye with the shader of the corona.
static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
	return _quad


## The same, lying on the ground.
static func plate() -> PlaneMesh:
	if _plate == null:
		_plate = PlaneMesh.new()
		_plate.size = Vector2.ONE
	return _plate


## A ball of one metre of radius.
static func ball() -> SphereMesh:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 1.0
		_ball.height = 2.0
		_ball.radial_segments = 40
		_ball.rings = 20
	return _ball


func corona(where: Vector3, size: float, dark: float, hot: Color = HOT, inner: float = 0.42) -> MeshInstance3D:
	var material: ShaderMaterial = paint(CORONA, hot)
	material.set_shader_parameter(&"dark", dark)
	material.set_shader_parameter(&"inner", inner)
	return shape(quad(), material, where, size)


## A ring that opens on the ground and goes out by itself.
func shock(where: Vector3, radius: float, seconds: float, hot: Color = HOT, deep: Color = DEEP) -> void:
	var material: ShaderMaterial = paint(SHOCK, hot, deep)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = plate()
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(ring)
	ring.basis = Basis(effects.slope(where)).scaled_local(Vector3.ONE * radius * 2.0)
	ring.global_position = where + Vector3.UP * 0.10
	ring.reset_physics_interpolation()
	var tween: Tween = ring.create_tween()
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"progress", value), 0.0, 1.0, seconds)
	tween.tween_callback(ring.queue_free)


## Sparks and black smoke in all directions, once.
func burst(where: Vector3, size: float, amount: int, color: Color = HOT) -> void:
	var sparks: CPUParticles3D = MightFlight.sparks(Settings.amount(amount), 0.55, color)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 2.0 * size
	sparks.initial_velocity_max = 6.5 * size
	sparks.gravity = Vector3.DOWN * 7.0
	var smoke: CPUParticles3D = Vfx.shadow_smoke(Settings.amount(maxi(amount / 3, 3)), 0.7, 0.9 * size)
	smoke.spread = 180.0
	smoke.initial_velocity_max = 2.4 * size
	for once: CPUParticles3D in [sparks, smoke]:
		once.one_shot = true
		once.explosiveness = 0.95
		once.local_coords = false
		effects.add_child(once)
		once.global_position = where
		once.reset_physics_interpolation()
		once.emitting = true
		get_tree().create_timer(1.6).timeout.connect(once.queue_free)


## Fire that stays behind of what flies. The one who asks for it lets it go with let_go().
func tail(size: float, amount: int, seconds: float = 0.42, color: Color = HOT) -> CPUParticles3D:
	var fire: CPUParticles3D = Vfx.flames(Settings.amount(amount), seconds, size, 0.4)
	fire.local_coords = false
	fire.gravity = Vector3.ZERO
	fire.color_ramp = Vfx._fade(Color(color.r * 0.9, color.g * 0.45, color.b * 0.3, 0.5), Color(DEEP.r * 0.5, DEEP.g * 0.5, DEEP.b * 0.5, 0.0))
	var thin: Curve = Curve.new()
	thin.add_point(Vector2(0.0, 1.0))
	thin.add_point(Vector2(1.0, 0.15))
	fire.scale_amount_curve = thin
	add_child(fire)
	# Black over the red: it is the dark that burns.
	var smoke: CPUParticles3D = Vfx.shadow_smoke(Settings.amount(maxi(amount / 2, 4)), seconds * 1.5, size * 1.1)
	smoke.local_coords = false
	fire.add_child(smoke)
	return fire


## What burns still ends its way.
func let_go(fire: CPUParticles3D) -> void:
	if not is_instance_valid(fire):
		return
	fire.emitting = false
	(fire.get_child(0) as CPUParticles3D).emitting = false
	fire.reparent(effects)
	get_tree().create_timer(fire.lifetime * 1.5 + 0.2).timeout.connect(fire.queue_free)
