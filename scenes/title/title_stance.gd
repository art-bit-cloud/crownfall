class_name TitleStance
extends SkeletonModifier3D
## Rests the weapon of the right hand on the stone: a blade with its point down, a staff on its foot. The arm follows it.
## It only changes the picture of the title; the clips stay as they are.

enum Way { BLADE, STAFF }

## Where the hand goes, in the space of the model (it looks to -Z, the right hand is at +X). The height is the last choice: the weapon decides.
@export var hand_at: Vector3 = Vector3(0.44, 1.0, -0.20)
## The lowest and the highest that the hand may be.
@export var lowest: float = 0.80
@export var highest: float = 1.10
## Where the weapon leans to, seen from above.
@export var lean: Vector3 = Vector3(0.80, 0.0, -0.60)
@export var way: Way = Way.BLADE

var visual: CharacterVisual

## From the grip to the point and to the foot, in metres.
var _tip: float = 0.0
var _foot: float = 0.0
var _arm: int = -1
var _fore: int = -1
var _hand: int = -1
var _grip: int = -1


func _ready() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	_arm = skeleton.find_bone(&"arm_r")
	_fore = skeleton.find_bone(&"fore_r")
	_hand = skeleton.find_bone(&"hand_r")
	_grip = skeleton.find_bone(&"grip_r")
	_measure(skeleton)
	_slide(skeleton)


func _measure(skeleton: Skeleton3D) -> void:
	var ahead: Vector3 = _ahead(skeleton)
	for mesh: MeshInstance3D in visual.weapon_meshes():
		var holder: Node = mesh
		while holder != null and not holder is BoneAttachment3D:
			holder = holder.get_parent()
		if holder == null or (holder as BoneAttachment3D).bone_name != "grip_r" or not mesh.is_visible_in_tree():
			continue
		var to_bone: Transform3D = (holder as Node3D).global_transform.affine_inverse() * mesh.global_transform
		var box: AABB = mesh.get_aabb()
		for corner: int in 8:
			var along: float = (to_bone * box.get_endpoint(corner)).dot(ahead)
			_tip = maxf(_tip, along)
			_foot = maxf(_foot, -along)


## A staff held near its foot goes up in the hand until the foot reaches the stone.
func _slide(skeleton: Skeleton3D) -> void:
	if way != Way.STAFF or _foot >= lowest or _tip + _foot < lowest:
		return
	var more: float = lowest - _foot
	for child: Node in skeleton.get_children():
		var holder: BoneAttachment3D = child as BoneAttachment3D
		if holder == null or holder.bone_name != "grip_r":
			continue
		for part: Node in holder.get_children():
			if part is Node3D:
				(part as Node3D).position -= _ahead(skeleton) * more
	_foot += more
	_tip -= more


func _ahead(skeleton: Skeleton3D) -> Vector3:
	return skeleton.get_bone_global_rest(_grip).basis.orthonormalized().inverse() * Vector3.FORWARD


func _process_modification_with_delta(_delta: float) -> void:
	var down: float = _tip if way == Way.BLADE else _foot
	if down < 0.3 or _hand < 0:
		return
	var skeleton: Skeleton3D = get_skeleton()
	var high: float = clampf(down, lowest, highest)
	# a weapon that is longer than the hand is high leans; a shorter one does not reach the stone
	var tilt: float = acos(clampf((high - 0.005) / down, 0.0, 1.0))
	if way == Way.BLADE:
		tilt = maxf(tilt, 0.20)
	var to_stone: Vector3 = (Vector3.DOWN * cos(tilt) + lean.normalized() * sin(tilt)).normalized()
	var aim: Vector3 = to_stone if way == Way.BLADE else -to_stone
	# the breath of the clip stays in the hand
	var breath: Vector3 = (skeleton.get_bone_global_pose(_arm).origin - skeleton.get_bone_global_rest(_arm).origin) * 0.25
	var goal: Vector3 = Vector3(hand_at.x + breath.x, high, hand_at.z + breath.z)
	var ahead: Vector3 = _ahead(skeleton)
	for turn: int in 3:
		var hand: Transform3D = skeleton.get_bone_global_pose(_hand)
		var grip: Transform3D = skeleton.get_bone_global_pose(_grip)
		var now: Vector3 = (grip.basis.orthonormalized() * ahead).normalized()
		var set_right: Basis = Basis(Quaternion(now, aim))
		_reach(skeleton, goal - set_right * (grip.origin - hand.origin))
		hand = skeleton.get_bone_global_pose(_hand)
		now = (skeleton.get_bone_global_pose(_grip).basis.orthonormalized() * ahead).normalized()
		skeleton.set_bone_global_pose(_hand, Transform3D(Basis(Quaternion(now, aim)) * hand.basis, hand.origin))


func _reach(skeleton: Skeleton3D, goal: Vector3) -> void:
	var hand: Transform3D = skeleton.get_bone_global_pose(_hand)
	var from: Vector3 = skeleton.get_bone_global_pose(_arm).origin
	var elbow: Vector3 = skeleton.get_bone_global_pose(_fore).origin
	var upper: float = from.distance_to(elbow)
	var lower: float = elbow.distance_to(hand.origin)
	var line: Vector3 = goal - from
	var far: float = clampf(line.length(), absf(upper - lower) + 0.01, upper + lower - 0.004)
	line = line.normalized()
	# the elbow goes out and behind, as of one who leans on it
	var side: Vector3 = Vector3(0.55, -0.35, 0.75).slide(line).normalized()
	var along: float = (upper * upper - lower * lower + far * far) / (2.0 * far)
	var bent: Vector3 = from + line * along + side * sqrt(maxf(upper * upper - along * along, 0.0))
	_aim(skeleton, _arm, elbow - from, bent - from, from)
	hand = skeleton.get_bone_global_pose(_hand)
	elbow = skeleton.get_bone_global_pose(_fore).origin
	_aim(skeleton, _fore, hand.origin - elbow, from + line * far - elbow, elbow)


func _aim(skeleton: Skeleton3D, bone: int, before: Vector3, now: Vector3, at: Vector3) -> void:
	var turn: Basis = Basis(Quaternion(before.normalized(), now.normalized()))
	skeleton.set_bone_global_pose(bone, Transform3D(turn * skeleton.get_bone_global_pose(bone).basis, at))


func told() -> String:
	return "tip %.2f foot %.2f" % [_tip, _foot]
