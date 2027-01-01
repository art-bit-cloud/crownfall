class_name AshCut
extends Node3D
## Juramento de Cinzamar: a cut of ash that leaves the blade and flies ahead.

const SHADER: Shader = preload("res://scenes/player/gear/ash_cut.gdshader")
const FAR: float = 6.0
const PACE: float = 0.34
const HALF_WIDE: float = 1.25
const LEAVE: float = 0.22

static var _shape: ArrayMesh

var _powers: GearPowers
var _effects: Effects
var _way: Vector3
var _far: float = 0.0
var _left: float = 1.0
var _is_over: bool = false
var _paint: ShaderMaterial = ShaderMaterial.new()
var _tails: Array[CPUParticles3D] = []
var _struck: Array[Enemy] = []


static func throw(powers: GearPowers, hero: Player, way: Vector3, is_left: bool) -> void:
	var cut: AshCut = AshCut.new()
	cut._powers = powers
	cut._effects = hero.effects
	cut._way = Vector3(way.x, 0.0, way.z).normalized()
	hero.effects.add_child(cut)
	cut.global_position = hero.global_position + cut._way * 0.9
	cut.basis = Basis.looking_at(cut._way) * Basis(Vector3.FORWARD, 0.42 if is_left else -0.42)
	cut.reset_physics_interpolation()
	hero.effects.play_at(&"ember_throw", cut.global_position)
	hero.effects.lamp(cut.global_position + Vector3.UP, Vfx.FIRE, 1.8, 4.0, 0.25)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	if _shape == null:
		_shape = _crescent()
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"noise", Vfx.NOISE)
	_paint.set_shader_parameter(&"power", Settings.effects_power)
	var blade: MeshInstance3D = MeshInstance3D.new()
	blade.mesh = _shape
	blade.material_override = _paint
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blade.position.y = 1.15
	add_child(blade)
	var ash: CPUParticles3D = GearPowers.sized(Vfx.smoke(Settings.amount(44), 0.9, 1.0, Color(0.17, 0.155, 0.15, 0.62)))
	var coals: CPUParticles3D = GearPowers.sized(Vfx.flames(Settings.amount(34), 0.4, 0.20, 0.9))
	for tail: CPUParticles3D in [ash, coals]:
		tail.local_coords = false
		tail.one_shot = false
		tail.explosiveness = 0.0
		tail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		tail.emission_box_extents = Vector3(HALF_WIDE * 0.8, 0.08, 0.15)
		tail.position = Vector3(0.0, 1.15, 0.25)
		add_child(tail)
		tail.emitting = true
		_tails.append(tail)


func _physics_process(_delta: float) -> void:
	if HitStop.is_active() or _is_over:
		return
	var before: Vector3 = global_position
	var after: Vector3 = before + _way * PACE
	if _far >= FAR or not HitQuery.is_clear(get_world_3d().direct_space_state, before, after):
		_end()
		return
	_far += PACE
	global_position = Vector3(after.x, _effects.ground(after).y, after.z)
	for enemy: Enemy in _powers.enemies(global_position, HALF_WIDE):
		var offset: Vector3 = enemy.global_position - global_position
		if _struck.has(enemy) or absf(offset.dot(_way)) > 0.55 + enemy.hurtbox.body_radius:
			continue
		_struck.append(enemy)
		_powers.hurt(enemy, GearPowers.ASH_DAMAGE, global_position - _way * 2.0)
		_effects.cleave(enemy.breast(), 1.5, 0.4, Vfx.EMBER)


func _process(delta: float) -> void:
	if not _is_over:
		return
	_left -= delta / LEAVE
	_paint.set_shader_parameter(&"fade", maxf(_left, 0.0))
	# The smoke that is out goes away by itself.
	if _left < -3.5:
		queue_free()


func _end() -> void:
	_is_over = true
	for tail: CPUParticles3D in _tails:
		tail.emitting = false


## A moon that looks ahead (-Z), thin at both points.
static func _crescent() -> ArrayMesh:
	var drawn: SurfaceTool = SurfaceTool.new()
	drawn.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in 25:
		var part: float = i / 24.0
		var angle: float = lerpf(-1.25, 1.25, part)
		var edge: Vector3 = Vector3(sin(angle) * HALF_WIDE * 1.06, 0.0, (1.0 - cos(angle)) * HALF_WIDE * 0.95)
		var deep: float = 1.0 * sin(part * PI) + 0.02
		for row: int in 2:
			drawn.set_uv(Vector2(part, row))
			drawn.add_vertex(edge + Vector3(0.0, 0.0, deep * (1 - row)))
	return drawn.commit()
