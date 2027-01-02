class_name Wings
extends Node3D
## Moves the bones of a pair of wings: they breathe, drag behind the movement and close in a roll.
## The points follow the base late, so the whole wing bends as one thing.

const STIFFNESS: float = 90.0
const DAMPING: float = 11.0
const TIP_STIFFNESS: float = 42.0
const TIP_DAMPING: float = 7.0
## Size while the hero rolls: nothing crosses the ground.
const FOLDED: float = 0.22

## How far each wing is swept back when nothing moves: the shoulders and the hair stay free.
const SWEEP: float = 0.42

## Turn that the right wing adds, back and up, while the weapon lies on that shoulder.
const ASIDE: Vector2 = Vector2(0.8, 0.0)

## Awake: almost flat behind him, and high.
const OPENED: Vector2 = Vector2(0.14, 0.2)
## Light when nothing happens, and what a full charge adds.
const CALM_POWER: float = 0.38
const CHARGE_POWER: float = 0.35
const AWAKE_POWER: float = 0.85
## Of the feathers of light during a blow.
const BUSY_PLUMES: float = 0.45
## Turn that parts the points above from the ones below: at rest, and what awake adds.
const FAN: float = 0.12
const FAN_AWAKE: float = 0.34
const POWER: Shader = preload("res://scenes/gear/wing_power.gdshader")
const NOISE: Texture2D = preload("res://assets/textures/vfx/noise.png")
const PLUMES: Shader = preload("res://scenes/gear/wing_plumes.gdshader")

## Set by the body in each frame.
var is_folded: bool = false
var is_busy: bool = false
var is_shouldered: bool = false
## From 0 to 1.
var charge: float = 0.0
var is_awake: bool = false:
	set(value):
		if value and not is_awake:
			# one great stroke
			_pace += Vector2(-7.0, 5.0)
		is_awake = value

var _skeleton: Skeleton3D
var _bones: Dictionary[StringName, int] = {}
var _time: float = 0.0
var _size: float = 1.0
var _before: Vector3
var _speed: Vector3
## Back and up, for the base and for the points.
var _angle: Vector2 = Vector2(SWEEP, 0.0)
var _pace: Vector2
var _tip: Vector2 = Vector2(SWEEP, 0.0)
var _tip_pace: Vector2
var _aside: float = 0.0
var _opened: float = 0.0
var _span: Vector2 = Vector2.ONE
var _power: float = 0.0
var _strength: float = 1.0
var _paints: Array[ShaderMaterial] = []
var _light_paint: ShaderMaterial
var _plumes: Array[MeshInstance3D] = []
var _lamp: OmniLight3D
var _sparks: CPUParticles3D


func setup(model: Node3D, gear: GearData, effects: bool) -> void:
	_span = gear.span
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for bone: StringName in [&"wing_r", &"wing_l", &"high_r", &"high_l", &"low_r", &"low_l"]:
		_bones[bone] = _skeleton.find_bone(bone)
	if effects:
		_light(gear)


func _ready() -> void:
	_before = global_position


func _process(delta: float) -> void:
	var step: float = minf(delta, 0.05)
	if step <= 0.0:
		return
	_time += step
	var moved: Vector3 = (global_position - _before) / step
	_before = global_position
	# A teleport is not a gust of wind.
	if moved.length() < 25.0:
		_speed = _speed.lerp(moved, 1.0 - exp(-9.0 * step))
	var local: Vector3 = global_basis.orthonormalized().inverse() * _speed
	var run: float = clampf(-local.z / 6.0, -0.4, 1.2)
	var breath: float = sin(_time * 1.7)
	var goal: Vector2 = Vector2(SWEEP + 0.05 * breath + 0.2 * maxf(run, 0.0), 0.03 + 0.045 * sin(_time * 1.7 - 0.6) - 0.012 * local.y)
	if absf(run) > 0.3:
		goal += Vector2(0.06, 0.10) * sin(_time * 5.5)
	_opened = move_toward(_opened, 1.0 if is_awake and not is_folded else 0.0, step * 3.0)
	if _opened > 0.0:
		goal = goal.lerp(OPENED + Vector2(0.06, 0.13) * sin(_time * 3.4), _opened)
	if is_busy:
		goal.x = maxf(goal.x, 0.5 if is_awake else 0.72)
	if is_folded:
		goal = Vector2(1.25, -0.1)
	_pace += ((goal - _angle) * STIFFNESS - _pace * DAMPING) * step
	_angle += _pace * step
	_tip_pace += ((_angle - _tip) * TIP_STIFFNESS - _tip_pace * TIP_DAMPING) * step
	_tip += _tip_pace * step
	var late: Vector2 = (_tip - _angle).clampf(-0.5, 0.5)
	_size = lerpf(_size, FOLDED if is_folded else 1.0, 1.0 - exp((-26.0 if is_folded else -9.0) * step))
	scale = Vector3.ONE * _size
	# Small as they are in the roll, they lie on the back.
	position.z = -0.06 * (1.0 - _size)
	_shine(step)
	_aside = lerpf(_aside, 1.0 if is_shouldered else 0.0, 1.0 - exp(-14.0 * step))
	for side: StringName in [&"r", &"l"]:
		var sign: float = 1.0 if side == &"r" else -1.0
		var base: Vector2 = _angle + (ASIDE * _aside if side == &"r" else Vector2.ZERO)
		_turn("wing_" + side, base.x * sign, base.y * sign)
		_turn("high_" + side, (late.x * 0.9 + 0.04 * breath) * sign, (late.y * 0.8 - FAN - FAN_AWAKE * _opened) * sign)
		_turn("low_" + side, (late.x * 1.2 + 0.05 * sin(_time * 1.7 - 1.2)) * sign, (late.y + FAN + FAN_AWAKE * _opened) * sign)


## The power over the paint, the feathers of light, the lamp at the back and the sparks of the points.
func _light(gear: GearData) -> void:
	for node: Node in _skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for i: int in mesh.mesh.get_surface_count():
			var own: BaseMaterial3D = mesh.mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			own.next_pass = _paint(gear, own.albedo_texture)
			mesh.set_surface_override_material(i, own)
	_light_paint = ShaderMaterial.new()
	_light_paint.shader = PLUMES
	_light_paint.set_shader_parameter(&"noise", NOISE)
	_light_paint.set_shader_parameter(&"tint", gear.tint)
	for side: StringName in [&"wing_r", &"wing_l"]:
		var joint: BoneAttachment3D = BoneAttachment3D.new()
		joint.bone_name = side
		_skeleton.add_child(joint)
		var plume: MeshInstance3D = MeshInstance3D.new()
		plume.mesh = WingPlumes.mesh(gear.plume)
		plume.material_override = _light_paint
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# the span is for the model only
		var flat: Basis = Basis.from_scale(Vector3(1.0 if side == &"wing_r" else -1.0, 1.0, 1.0))
		plume.basis = _skeleton.get_bone_global_rest(_bones[side]).basis.orthonormalized().inverse() * flat
		plume.hide()
		joint.add_child(plume)
		_plumes.append(plume)
	_lamp = OmniLight3D.new()
	_lamp.light_color = gear.tint
	_lamp.omni_range = 3.2
	# no second sun on the mirror of a wet floor
	_lamp.light_specular = 0.0
	_lamp.position = Vector3(0.0, 0.1, 0.55)
	add_child(_lamp)
	_sparks = GearMist.sparks(gear.tint)
	add_child(_sparks)


func _paint(gear: GearData, picture: Texture2D) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = POWER
	paint.set_shader_parameter(&"paint", picture)
	paint.set_shader_parameter(&"noise", NOISE)
	paint.set_shader_parameter(&"tint", gear.tint)
	paint.set_shader_parameter(&"veins", gear.veins)
	_paints.append(paint)
	return paint


func _shine(step: float) -> void:
	if _lamp == null:
		return
	var goal: float = AWAKE_POWER if is_awake else CALM_POWER + CHARGE_POWER * charge
	_power = lerpf(_power, goal, 1.0 - exp(-6.0 * step))
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"power", _power)
	_light_paint.set_shader_parameter(&"opened", _opened)
	_strength = lerpf(_strength, BUSY_PLUMES if is_busy else 1.0, 1.0 - exp(-10.0 * step))
	_light_paint.set_shader_parameter(&"strength", _strength)
	for plume: MeshInstance3D in _plumes:
		plume.visible = _opened > 0.01
	_lamp.light_energy = 0.3 * _power * (1.0 + 0.12 * sin(_time * 2.3))
	_sparks.emitting = is_awake


func _turn(bone: String, back: float, up: float) -> void:
	var index: int = _bones[StringName(bone)]
	var axes: Basis = _skeleton.get_bone_global_rest(index).basis.orthonormalized()
	var turn: Basis = Basis(Vector3.UP, -back) * Basis(Vector3.BACK, up)
	if bone.begins_with("wing_"):
		# the bone stands up: its own Y is the height
		_skeleton.set_bone_pose_scale(index, Vector3(_span.x, _span.y, 1.0))
	_skeleton.set_bone_pose_rotation(index, (_skeleton.get_bone_rest(index).basis * axes.inverse() * turn * axes).get_rotation_quaternion())
