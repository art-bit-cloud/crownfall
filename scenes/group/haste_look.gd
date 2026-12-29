class_name HasteLook
extends Node3D
## The haste in one hero: wind that turns around his legs, a line behind each foot and short images of himself while he runs.

const WIND: Shader = preload("res://scenes/group/haste_wind.gdshader")
const GHOST: Shader = preload("res://scenes/group/haste_ghost.gdshader")
const HIGH: float = 0.95
## Below this, he is not running.
const RUNNING: float = 3.0
const FOOT_SECONDS: float = 0.24
const GHOSTS: int = 3
const MOST_POINTS: int = 24

static var _tube: ArrayMesh

var _hero: Player
var _style: BuffStyle
var _tint: Color
var _wind: MeshInstance3D = MeshInstance3D.new()
var _paint: ShaderMaterial = ShaderMaterial.new()
var _lines: MeshInstance3D = MeshInstance3D.new()
var _shape: ImmediateMesh = ImmediateMesh.new()
## For each foot: where it was, and when.
var _steps: Array[Array] = [[], []]
var _is_on: bool = false
var _is_leaving: bool = false
var _age: float = 0.0
var _light: float = 0.0
var _until_ghost: float = 0.0
var _ghosts: Array[Ghost] = []
var _next_ghost: int = 0


class Ghost:
	var body: Node3D
	var paint: ShaderMaterial = ShaderMaterial.new()
	var age: float = 0.0


func _init(hero: Player) -> void:
	_hero = hero
	if _tube == null:
		_tube = _make_tube()
	_paint.shader = WIND
	_paint.render_priority = -1
	_paint.set_shader_parameter(&"noise", Vfx.NOISE)
	_wind.mesh = _tube
	_wind.material_override = _paint
	_wind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wind.extra_cull_margin = 1.0
	add_child(_wind)
	_lines.mesh = _shape
	_lines.top_level = true
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.extra_cull_margin = 3.0
	add_child(_lines)
	hide()


func is_on() -> bool:
	return _is_on


func rise(style: BuffStyle, tint: Color) -> void:
	_style = style
	_tint = tint
	_is_on = true
	_is_leaving = false
	_age = 0.0
	_light = maxf(_light, 0.0)
	_until_ghost = 0.0
	for ghost: Ghost in _ghosts:
		ghost.paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_paint.set_shader_parameter(&"undone", 0.0)
	_lines.material_override = LightThreads.paint(tint, style.trail_light)
	show()


func undo() -> void:
	if _is_on and not _is_leaving:
		_is_leaving = true
		_age = 0.0


func _process(delta: float) -> void:
	if not _is_on:
		return
	_age += delta
	if _is_leaving:
		_paint.set_shader_parameter(&"undone", minf(_age / _style.end_seconds, 1.0))
		if _age >= _style.end_seconds:
			_is_on = false
			_light = 0.0
			_steps = [[], []]
			_shape.clear_surfaces()
			_drop_ghosts()
			hide()
			return
	elif _age < _style.birth_seconds:
		_light = _style.birth_light * _age / _style.birth_seconds
	else:
		_light = lerpf(_light, _style.calm_light, 1.0 - exp(-_style.settle * delta))
	_paint.set_shader_parameter(&"light", _light)
	_paint.set_shader_parameter(&"power", Settings.effects_power)
	var pace: float = Vector2(_hero.velocity.x, _hero.velocity.z).length()
	_draw_steps(delta, pace > RUNNING and not _is_leaving)
	_fade_ghosts(delta)
	_until_ghost -= delta
	if pace > RUNNING and not _is_leaving and _until_ghost <= 0.0 and _hero.visual.visible and Settings.shows_effects:
		_until_ghost = _style.ghost_every
		_leave_ghost()


func _draw_steps(delta: float, on: bool) -> void:
	_shape.clear_surfaces()
	_lines.global_transform = Transform3D.IDENTITY
	var eye: Camera3D = get_viewport().get_camera_3d()
	for foot: int in 2:
		var steps: Array = _steps[foot]
		for step: Array in steps:
			step[1] += delta
		while not steps.is_empty() and (steps[0][1] > FOOT_SECONDS or steps.size() > MOST_POINTS):
			steps.pop_front()
		if on:
			steps.append([_hero.visual.bone_point(&"foot_l" if foot == 0 else &"foot_r") + Vector3.UP * 0.10, 0.0])
		if steps.size() < 3 or eye == null:
			continue
		var points: PackedVector3Array = []
		var lights: PackedFloat32Array = []
		for step: Array in steps:
			points.append(step[0])
			lights.append(1.0 - step[1] / FOOT_SECONDS)
		LightThreads.ribbon(_shape, points, lights, 0.20, eye.global_position)


## The same few bodies are used again and again: a new one each time would cost more than everything else in the buffs.
func _leave_ghost() -> void:
	var index: int = _next_ghost
	_next_ghost = (_next_ghost + 1) % GHOSTS
	if index >= _ghosts.size():
		_ghosts.append(_make_ghost())
	elif not _hero.visual.shade_again(_ghosts[index].body):
		_ghosts[index].body.queue_free()
		_ghosts[index] = _make_ghost()
	_ghosts[index].age = 0.0
	_ghosts[index].body.show()


func _make_ghost() -> Ghost:
	var ghost: Ghost = Ghost.new()
	ghost.paint.shader = GHOST
	ghost.paint.render_priority = -1
	ghost.paint.set_shader_parameter(&"noise", Vfx.NOISE)
	ghost.paint.set_shader_parameter(&"tint", Vector3(_tint.r, _tint.g, _tint.b))
	ghost.paint.set_shader_parameter(&"power", _style.ghost_light * Settings.effects_power)
	ghost.body = _hero.visual.shade(ghost.paint)
	# Only its edge is seen, for a moment: a body with fewer triangles is enough.
	for part: Node in ghost.body.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).lod_bias = 0.2
	_hero.effects.add_child(ghost.body)
	return ghost


func _fade_ghosts(delta: float) -> void:
	for ghost: Ghost in _ghosts:
		if ghost.body.visible:
			ghost.age += delta
			ghost.body.visible = ghost.age < _style.ghost_seconds
			ghost.paint.set_shader_parameter(&"progress", minf(ghost.age / _style.ghost_seconds, 1.0))


func _drop_ghosts() -> void:
	for ghost: Ghost in _ghosts:
		if is_instance_valid(ghost.body):
			ghost.body.queue_free()
	_ghosts.clear()
	_next_ghost = 0


func _exit_tree() -> void:
	_drop_ghosts()


static func _make_tube() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in 33:
		var angle: float = i / 32.0 * TAU
		for row: int in 2:
			# Wider on the ground.
			var far: float = 0.42 if row == 0 else 0.60
			tool.set_normal(Vector3(cos(angle), 0.0, sin(angle)))
			tool.set_uv(Vector2(i / 32.0, row))
			tool.add_vertex(Vector3(cos(angle) * far, HIGH if row == 0 else 0.05, sin(angle) * far))
	return tool.commit()
