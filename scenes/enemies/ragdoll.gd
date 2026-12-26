class_name Ragdoll
extends PhysicalBoneSimulator3D
## Lets a dead body fall limp. The bodies are made from the joints of the skeleton, so every model with our names works.

const TICKS: int = 170
## More than this at once and the next one flies as before.
const LIMIT: int = 6
## bone: [where it ends, thickness, share of the mass, widest turn in degrees]
const PARTS: Dictionary[StringName, Array] = {
	&"hips": [&"spine", 0.15, 0.26, 0.0],
	&"spine": [&"head", 0.17, 0.30, 28.0],
	&"head": [&"", 0.12, 0.08, 38.0],
	&"arm_r": [&"fore_r", 0.055, 0.04, 75.0], &"arm_l": [&"fore_l", 0.055, 0.04, 75.0],
	&"fore_r": [&"hand_r", 0.05, 0.03, 55.0], &"fore_l": [&"hand_l", 0.05, 0.03, 55.0],
	&"leg_r": [&"shin_r", 0.08, 0.07, 48.0], &"leg_l": [&"shin_l", 0.08, 0.07, 48.0],
	&"shin_r": [&"foot_r", 0.06, 0.04, 42.0], &"shin_l": [&"foot_l", 0.06, 0.04, 42.0],
}

static var _living: int = 0

var _visual: CharacterVisual
var _bodies: Dictionary[StringName, PhysicalBone3D] = {}


## Null when the skeleton is another or there are too many already.
static func make(visual: CharacterVisual, mass: float) -> Ragdoll:
	var skeleton: Skeleton3D = visual.skeleton()
	if skeleton == null or _living >= LIMIT:
		return null
	for bone: StringName in PARTS:
		if skeleton.find_bone(bone) < 0:
			return null
	var doll: Ragdoll = Ragdoll.new()
	doll._visual = visual
	visual.stop()
	for bone: StringName in PARTS:
		doll._add_body(skeleton, bone, mass)
	skeleton.add_child(doll)
	return doll


static func count() -> int:
	return _living


func _enter_tree() -> void:
	_living += 1


func _exit_tree() -> void:
	_living -= 1


## The bones of our models have no direction of their own: the capsule goes from joint to joint.
func _add_body(skeleton: Skeleton3D, bone: StringName, mass: float) -> void:
	var index: int = skeleton.find_bone(bone)
	var rest: Transform3D = skeleton.get_bone_global_rest(index)
	var info: Array = PARTS[bone]
	var end: int = skeleton.find_bone(info[0]) if info[0] != &"" else -1
	var way: Vector3 = rest.affine_inverse() * skeleton.get_bone_global_rest(end).origin if end >= 0 else rest.basis.inverse() * Vector3.UP * 0.22
	var length: float = maxf(way.length(), 0.05)
	var size: float = rest.origin.y if bone == &"hips" else 0.0
	if size > 0.0:
		set_meta(&"scale", size)
	var wide: float = float(info[1]) * float(get_meta(&"scale", 1.0))
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = minf(wide, length * 0.48)
	capsule.height = maxf(length * 0.96, capsule.radius * 2.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = capsule
	var body: PhysicalBone3D = PhysicalBone3D.new()
	body.name = "Body_" + bone
	body.bone_name = bone
	body.mass = maxf(70.0 * mass * float(info[2]), 0.5)
	body.friction = 0.9
	body.linear_damp = 0.25
	body.angular_damp = 1.6
	body.collision_layer = 0
	body.collision_mask = HitQuery.WORLD_MASK
	body.body_offset = Transform3D(Basis(Quaternion(Vector3.UP, way / length)), way * 0.5)
	body.joint_offset = body.body_offset.affine_inverse()
	body.add_child(shape)
	if bone != &"hips":
		body.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		body.set(&"joint_constraints/swing_span", float(info[3]))
		body.set(&"joint_constraints/twist_span", float(info[3]) * 0.5)
	add_child(body)
	_bodies[bone] = body


## speed: of the whole body. The chest gets more, so that he turns in the air.
func throw(speed: Vector3, direction: Vector3) -> void:
	physical_bones_start_simulation()
	for bone: StringName in _bodies:
		var body: PhysicalBone3D = _bodies[bone]
		var more: float = 1.25 if bone in [&"spine", &"head"] else 1.0
		body.linear_velocity = speed * more
		body.angular_velocity = direction.cross(Vector3.DOWN) * randf_range(1.5, 3.5) + Vector3.UP * randf_range(-1.5, 1.5)


## share: from 0 to 1 he disappears.
func fade(share: float) -> void:
	if share <= 0.0:
		return
	for mesh: MeshInstance3D in _visual.meshes():
		mesh.transparency = clampf(share, 0.0, 1.0)
