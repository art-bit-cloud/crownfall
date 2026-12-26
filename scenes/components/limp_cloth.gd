class_name LimpCloth
extends SkeletonModifier3D
## Capes and skirts of a limp body: they have no physics of their own, so they hang from it and lie down on the floor.

const NAMES: Array[String] = ["cape", "skirt", "tabard"]
const PACE: float = 7.0
const THICKNESS: float = 0.05

var floor_height: float = 0.0
## Local turn of each bone in the last picture.
var last: Dictionary[int, Quaternion] = {}

var _axes: Dictionary[int, Vector3] = {}
var _ways: Dictionary[int, Vector3] = {}


func setup(skeleton: Skeleton3D) -> void:
	for index: int in skeleton.get_bone_count():
		var title: String = skeleton.get_bone_name(index)
		if not NAMES.any(func(start: String) -> bool: return title.begins_with(start)):
			continue
		var children: PackedInt32Array = skeleton.get_bone_children(index)
		var rest: Transform3D = skeleton.get_bone_global_rest(index)
		var way: Vector3 = skeleton.get_bone_global_rest(children[0]).origin - rest.origin if not children.is_empty() else Vector3.DOWN * 0.45
		_axes[index] = rest.basis.inverse() * way


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var turn: Basis = skeleton.global_basis.orthonormalized()
	for index: int in _axes:
		var pose: Transform3D = skeleton.get_bone_global_pose(index)
		var length: float = _axes[index].length()
		var now: Vector3 = (turn * pose.basis.orthonormalized() * _axes[index]).normalized()
		var height: float = (skeleton.global_transform * pose.origin).y - floor_height - THICKNESS
		var fall: float = clampf(height / length, -0.2, 1.0)
		var flat: Vector3 = Vector3(now.x, 0.0, now.z)
		var wanted: Vector3 = (flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD) * sqrt(1.0 - fall * fall) + Vector3.DOWN * fall
		var way: Vector3 = _ways.get(index, now)
		way = way.lerp(wanted, 1.0 - exp(-PACE * delta))
		way = way.normalized() if way.length() > 0.01 else wanted
		_ways[index] = way
		var parent: Quaternion = (turn * skeleton.get_bone_global_pose(skeleton.get_bone_parent(index)).basis.orthonormalized()).get_rotation_quaternion()
		var swing: Quaternion = Quaternion(now, way) if now.dot(way) > -0.999 else Quaternion.IDENTITY
		last[index] = (parent.inverse() * swing * parent * skeleton.get_bone_pose_rotation(index)).normalized()
		skeleton.set_bone_pose_rotation(index, last[index])
