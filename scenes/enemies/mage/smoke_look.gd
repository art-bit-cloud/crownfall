class_name SmokeLook
extends RefCounted
## What the smoke of the mage looks like: grey as ash, lit by nobody, and thin enough to see the fight through it.

const ASH: Color = Color(0.50, 0.50, 0.54)
const RING_SHADER: Shader = preload("res://scenes/enemies/mage/smoke_ring.gdshader")


## Smoke that keeps coming, for a pipe, a hand or a trail.
static func wisp(amount: int, seconds: float, size: float, dense: float) -> CPUParticles3D:
	var puffs: CPUParticles3D = Vfx.smoke(Settings.amount(amount), seconds, size, Color(ASH, dense))
	puffs.local_coords = false
	# the engine draws in black whoever was not born yet, so the first turn has already passed
	puffs.preprocess = seconds
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs


## A ring that stands across the way (-Z).
static func ring(radius: float, thick: float, ember: float = 0.0) -> MeshInstance3D:
	var tube: TorusMesh = TorusMesh.new()
	tube.inner_radius = radius - thick
	tube.outer_radius = radius + thick
	tube.rings = 28
	tube.ring_segments = 10
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = RING_SHADER
	paint.set_shader_parameter(&"noise", Vfx.NOISE)
	paint.set_shader_parameter(&"ember", ember)
	var one: MeshInstance3D = MeshInstance3D.new()
	one.mesh = tube
	one.material_override = paint
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


## A live coal without flames: only what is seen inside the smoke.
static func ember(radius: float) -> MeshInstance3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(2.2, 0.62, 0.14)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = paint
	var one: MeshInstance3D = MeshInstance3D.new()
	one.mesh = ball
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


static func fade(what: MeshInstance3D, from: float, to: float, seconds: float) -> Tween:
	var paint: ShaderMaterial = what.material_override
	var tween: Tween = what.create_tween()
	tween.tween_method(func(value: float) -> void: paint.set_shader_parameter(&"strength", value), from, to, seconds)
	return tween
