class_name MightLook
extends Node
## The strength in one hero: his forearms and his weapon are hot from inside, some sparks leave the blade and its light is stronger.
## The copies that shine only exist while it lasts.

const SHADER: Shader = preload("res://scenes/group/might_glow.gdshader")
const HALO: Shader = preload("res://scenes/group/might_halo.gdshader")
## On the way of the light: the elbow is 0, the hand 1 and the point of the weapon 2.
const ALL_THE_WAY: float = 2.35

var _hero: Player
var _style: BuffStyle
var _tint: Color
var _arms: ShaderMaterial
var _copies: Array[MeshInstance3D] = []
var _weapon_paints: Array[ShaderMaterial] = []
var _sparks: Array[CPUParticles3D] = []
## What it was made for. Another weapon or armor makes it again.
var _made_for: Array[MeshInstance3D] = []
var _is_on: bool = false
var _is_leaving: bool = false
var _age: float = 0.0
var _heat: float = 0.0


func _init(hero: Player) -> void:
	_hero = hero


func is_on() -> bool:
	return _is_on


func rise(style: BuffStyle, tint: Color) -> void:
	_style = style
	_tint = tint
	_is_leaving = false
	_heat = style.birth_light
	if not _is_on:
		_is_on = true
		_make()
	_age = 0.0
	_write()


## The time is over: the light goes back to the elbow.
func undo() -> void:
	if _is_on and not _is_leaving:
		_is_leaving = true
		_age = 0.0
		for sparks: CPUParticles3D in _sparks:
			if is_instance_valid(sparks):
				sparks.emitting = false


func drop() -> void:
	_is_on = false
	_is_leaving = false
	_clean()
	_hero.visual.heat_trails(1.0, Color.WHITE, 0.0)


func _process(delta: float) -> void:
	if not _is_on:
		return
	_age += delta
	if _is_leaving and _age >= _style.end_seconds:
		drop()
		return
	if _parts() != _made_for:
		_make()
	_heat = lerpf(_heat, _style.calm_light, 1.0 - exp(-_style.settle * delta))
	_write()


func _write() -> void:
	var front: float = ALL_THE_WAY * minf(_age / _style.birth_seconds, 1.0)
	var crest: float = 1.0 - smoothstep(0.9, 1.0, _age / _style.birth_seconds)
	# It breathes slowly.
	var heat: float = _heat * (1.0 + 0.16 * sin(_age * 3.4))
	if _is_leaving:
		front = ALL_THE_WAY * (1.0 - _age / _style.end_seconds)
		crest = 0.45
	var strong: float = _style.trail_light if not _is_leaving else 1.0
	_hero.visual.heat_trails(strong, _tint, _style.trail_tint if not _is_leaving else 0.0)
	var skeleton: Transform3D = _hero.visual.skeleton_place().affine_inverse()
	for side: String in ["l", "r"]:
		for paint: ShaderMaterial in [_arms, _arms.next_pass]:
			paint.set_shader_parameter("elbow_" + side, skeleton * _hero.visual.bone_point("fore_" + side))
			paint.set_shader_parameter("hand_" + side, skeleton * _hero.visual.bone_point("hand_" + side))
	var paints: Array[ShaderMaterial] = [_arms]
	paints.append_array(_weapon_paints)
	for paint: ShaderMaterial in paints.duplicate():
		paints.append(paint.next_pass as ShaderMaterial)
	for paint: ShaderMaterial in paints:
		paint.set_shader_parameter(&"front", front)
		paint.set_shader_parameter(&"crest", crest)
		paint.set_shader_parameter(&"heat", heat)
		paint.set_shader_parameter(&"power", Settings.effects_power)


func _parts() -> Array[MeshInstance3D]:
	return _hero.visual.arm_meshes() + _hero.visual.weapon_meshes()


## The hot skin, and the air around it as the next pass.
func _paint(reach: float, shader: Shader = SHADER) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	if shader == SHADER:
		paint.next_pass = _paint(reach, HALO)
	paint.render_priority = -1
	paint.set_shader_parameter(&"noise", Vfx.NOISE)
	paint.set_shader_parameter(&"tint", Vector3(_tint.r, _tint.g, _tint.b))
	paint.set_shader_parameter(&"reach", reach)
	return paint


func _make() -> void:
	_clean()
	_made_for = _parts()
	_arms = _paint(0.0)
	for piece: MeshInstance3D in _hero.visual.arm_meshes():
		var arm: MeshInstance3D = _copy(piece, _arms)
		arm.skin = piece.skin
		piece.get_parent().add_child(arm)
		arm.skeleton = ^".."
	for piece: MeshInstance3D in _hero.visual.weapon_meshes():
		var box: AABB = piece.mesh.get_aabb()
		var reach: float = 0.1
		for corner: int in 8:
			reach = maxf(reach, box.get_endpoint(corner).length())
		var paint: ShaderMaterial = _paint(reach)
		_weapon_paints.append(paint)
		var twin: MeshInstance3D = _copy(piece, paint)
		piece.add_child(twin)
		_sparks.append(_make_sparks(box))
		twin.add_child(_sparks.back())


func _copy(piece: MeshInstance3D, paint: ShaderMaterial) -> MeshInstance3D:
	var twin: MeshInstance3D = MeshInstance3D.new()
	twin.mesh = piece.mesh
	twin.material_override = paint
	twin.layers = 2
	twin.set_meta(&"glow", true)
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_copies.append(twin)
	return twin


func _make_sparks(box: AABB) -> CPUParticles3D:
	var sparks: CPUParticles3D = MightFlight.sparks(Settings.amount(12), 0.55, _tint)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = box.size * 0.45
	sparks.position = box.get_center()
	sparks.initial_velocity_max = 0.6
	sparks.gravity = Vector3.UP * 1.8
	return sparks


func _clean() -> void:
	for copy: Variant in _copies:
		if is_instance_valid(copy):
			(copy as MeshInstance3D).queue_free()
	_copies.clear()
	_weapon_paints.clear()
	_sparks.clear()
	_made_for = []
