class_name RiokArm
extends Node3D
## One arm of the Riok away from his body: three bones that go from a shoulder to a wrist, wherever they are asked to. All in the world.

const MODEL: String = "res://assets/models/riok.glb"
const TORN: Shader = preload("res://scenes/player/riok/riok_arm.gdshader")
const PIECES: Array[String] = ["_upper", "_fore", "_hand"]


## Where the arm is in one tick.
class Pose:
	var shoulder: Vector3
	var wrist: Vector3
	## Where the fingers and the palm look.
	var fingers: Vector3 = Vector3.UP
	var palm: Vector3 = Vector3.FORWARD
	## The side of the elbow.
	var bend: Vector3 = Vector3.RIGHT
	var size: float = 1.0


static var _paints: Dictionary[String, ShaderMaterial] = {}

var _rig: Skeleton3D
var _bones: PackedInt32Array = []
var _rests: Array[Transform3D] = []
var _was: Pose
var _now: Pose


## which: high_r, high_l, low_r, low_l, pray_r or pray_l.
static func make(which: String) -> RiokArm:
	var arm: RiokArm = RiokArm.new()
	var whole: Node = (load(MODEL) as PackedScene).instantiate()
	var rig: Skeleton3D = whole.find_children("*", "Skeleton3D", true, false)[0]
	for node: Node in rig.get_children():
		if node.name != "Riok_Arm_" + which:
			node.free()
	for node: Node in [rig] + rig.get_children():
		node.owner = null
	rig.get_parent().remove_child(rig)
	whole.free()
	rig.transform = Transform3D.IDENTITY
	arm.add_child(rig)
	arm._rig = rig
	for node: Node in rig.get_children():
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh != null:
			mesh.layers = 2
			mesh.material_override = _paint(which, mesh.mesh.surface_get_material(0) as BaseMaterial3D)
			mesh.extra_cull_margin = 4.0
	for piece: String in PIECES:
		var bone: int = rig.find_bone(which + piece)
		arm._bones.append(bone)
		arm._rests.append(rig.get_bone_global_rest(bone))
	arm.top_level = true
	arm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm.hide()
	return arm


## The color of the armor that he wears. Without one, the arm stays as it is.
func dye(worn: ShaderMaterial) -> void:
	if worn == null or worn.get_shader_parameter(&"cloth_dye") == null:
		return
	for node: Node in _rig.get_children():
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh != null:
			mesh.material_override = mesh.material_override.duplicate()
			for value: StringName in [&"cloth_dye", &"dyed_tones"]:
				(mesh.material_override as ShaderMaterial).set_shader_parameter(value, worn.get_shader_parameter(value))


static func _paint(which: String, plain: BaseMaterial3D) -> ShaderMaterial:
	if not _paints.has(which):
		var made: ShaderMaterial = SkyRite.paint(TORN, RiokRite.HALO, RiokRite.EMBER)
		made.set_shader_parameter(&"albedo_map", plain.albedo_texture)
		made.set_shader_parameter(&"normal_map", plain.normal_texture)
		made.set_shader_parameter(&"orm_map", plain.roughness_texture)
		_paints[which] = made
	return _paints[which]


## Once in each tick. The first one puts it there at once.
func go(pose: Pose) -> void:
	_was = _now if _now != null else pose
	_now = pose
	if not visible:
		_was = pose
		show()
		_wear(pose.shoulder, pose.wrist, pose.fingers, pose.palm, pose.bend, pose.size)


## The next place is a new one: nothing of the way between them is seen.
func jump() -> void:
	_now = null


func wrist() -> Vector3:
	return _now.wrist if _now != null else global_position


func pose() -> Pose:
	return _now


func _process(_delta: float) -> void:
	if _now == null or not visible:
		return
	var t: float = Engine.get_physics_interpolation_fraction()
	_wear(_was.shoulder.lerp(_now.shoulder, t), _was.wrist.lerp(_now.wrist, t), _was.fingers.lerp(_now.fingers, t),
			_was.palm.lerp(_now.palm, t), _was.bend.lerp(_now.bend, t), lerpf(_was.size, _now.size, t))


func _wear(shoulder: Vector3, hand: Vector3, fingers: Vector3, palm: Vector3, bend: Vector3, size: float) -> void:
	global_transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.01)), shoulder)
	var upper: Vector3 = _rests[1].origin - _rests[0].origin
	var fore: Vector3 = _rests[2].origin - _rests[1].origin
	var a: float = upper.length()
	var b: float = fore.length()
	var line: Vector3 = (hand - shoulder) / maxf(size, 0.01)
	var far: float = clampf(line.length(), absf(a - b) + 0.02, (a + b) * 0.985)
	line = line.normalized() if line.length() > 0.001 else Vector3.UP
	var side: Vector3 = bend - line * bend.dot(line)
	side = side.normalized() if side.length() > 0.001 else line.cross(Vector3.UP if absf(line.y) < 0.9 else Vector3.RIGHT).normalized()
	var along: float = (a * a - b * b + far * far) / (2.0 * far)
	var elbow: Vector3 = line * along + side * sqrt(maxf(a * a - along * along, 0.0))
	var end: Vector3 = line * far
	_rig.set_bone_global_pose(_bones[0], Transform3D(Basis(Quaternion(upper.normalized(), elbow.normalized())) * _rests[0].basis, Vector3.ZERO))
	_rig.set_bone_global_pose(_bones[1], Transform3D(Basis(Quaternion(fore.normalized(), (end - elbow).normalized())) * _rests[1].basis, elbow))
	_rig.set_bone_global_pose(_bones[2], Transform3D(_hand(fingers, palm) * _rests[2].basis, end))


## At rest the fingers look up and the palm ahead.
static func _hand(fingers: Vector3, palm: Vector3) -> Basis:
	var up: Vector3 = fingers.normalized() if fingers.length() > 0.001 else Vector3.UP
	var back: Vector3 = -(palm - up * palm.dot(up))
	if back.length() < 0.001:
		back = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK)
	back = back.normalized()
	return Basis(up.cross(back), up, back)
