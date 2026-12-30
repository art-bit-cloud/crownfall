class_name BellLook
extends MeshInstance3D
## The guard of the Sineira around one hero: a bell of old bronze that falls over the body, rings with each blow and cracks.

const SHADER: Shader = preload("res://scenes/group/bell_shell.gdshader")
const HEIGHT: float = 2.2
## Share of the height from the top, and the radius there: the crown, the shoulder, the waist and the lip.
const PROFILE: Array[Vector2] = [
	Vector2(0.0, 0.10), Vector2(0.015, 0.34), Vector2(0.05, 0.50), Vector2(0.11, 0.60), Vector2(0.20, 0.65), Vector2(0.34, 0.68),
	Vector2(0.50, 0.73), Vector2(0.64, 0.80), Vector2(0.76, 0.89), Vector2(0.86, 0.96), Vector2(0.94, 1.03), Vector2(1.0, 1.06),
]
const AROUND: int = 48

static var _shell: ArrayMesh

var style: BuffStyle

var _paint: ShaderMaterial = ShaderMaterial.new()
var _birth: float = 0.0
var _calm: float = 0.0
var _flash: float = 0.0
var _undone: float = 0.0
var _is_leaving: bool = false


func _init() -> void:
	if _shell == null:
		_shell = lathe(PROFILE, HEIGHT)
	mesh = _shell
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.0
	_paint.shader = SHADER
	# The warnings of the ground are drawn over it.
	_paint.render_priority = -1
	_paint.set_shader_parameter(&"noise", Vfx.NOISE)
	material_override = _paint
	hide()


func is_on() -> bool:
	return visible


func rise(p_style: BuffStyle) -> void:
	style = p_style
	var was_there: bool = visible and not _is_leaving
	_is_leaving = false
	_undone = 0.0
	_paint.set_shader_parameter(&"tint", Vector3(style.tint.r, style.tint.g, style.tint.b))
	_paint.set_shader_parameter(&"broken", 0.0)
	_flash = 1.0 if was_there else 0.0
	_birth = 1.0 if was_there else 0.0
	_calm = 1.0
	show()
	_write()


## from: where the blow came from, on the ground. left: share of the guard that stays.
func strike(from: Vector3, left: float) -> void:
	_flash = 1.0
	_birth = 1.0
	_paint.set_shader_parameter(&"struck", atan2(from.x, from.z))
	_paint.set_shader_parameter(&"broken", 1.0 - left)


func undo() -> void:
	_is_leaving = true


## The pieces of the bronze, where they are now. The bell goes away at once.
func pieces() -> PackedVector3Array:
	hide()
	var corners: PackedVector3Array = []
	var rows: int = 6
	var columns: int = 13
	var points: Array[Vector3] = []
	for row: int in rows + 1:
		for column: int in columns:
			var down: float = clampf(float(row) / rows + (randf_range(-0.06, 0.06) if row > 0 and row < rows else 0.0), 0.0, 1.0)
			var angle: float = TAU * (column + randf_range(-0.3, 0.3)) / columns
			points.append(Vector3(sin(angle) * wide_at(down), HEIGHT * (1.0 - down), cos(angle) * wide_at(down)))
	for row: int in rows:
		for column: int in columns:
			var next: int = (column + 1) % columns
			var a: Vector3 = points[row * columns + column]
			var b: Vector3 = points[row * columns + next]
			var c: Vector3 = points[(row + 1) * columns + column]
			var d: Vector3 = points[(row + 1) * columns + next]
			corners.append_array([a, b, c, b, d, c])
	return corners


func _process(delta: float) -> void:
	if not visible or style == null:
		return
	_birth = minf(_birth + delta / style.birth_seconds, 1.0)
	_flash = move_toward(_flash, 0.0, delta * 2.4)
	if _birth >= 1.0:
		_calm = lerpf(_calm, style.calm_light, 1.0 - exp(-style.settle * delta))
	if _is_leaving:
		_undone += delta / style.end_seconds
		if _undone >= 1.0:
			hide()
			_is_leaving = false
	_write()


func _write() -> void:
	_paint.set_shader_parameter(&"birth", _birth)
	_paint.set_shader_parameter(&"calm", _calm)
	_paint.set_shader_parameter(&"flash", _flash * _flash)
	_paint.set_shader_parameter(&"undone", clampf(_undone, 0.0, 1.0))
	_paint.set_shader_parameter(&"power", Settings.effects_power * style.birth_light)


static func wide_at(down: float) -> float:
	for i: int in range(1, PROFILE.size()):
		if down <= PROFILE[i].x:
			return remap(down, PROFILE[i - 1].x, PROFILE[i].x, PROFILE[i - 1].y, PROFILE[i].y)
	return PROFILE[-1].y


## A shape turned around the vertical: UV.x goes around and UV.y from the top to the lip.
static func lathe(profile: Array[Vector2], height: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in profile.size():
		var before: Vector2 = profile[maxi(row - 1, 0)]
		var after: Vector2 = profile[mini(row + 1, profile.size() - 1)]
		var slope: Vector2 = Vector2((after.x - before.x) * height, after.y - before.y).normalized()
		for column: int in AROUND + 1:
			var angle: float = TAU * column / AROUND
			var out: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
			tool.set_uv(Vector2(float(column) / AROUND, profile[row].x))
			tool.set_normal(out * slope.x + Vector3.UP * slope.y)
			tool.add_vertex(out * profile[row].y + Vector3.UP * height * (1.0 - profile[row].x))
	for row: int in profile.size() - 1:
		for column: int in AROUND:
			var a: int = row * (AROUND + 1) + column
			var b: int = a + AROUND + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	return tool.commit()
