class_name GuardLook
extends MeshInstance3D
## The guard around one hero: plates of spectral steel with the eagle, or plates of shadow.

const SHADER: Shader = preload("res://scenes/group/guard_plates.gdshader")
const EAGLE: Texture2D = preload("res://assets/ui/group/eagle.svg")
const PLATES: int = 5
const RADIUS: float = 1.0
const HEIGHT: float = 1.02
const MIDDLE: float = 1.12
const STYLE: BuffStyle = preload("res://data/buffs/looks/guard.tres")

static var _plates: ArrayMesh

var is_shadow: bool = false

var _paint: ShaderMaterial = ShaderMaterial.new()
var _birth: float = 0.0
var _late: float = 0.0
var _calm: float = 0.0
var _flash: float = 0.0
var _undone: float = 0.0
var _is_leaving: bool = false
var _spin: float = 0.0
var _smoke: CPUParticles3D


func _init() -> void:
	if _plates == null:
		_plates = _make_plates()
	mesh = _plates
	position.y = MIDDLE
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.5
	_paint.shader = SHADER
	# The warnings of the ground are drawn over it.
	_paint.render_priority = -1
	_paint.set_shader_parameter(&"eagle", EAGLE)
	_paint.set_shader_parameter(&"noise", Vfx.NOISE)
	_paint.set_shader_parameter(&"tint", Vector3(STYLE.tint.r, STYLE.tint.g, STYLE.tint.b))
	_paint.set_shader_parameter(&"radius", RADIUS)
	material_override = _paint
	hide()


## late: seconds until the plates come.
func rise(p_shadow: bool, late: float) -> void:
	is_shadow = p_shadow
	var was_there: bool = visible and not _is_leaving
	_is_leaving = false
	_undone = 0.0
	_breathe(is_shadow)
	_paint.set_shader_parameter(&"shadow", 1.0 if is_shadow else 0.0)
	_paint.set_shader_parameter(&"undone", 0.0)
	_paint.set_shader_parameter(&"broken", 0.0)
	if was_there:
		# It is already closed: it only lights up.
		_flash = 1.0
		_calm = 1.0
		return
	_birth = 0.0
	_late = late
	_calm = 1.0
	_flash = 0.0
	show()
	_write()


## Smoke that falls from the plates of shadow.
func _breathe(on: bool) -> void:
	if on and _smoke == null:
		_smoke = Vfx.shadow_smoke(Settings.amount(16), 0.75, 0.55)
		_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_smoke.emission_ring_axis = Vector3.UP
		_smoke.emission_ring_radius = RADIUS
		_smoke.emission_ring_inner_radius = RADIUS * 0.92
		_smoke.emission_ring_height = 0.7
		_smoke.gravity = Vector3.DOWN * 0.7
		_smoke.initial_velocity_max = 0.25
		_smoke.position.y = -0.15
		_smoke.local_coords = false
		add_child(_smoke)
	if _smoke != null:
		_smoke.emitting = on


## from: where the blow came from, on the ground. left: share of the guard that stays.
func strike(from: Vector3, left: float) -> void:
	_flash = 1.0
	_birth = 1.0
	_paint.set_shader_parameter(&"struck", atan2(from.x, from.z))
	_paint.set_shader_parameter(&"broken", 1.0 - left)


## The time is over.
func undo() -> void:
	_is_leaving = true
	_breathe(false)


## The pieces of the plates, where they are now. The plates go away at once.
func pieces() -> PackedVector3Array:
	hide()
	_breathe(false)
	var corners: PackedVector3Array = []
	for plate: int in PLATES:
		var turn: float = plate * TAU / PLATES + _spin
		var points: Array[Vector3] = []
		for row: int in 6:
			for column: int in 4:
				var u: float = column / 3.0 * 2.0 - 1.0
				var v: float = row / 5.0
				var narrow: float = maxf(1.0 - pow(clampf((v - 0.42) / 0.58, 0.0, 1.0), 1.75), 0.02)
				if column in [1, 2]:
					u += randf_range(-0.16, 0.16)
				if row > 0 and row < 5:
					v += randf_range(-0.06, 0.06)
				var angle: float = turn + u * narrow * _wide() * 0.5 / RADIUS
				points.append(Vector3(sin(angle) * RADIUS, (0.5 - v) * HEIGHT, cos(angle) * RADIUS))
		for row: int in 5:
			for column: int in 3:
				var at: int = row * 4 + column
				corners.append_array([points[at], points[at + 1], points[at + 4], points[at + 1], points[at + 5], points[at + 4]])
	return corners


func _process(delta: float) -> void:
	if not visible:
		return
	if _late > 0.0:
		_late -= delta
		return
	_birth = minf(_birth + delta / STYLE.birth_seconds, 1.0)
	_spin = fmod(_spin + delta * 0.55, TAU)
	_flash = move_toward(_flash, 0.0, delta * 3.2)
	if _birth >= 1.0:
		_calm = lerpf(_calm, STYLE.calm_light, 1.0 - exp(-STYLE.settle * delta))
	if _is_leaving:
		_undone += delta / STYLE.end_seconds
		if _undone >= 1.0:
			hide()
	_write()


func _write() -> void:
	_paint.set_shader_parameter(&"birth", _birth)
	_paint.set_shader_parameter(&"calm", _calm)
	_paint.set_shader_parameter(&"flash", _flash * _flash)
	_paint.set_shader_parameter(&"undone", clampf(_undone, 0.0, 1.0))
	_paint.set_shader_parameter(&"spin", _spin)
	_paint.set_shader_parameter(&"power", Settings.effects_power * STYLE.birth_light)


static func _wide() -> float:
	return TAU / PLATES * RADIUS * 0.66


static func _make_plates() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns: int = 8
	for plate: int in PLATES:
		var first: int = plate * (columns + 1) * 2
		for row: int in 2:
			for column: int in columns + 1:
				var u: float = float(column) / columns
				tool.set_uv(Vector2(u, row))
				tool.set_uv2(Vector2(plate, 0.0))
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3((u - 0.5) * _wide(), (0.5 - row) * HEIGHT, 0.0))
		for column: int in columns:
			var a: int = first + column
			var b: int = a + columns + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	var made: ArrayMesh = tool.commit()
	# The shader moves the plates away from the mesh.
	made.custom_aabb = AABB(Vector3(-3.0, -1.5, -3.0), Vector3(6.0, 4.0, 6.0))
	return made
