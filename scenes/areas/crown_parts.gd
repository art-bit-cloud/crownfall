class_name CrownParts
extends Node3D
## The light of the fallen crown in the Captive Sky, in seven parts: one for each king. Nothing is added to the crown while nobody fell.

const SHADER: Shader = preload("res://scenes/areas/shaders/crown_parts.gdshader")
const GOLD: Color = Color(1.0, 0.68, 0.30)
const BIRTH_SECONDS: float = 2.4
const LAMP: float = 2.2
const AWAY: float = 4.7

var lit: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var _material: ShaderMaterial = ShaderMaterial.new()
var _crown: MeshInstance3D
var _lamps: Dictionary[int, OmniLight3D] = {}


func follow(crown: MeshInstance3D) -> void:
	_crown = crown
	_material.shader = SHADER
	_material.set_shader_parameter(&"lit", lit)


## Which parts were already lit, at once.
func show_parts(kings: Array[StringName]) -> void:
	for king: StringName in kings:
		_set_part(_index(king), 1.0)


## The first time: the part takes fire in front of who brought it.
func light_up(king: StringName, effects: Effects) -> void:
	var part: int = _index(king)
	effects.play_at(&"heaven_gate", middle_of(part))
	effects.quake(middle_of(part), 1.2)
	var sparks: CPUParticles3D = Vfx.flames(60, 2.2, 0.10, 2.4)
	sparks.one_shot = true
	sparks.explosiveness = 0.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 1.3
	add_child(sparks)
	sparks.global_position = middle_of(part)
	sparks.finished.connect(sparks.queue_free)
	var tween: Tween = create_tween()
	tween.tween_method(func(share: float) -> void: _set_part(part, share), 0.0, 2.4, BIRTH_SECONDS * 0.6)
	tween.tween_method(func(share: float) -> void: _set_part(part, share), 2.4, 1.0, BIRTH_SECONDS * 0.4)


func middle_of(part: int) -> Vector3:
	var turn: float = (part + 0.5) / 7.0 * TAU
	return _crown.global_transform.orthonormalized() * (Vector3(sin(turn), 0.0, -cos(turn)) * AWAY + Vector3.UP * 1.9)


func _index(king: StringName) -> int:
	return int(String(king).trim_prefix("king_")) - 1


func _set_part(part: int, share: float) -> void:
	lit[part] = share
	_crown.material_overlay = _material
	_material.set_shader_parameter(&"lit", lit)
	if not _lamps.has(part):
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = GOLD
		lamp.omni_range = 6.5
		add_child(lamp)
		lamp.global_position = middle_of(part)
		_lamps[part] = lamp
	_lamps[part].light_energy = LAMP * share
