class_name SkirtRoom
extends SkeletonModifier3D
## The skirt of a clip was made for the legs of that clip. When he turns or the ground holds a foot, the leg goes aside and would come
## out through the cloth: here each strip of the skirt opens just as much as the leg passes it. The eye looks at the clip before the
## legs move, and this opens the cloth after all of them.

## Comes right after the mix of the steps.
class Eye extends SkeletonModifier3D:
	var skirt: SkirtRoom

	func _process_modification_with_delta(_delta: float) -> void:
		skirt.look(get_skeleton())


const MOST: float = deg_to_rad(70.0)
## A knee as high as the belt gives no angle: it counts as this far below (metres).
const LEAST_DOWN: float = 0.12

var eye: Eye

var _hips: int
var _legs: Array[Vector3i]
var _room: float
## Of each strip: its upper and its lower bone, its way out and the end of the lower one, both at rest in the space of the hips.
var _strips: Array[Vector2i] = []
var _out: PackedVector3Array = []
var _ends: PackedVector3Array = []
## What the legs of the clip already asked from each bone (radians).
var _asked: PackedVector2Array = []


func _init(skeleton: Skeleton3D, room: float) -> void:
	var hips: int = skeleton.find_bone(&"hips")
	_hips = hips
	_legs = legs_of(skeleton)
	_room = room
	var into: Transform3D = skeleton.get_bone_global_rest(hips).affine_inverse()
	while skeleton.find_bone("skirt%d_1" % _strips.size()) >= 0:
		var strip: Vector2i = Vector2i(skeleton.find_bone("skirt%d_0" % _strips.size()), skeleton.find_bone("skirt%d_1" % _strips.size()))
		var top: Transform3D = skeleton.get_bone_global_rest(strip.x)
		var low: Transform3D = skeleton.get_bone_global_rest(strip.y)
		var out: Vector3 = into * low.origin
		out.y = 0.0
		_strips.append(strip)
		_out.append(out.normalized())
		_ends.append(low.affine_inverse() * (low.origin + low.origin - top.origin))
	_asked.resize(_strips.size())
	eye = Eye.new()
	eye.skirt = self


static func legs_of(skeleton: Skeleton3D) -> Array[Vector3i]:
	var legs: Array[Vector3i] = []
	for side: String in FootPlant.SIDES:
		legs.append(Vector3i(skeleton.find_bone("leg_" + side), skeleton.find_bone("shin_" + side), skeleton.find_bone("foot_" + side)))
	return legs


func _process_modification_with_delta(_delta: float) -> void:
	open(get_skeleton())


func look(skeleton: Skeleton3D) -> void:
	for i: int in _strips.size():
		_asked[i] = Vector2(_asks(skeleton, i, _strips[i].x, 0.0), _asks(skeleton, i, _strips[i].y, 0.5))


func open(skeleton: Skeleton3D) -> void:
	for i: int in _strips.size():
		_bend(skeleton, i, _strips[i].x, skeleton.get_bone_global_pose(_strips[i].y).origin, _asks(skeleton, i, _strips[i].x, 0.0), _asked[i].x)
		_bend(skeleton, i, _strips[i].y, skeleton.get_bone_global_pose(_strips[i].y) * _ends[i], _asks(skeleton, i, _strips[i].y, 0.5), _asked[i].y)


## How far the middle of a knee is outside the skirt, in metres: for the tests and the tools.
func outside(skeleton: Skeleton3D) -> float:
	var worst: float = -INF
	for i: int in _strips.size():
		var out: Vector3 = _way(skeleton, i)
		var down: Vector3 = _down(skeleton)
		var top: Vector3 = skeleton.get_bone_global_pose(_strips[i].x).origin
		var low: Vector3 = skeleton.get_bone_global_pose(_strips[i].y).origin - top
		for leg: Vector3i in _legs:
			var knee: Vector3 = skeleton.get_bone_global_pose(leg.y).origin - top
			worst = maxf(worst, knee.dot(out) - low.dot(out) * knee.dot(down) / maxf(low.dot(down), 0.05))
	return worst


func _way(skeleton: Skeleton3D, i: int) -> Vector3:
	return skeleton.get_bone_global_pose(_hips).basis.orthonormalized() * _out[i]


func _down(skeleton: Skeleton3D) -> Vector3:
	return -skeleton.get_bone_global_pose(_hips).basis.y.normalized()


## The angle that a bone needs to have both legs inside. Along is the place on the shin: 0 is the knee, 1 the foot.
func _asks(skeleton: Skeleton3D, i: int, bone: int, along: float) -> float:
	var from: Vector3 = skeleton.get_bone_global_pose(bone).origin
	var most: float = -PI
	for leg: Vector3i in _legs:
		var at: Vector3 = skeleton.get_bone_global_pose(leg.y).origin.lerp(skeleton.get_bone_global_pose(leg.z).origin, along) - from
		most = maxf(most, atan2(at.dot(_way(skeleton, i)) + _room, maxf(at.dot(_down(skeleton)), LEAST_DOWN)))
	return most


func _bend(skeleton: Skeleton3D, i: int, bone: int, end: Vector3, asks: float, asked: float) -> void:
	var place: Transform3D = skeleton.get_bone_global_pose(bone)
	var out: Vector3 = _way(skeleton, i)
	var down: Vector3 = _down(skeleton)
	var has: float = atan2((end - place.origin).dot(out), (end - place.origin).dot(down))
	var by: float = minf(asks, MOST) - maxf(asked, has)
	if by <= 0.0:
		return
	place.basis = Basis(down.cross(out).normalized(), by) * place.basis
	skeleton.set_bone_global_pose(bone, place)
